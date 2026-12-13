#!/usr/bin/env python3
"""Blind test of a skill.

Folder layout (--dir):
  inputs/<name>.txt     the text or task material
  inputs/<name>.prompt  what to do with it
  skills/<writer>.md    one file per writer; "none" is added for you

run    writes out/<writer>-<input>-<n>.txt, then judge-1/ and judge-2/ with
       shuffled setN-source.txt, setN-X.txt, setN-Y.txt ... and key.json
tally  reads judge-1/verdict.json and judge-2/verdict.json, shaped as
       {"set1": {"X": {"lost": 0, "changed": 0, "added": 0, "unclear": 0}, ..., "overall": "X"}}
       ("overall" can also be "tie")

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

def run(a):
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
    sets = [(i, n) for i in inputs for n in range(1, a.runs + 1)]; random.shuffle(sets); key = {}
    for j in ("judge-1", "judge-2"):
        (d / j).mkdir(exist_ok=True)
    for k, (i, n) in enumerate(sets, 1):
        order = list(writers); random.shuffle(order)
        for label, w in zip("XYZWVU", order):
            key[f"set{k}-{label}"] = [w, i, n]
        for j in ("judge-1", "judge-2"):
            shutil.copy(d / "inputs" / f"{i}.txt", d / j / f"set{k}-source.txt")
            for label, w in zip("XYZWVU", order):
                shutil.copy(d / "out" / f"{w}-{i}-{n}.txt", d / j / f"set{k}-{label}.txt")
    (d / "key.json").write_text(json.dumps(key, indent=1))
    print(f"{len(sets)} sets in judge-1 and judge-2. Keep key.json away from the judges.")

def tally(a):
    key = json.loads((a.dir / "key.json").read_text())
    for j in ("judge-1", "judge-2"):
        p = a.dir / j / "verdict.json"
        if not p.exists():
            print(j, "no verdict yet"); continue
        wins, problems = collections.Counter(), collections.defaultdict(collections.Counter)
        for s, v in json.loads(p.read_text()).items():
            pick = v["overall"]
            w, i = ("tie", "") if str(pick).lower() == "tie" else key[f"{s}-{pick}"][:2]
            wins[w] += 1; print(f"  {j} {s} {i}: {w}")
            for label in (l for l in v if f"{s}-{l}" in key):
                problems[key[f"{s}-{label}"][0]].update(v[label])
        print(j, "best:", dict(wins), "problems:", {w: dict(c) for w, c in problems.items()})

ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
ap.add_argument("action", choices=["run", "tally"]); ap.add_argument("--dir", type=pathlib.Path, required=True)
ap.add_argument("--model", default="claude-sonnet-5-5"); ap.add_argument("--runs", type=int, default=2)
a = ap.parse_args(); a.dir = a.dir.resolve(); {"run": run, "tally": tally}[a.action](a)
