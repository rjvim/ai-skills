# Evidence: rjv-test-skill

13 December 2026. This skill has not been blind tested. These changes came from a test it was used for.

- An agent that had read this skill started the runs by hand, did each one once and made up the jobs. It did not say so until asked. In the two rounds before that, `scripts/blind-test.py` started the runs, and each was done twice. So `sets` and `tally` now refuse an incomplete test, and the report must name every rule that was skipped.
- The same test judged a skill about writing skills by reading its results. Nobody used them for a job. So instructions are now tested one step further.
- Its requests already held every rule, and its "no skill" side still had global instructions and a built-in skill for the job. Both now have a rule.

The script was tried on made-up results: one run each, no "none" side, a missing verdict, a missed set, a second start, and a complete test. It stopped the first five and counted the last.
