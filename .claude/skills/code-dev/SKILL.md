---
name: code-dev
description: >
  Dev mode: performance first, less is more, no comments by default, 100-col hard cap,
  log-driven, user decides architecture. Use on every coding task (writing, fixing,
  refactoring, reviewing, researching, building tools) and when the user says "code-dev".
  The rules themselves live in the project's agent/rules.txt.
license: MIT
---

# code-dev

The rules live in the project, so every dev's session works the same: `agent/rules.txt` (how
every session works; a fork of ponytail, MIT, see LICENSE) and `agent/README.txt` (project
facts, commands, gate, index). Read both now, each in its own call (one `cat` of the two is
cut at 30,000 characters), and follow them; this skill adds nothing to them.
Active until the user says "stop code-dev".
