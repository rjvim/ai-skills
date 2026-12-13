#!/usr/bin/env python3
"""Blind test of a skill.

Folder layout (--dir):
  inputs/<name>.txt     the text or task material
  inputs/<name>.prompt  what to do with it
  skills/<writer>.md    one file per writer; "none" is added for you

run    writes out/<writer>-<input>-<n>.txt, then does "sets"
sets   use this alone when the agents ran somewhere else and you saved their
       results in out/. Makes judge-1/ and judge-2/ with shuffled
       setN-source.txt, setN-X.txt, setN-Y.txt ... and key.json
tally  reads judge-1/verdict.json and judge-2/verdict.json, shaped as
       {"set1": {"X": {"lost": 0, "changed": 0, "added": 0, "unclear": 0}, ..., "overall": "X"}}
       ("overall" can also be "tie")

"sets" and "tally" stop with an error when a writer has fewer than 2 runs of an
input, when there is no "none" writer, or when a verdict misses a set.

Set CLAUDE_CONFIG_DIR to choose the Claude account. Finished runs are reused.
"""
import argparse, collections, json, os, pathlib, random, shutil, subprocess, tempfile
from concurrent.futures import ThreadPoolExecutor

def ask(system, prompt, model):
    env = {k: v for k, v in os.environ.items() if not k.startswith(("CLAUDECODE", "CLAUDE_CODE_", "ANTHROPIC_"))}
    r = subprocess.run(["claude", "-p", "--model", model, "--system-prompt", system, "--setting-sources", "", "--tools", "",
                        "--strict-mcp-config", "--disable-slash-commands", "--no-session-persistence", "--output-format", "json"],
                       input=prompt, capture_output=True, text=True, env=env, cwd=tempfile.mkdtemp(), timeout=600)
    try:
        d = json.loads(r.stdout)
    except ValueError:
        raise SystemExit("claude failed: " + (r.stdout + r.stderr)[:400])
    if d.get("is_error"):
        raise SystemExit("claude failed: " + str(d.get("result"))[:400])
    return d["result"]

def check_runs(found):
    """found: (writer, input, run) for every result. Stops when the test is incomplete."""
    found = set(found); writers = {w for w, _, _ in found}; inputs = {i for _, i, _ in found}
    bad = [f"{w} on {i}: {n} run(s), needs 2" for w in sorted(writers) for i in sorted(inputs)
           if (n := sum(1 for x in found if x[:2] == (w, i))) < 2]
    if len(writers) < 2:
        bad.append("needs at least two writers")
    if "none" not in writers:
        bad.append('no "none" writer: run the same inputs without any skill')
    if bad:
        raise SystemExit("Not a valid test yet:\n  " + "\n  ".join(bad))

def run(a):
    if a.runs < 2:
        raise SystemExit("--runs must be 2 or more. One run can be luck.")
    d = a.dir; (d / "out").mkdir(exist_ok=True)
    if (d / "key.json").exists():
        raise SystemExit("key.json exists: these sets may already be with the judges. Use a new folder.")
    writers = {"none": ""} | {p.stem: p.read_text() for p in sorted((d / "skills").glob("*.md"))}
    inputs = sorted(p.stem for p in (d / "inputs").glob("*.txt"))
    if len(writers) < 2 or not inputs:
        raise SystemExit("need skills/*.md and inputs/*.txt")
    def one(j):
        w, i, n = j; f = d / "out" / f"{w}-{i}-{n}.txt"
        if not f.exists():
            system = "Do the task with care." + (" Follow this skill.\n\n" + writers[w] if writers[w] else "")
            f.write_text(ask(system, (d / "inputs" / f"{i}.prompt").read_text() + "\n\n" + (d / "inputs" / f"{i}.txt").read_text(), a.model))
    with ThreadPoolExecutor(4) as ex:
        list(ex.map(one, [(w, i, n) for w in writers for i in inputs for n in range(1, a.runs + 1)]))
    sets(a)

def sets(a):
    d = a.dir
    if (d / "key.json").exists():
        raise SystemExit("key.json exists: these sets may already be with the judges. Use a new folder.")
    found = []
    for p in sorted((d / "out").glob("*.txt")):
        parts = p.stem.split("-")
        if len(parts) != 3 or not parts[2].isdigit():
            raise SystemExit(f"{p.name}: name it <writer>-<input>-<n>.txt, with no other hyphens")
        found.append((parts[0], parts[1], int(parts[2])))
    check_runs(found)
    writers = sorted({w for w, _, _ in found}); pairs = sorted({(i, n) for _, i, n in found})
    short = [f"{w}-{i}-{n}" for w in writers for i, n in pairs if (w, i, n) not in found]
    if short:
        raise SystemExit("Missing results: " + ", ".join(short))
    random.shuffle(pairs); key = {}
    for j in ("judge-1", "judge-2"):
        (d / j).mkdir(exist_ok=True)
    for k, (i, n) in enumerate(pairs, 1):
        order = list(writers); random.shuffle(order)
        for label, w in zip("XYZWVU", order):
            key[f"set{k}-{label}"] = [w, i, n]
        for j in ("judge-1", "judge-2"):
            shutil.copy(d / "inputs" / f"{i}.txt", d / j / f"set{k}-source.txt")
            for label, w in zip("XYZWVU", order):
                shutil.copy(d / "out" / f"{w}-{i}-{n}.txt", d / j / f"set{k}-{label}.txt")
    (d / "key.json").write_text(json.dumps(key, indent=1))
    print(f"{len(pairs)} sets in judge-1 and judge-2. Keep key.json away from the judges.")

def tally(a):
    key = json.loads((a.dir / "key.json").read_text()); check_runs(map(tuple, key.values()))
    want = {k.split("-")[0] for k in key}
    for j in ("judge-1", "judge-2"):
        p = a.dir / j / "verdict.json"
        if not p.exists():
            raise SystemExit(f"{j} has no verdict yet. Both judges must finish first.")
        missed = want - set(json.loads(p.read_text()))
        if missed:
            raise SystemExit(f"{j} did not judge: " + ", ".join(sorted(missed)))
    for j in ("judge-1", "judge-2"):
        p = a.dir / j / "verdict.json"
        wins, problems = collections.Counter(), collections.defaultdict(collections.Counter)
        for s, v in json.loads(p.read_text()).items():
            pick = v["overall"]
            w, i = ("tie", "") if str(pick).lower() == "tie" else key[f"{s}-{pick}"][:2]
            wins[w] += 1; print(f"  {j} {s} {i}: {w}")
            for label in (l for l in v if f"{s}-{l}" in key):
                problems[key[f"{s}-{label}"][0]].update(v[label])
        print(j, "best:", dict(wins), "problems:", {w: dict(c) for w, c in problems.items()})

ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
ap.add_argument("action", choices=["run", "sets", "tally"]); ap.add_argument("--dir", type=pathlib.Path, required=True)
ap.add_argument("--model", default="claude-sonnet-5-5"); ap.add_argument("--runs", type=int, default=2)
a = ap.parse_args(); a.dir = a.dir.resolve(); {"run": run, "sets": sets, "tally": tally}[a.action](a)
