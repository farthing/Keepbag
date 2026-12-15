"""Checks what an addon asks of the game against the interface source of each client.

    python tools\\check_clients.py                         this project's addon folder(s)
    python tools\\check_clients.py --all                   every name, not only the doubtful ones
    python tools\\check_clients.py --source D:\\wow-ui-source --folders Keepbag Keepbag_JunkSeller

Needs Python 3 with "lupa", and the game's interface source for each client, one folder per
branch of https://github.com/Gethe/wow-ui-source (shallow clones do):

    C:\\Tools\\wow-ui-source\\forever, classic_era, classic_anniversary, classic, classic_titan

What it does: compiles every Lua file of the addon (Lua 5.1, as the game), reads the compiled
code for each global name the addon looks up and each field it reads from a global
(C_Container.GetContainerItemInfo, Enum.BankType), takes the event names and frame templates
from the text constants, and looks each one up in every client's source:

  - a global: the word appears somewhere in the Lua or XML that client LOADS (each branch of
    the source carries several clients' files; the game's own TOCs say which are whose), or in
    its generated API documentation;
  - Namespace.name: that pair appears in the source, or the documentation lists the function;
  - an event: the documentation lists it, or it appears quoted in the source;
  - a template: an XML file declares it.

It prints the names that one client has and another lacks. That is a list to READ, not a
verdict: a function of the game's that no interface file happens to mention shows as missing
(the "nowhere" list at the end), and a name the addon only tries behind a check ("if C_Bank
then") is fine to be missing. What it cannot see at all: methods of frames, and names built at
run time. Only a run in the client settles it.

(Written for KeepBug, Keepbag and Keepnet, same author, MIT: the same file in each project.)
"""
import argparse
import pathlib
import re
import struct
import sys

import lupa.lua51 as lupa

ROOT = pathlib.Path(__file__).resolve().parent.parent
# branch folder, column title, the game types the client answers to in a TOC's load conditions,
# and what [Family] and [Game] stand for in its TOC paths
BRANCHES = [("forever", "Forever", {"mainline", "camelot"}, "Mainline", "Camelot"),
            ("classic_era", "Era", {"classic", "vanilla"}, "Classic", "Vanilla"),
            ("classic_anniversary", "TBC", {"classic", "tbc"}, "Classic", "TBC"),
            ("classic_titan", "Titan", {"classic", "wrath"}, "Classic", "Wrath"),
            ("classic", "Mists", {"classic", "mists"}, "Classic", "Mists")]
# Lua's own names, and what an addon makes itself: never the game's to supply
LUA = set("""_G assert error getfenv getmetatable ipairs loadstring next pairs pcall print rawequal rawget rawset
select setfenv setmetatable tonumber tostring type unpack xpcall string table math coroutine date time
bit strsplit strjoin strtrim strmatch format gsub strfind strsub strlower strupper strlen strrep
tinsert tremove wipe sort floor ceil abs max min random mod""".split())


# ---------------------------------------------------------------------------------------------
# Reading compiled Lua 5.1
# ---------------------------------------------------------------------------------------------
class Reader:
    def __init__(self, data):
        self.data, self.at = data, 12  # (past the header: 64-bit, little-endian, as lupa builds it)
        if data[:5] != b"\x1bLua\x51" or data[7] != 4 or data[8] != 8:
            raise ValueError("not Lua 5.1 bytecode of the expected layout")

    def take(self, fmt):
        size = struct.calcsize(fmt)
        value = struct.unpack_from(fmt, self.data, self.at)
        self.at += size
        return value[0] if len(value) == 1 else value

    def string(self):
        size = self.take("<Q")
        if size == 0:
            return None
        raw = self.data[self.at:self.at + size - 1]
        self.at += size
        return raw.decode("utf-8", "replace")

    def function(self):
        self.string()
        self.take("<ii")
        self.take("<BBBB")
        code = [self.take("<I") for _ in range(self.take("<i"))]
        constants = []
        for _ in range(self.take("<i")):
            kind = self.take("<B")
            if kind == 1:
                constants.append(bool(self.take("<B")))
            elif kind == 3:
                constants.append(self.take("<d"))
            elif kind == 4:
                constants.append(self.string())
            else:
                constants.append(None)
        protos = [self.function() for _ in range(self.take("<i"))]
        lines = [self.take("<i") for _ in range(self.take("<i"))]
        for _ in range(self.take("<i")):
            self.string()
            self.take("<ii")
        for _ in range(self.take("<i")):
            self.string()
        return code, constants, protos, lines


def walk(function, found, strings):
    """found[name] = first line; names are "Global", "Global.field", "Global.field.field"."""
    code, constants, protos, lines = function
    held = {}  # register -> the global (or global.field) it holds
    for index, word in enumerate(code):
        op, a, c, b, bx = word & 0x3F, (word >> 6) & 0xFF, (word >> 14) & 0x1FF, (word >> 23) & 0x1FF, word >> 14
        line = lines[index] if index < len(lines) else 0
        if op == 5:  # GETGLOBAL
            name = constants[bx]
            held[a] = name
            found.setdefault(name, line)
        elif op in (6, 11):  # GETTABLE, SELF
            base = held.get(b)
            key = constants[c - 256] if c >= 256 else None
            held.pop(a, None)
            if op == 11:
                held.pop(a + 1, None)
            if base and isinstance(key, str) and op == 6:
                held[a] = base + "." + key
                found.setdefault(base + "." + key, line)
        elif op == 0:  # MOVE
            if b in held:
                held[a] = held[b]
            else:
                held.pop(a, None)
        elif op in (22, 23, 24, 25, 26, 27, 31, 32, 33):  # jumps, tests, loops: start again
            held.clear()
        elif op in (28, 29):  # CALL, TAILCALL: the results land from A on
            for register in [r for r in held if r >= a]:
                del held[register]
        else:
            held.pop(a, None)
    for constant in constants:
        if isinstance(constant, str):
            strings.add(constant)
    for proto in protos:
        walk(proto, found, strings)


def read_addon(folders):
    lua = lupa.LuaRuntime(encoding=None)
    dump = lua.eval("function(source, name) local fn, err = loadstring(source, name) "
                    "if not fn then error(err, 0) end return string.dump(fn) end")
    found, strings, where = {}, set(), {}
    for folder in folders:
        for path in sorted(folder.rglob("*.lua")):
            if "Libs" in path.parts:
                continue
            names = {}
            code = dump(path.read_bytes().lstrip(b"\xef\xbb\xbf"), ("@" + path.name).encode())
            walk(Reader(code).function(), names, strings)
            for name, line in names.items():
                if name not in found:
                    found[name] = True
                    where[name] = "%s/%s:%d" % (folder.name, path.relative_to(folder).as_posix(), line)
    return where, strings


# ---------------------------------------------------------------------------------------------
# What a client's interface source holds
# ---------------------------------------------------------------------------------------------
WORD = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")
PAIR = re.compile(r"\b([A-Za-z_][A-Za-z0-9_]*)\.([A-Za-z_][A-Za-z0-9_]*)")
QUOTED = re.compile(r"\"([A-Z][A-Z0-9_]{3,})\"")
TEMPLATE = re.compile(r"<\w+[^>]*\bname=\"([^\"$]+)\"[^>]*\bvirtual=\"true\"|<\w+[^>]*\bvirtual=\"true\"[^>]*\bname=\"([^\"$]+)\"")


ALLOW = re.compile(r"\[AllowLoadGameType ([^\]]*)\]")
EXCLUDE = re.compile(r"\[ExcludeLoadGameType ([^\]]*)\]")
INCLUDED = re.compile(r"<(?:Script|Include)\s+file=\"([^\"]+)\"", re.I)


def game_types(text):
    return set(re.split(r"[,\s]+", text.strip().lower())) - {""}


class Client:
    """What ONE client loads. Every branch of the source carries the files of several clients
    side by side (Vanilla\\BankFrame.lua next to Mists\\BankFrame.lua); the TOC of each of the
    game's own addons says which client loads which file, and only those are read here."""

    def __init__(self, folder, types, family, game):
        self.words, self.pairs, self.events, self.templates = set(), set(), set(), set()
        self.documented = set()  # the events its documentation lists
        self.types, self.family, self.game = types, family, game
        self.files = 0
        seen = set()
        for addon in sorted((folder / "Interface" / "AddOns").iterdir()):
            toc = self.toc(addon)
            if not toc:
                continue
            text = toc.read_text(encoding="utf-8", errors="replace")
            header = re.search(r"^## AllowLoadGameType:(.*)$", text, re.M)
            if header and not (game_types(header.group(1)) & types):
                continue
            for line in text.splitlines():
                line = line.strip()
                if not line or line.startswith("#"):
                    continue
                allow, exclude = ALLOW.search(line), EXCLUDE.search(line)
                if allow and not (game_types(allow.group(1)) & types):
                    continue
                if exclude and (game_types(exclude.group(1)) & types):
                    continue
                self.read(addon, re.sub(r"\[[A-Za-z]+ [^\]]*\]", "", line).strip(), seen)

    def toc(self, addon):
        if not addon.is_dir():
            return None
        for suffix in ("_" + self.game, "_" + self.family, ""):
            toc = addon / (addon.name + suffix + ".toc")
            if toc.exists():
                return toc

    def read(self, base, name, seen):
        name = name.replace("[Family]", self.family).replace("[Game]", self.game).replace("\\", "/")
        path = base / name
        key = str(path).lower()
        if key in seen or path.suffix.lower() not in (".lua", ".xml") or not path.is_file():
            return
        seen.add(key)
        self.files += 1
        text = path.read_text(encoding="utf-8", errors="replace")
        self.words.update(WORD.findall(text))
        self.pairs.update(PAIR.findall(text))
        self.events.update(QUOTED.findall(text))
        if path.suffix.lower() == ".xml":
            for one, two in TEMPLATE.findall(text):
                self.templates.add(one or two)
            for inner in INCLUDED.findall(text):
                self.read(path.parent, inner, seen)
        if "Blizzard_APIDocumentationGenerated" in path.parts:
            space = re.search(r"Namespace = \"(\w+)\"", text)
            for name in re.findall(r"Name = \"(\w+)\",\s*Type = \"Function\"", text):
                if space:
                    self.pairs.add((space.group(1), name))
                else:
                    self.words.add(name)
            for name in re.findall(r"LiteralName = \"(\w+)\"", text):
                self.events.add(name)
                self.documented.add(name)
            for name in re.findall(r"Name = \"(\w+)\",\s*Type = \"(?:Enumeration|Constants)\"", text):
                self.pairs.add(("Enum", name))
                self.pairs.add(("Constants", name))

    def has(self, name):
        parts = name.split(".")
        if len(parts) == 1:
            return name in self.words
        return (parts[0], parts[1]) in self.pairs


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--source", default=r"C:\Tools\wow-ui-source")
    parser.add_argument("--folders", nargs="*", help="addon folders of this project (default: every folder with a TOC)")
    parser.add_argument("--all", action="store_true", help="list every name with where each client has it")
    arguments = parser.parse_args()

    folders = [ROOT / name for name in arguments.folders] if arguments.folders else \
        sorted(p.parent for p in ROOT.glob("*/*.toc") if p.parent.name not in ("dist", "tests"))
    where, strings = read_addon(folders)
    own = set()
    for folder in folders:  # what the addon's own TOC and code declare
        own.update(re.findall(r"[\w!]+", " ".join(re.findall(r"^## (?:SavedVariables\w*|AddonCompartment\w+):(.*)$",
                                                             (folder / (folder.name + ".toc")).read_text(encoding="utf-8"), re.M))))

    source = pathlib.Path(arguments.source)
    clients = []
    for branch, title, types, family, game in BRANCHES:
        if (source / branch / "Interface").exists():
            client = Client(source / branch, types, family, game)
            print("read %s: %d files this client loads" % (branch, client.files), file=sys.stderr)
            clients.append((title, client))
        else:
            print("(no source for %s in %s)" % (branch, source), file=sys.stderr)
    if not clients:
        sys.exit("No interface source found. See the top of this file.")

    titles = [title for title, _ in clients]
    every_event = set().union(*(client.documented for _, client in clients))
    every_template = set().union(*(client.templates for _, client in clients))
    rows = []
    for name in sorted(where):
        root = name.split(".")[0]
        if root in LUA or root in own or name.count(".") > 1:
            continue
        rows.append(("name", name, where[name], [client.has(name) for _, client in clients]))
    for text in sorted(strings):
        if text in every_event and re.fullmatch(r"[A-Z][A-Z0-9_]{3,}", text):
            rows.append(("event", text, "", [text in client.events for _, client in clients]))
        for piece in re.split(r"[,\s]+", text):
            if piece.endswith("Template") and (piece in every_template or re.fullmatch(r"\w+Template", piece)):
                rows.append(("template", piece, "", [piece in client.templates for _, client in clients]))

    def show(row):
        kind, name, place, has = row
        marks = "  ".join(("yes" if ok else " - ").ljust(max(5, len(title))) for ok, title in zip(has, titles))
        print("%-9s %-46s %s  %s" % (kind, name, marks, place))

    head = "%-9s %-46s %s" % ("", "", "  ".join(title.ljust(5) for title in titles))
    differing = [row for row in rows if any(row[3]) and not all(row[3])]
    nowhere = [row for row in rows if not any(row[3])]
    print("\nIn some clients and not in others (read each one: is it behind a check?):\n" + head)
    for row in differing:
        show(row)
    print("\nFound in no client's source (the game's own functions no interface file mentions,\n"
          "other addons' names, or the addon's own globals): %d" % len(nowhere))
    print("  " + ", ".join(row[1] for row in nowhere))
    if arguments.all:
        print("\nEverything:\n" + head)
        for row in rows:
            show(row)
    print("\n%d names, events and templates looked up; %d differ between clients." % (len(rows), len(differing)))


if __name__ == "__main__":
    main()
