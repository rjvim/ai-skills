---
name: rjv-language
description: "How-to: the one language for all text: replies to the user, skills, playbooks, briefs, rules, plans, docs, PR text. Use whenever you write or rewrite anything a person or an agent will read, or when someone says text is unclear, stiff, long or full of jargon. Not for code or marketing copy."
---

# One language

One language for everything: replies, skills, playbooks, briefs, docs.

Two readers. An agent that can't ask a question, and a busy person who reads it once. Both must get the same meaning.

In a reply, the answer comes first. Where the user has set a layout for replies, keep that layout and use this language inside it.

## 1. List what must be in it

If you write something new, list what the reader needs in order to act: facts, limits, and what is still open. If you rewrite a text, follow the rest of this step.

Before you write, list every fact in the source: each action, who does it, condition, exception, number, name, order and reason. Note how strong each one is: must, should, may, or only a warning.

Done when every sentence of the source is on the list or is marked as saying nothing.

## 2. Write

| Rule | Write | In place of |
|---|---|---|
| One instruction per line | "Run the tests." then "Push the branch." | "Run the tests and then push the branch" |
| Condition first | "If the skill is null, follow the rules." | "Follow the rules, unless there is a skill" |
| The exception sits with its rule | "Merge after review. A typo fix needs no review." | the exception five lines later |
| Short | at most 20 words for an instruction, 25 for anything else | one long sentence |
| One name for one thing | "plan file" every time | "plan", "document", "file" in turn |
| Everyday words | "use", "start", "fix", "done" | "utilise", "initiate", "remediate" |
| Say who, when it isn't the reader | "The owner merges." | "It is merged" |
| A state for what must be true | "The batch is accepted." | "Accept the batch" |
| A verb for an action | "Review the code." | "Perform a review of the code" |
| Name the thing | "Delete the old branch." | "Delete it" |

Why these rules: an agent skips the second half of a double instruction, reads two names as two things, and acts before it reaches a late exception. A person stops reading at the first word they have to look up.

Write the way you would say it to a colleague. Keep "a", "the" and "it is". "The owner has the work" is short and still stiff; say "The work is with the owner" or "The owner accepted it".

Keep a technical word when it is the thing's real name. Explain it once, in the same line, if the reader may not know it.

Use a numbered list when order matters, bullets when it doesn't, a table when the same facts repeat for several things.

Match the length to the source. A short source needs a short list, with no heading for every sentence.

## 3. Cut

Delete a line if nobody would act differently without it. Delete praise, background, and any sentence that repeats another.

Keep every item from step 1. Clear and complete beats short.

## 4. Check

Go through the list from step 1, one item at a time:

- Is it there, and does it mean the same?
- Is it just as strong? "Should" stays "should". "May" stays "may". "Need not" stays "need not", and never becomes "do not". Keep "normally", "mostly" and "usually", because they tell the reader that exceptions exist. A warning stays a warning: "names in the diff can miss older code" never becomes "do not search by name".
- Is it just as wide? "A 429 does not count toward the 72 hours" never becomes "a 429 is not a failure".
- Is it the same person? If the source doesn't say who acts, don't pick someone.
- Are examples still examples? Keep "such as".
- When you rewrite: did you add anything the source doesn't say? Remove it. This includes sensible extras, such as a baseline, a log or a confirmation.
- Can each "done when" line be reached on every path, including when a step is skipped or fails? It must not depend on a later step.

If the reader would have to stop and ask, add one line at the end: "Not stated: ...". Leave out gaps that don't stop the work. Never guess the answer.

Done when every item passes. Return the text alone, without the list.
