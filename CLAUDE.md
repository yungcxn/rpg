Start every session with `agent/rules.txt` (how every session works, the code-dev method moved
into the repo) and `agent/README.txt` (project facts, commands, gate, index), each read whole in
its own call: one `cat` of both is past the 30,000 character cap and comes back cut. The
SessionStart hook prints the short work tree, recent debt, the handoff and the last done lines;
`zig run agent/tool/work.zig -- show` prints the job to work on, the board the whole worklog.
