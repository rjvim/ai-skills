#!/usr/bin/env bash
# PreToolUse hook for Claude Code (Bash tool) and Codex (exec tools).
# When a command is about to create or edit a GitHub PR or a GitLab MR,
# remind the agent to write the body with rjv-pr-descriptions.
#
# Fails open: any error or unrelated command prints nothing and exits 0,
# so the command runs exactly as the agent wrote it.
#
# Runs before every shell command, so it starts no other process: the match
# is a bash regex on the raw hook input (Codex wraps shell calls in its exec
# tool, so the whole input is searched), and the reply is a fixed string.
# Spawning jq here took up to 9s under the malware scanner and hit the
# 5s hook timeout.

input=$(</dev/stdin) || exit 0

pattern='gh +pr +(create|edit)|glab +mr +(create|update)|merge_request\.(create|description)'
[[ $input =~ $pattern ]] || exit 0

printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"PreToolUse","additionalContext":"This command writes a PR or MR body. If rjv-pr-descriptions is not loaded in this session, load it and write the body to its shape: \"Test in the UI\" and \"Needs code or environment setup\" sections, both always present."}}'
exit 0
