# zig upgrade

Move the project to another zig version. Source: our own port to 0.17.1 on 2026-11-28.

1. Ask the user: latest stable or master. Versions and tarballs:
   https://ziglang.org/download/index.json (`master` key, then stable keys newest first).
2. Install to `~/.local/share/zig/<version>/` and point the PATH line in `~/.bashrc` at it
   (only with the user's ok). Check that zls matches.
3. `zig build 2>&1 | head -40`, fix errors one batch at a time. Truth for new apis is the local
   std source (`~/.local/share/zig/<version>/lib/std`), grep it before searching the web.
   Check `agent/kb/zig-*.md` for known renames first.
4. Zig analyzes lazily: unused code compiles only through tests. Run every test
   (`zig build test`, or `zig test <file>` per file), not only the build.
5. Also move off deprecated aliases (grep std for `Deprecated` near the names you use).
6. Run the gates from `agent/README.md`, including the short run of the binary.
7. Update the zig line in `README.md`, write new findings to `agent/kb/zig-<version>.md`,
   add a worklog entry.
