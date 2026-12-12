//! checks src: game imports run one way (art low, Game, view, dev on top), none unused, no x/x.zig
// unused: a top level const alias of an import or a decl path that no other line names

const std = @import("std");

const root = "src";
const game = "game/";

// kb/design/dev.txt game folders: a file imports only its own rank or below
const ranks = [_]struct { []const u8, u8 }{
    .{ "art", 0 },
    .{ "player", 1 },
    .{ "items", 1 },
    .{ "cards", 1 },
    .{ "skilltree", 1 },
    .{ "fight", 1 },
    .{ "entities", 1 },
    .{ "world", 1 },
    .{ "fx", 1 },
    .{ "input", 1 },
    .{ "audio", 1 },
    .{ "ui", 1 },
    .{ "Game", 2 },
    .{ "Game.zig", 2 },
    .{ "view", 3 },
    .{ "dev", 3 },
    .{ "main.zig", 4 },
    .{ "sim.zig", 4 },
};

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.gpa;
    var buf: [4096]u8 = undefined;
    var fw = std.Io.File.stdout().writer(io, &buf);
    const out = &fw.interface;

    var dir = try std.Io.Dir.cwd().openDir(io, root, .{ .iterate = true });
    defer dir.close(io);
    var walker = try dir.walk(gpa);
    defer walker.deinit();
    var hits: usize = 0;
    while (try walker.next(io)) |e| {
        if (e.kind != .file or !std.mem.endsWith(u8, e.basename, ".zig")) continue;
        const data = try dir.readFileAlloc(io, e.path, gpa, .unlimited);
        defer gpa.free(data);
        const in_game = std.mem.startsWith(u8, e.path, game);
        if (in_game) hits += try check(gpa, out, e.path[game.len..], data);
        hits += try unused(out, e.path, data);
        hits += try nested(out, e.path);
    }
    try out.flush();
    if (hits != 0) std.process.exit(1);
}

fn check(gpa: std.mem.Allocator, out: *std.Io.Writer, path: []const u8, data: []const u8) !usize {
    const from = rank_of(path) orelse {
        try out.print("src/game/{s}: no rank (layers.zig ranks)\n", .{path});
        return 1;
    };
    var hits: usize = 0;
    var rest = data;
    const open = "@import(\"";
    while (std.mem.indexOf(u8, rest, open)) |i| {
        rest = rest[i + open.len ..];
        const end = std.mem.indexOfScalar(u8, rest, '"') orelse break;
        const name = rest[0..end];
        if (!std.mem.endsWith(u8, name, ".zig")) continue;
        const dir = std.fs.path.dirname(path) orelse "";
        const target = try std.fs.path.resolvePosix(gpa, &.{ dir, name });
        defer gpa.free(target);
        const to = rank_of(target) orelse continue;
        if (to <= from) continue;
        try out.print("src/game/{s}: imports {s} above its rank\n", .{ path, target });
        hits += 1;
    }
    return hits;
}

// kb/design/dev.txt game folders: x.zig sits beside x/, never inside it (a module's root folder
// aside: game/Game.zig)
fn nested(out: *std.Io.Writer, path: []const u8) !usize {
    if (!is_nested(path)) return 0;
    try out.print("{s}/{s}: x/x.zig, move it beside its folder\n", .{ root, path });
    return 1;
}

fn is_nested(path: []const u8) bool {
    const dir = std.fs.path.dirname(path) orelse return false;
    if (std.fs.path.dirname(dir) == null) return false;
    return std.ascii.eqlIgnoreCase(std.fs.path.basename(dir), std.fs.path.stem(path));
}

fn unused(out: *std.Io.Writer, path: []const u8, data: []const u8) !usize {
    var hits: usize = 0;
    var lines = std.mem.splitScalar(u8, data, '\n');
    while (lines.next()) |line| {
        const name = alias_name(line) orelse continue;
        if (word_count(data, name) > word_count(line, name)) continue;
        try out.print("{s}/{s}: {s} is never used\n", .{ root, path, name });
        hits += 1;
    }
    return hits;
}

// `const name = @import("x").y;` or `const name = a.b;` at the top level: the name
fn alias_name(line: []const u8) ?[]const u8 {
    const head = "const ";
    if (!std.mem.startsWith(u8, line, head) or !std.mem.endsWith(u8, line, ";")) return null;
    const eq = std.mem.indexOf(u8, line, " = ") orelse return null;
    const typed = line[head.len..eq];
    const name = typed[0 .. std.mem.indexOfScalar(u8, typed, ':') orelse typed.len];
    const value = line[eq + 3 .. line.len - 1];
    if (std.mem.startsWith(u8, value, "@import(\"")) {
        const close = std.mem.indexOf(u8, value, "\")") orelse return null;
        return if (is_path(value[close + 2 ..])) name else null;
    }
    return if (value.len > 0 and is_path(value)) name else null;
}

// identifiers joined by dots, nothing else
fn is_path(text: []const u8) bool {
    if (text.len == 0 or std.ascii.isDigit(text[0])) return false;
    for (text) |c| if (!std.ascii.isAlphanumeric(c) and c != '_' and c != '.') return false;
    return true;
}

fn word_count(data: []const u8, word: []const u8) usize {
    var n: usize = 0;
    var from: usize = 0;
    while (std.mem.indexOfPos(u8, data, from, word)) |at| : (from = at + word.len) {
        const before = at == 0 or !is_word(data[at - 1]);
        const end = at + word.len;
        const after = end == data.len or !is_word(data[end]);
        if (before and after) n += 1;
    }
    return n;
}

fn is_word(c: u8) bool {
    return std.ascii.isAlphanumeric(c) or c == '_';
}

fn rank_of(path: []const u8) ?u8 {
    const top = path[0 .. std.mem.indexOfScalar(u8, path, '/') orelse path.len];
    for (ranks) |r| if (std.mem.eql(u8, r[0], top)) return r[1];
    if (top.len == path.len) {
        const stem = std.fs.path.stem(top);
        for (ranks) |r| if (std.ascii.eqlIgnoreCase(r[0], stem)) return r[1];
    }
    return null;
}

test "ranks: a system may import art and its peers, never Game or view" {
    const t = std.testing;
    var w: std.Io.Writer.Allocating = .init(t.allocator);
    defer w.deinit();
    const ok = "const a = @import(\"../art/art.zig\");\n" ++
        "const l = @import(\"../world/overworld.zig\");";
    try t.expectEqual(@as(usize, 0), try check(t.allocator, &w.writer, "player/items.zig", ok));
    const up = "const g = @import(\"../Game.zig\");\nconst s = @import(\"../view/scene.zig\");";
    try t.expectEqual(@as(usize, 2), try check(t.allocator, &w.writer, "player/items.zig", up));
    const dev = "const e = @import(\"../dev/debug.zig\");";
    try t.expectEqual(@as(usize, 1), try check(t.allocator, &w.writer, "input/pad.zig", dev));
    try t.expectEqual(@as(usize, 0), try check(t.allocator, &w.writer, "Game/laps.zig", ok));
    const base = "const c = @import(\"../fight/combat.zig\");";
    try t.expectEqual(@as(usize, 1), try check(t.allocator, &w.writer, "art/player.zig", base));
}

test "unused: an alias no other line names is reported, a used one or a pub one is not" {
    const t = std.testing;
    var w: std.Io.Writer.Allocating = .init(t.allocator);
    defer w.deinit();
    const text = "const std = @import(\"std\");\nconst Vec2 = @import(\"engine\").vec.Vec2;\n" ++
        "const max = types.max;\npub const Kept = @import(\"k.zig\");\nconst n = 3;\n" ++
        "fn f() void { _ = std; }\n";
    try t.expectEqual(@as(usize, 2), try unused(&w.writer, "x.zig", text));
    try t.expect(std.mem.indexOf(u8, w.written(), "Vec2 is never used") != null);
}

test "x/x.zig is flagged, x.zig beside x/ and a module root's own file are not" {
    const t = std.testing;
    try t.expect(is_nested("game/entities/mobs/Mobs.zig"));
    try t.expect(is_nested("engine/audio/Audio.zig"));
    try t.expect(!is_nested("game/entities/Mobs.zig"));
    try t.expect(!is_nested("game/Game.zig"));
    try t.expectEqual(@as(?u8, 1), rank_of("Player.zig"));
    try t.expectEqual(@as(?u8, 3), rank_of("View.zig"));
}
