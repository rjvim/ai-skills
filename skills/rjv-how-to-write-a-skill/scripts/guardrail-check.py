#!/usr/bin/env python3
"""guardrail-check.py <base-ref> <path>...

List guardrail sentences present at <base-ref> that are missing, word for
word, from the working tree. A guardrail sentence holds a ban word
(never, do not, don't, must not, only when the user) and a risky action
(merge, push, deploy, delete, publish, spend, send, permission, secret,
production, commit, credential, cookie, token, start Codex...).
Whitespace and line wraps are ignored. Exit 1 when any is missing.
"""
import re, subprocess, sys, pathlib

BAN = re.compile(r"\b(never|do not|don['’]t|must not|only when the user)\b", re.I)
RISK = re.compile(r"\b(merg\w*|push\w*|deploy\w*|delet\w*|publish\w*|spend\w*|send\w*|"
                  r"permission\w*|secret\w*|production|prod|commit\w*|credential\w*|cookie\w*|"
                  r"token\w*|password\w*|force|drop\w*|migrat\w*|money|payment\w*|"
                  r"start (codex|opencode|a reviewer)|edit, rename|unattended|approv\w*)\b", re.I)

def sentences(text):
    out = []
    for block in re.split(r"\n\s*\n|\n(?=#)|\n(?=\|)", text):
        block = re.sub(r"[`*_>|]", "", block)
        block = re.sub(r"\s+", " ", block)
        out += [s.strip() for s in re.split(r"(?<=[.!?])\s+|\s-\s|\s\d+\.\s", block) if s.strip()]
    return out

def guardrails(text):
    return {s for s in sentences(text) if BAN.search(s) and RISK.search(s)}

def norm(s):
    s = re.sub(r"[`*_>|]", "", s.lower())
    return re.sub(r"\s+", " ", re.sub(r"[^a-z0-9\s]", "", s)).strip()

def git(*args):
    r = subprocess.run(["git", *args], capture_output=True, text=True)
    if r.returncode:
        sys.exit(f"git {args[0]} failed: {r.stderr.strip()}")
    return r.stdout

if "--help" in sys.argv or "-h" in sys.argv:
    print(__doc__.strip()); sys.exit(0)
if len(sys.argv) < 3:
    sys.exit("Give a base ref and at least one path. See --help.")
base, paths = sys.argv[1], sys.argv[2:]
files = [f for f in git("ls-tree", "-r", "-z", "--name-only", base, "--", *paths).split("\0") if f]
if not files:
    sys.exit(f"Nothing at {base} under: {' '.join(paths)}")
missing = 0
for f in files:
    if not f.endswith(".md"):
        continue
    old = git("show", f"{base}:./{f}")
    p = pathlib.Path(f)
    new = p.read_text() if p.exists() else ""
    # a sentence moved to a sibling file still counts
    sib = " ".join(q.read_text() for q in p.parent.glob("*.md")) if p.parent.exists() else new
    have = {norm(s) for s in sentences(sib)}
    for g in sorted(guardrails(old)):
        if norm(g) not in have:
            missing += 1
            print(f"{f}: {g}")
print(f"{missing} guardrail sentence(s) missing", file=sys.stderr)
sys.exit(1 if missing else 0)
