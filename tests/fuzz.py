"""Random use of Keepbag and its parts outside the game, looking for what the written tests
don't think of.

    .venv\\Scripts\\python tests\\fuzz.py [runs] [steps] [first seed] [spoil]
    .venv\\Scripts\\python tests\\fuzz.py one SEED STEPS [spoil] ["a rule"]

Each run is a fresh Lua with the stand-in game (wowstub.lua) and a seed of its own: the same
seed does the same again. fuzz.lua has the steps and the rules. Prints each broken rule once,
with how many runs broke it and the first seed that did. With "spoil", saved data is damaged at
some of the reloads. "one" runs one seed and prints every step up to each broken rule (or stops
at the rule named).
"""
import collections
import multiprocessing
import sys
import time

import run_tests as T

PROCESSES = 5


def one(job):
    seed, steps, spoil, only = job
    lua, load = T.new_lua()
    load(T.TESTS / "wowstub.lua")
    stub = lua.globals().Stub
    stub.knownEvents = load(T.TESTS / "data" / "forever_events.lua")
    fuzz = load(T.TESTS / "fuzz.lua")

    def load_addon():
        ns = lua.table()
        for name in T.toc_files():
            load(T.ADDON / name, "Keepbag", ns)
        stub.fire("ADDON_LOADED", "Keepbag")
        stub.parts = lua.table()
        for part in T.PARTS:
            part_ns = lua.table()
            folder = T.ROOT / part
            for name in T.toc_files(folder / (part + ".toc")):
                load(folder / name, part, part_ns)
            stub.parts[part] = part_ns
            stub.fire("ADDON_LOADED", part)
        return ns

    stub.loadAddon = load_addon
    try:
        text = fuzz.run(load_addon, seed, steps, lua.table(*sorted(T.ALLOWED_GLOBALS)), spoil, only)
    except Exception as error:  # the fuzzer itself, or something no rule foresaw
        text = "stopped: " + str(error)
    if isinstance(text, bytes):
        text = text.decode("latin-1")
    counts = {key: value for key, value in fuzz.counts.items()} if fuzz.counts else {}
    return seed, [part for part in text.split("\1") if part], counts


def main():
    args = sys.argv[1:]
    spoil = "spoil" in args
    if spoil:
        args.remove("spoil")
    if args and args[0] == "one":
        for line in one((int(args[1]), int(args[2]), spoil, args[3] if len(args) > 3 else "-"))[1]:
            print(line.encode("ascii", "backslashreplace").decode())
        return 0
    runs, steps, first = (int(v) for v in (args + ["400", "150", "1"][len(args):]))
    began, seen, total = time.time(), collections.OrderedDict(), collections.Counter()
    jobs = ((seed, steps, spoil, None) for seed in range(first, first + runs))
    with multiprocessing.Pool(max(1, min(PROCESSES, multiprocessing.cpu_count() // 2))) as pool:
        for seed, found, counts in pool.imap(one, jobs, 4):
            total.update(counts)
            for line in found:
                rule = line.split("  [", 1)[0]
                count, example = seen.get(rule, (0, (seed, line)))
                seen[rule] = (count + 1, example)
    print(f"{runs} runs of {steps} steps in {time.time() - began:.0f} s" + (", saved data spoilt" if spoil else ""))
    print("  " + ", ".join(f"{key} {total[key]}" for key in sorted(total)))
    for rule, (count, (seed, line)) in sorted(seen.items(), key=lambda item: -item[1][0]):
        print(f"  {count:5} runs, first seed {seed}: {line[:420]!r}")
    print("RESULT:", "nothing found" if not seen else f"{len(seen)} rules broken")
    return 1 if seen else 0


if __name__ == "__main__":
    sys.exit(main())
