//! checks: game imports one way, none unused, no x/x.zig, imports named after files, file case
// src: game imports run one way (art low, systems and Game.zig, view, dev on top), no unused
// top level alias of an import or a decl path, no x/x.zig; src, tools, tests and agent/tools:
// import names, file case

const std = @import("std");

const root = "src";
const game = "game/";
const roots = [_][]const u8{ root, "tools", "tests", "agent/tools" };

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
    .{ "systems", 2 },
    .{ "Game.zig", 2 },
    .{ "view", 3 },
    .{ "dev", 3 },
    .{ "main.zig", 4 },
    .{ "sim.zig", 4 },
    .{ "Session.zig", 4 },
    .{ "Options.zig", 4 },
    .{ "lib.zig", 4 },
};

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.gpa;
    var buf: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writerStreaming(io, &buf);
    const out = &stdout.interface;

    var hits: usize = 0;
    for (roots) |top| {
        var dir = try std.Io.Dir.cwd().openDir(io, top, .{ .iterate = true });
        defer dir.close(io);
        var walker = try dir.walk(gpa);
        defer walker.deinit();
        while (try walker.next(io)) |entry| {
            if (entry.kind != .file or !std.mem.endsWith(u8, entry.basename, ".zig")) continue;
            const data = try dir.readFileAlloc(io, entry.path, gpa, .unlimited);
            defer gpa.free(data);
            const path = try std.fs.path.join(gpa, &.{ top, entry.path });
            defer gpa.free(path);
            hits += try import_names(gpa, out, path, data);
            hits += try file_case(out, path, data);
            if (top.ptr != root.ptr) continue;
            const in_game = std.mem.startsWith(u8, entry.path, game);
            if (in_game) hits += try check(gpa, out, entry.path[game.len..], data);
            hits += try unused(out, entry.path, data);
            hits += try nested(out, entry.path);
        }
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

// kb/design/dev.txt imports: `const name = @import("x.zig");` names its file, or prefixes it
// with ancestor folders (mob_types, art_menu_cards, WorldClouds)
fn import_names(
    gpa: std.mem.Allocator,
    out: *std.Io.Writer,
    path: []const u8,
    data: []const u8,
) !usize {
    var hits: usize = 0;
    var lines = std.mem.splitScalar(u8, data, '\n');
    while (lines.next()) |line| {
        const body = if (std.mem.startsWith(u8, line, "pub ")) line[4..] else line;
        const head = "const ";
        const open = " = @import(\"";
        const tail = ".zig\");";
        if (!std.mem.startsWith(u8, body, head) or !std.mem.endsWith(u8, body, tail)) continue;
        const equals_at = std.mem.indexOf(u8, body, open) orelse continue;
        const name = body[head.len..equals_at];
        const target = try std.fs.path.resolvePosix(gpa, &.{
            std.fs.path.dirname(path) orelse "",
            body[equals_at + open.len .. body.len - 3],
        });
        defer gpa.free(target);
        if (named_after(name, target)) continue;
        try out.print("{s}: {s} imports {s}, name it after the file\n", .{ path, name, target });
        hits += 1;
    }
    return hits;
}

fn named_after(name: []const u8, target: []const u8) bool {
    const stem = std.fs.path.stem(target);
    if (std.mem.eql(u8, name, stem)) return true;
    var folders: [16][]const u8 = undefined;
    var count: usize = 0;
    var parts = std.mem.tokenizeScalar(u8, std.fs.path.dirname(target) orelse "", '/');
    while (parts.next()) |part| : (count += 1) {
        if (count == folders.len) return false;
        folders[count] = part;
    }
    var bare_name: [128]u8 = undefined;
    var bare_stem: [128]u8 = undefined;
    const plain_name = unscored(&bare_name, name) orelse return false;
    const plain_stem = unscored(&bare_stem, stem) orelse return false;
    if (plain_name.len <= plain_stem.len) return false;
    if (!std.ascii.endsWithIgnoreCase(plain_name, plain_stem)) return false;
    return prefixed_by(plain_name[0 .. plain_name.len - plain_stem.len], folders[0..count]);
}

// the prefix is folder words in path order, each whole or without its plural s
fn prefixed_by(prefix: []const u8, folders: []const []const u8) bool {
    if (prefix.len == 0) return true;
    for (folders, 0..) |folder, i| {
        var buf: [128]u8 = undefined;
        const word = unscored(&buf, folder) orelse continue;
        const plural = word.len > 1 and word[word.len - 1] == 's';
        const singular = if (plural) word[0 .. word.len - 1] else word;
        for ([_][]const u8{ word, singular }) |form| {
            if (!std.ascii.startsWithIgnoreCase(prefix, form)) continue;
            if (prefixed_by(prefix[form.len..], folders[i + 1 ..])) return true;
        }
    }
    return false;
}

fn unscored(buf: *[128]u8, text: []const u8) ?[]const u8 {
    var len: usize = 0;
    for (text) |char| {
        if (char == '_') continue;
        if (len == buf.len) return null;
        buf[len] = char;
        len += 1;
    }
    return buf[0..len];
}

// zig style: a file with top level fields is a type (TitleCase), else a namespace (lower case);
// a file of one function returning a type keeps the type's name
fn file_case(out: *std.Io.Writer, path: []const u8, data: []const u8) !usize {
    const stem = std.fs.path.stem(path);
    const upper = std.ascii.isUpper(stem[0]);
    if (upper == has_fields(data)) return 0;
    if (upper and returns_type(data, stem)) return 0;
    const want = if (upper) "lower case: no top level fields" else "TitleCase: top level fields";
    try out.print("{s}: name the file {s}\n", .{ path, want });
    return 1;
}

fn has_fields(data: []const u8) bool {
    var lines = std.mem.splitScalar(u8, data, '\n');
    while (lines.next()) |line| {
        const body = if (std.mem.startsWith(u8, line, "pub ")) line[4..] else line;
        const colon = std.mem.indexOf(u8, body, ": ") orelse continue;
        if (colon == 0 or !std.ascii.isLower(body[0]) and body[0] != '_') continue;
        for (body[0..colon]) |char| {
            if (!std.ascii.isLower(char) and !std.ascii.isDigit(char) and char != '_') break;
        } else return true;
    }
    return false;
}

fn returns_type(data: []const u8, stem: []const u8) bool {
    var buf: [128]u8 = undefined;
    const head = std.fmt.bufPrint(&buf, "\npub fn {s}(", .{stem}) catch return false;
    return std.mem.indexOf(u8, data, head) != null;
}

fn unused(out: *std.Io.Writer, path: []const u8, data: []const u8) !usize {
    var hits: usize = 0;
    var lines = std.mem.splitScalar(u8, data, '\n');
    while (lines.next()) |line| {
        const name = alias_name(line) orelse continue;
        if (code_count(data, name) > code_count(line, name)) continue;
        try out.print("{s}/{s}: {s} is never used\n", .{ root, path, name });
        hits += 1;
    }
    return hits;
}

// `const name = @import("x");`, `const name = @import("x").y;` or `const name = a.b;` at the top
// level: the name
fn alias_name(line: []const u8) ?[]const u8 {
    const head = "const ";
    if (!std.mem.startsWith(u8, line, head) or !std.mem.endsWith(u8, line, ";")) return null;
    const equals_at = std.mem.indexOf(u8, line, " = ") orelse return null;
    const typed = line[head.len..equals_at];
    const name = typed[0 .. std.mem.indexOfScalar(u8, typed, ':') orelse typed.len];
    const value = line[equals_at + 3 .. line.len - 1];
    if (std.mem.startsWith(u8, value, "@import(\"")) {
        const close = std.mem.indexOf(u8, value, "\")") orelse return null;
        const rest = value[close + 2 ..];
        return if (rest.len == 0 or is_path(rest)) name else null;
    }
    return if (value.len > 0 and is_path(value)) name else null;
}

// identifiers joined by dots, nothing else
fn is_path(text: []const u8) bool {
    if (text.len == 0 or std.ascii.isDigit(text[0])) return false;
    for (text) |char| {
        const path_char = std.ascii.isAlphanumeric(char) or char == '_' or char == '.';
        if (!path_char) return false;
    }
    return true;
}

// uses of `word` in code: outside string literals and comments
fn code_count(data: []const u8, word: []const u8) usize {
    var n: usize = 0;
    var lines = std.mem.splitScalar(u8, data, '\n');
    while (lines.next()) |line| {
        const code = line[0 .. std.mem.indexOf(u8, line, "//") orelse line.len];
        var parts = std.mem.splitScalar(u8, code, '"');
        var inside = false;
        while (parts.next()) |part| : (inside = !inside) {
            if (!inside) n += word_count(part, word);
        }
    }
    return n;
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

fn is_word(char: u8) bool {
    return std.ascii.isAlphanumeric(char) or char == '_';
}

fn rank_of(path: []const u8) ?u8 {
    const top = path[0 .. std.mem.indexOfScalar(u8, path, '/') orelse path.len];
    for (ranks) |rank| if (std.mem.eql(u8, rank[0], top)) return rank[1];
    if (top.len == path.len) {
        const stem = std.fs.path.stem(top);
        for (ranks) |rank| if (std.ascii.eqlIgnoreCase(rank[0], stem)) return rank[1];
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
    try t.expectEqual(@as(usize, 0), try check(t.allocator, &w.writer, "systems/laps.zig", ok));
    const base = "const c = @import(\"../fight/combat.zig\");";
    try t.expectEqual(@as(usize, 1), try check(t.allocator, &w.writer, "art/player.zig", base));
}

test "unused: an alias no code names is reported (paths and comments are no use), pub kept" {
    const t = std.testing;
    var w: std.Io.Writer.Allocating = .init(t.allocator);
    defer w.deinit();
    const text = "const std = @import(\"std\");\nconst Vec2 = @import(\"engine\").vec.Vec2;\n" ++
        "const max = types.max;\npub const Kept = @import(\"k.zig\");\nconst n = 3;\n" ++
        "const grid = @import(\"grid.zig\");\nconst cells = @import(\"grid/cells.zig\");\n" ++
        "// grid and cells in a comment\nfn f() void { _ = std; _ = cells.x; }\n";
    try t.expectEqual(@as(usize, 3), try unused(&w.writer, "x.zig", text));
    try t.expect(std.mem.indexOf(u8, w.written(), "grid is never used") != null);
    try t.expect(std.mem.indexOf(u8, w.written(), "Vec2 is never used") != null);
}

test "import names: the file name, or ancestor folders before it" {
    const t = std.testing;
    try t.expect(named_after("mobs", "src/game/view/mobs.zig"));
    try t.expect(named_after("mob_types", "src/game/entities/mobs/types.zig"));
    try t.expect(named_after("art_menu_cards", "src/game/art/menu/cards.zig"));
    try t.expect(named_after("art_sheet", "src/game/art/base/sheet.zig"));
    try t.expect(named_after("WorldClouds", "src/game/world/Clouds.zig"));
    try t.expect(named_after("control_input", "src/game/dev/Control/input.zig"));
    try t.expect(!named_after("Knock", "src/game/entities/mobs/Roll.zig"));
    try t.expect(!named_after("util", "src/game/systems/test_util.zig"));
    try t.expect(!named_after("cells", "src/game/art/clouds.zig"));
    try t.expect(!named_after("types", "src/engine/frame.zig"));
}

test "file case: fields make a type, a type function keeps its name" {
    const t = std.testing;
    var w: std.Io.Writer.Allocating = .init(t.allocator);
    defer w.deinit();
    const fields = "const std = @import(\"std\");\nhp: u8 = 0,\npub fn hit() void {}\n";
    const namespace = "pub fn hit(g: *Game) void {\n    _ = g;\n}\n";
    const maker = "const std = @import(\"std\");\npub fn Pool(comptime T: type) type {}\n";
    try t.expectEqual(@as(usize, 0), try file_case(&w.writer, "a/Mob.zig", fields));
    try t.expectEqual(@as(usize, 1), try file_case(&w.writer, "a/mob.zig", fields));
    try t.expectEqual(@as(usize, 0), try file_case(&w.writer, "a/hits.zig", namespace));
    try t.expectEqual(@as(usize, 1), try file_case(&w.writer, "a/Hits.zig", namespace));
    try t.expectEqual(@as(usize, 0), try file_case(&w.writer, "a/Pool.zig", maker));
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
