"""Runs Keepbag outside the game.

    .venv\\Scripts\\python tests\\run_tests.py

For every tests\\test_*.lua it starts a fresh Lua 5.1 (the version the game uses), loads the
stand-in game (wowstub.lua), loads the addon's files in the order the TOC file lists them, and
runs the test. It also checks that the TOC and the files on disk agree, that every file is
valid Lua 5.1, and that the addon leaves no accidental global variables behind.

A pass means the addon's own logic holds together against a model of the game. It does not
prove the real client behaves like the model: frames, clicks and taint still
need a run in the game.
"""
import pathlib
import re
import sys

import lupa.lua51 as lupa

ROOT = pathlib.Path(__file__).resolve().parent.parent
ADDON = ROOT / "Keepbag"
TESTS = ROOT / "tests"
TOC = ADDON / "Keepbag.toc"
# Keepbag's extra parts: addons of their own beside it (0.11.0). Each is loaded after Keepbag
# with a table of its own, as the game does, unless a test names the ones it wants
# (T.parts = { ... }, or {} for none). A test finds a part's table in Stub.parts[name].
PARTS = ["Keepbag_JunkSeller", "Keepbag_QuestJunk"]

# Globals the addon is meant to create
ALLOWED_GLOBALS = {
    "KeepbagDB", "KeepbagCharDB",
    "SLASH_KEEPBAG1", "SLASH_KEEPBAG2",
    "KeepbagWindow", "KeepbagBankWindow", "KeepbagGuildWindow", "KeepbagOptions", "KeepbagWelcome", "KeepbagGold", "KeepbagMinimapButton", "KeepbagToggleButton", "KeepbagOptionsTab1", "KeepbagOptionsTab2", "KeepbagOptionsTab3",
    "Keepbag_OnAddonCompartmentClick", "Keepbag_OnAddonCompartmentEnter", "Keepbag_OnAddonCompartmentLeave",
    # Keepbag's copies of the game's fonts (the game names every font an addon makes)
    "KeepbagGameFontHighlightSmall", "KeepbagGameFontNormalSmall", "KeepbagGameFontDisableSmall",
    "KeepbagGameFontNormal", "KeepbagGameFontHighlight", "KeepbagGameFontNormalLarge", "KeepbagGameFontDisable",
    "KeepbagRetroFont",  # the Windows 95 look's font
    "KeepbagScanTooltip",  # JunkRules.lua's unseen tooltip, on a client without tooltip data
    "KeepbagAPI",  # what Keepbag's extra parts build on (Plugins.lua)
    "KeepbagQuestJunkDB",  # the Quest Junk part's saved data
}

# Globals the tests themselves create and remove (stand-ins for other addons)
TEST_GLOBALS = set()


def toc_files(toc=None):
    files = []
    for line in (toc or TOC).read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if line and not line.startswith("#"):
            files.append(line.replace("\\", "/"))
    return files


def new_lua():
    lua = lupa.LuaRuntime(unpack_returned_tuples=True)
    compile_chunk = lua.eval(
        "function(source, name) "
        "local fn, err = loadstring(source, name) "
        "if not fn then error(err, 0) end "
        "return fn end"
    )

    def load(path, *args):
        return compile_chunk(path.read_text(encoding="utf-8"), "@" + path.name)(*args)

    return lua, load


def global_names(lua):
    return {str(key) for key in lua.globals()}


def toc_field(toc, name):
    match = re.search(r"^## %s:[ \t]*(.+?)[ \t]*$" % re.escape(name), toc.read_text(encoding="utf-8"), re.M)
    return match.group(1) if match else None


def check_files():
    """Each TOC lists exactly the Lua files on disk, and each one compiles. A part carries
    Keepbag's version and game version, and names Keepbag as what it needs."""
    problems = []
    count = 0
    lua, _ = new_lua()
    loadstring = lua.eval("loadstring")
    for folder in [ADDON] + [ROOT / part for part in PARTS]:
        toc = folder / (folder.name + ".toc")
        if not toc.exists():
            problems.append(f"{folder.name} has no {toc.name}")
            continue
        listed = set(toc_files(toc))
        on_disk = {p.relative_to(folder).as_posix() for p in folder.rglob("*.lua")}
        count += len(on_disk)
        for name in sorted(listed - on_disk):
            problems.append(f"{toc.name} lists {name}, which doesn't exist")
        for name in sorted(on_disk - listed):
            problems.append(f"{folder.name}/{name} exists but the TOC doesn't load it")
        for name in sorted(on_disk):
            result = loadstring((folder / name).read_text(encoding="utf-8"), "@" + name)
            if isinstance(result, tuple) and result[0] is None:
                problems.append(f"syntax error: {result[1]}")
        if folder != ADDON:
            for field in ("Version", "Interface"):
                if toc_field(toc, field) != toc_field(TOC, field):
                    problems.append(f"{toc.name}: {field} is not Keepbag's ({toc_field(TOC, field)})")
            if toc_field(toc, "Dependencies") != "Keepbag":
                problems.append(f"{toc.name}: Dependencies must be Keepbag")
    return count, problems


def run(test):
    lua, load = new_lua()
    load(TESTS / "wowstub.lua")
    stub = lua.globals().Stub
    # The events the real client knows: RegisterEvent refuses any other, as the game does
    stub.knownEvents = load(TESTS / "data" / "forever_events.lua")
    scenario = load(test)
    if scenario.before:
        scenario.before()
    before = global_names(lua)

    wanted = list(scenario.parts.values()) if scenario.parts is not None else PARTS

    def load_addon():
        ns = lua.table()
        for name in toc_files():
            load(ADDON / name, "Keepbag", ns)
        stub.fire("ADDON_LOADED", "Keepbag")
        # (the parts: after Keepbag, each with its own table, each told it is loaded)
        stub.parts = lua.table()
        for part in PARTS:
            if part in wanted:
                part_ns = lua.table()
                folder = ROOT / part
                for name in toc_files(folder / (part + ".toc")):
                    load(folder / name, part, part_ns)
                stub.parts[part] = part_ns
                stub.fire("ADDON_LOADED", part)
        return ns

    stub.loadAddon = load_addon  # for Stub.reload()
    try:
        scenario.run(load_addon())
        crashed = None
    except lupa.LuaError as error:
        crashed = str(error)
    failures = [str(message) for message in stub.failed.values()]
    if crashed:
        failures.append("stopped by an error: " + crashed)
    leaked = sorted(global_names(lua) - before - ALLOWED_GLOBALS - TEST_GLOBALS)
    for name in leaked:
        failures.append(f"accidental global variable: {name}")
    missing = sorted(str(key) for key in stub.missing)
    return int(stub.passed), failures, missing


def main():
    ok = True
    count, problems = check_files()
    print(f"files: {count} Lua files, TOC and disk agree, all valid Lua 5.1"
          if not problems else "files: PROBLEMS")
    for problem in problems:
        ok = False
        print("  FAIL", problem)

    undefined = set()
    for test in sorted(TESTS.glob("test_*.lua")):
        passed, failures, missing = run(test)
        undefined.update(missing)
        print(f"{test.name}: {passed} checks passed, {len(failures)} failed")
        for failure in failures:
            ok = False
            print("  FAIL", failure)

    # For reading, not a failure: names the addon looked up that the stand-in game doesn't
    # define. Expected here are the old-client fallbacks; a misspelt game function would show
    # up in this list too.
    print("undefined globals read (old-client fallbacks expected):", ", ".join(sorted(undefined)) or "none")
    print("RESULT:", "all passed" if ok else "FAILED")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
