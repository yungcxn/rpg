//! a test binary's reach: every file under its root's folder declaring a test has one compiled

const std = @import("std");

/// `names`: the binary's test names (builtin.test_functions); `dir`: its root's folder from the
/// build root; `elsewhere`: paths under it another binary compiles (a module of its own); a file
/// no import reaches (analysis is lazy) fails here by name instead of never running
pub fn check(
    names: []const std.lang.TestFn,
    dir: []const u8,
    elsewhere: []const []const u8,
) !void {
    const io = std.testing.io;
    const gpa = std.testing.allocator;
    var root = try std.Io.Dir.cwd().openDir(io, dir, .{ .iterate = true });
    defer root.close(io);
    var walker = try root.walk(gpa);
    defer walker.deinit();

    var missing: usize = 0;
    while (try walker.next(io)) |entry| {
        if (entry.kind != .file) continue;
        const stem = std.mem.cutSuffix(u8, entry.path, ".zig") orelse continue;
        const compiled_elsewhere = for (elsewhere) |prefix| {
            if (std.mem.startsWith(u8, entry.path, prefix)) break true;
        } else false;
        if (compiled_elsewhere) continue;

        const text = try root.readFileAlloc(io, entry.path, gpa, .unlimited);
        defer gpa.free(text);
        if (!declares_test(text) or compiled(names, stem)) continue;
        std.debug.print("{s}/{s}: its tests are never compiled\n", .{ dir, entry.path });
        missing += 1;
    }
    try std.testing.expectEqual(0, missing);
}

fn declares_test(text: []const u8) bool {
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |line| {
        if (!std.mem.startsWith(u8, line, "test ")) continue;
        if (std.mem.endsWith(u8, std.mem.trimEnd(u8, line, " "), "{")) return true;
    }
    return false;
}

// a test of the file at `stem` (its path, folders by '/') is in `names`: named
// <stem with dots>.test.<name>, .test_<n> or .decltest.<name>
fn compiled(names: []const std.lang.TestFn, stem: []const u8) bool {
    for (names) |test_fn| {
        const name = test_fn.name;
        if (name.len <= stem.len or name[stem.len] != '.') continue;

        const same = for (stem, name[0..stem.len]) |path_char, name_char| {
            const folder_dot = path_char == '/' and name_char == '.';
            if (path_char != name_char and !folder_dot) break false;
        } else true;
        const rest = name[stem.len + 1 ..];
        const unnamed = std.mem.startsWith(u8, rest, "test_") and rest.len > 5 and
            std.ascii.isDigit(rest[5]);
        const a_test = unnamed or std.mem.startsWith(u8, rest, "test.") or
            std.mem.startsWith(u8, rest, "decltest.");
        if (same and a_test) return true;
    }
    return false;
}

test "compiled: a file's tests by its dotted path, named, unnamed or decltest" {
    const t = std.testing;
    const nop = struct {
        fn f() anyerror!void {}
    }.f;
    const names = [_]std.lang.TestFn{
        .{ .name = "systems.fx.test_particles.test.particles: a run", .func = nop },
        .{ .name = "audio.Mixer.test_0", .func = nop },
        .{ .name = "args.decltest.parse", .func = nop },
    };
    try t.expect(compiled(&names, "systems/fx/test_particles"));
    try t.expect(compiled(&names, "audio/Mixer"));
    try t.expect(compiled(&names, "args"));
    try t.expect(!compiled(&names, "systems/fx"));
    try t.expect(!compiled(&names, "audio/Mix"));
    try t.expect(declares_test("const x = 1;\ntest \"a\" {\n}\n"));
    try t.expect(declares_test("test {\n    _ = x;\n}\n"));
    try t.expect(!declares_test("// test \"a\" {\nconst test_x = 1;\n"));
}
