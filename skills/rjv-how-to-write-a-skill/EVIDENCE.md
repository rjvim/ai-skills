# Evidence: rjv-how-to-write-a-skill

Called `rjv-writing-skills` until 13 December 2026.

13 December 2026. We wrote a replacement for this skill and tested the two against Emil Kowalski's and against no skill. The replacement did not win, so this one stayed. "Replacement" below is the version we dropped.

Changed after the test, and not tested again: wording points to `rjv-language`, proof points to `rjv-test-skill`, and `PARTS.md` was added from the replacement.

Sonnet 5.5 wrote skills from rough notes, with each guide, twice per job. Haiku 5.5 used the results. Neon and Fable picked blind.

| Blind picks | Round 1 | Round 2 | Total of 24 |
|---|---|---|---|
| rjv-how-to-write-a-skill | 7 | 1 | 8 |
| replacement | 3 | 5 | 8 |
| emil-writing-skills | 1 | 6 | 7 |
| no skill | 1 | 0 | 1 |

In round 2 the judges disagreed: Neon picked Emil's 6 times of 6, Fable picked the replacement 5 times of 6.

| Counted checks | replacement | this skill | Emil's | no skill |
|---|---|---|---|---|
| Round 1: refund cases, of 144 | 131 | 141 | 133 | 143 |
| Round 1: CSV script and push guard, per writer, of 66 | 66 | 66 | 66 | 66 |
| Round 2: bug reports, of 112 | 91 | 98 | 103 | 96 |
| Round 2: client update, of 184 | 180 | 182 | 156 | 168 |
| Round 2: settings check script, of 36 | 36 | 36 | 36 | 36 |

The replacement's rule skills scored lowest when used. Emil's results were the shortest and used decision trees.

Added later the same day: skill types in step 2. Gemini 4 Neon picked the type and parts for 8 new requests. All 8 matched what we expected. We have not tested whether the finished skills are better for it.

## Round 3: on coding agents, 13 December 2026

**This test can't say whether the skill helps.** The requests already held every rule, so there was little left for it to add. The runs without it still had the owner's global instructions, and Codex had its built-in skill-creator. The judges compared the text with the request, and did not see how the finished skills work in use.

Gemini 4 Neon, Codex (GPT-6 Luna) and OpenCode (DeepSeek V4.1 Flash) each made three skills, once without this skill and once with it. GLM 5.4 and Kimi K3.1 Pro picked blind from the 9 pairs.

| Picks | with this skill | without |
|---|---|---|
| GLM | 4 | 5 |
| Kimi | 2 | 7 |
| Total of 18 | 6 | 12 |

- Marked down by both judges: steps and files nobody asked for, and more text to read.
- Hidden cases on the scripts and hooks: close to full marks with and without it. One guard could not start. Its agent had never opened this skill.
- Opening: Codex opened it in 1 of 3 jobs, because Codex hides skill descriptions by default (`omit_skill_descriptions`). With descriptions shown, 2 of 3. With a line in the global instructions as well, 1 of 1.
- Limits: one run per pair. Codex's guard in the judged pair came from before step 6 said "run every script and hook yourself".

## Closed, 13 December 2026

Gemini 4 Carbon reviewed it and found five faults: two in the scripts, and three lines that made agents add steps, files and tests nobody asked for. All five were fixed, and Carbon's recheck said done. From here, real work shows the faults, and each fault gets one fix.
