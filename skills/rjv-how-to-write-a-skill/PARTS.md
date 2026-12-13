# The parts of a skill

Read only the sections for the parts your skill has.

## Script

In `scripts/`. SKILL.md gives the exact command to run, and says what comes back.

- It prints its use with `--help`.
- It checks its input and the programs it needs before it changes anything.
- It exits with 0 when it worked and another number when it didn't. The error says what to do next.
- It is safe to run twice.
- It asks for nothing while running, because an agent can't type an answer. Where the user may leave something out, such as an output folder, it uses a default and prints it.
- It finds its own files from its own folder, and works from any folder.
- It handles spaces, quotes, empty input and the last line without a line break.
- Use a language that is already on the machine. Install nothing without asking.

Done when you ran it on a good input, a bad input and an empty one.

## Template

In `templates/`. A file to copy, with `<placeholders>` and one filled-in example. If the shape matters to a program, add a script that checks it.

## Reference file

Beside SKILL.md, or in `references/`. SKILL.md says when to read it: "If the change touches money, read MONEY.md." A file with no such line is never read.

## Config example

A few lines of settings go in SKILL.md itself. For a longer file, ship `config.example.json` with made-up values, and say where the real file goes. Keep the real file out of git. Write what happens when a setting is missing.

## Connection

For a tool skill.

- Write which account, server or program it uses. Let the main command report a failed login. Add a separate login check only when the main command can't.
- Write the name of each key and where it is kept. Never write its value, and never print it.
- Write what it may change there, and what needs the user's yes first.
- Write what to do when the login is missing or the service is down.

## Hook

For a guard skill.

In `hooks/`, or where the program that runs it expects it. It runs by itself, so a mistake in it stops all work.

- Write which event starts it, how to install it, how to turn it off, and how to check that it is on.
- It blocks every form of what it names: short and long flags, aliases, another folder, several commands on one line. Everything else passes quickly and silently.
- When it blocks, it says why, and what to do instead.
- Decide what happens if the hook itself fails, and write it down. A guard against something that can't be undone blocks.

Done when you saw it block one bad case and let one good case pass.

## Saved state

Write where it is kept, who writes it, and when it is deleted. Keep it out of the skill's folder, because an update replaces that folder. The skill must also work on its first run, when nothing is saved yet.
