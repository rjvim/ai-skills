---
name: rjv-test-skill
description: "How-to: prove that a skill makes the work better. Compares work done with the skill, without it, and with a rival, judged blind. Use when two skills do the same job, when someone claims a skill works, or when the user asks for proof."
---

# Test a skill

A skill is a guess until you run it. The person who wrote it, and the model that praised it, can't judge it, because they already believe in it.

Use this to choose between two skills that do the same job, or when the user asks for proof. For any other new or changed skill, one real job is the test: an agent does the job with the skill, and you look at the job. Run either one on your own, then report the result.

## 1. Write the claim

Write one sentence: "With this skill, <who> does <what> better than <the rival>." Then write what "better" means, in things you can count or pick between.

Done when someone else could say the claim is false.

## 2. Choose the inputs

- Use at least 3 inputs of different kinds. Take them from real work where you can.
- Include one input where the skill may not help, such as a very short one. This shows where the skill does harm.
- Don't put the skill's own advice in the request. If the request already holds every rule, the skill has nothing left to add.
- Put traps in them: an exception, a "should" next to a "must", a number at its exact limit.
- Write the right answers now. Answers written after the run bend towards the result.

Done when each input has its traps and answers written down.

## 3. Run it

First pick how, by what the skill leaves behind:

| It leaves | Test it like this |
|---|---|
| text | the script below, with tools off |
| a script or a hook | run that script or hook yourself on cases the writer never saw: good, bad, empty, strange names. Count what passes. Judges come after. |
| instructions, such as a skill, a playbook or a brief | one step further: a second agent does a real job with them, and you test that agent's work. The job goes to a new agent that sees only the instructions. Reading them proves nothing. |
| changes in a repo | one throwaway repo for each run, with tools on. Check the files, not what the agent says it did. |

Then, for every kind:

- Give the same inputs to three writers: no skill, this skill, the rival. Without the "no skill" run you can't tell what the skill added.
- Check what help "no skill" still has: global instructions, a built-in skill for the same job, other skills. Remove it or write it down.
- Run each one at least twice. One run can be luck.
- Use the same model for all three. Start each run fresh, with no memory or personal rules.

`scripts/blind-test.py run` does this and shuffles the results. Read its `--help` for the folders it needs.

If you start the agents another way, save each result in `out/` and run `scripts/blind-test.py sets`. It stops when a run is missing. Never make the judge folders by hand.

Done when every writer has a result for every input and run.

## 4. Check what can be counted

Give each result to a small model that sees nothing else. Ask it the questions from step 2, and compare with your answers.

If the "no skill" run also gets everything right, the questions are too easy. Say so, and rely on step 5.

## 5. Judge blind

- Use two judges from different makers. Neither one wrote the skill or argued for it.
- Shuffle the labels again in every set, so a judge can't learn which is which.
- Give each judge its own folder.
- Ask for quoted problems first: lost, changed, added, unclear. Then ask for one winner per set, or a tie.
- Tell the judges who the reader is, in the reader's own words.

`scripts/blind-test.py tally` matches the labels back to the writers.

## 6. Decide

| What you see | Verdict |
|---|---|
| Both judges pick it most often, and it has the fewest problems | It works. Say by how much. |
| It wins with one judge only, or by one or two sets | Not proven. Say so. |
| "No skill" does as well | Drop the skill, or cut it to the part that helped. |
| It loses on one kind of input | Say in its description when not to use it. |

## 7. Fix once, then use new inputs

Fix only what both judges found, or what you can quote. Then repeat steps 2 to 6 with inputs the skill has never seen. A skill fixed and tested on the same input only learned the answers.

Stop after two rounds. If it is still not proven, show the user both results.

## 8. Check that it loads

A good skill that never opens does nothing. In a new throwaway repo, give a fresh agent a plain task that doesn't name the skill. Check in the log that the skill was opened. In a second repo, give one task where it should stay closed.

## 9. Write it down

Keep the date, models, inputs, counts and verdict in `EVIDENCE.md` beside the skill. Report a tie as a tie.

In your report to the user, name every rule of this skill you did not follow, and why. If you skipped one of steps 2, 3 or 5, the result is "not tested", and you give no winner.
