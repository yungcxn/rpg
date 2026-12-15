//! checks: imports one way, no cycle across folder levels, names by path, none unused, file case
// src/game: imports at or below their rank, systems and parts never import Game nor take *Game;
// src/game and src/engine: no import cycle through a folder at any level; src: no unused top
// level alias, no x/x.zig, no shipped import of a test file; every root: import names by path,
// file case; the newer rules (Kind) ratchet against allow_path (kb/design/code.txt); --graph
// writes the data of the import graph page agent/web/graph.html

const std = @import("std");
const Ratchet = @import("Ratchet.zig");

const root = "src";
const game = "src/game/";
const roots = [_][]const u8{ root, "tool", "test", "agent/tool" };
const engine_dir = "src/engine/";
const engine_prefix = "engine:";
const cycle_roots = [_][]const u8{ game, engine_dir };
// build.zig's module roots beside their folder: they name its files from inside it (art.Grid)
const folder_roots = [_][]const u8{
    "tool/art.zig",
    "tool/image.zig",
    "tool/listen.zig",
    "src/game/audio/recipe.zig",
};
const allow_path = "agent/tool/layer/allow.txt";
const graph_path = "agent/scratch/graph.js";
const usage = "usage: zig run agent/tool/layer.zig [-- --lower | --graph]\n" ++
    "--lower: writes the allow-list counts down to the hits left (never up)\n" ++
    "--graph: writes " ++ graph_path ++ " (127.0.0.1:47320/web/graph.html draws it)\n";

// kb/design/code.txt layout: a file imports only its own rank or below; the parts keep
// one order, fight and fx first, ui last (q and a 2026-12-14, 3c)
const ranks = [_]struct { []const u8, u8 }{
    .{ "art", 0 },
    .{ "item.zig", 1 },
    .{ "fight", 1 },
    .{ "fx", 1 },
    .{ "world", 2 },
    .{ "entity", 3 },
    .{ "overworld", 4 },
    .{ "audio", 1 },
    .{ "skilltree", 6 },
    .{ "item", 7 },
    .{ "player", 8 },
    .{ "Skilltree.zig", 8 },
    .{ "card", 9 },
    .{ "input", 10 },
    .{ "ui", 11 },
    .{ "system", 12 },
    .{ "Game.zig", 12 },
    .{ "view", 13 },
    .{ "dev", 13 },
    .{ "main.zig", 14 },
    .{ "sim.zig", 14 },
    .{ "Session.zig", 14 },
    .{ "Options.zig", 14 },
    .{ "lib.zig", 14 },
};
const game_rank = 12;

// the rules that ratchet: a count per file (per folder edge for cycle) may only drop
const Kind = enum { name, game, @"test", cycle };

// a shipped import between two files of src/game or src/engine; key: the edge it runs through
// (null without one: inside x.zig and its x/, or from the game into the engine)
const Link = struct { from: []const u8, line: usize, to: []const u8, key: ?[]const u8 = null };

// an import between two children (files or subfolders) of the folder both sit in
const Edge = struct {
    from: []const u8,
    to: []const u8,
    through_folder: bool,
    cyclic: bool = false,
};

const Scan = struct {
    arena: std.mem.Allocator,
    hits: std.ArrayList(Ratchet.Hit) = .empty,
    // keyed "folder from to": the cycle key without its kind
    edges: std.StringArrayHashMapUnmanaged(Edge) = .empty,
    links: std.ArrayList(Link) = .empty,
    // the shipped files of src/game and src/engine, the graph's nodes
    files: std.ArrayList([]const u8) = .empty,

    fn hit(scan: *Scan, kind: Kind, key: []const u8, text: []const u8) !void {
        const full_key = try std.fmt.allocPrint(scan.arena, "{t} {s}", .{ kind, key });
        try scan.hits.append(scan.arena, .{ .key = full_key, .text = text });
    }
};

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    var buf: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writerStreaming(io, &buf);
    const out = &stdout.interface;

    var lower = false;
    var graph = false;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    while (args.next()) |arg| {
        if (std.mem.eql(u8, arg, "--lower")) {
            lower = true;
        } else if (std.mem.eql(u8, arg, "--graph")) {
            graph = true;
        } else {
            try out.writeAll(usage);
            try out.flush();
            std.process.exit(2);
        }
    }

    var scan: Scan = .{ .arena = arena };
    var hits: usize = 0;
    for (roots) |top| {
        var dir = try std.Io.Dir.cwd().openDir(io, top, .{ .iterate = true });
        defer dir.close(io);
        var walker = try dir.walk(arena);
        defer walker.deinit();
        while (try walker.next(io)) |entry| {
            if (entry.kind != .file or !std.mem.endsWith(u8, entry.basename, ".zig")) continue;
            const data = try dir.readFileAlloc(io, entry.path, arena, .unlimited);
            const path = try std.fs.path.join(arena, &.{ top, entry.path });
            hits += try imports(&scan, out, path, data);
            if (in_graph(path) and !is_test_file(path)) try scan.files.append(arena, path);
            hits += try file_case(out, path, data);
            if (top.ptr != root.ptr) continue;
            hits += try unused(out, path, data);
            hits += try nested(out, path);
        }
    }
    try cycles(&scan);
    if (graph) try write_graph(io, arena, scan);
    const ratchet = try Ratchet.load(io, arena, allow_path, "layer.zig");
    hits += try ratchet.check(arena, out, scan.hits.items, lower);
    if (lower) try ratchet.write_lowered(io, arena, scan.hits.items);
    try out.flush();
    if (hits != 0) std.process.exit(1);
}

// every import line of a file: its rank, its name, Game one way, test files, the cycle edges;
// returns the rank hits (the ratcheted rules go to scan)
fn imports(scan: *Scan, out: *std.Io.Writer, path: []const u8, data: []const u8) !usize {
    const arena = scan.arena;
    const dir = std.fs.path.dirname(path) orelse "";
    const in_game = std.mem.startsWith(u8, path, game);
    const test_file = is_test_file(path);
    const from_rank = if (in_game) rank_of(path[game.len..]) else null;
    if (in_game and from_rank == null) {
        try out.print("{s}:1: no rank (layer.zig ranks)\n", .{path});
        return 1;
    }
    const below_game = in_game and !test_file and from_rank.? <= game_rank and
        !std.mem.eql(u8, path, game ++ "Game.zig");

    var rank_hits: usize = 0;
    var in_test = false;
    var line_number: usize = 0;
    var lines = std.mem.splitScalar(u8, data, '\n');
    while (lines.next()) |line| {
        line_number += 1;
        if (std.mem.startsWith(u8, line, "test ") and std.mem.endsWith(u8, line, "{")) {
            in_test = true;
        } else if (std.mem.eql(u8, line, "}")) {
            in_test = false;
        }
        const shipped = !test_file and !in_test;
        const code = line[0 .. std.mem.indexOf(u8, line, "//") orelse line.len];

        if (below_game and shipped and takes_game(code)) try scan.hit(.game, path, try line_text(
            arena,
            path,
            line_number,
            "takes *Game: take the state it needs (kb/design/code.txt)",
        ));
        if (try misnamed(arena, path, code)) |message|
            try scan.hit(.name, path, try line_text(arena, path, line_number, message));

        var rest = code;
        while (next_import(&rest)) |name| {
            const target = try import_target(arena, dir, name) orelse continue;

            if (shipped and in_game and std.mem.startsWith(u8, target, game)) {
                const to_rank = rank_of(target[game.len..]);
                if (to_rank != null and to_rank.? > from_rank.?) {
                    try out.print("{s}:{d}: imports {s} above its rank (kb/design/code.txt " ++
                        "layout)\n", .{ path, line_number, target });
                    rank_hits += 1;
                }
            }
            if (!shipped) continue;
            if (is_test_file(target) and std.mem.startsWith(u8, path, root)) {
                try scan.hit(.@"test", path, try std.fmt.allocPrint(arena, "{s}:{d}: imports " ++
                    "the test file {s} outside a test block (kb/design/code.txt)", .{
                    path, line_number, target,
                }));
            }
            if (below_game and std.mem.eql(u8, target, game ++ "Game.zig")) {
                try scan.hit(.game, path, try line_text(arena, path, line_number, "imports " ++
                    "Game.zig: systems and parts never import Game (kb/design/code.txt)"));
            }
            try edge(scan, path, line_number, target);
        }
    }
    return rank_hits;
}

// the next @import name in rest, rest moved past it
fn next_import(rest: *[]const u8) ?[]const u8 {
    const open = "@import(\"";
    const at = std.mem.indexOf(u8, rest.*, open) orelse return null;
    const name_start = rest.*[at + open.len ..];
    const end = std.mem.indexOfScalar(u8, name_start, '"') orelse return null;
    rest.* = name_start[end..];
    return name_start[0..end];
}

fn line_text(
    arena: std.mem.Allocator,
    path: []const u8,
    line_number: usize,
    message: []const u8,
) ![]const u8 {
    return std.fmt.allocPrint(arena, "{s}:{d}: {s}", .{ path, line_number, message });
}

fn is_test_file(path: []const u8) bool {
    return std.mem.startsWith(u8, std.fs.path.basename(path), "test_");
}

// a parameter or field of type *Game or *const Game
fn takes_game(code: []const u8) bool {
    for ([_][]const u8{ "*Game", "*const Game" }) |pointer| {
        var from: usize = 0;
        while (std.mem.indexOfPos(u8, code, from, pointer)) |at| : (from = at + pointer.len) {
            const end = at + pointer.len;
            if (end == code.len or !is_word(code[end])) return true;
        }
    }
    return false;
}

// kb/design/code.txt imports: `const name = @import("x.zig");` (any indent, pub or not) is named
// by the path below the folder the importer and the file share; the message when it is not
fn misnamed(arena: std.mem.Allocator, path: []const u8, code: []const u8) !?[]const u8 {
    const trimmed = std.mem.trimStart(u8, code, " ");
    // a roster member (an indented pub import) is named for its tag, not its path
    const roster_member = trimmed.len < code.len and std.mem.startsWith(u8, trimmed, "pub ");
    if (roster_member) return null;
    const body = if (std.mem.startsWith(u8, trimmed, "pub ")) trimmed[4..] else trimmed;
    const head = "const ";
    const open = " = @import(\"";
    const tail = ".zig\");";
    if (!std.mem.startsWith(u8, body, head) or !std.mem.endsWith(u8, body, tail)) return null;
    const equals_at = std.mem.indexOf(u8, body, open) orelse return null;
    const name = body[head.len..equals_at];
    const dir = std.fs.path.dirname(path) orelse "";
    const imported = body[equals_at + open.len .. body.len - 3];
    const target = (try import_target(arena, dir, imported)).?;
    // outside the engine an engine file is named from src: engine_sheet_cell
    const in_engine = std.mem.startsWith(u8, path, engine_dir);
    const folder_root = for (folder_roots) |module_root| {
        if (std.mem.eql(u8, path, module_root)) break true;
    } else false;
    var importer = path;
    if (folder_root) {
        importer = try std.mem.concat(arena, u8, &.{ path[0 .. path.len - ".zig".len], "/x.zig" });
    }
    if (std.mem.startsWith(u8, imported, engine_prefix) and !in_engine) importer = root ++ "/x.zig";
    const want = try path_name(arena, importer, target);
    if (std.mem.eql(u8, name, want)) return null;
    return try std.fmt.allocPrint(arena, "{s} imports {s}: name it {s} (kb/design/code.txt " ++
        "imports)", .{ name, target, want });
}

// the file an @import names: a path relative to the importer's folder, or engine:<path> (a
// module build.zig registers per engine file, tool/engine.zig); null for any other module
fn import_target(arena: std.mem.Allocator, dir: []const u8, name: []const u8) !?[]const u8 {
    if (std.mem.startsWith(u8, name, engine_prefix)) {
        return try std.mem.concat(arena, u8, &.{ engine_dir, name[engine_prefix.len..] });
    }
    if (!std.mem.endsWith(u8, name, ".zig")) return null;
    return try std.fs.path.resolvePosix(arena, &.{ dir, name });
}

// the stem after the folders below the one importer and target share: art_mob_crab, MobRoll
fn path_name(arena: std.mem.Allocator, importer: []const u8, target: []const u8) ![]const u8 {
    var from_folders = std.mem.tokenizeScalar(u8, std.fs.path.dirname(importer) orelse "", '/');
    var to_folders = std.mem.tokenizeScalar(u8, std.fs.path.dirname(target) orelse "", '/');
    while (to_folders.peek()) |folder| {
        const shared = from_folders.next() orelse break;
        if (!std.mem.eql(u8, shared, folder)) break;
        _ = to_folders.next();
    }

    const stem = std.fs.path.stem(target);
    const title_case = std.ascii.isUpper(stem[0]);
    var name: std.ArrayList(u8) = .empty;
    while (to_folders.next()) |folder| {
        if (title_case) {
            try name.append(arena, std.ascii.toUpper(folder[0]));
            try name.appendSlice(arena, folder[1..]);
        } else {
            for (folder) |char| try name.append(arena, std.ascii.toLower(char));
            try name.append(arena, '_');
        }
    }
    try name.appendSlice(arena, stem);
    return name.items;
}

fn in_graph(path: []const u8) bool {
    for (cycle_roots) |prefix| if (std.mem.startsWith(u8, path, prefix)) return true;
    return false;
}

// an import inside src/game or src/engine as a link; inside one of them also an edge between
// the two children of the deepest folder holding both (a file node keeps its .zig, a folder
// node is bare)
fn edge(scan: *Scan, path: []const u8, line_number: usize, target: []const u8) !void {
    if (!in_graph(path) or !in_graph(target)) return;
    const link = try scan.links.addOne(scan.arena);
    link.* = .{ .from = path, .line = line_number, .to = target };
    const cycle_root = for (cycle_roots) |prefix| {
        if (std.mem.startsWith(u8, path, prefix)) break prefix;
    } else unreachable;
    if (!std.mem.startsWith(u8, target, cycle_root)) return;

    var shared: usize = 0;
    while (true) {
        const from_slash = std.mem.indexOfScalarPos(u8, path, shared, '/') orelse break;
        const to_slash = std.mem.indexOfScalarPos(u8, target, shared, '/') orelse break;
        if (from_slash != to_slash) break;
        if (!std.mem.eql(u8, path[shared..from_slash], target[shared..to_slash])) break;
        shared = from_slash + 1;
    }
    const from_end = std.mem.indexOfScalarPos(u8, path, shared, '/');
    const to_end = std.mem.indexOfScalarPos(u8, target, shared, '/');
    const from = try unit(scan.arena, path[shared .. from_end orelse path.len]);
    const to = try unit(scan.arena, target[shared .. to_end orelse target.len]);
    if (std.mem.eql(u8, from, to)) return;

    const key = try std.fmt.allocPrint(scan.arena, "{s} {s} {s}", .{
        path[0 .. shared - 1], from, to,
    });
    const entry = try scan.edges.getOrPut(scan.arena, key);
    if (!entry.found_existing) entry.value_ptr.* = .{
        .from = from,
        .to = to,
        .through_folder = from_end != null or to_end != null,
    };
    link.key = key;
}

// x.zig and the x/ beside it are one node (kb/design/code.txt cycles: a file under x/ may
// import x.zig): the name lower case, without .zig; a TitleCase name drops a closing s, so a
// collection struct Mobs.zig pairs with mob/ (and Status.zig with Status/ still)
fn unit(arena: std.mem.Allocator, child: []const u8) ![]const u8 {
    const stem = if (std.mem.endsWith(u8, child, ".zig")) child[0 .. child.len - 4] else child;
    const plural_type = std.ascii.isUpper(stem[0]) and stem.len > 1 and stem[stem.len - 1] == 's';
    return std.ascii.allocLowerString(arena, if (plural_type) stem[0 .. stem.len - 1] else stem);
}

// kb/design/code.txt cycles: an edge touching a subfolder fails when its target reaches back
fn cycles(scan: *Scan) !void {
    const keys = scan.edges.keys();
    const edges = scan.edges.values();
    for (edges, keys) |*candidate, key| {
        if (!candidate.through_folder) continue;
        const folder = key[0 .. key.len - candidate.from.len - candidate.to.len - 2];
        const back = try reaches(scan.arena, keys, edges, folder, candidate.to, candidate.from);
        candidate.cyclic = back;
    }
    for (scan.links.items) |link| {
        const key = link.key orelse continue;
        if (!scan.edges.get(key).?.cyclic) continue;
        const folder = key[0..std.mem.indexOfScalar(u8, key, ' ').?];
        try scan.hit(.cycle, key, try std.fmt.allocPrint(scan.arena, "{s}:{d}: imports {s}: " ++
            "cycle through a folder in {s} (kb/design/code.txt)", .{
            link.from, link.line, link.to, folder,
        }));
    }
}

// the graph page's data: the files with their rank (null in the engine), every link with its
// line, whether it runs through a cycle and whether HEAD lacks it (new since the last commit)
fn write_graph(io: std.Io, arena: std.mem.Allocator, scan: Scan) !void {
    const File = struct { path: []const u8, rank: ?u8 };
    const GraphLink = struct { from: u32, to: u32, line: usize, cycle: bool, new: bool };
    var index: std.StringHashMapUnmanaged(u32) = .empty;
    const files = try arena.alloc(File, scan.files.items.len);
    for (files, scan.files.items, 0..) |*file, path, i| {
        const in_game = std.mem.startsWith(u8, path, game);
        file.* = .{ .path = path, .rank = if (in_game) rank_of(path[game.len..]) else null };
        try index.put(arena, path, @intCast(i));
    }
    const old = try head_pairs(io, arena);
    var links: std.ArrayList(GraphLink) = .empty;
    for (scan.links.items) |link| {
        const cyclic = if (link.key) |key| scan.edges.get(key).?.cyclic else false;
        try links.append(arena, .{
            .from = index.get(link.from) orelse continue,
            .to = index.get(link.to) orelse continue,
            .line = link.line,
            .cycle = cyclic,
            .new = !old.contains(try pair(arena, link.from, link.to)),
        });
    }
    const data = .{ .files = files, .links = links.items };
    const text = try std.fmt.allocPrint(arena, "graph = {f};\n", .{std.json.fmt(data, .{})});
    try std.Io.Dir.cwd().writeFile(io, .{ .sub_path = graph_path, .data = text });
}

fn pair(arena: std.mem.Allocator, from: []const u8, to: []const u8) ![]const u8 {
    return std.mem.concat(arena, u8, &.{ from, " ", to });
}

// every importer and target pair at HEAD, test blocks too (a superset: a link it lacks is new)
fn head_pairs(io: std.Io, arena: std.mem.Allocator) !std.StringHashMapUnmanaged(void) {
    const grep = [_][]const u8{ "git", "grep", "-n", "-F", "@import(\"", "HEAD", "--" } ++
        cycle_roots;
    const result = try std.process.run(arena, io, .{ .argv = &grep });
    if (result.term != .exited or result.term.exited != 0) return error.GitGrep;
    return grep_pairs(arena, result.stdout);
}

// the pairs of git grep's lines, HEAD:<path>:<line>:<code>
fn grep_pairs(arena: std.mem.Allocator, text: []const u8) !std.StringHashMapUnmanaged(void) {
    var pairs: std.StringHashMapUnmanaged(void) = .empty;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |line| {
        var fields = std.mem.splitScalar(u8, line, ':');
        _ = fields.next();
        const path = fields.next() orelse continue;
        _ = fields.next();
        const rest_of_line = fields.rest();
        var code = rest_of_line[0 .. std.mem.indexOf(u8, rest_of_line, "//") orelse
            rest_of_line.len];
        const dir = std.fs.path.dirname(path) orelse "";
        while (next_import(&code)) |name| {
            const target = try import_target(arena, dir, name) orelse continue;
            try pairs.put(arena, try pair(arena, path, target), {});
        }
    }
    return pairs;
}

fn reaches(
    arena: std.mem.Allocator,
    keys: []const []const u8,
    edges: []const Edge,
    folder: []const u8,
    start: []const u8,
    goal: []const u8,
) !bool {
    var seen: std.ArrayList([]const u8) = .empty;
    var stack: std.ArrayList([]const u8) = .empty;
    try stack.append(arena, start);
    while (stack.pop()) |node| {
        if (std.mem.eql(u8, node, goal)) return true;
        for (seen.items) |old| {
            if (std.mem.eql(u8, old, node)) break;
        } else {
            try seen.append(arena, node);
            for (edges, keys) |next, key| {
                const same_folder = key.len == folder.len + next.from.len + next.to.len + 2 and
                    std.mem.startsWith(u8, key, folder);
                if (same_folder and std.mem.eql(u8, next.from, node))
                    try stack.append(arena, next.to);
            }
        }
    }
    return false;
}

// kb/design/code.txt layout: x.zig sits beside x/, never inside it (a module's root folder
// aside: game/Game.zig)
fn nested(out: *std.Io.Writer, path: []const u8) !usize {
    if (!is_nested(path[root.len + 1 ..])) return 0;
    try out.print("{s}:1: x/x.zig, move it beside its folder\n", .{path});
    return 1;
}

fn is_nested(path: []const u8) bool {
    const dir = std.fs.path.dirname(path) orelse return false;
    if (std.fs.path.dirname(dir) == null) return false;
    return std.ascii.eqlIgnoreCase(std.fs.path.basename(dir), std.fs.path.stem(path));
}

// zig style: a file with top level fields is a type (TitleCase), else a namespace (lower case);
// a file of one function returning a type keeps the type's name
fn file_case(out: *std.Io.Writer, path: []const u8, data: []const u8) !usize {
    const stem = std.fs.path.stem(path);
    const upper = std.ascii.isUpper(stem[0]);
    if (upper == has_fields(data)) return 0;
    if (upper and returns_type(data, stem)) return 0;
    const want = if (upper) "lower case: no top level fields" else "TitleCase: top level fields";
    try out.print("{s}:1: name the file {s}\n", .{ path, want });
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
    var line_number: usize = 0;
    var lines = std.mem.splitScalar(u8, data, '\n');
    while (lines.next()) |line| {
        line_number += 1;
        const name = alias_name(line) orelse continue;
        if (code_count(data, name) > code_count(line, name)) continue;
        try out.print("{s}:{d}: {s} is never used\n", .{ path, line_number, name });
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

// a field or an enum literal (.moon) is no use of the name; a range's end (0..moon.x) is
fn word_count(data: []const u8, word: []const u8) usize {
    var n: usize = 0;
    var from: usize = 0;
    while (std.mem.indexOfPos(u8, data, from, word)) |at| : (from = at + word.len) {
        const member = at >= 1 and data[at - 1] == '.' and (at < 2 or data[at - 2] != '.');
        const before = at == 0 or (!is_word(data[at - 1]) and !member);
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

fn test_scan(arena: std.mem.Allocator, files: []const [2][]const u8) !struct { Scan, usize } {
    var w: std.Io.Writer.Allocating = .init(arena);
    var scan: Scan = .{ .arena = arena };
    var rank_hits: usize = 0;
    for (files) |file| rank_hits += try imports(&scan, &w.writer, file[0], file[1]);
    try cycles(&scan);
    return .{ scan, rank_hits };
}

fn count_kind(scan: Scan, kind: Kind) usize {
    var count: usize = 0;
    for (scan.hits.items) |hit| {
        count += @intFromBool(std.mem.startsWith(u8, hit.key, @tagName(kind)));
    }
    return count;
}

test "ranks: a part imports art and parts below it, never Game or view; tests may" {
    var state: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer state.deinit();
    const ok = "const art = @import(\"../art/art.zig\");\n" ++
        "const world_overworld = @import(\"../world/overworld.zig\");";
    const up = "const Game = @import(\"../Game.zig\");\n" ++
        "const view_scene = @import(\"../view/scene.zig\");";
    const dev = "const dev_debug = @import(\"../dev/debug.zig\");";
    const tested = "test \"up\" {\n    const view_scene = @import(\"../view/scene.zig\");\n}\n";
    const base = "const fight_combat = @import(\"../fight/combat.zig\");";
    const arena = state.allocator();
    const t = std.testing;
    try t.expectEqual(0, (try test_scan(arena, &.{.{ "src/game/player/items.zig", ok }}))[1]);
    try t.expectEqual(2, (try test_scan(arena, &.{.{ "src/game/player/items.zig", up }}))[1]);
    try t.expectEqual(1, (try test_scan(arena, &.{.{ "src/game/input/pad.zig", dev }}))[1]);
    try t.expectEqual(0, (try test_scan(arena, &.{.{ "src/game/input/pad.zig", tested }}))[1]);
    try t.expectEqual(1, (try test_scan(arena, &.{.{ "src/game/art/player.zig", base }}))[1]);
}

test "Game one way: a system importing Game or taking *Game is hit, test blocks and files not" {
    var state: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer state.deinit();
    const system = "const Game = @import(\"../Game.zig\");\n" ++
        "pub fn tick(game: *Game) void {}\n" ++
        "fn look(game: *const Game) void {}\n" ++
        "fn other(games: *GameList) void {}\n" ++
        "test \"tick\" {\n    const G = @import(\"../Game.zig\");\n" ++
        "    var g: *Game = undefined;\n}\n";
    const scanned = (try test_scan(state.allocator(), &.{
        .{ "src/game/system/lap.zig", system },
        .{ "src/game/system/test_lap.zig", system },
        .{ "src/game/view/scene.zig", system },
    }))[0];
    try std.testing.expectEqual(3, count_kind(scanned, .game));
}

test "test files: a shipped import of a test file is hit, one inside a test block is not" {
    var state: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer state.deinit();
    const text = "const test_util = @import(\"test_util.zig\");\n" ++
        "test {\n    _ = @import(\"test_util.zig\");\n}\n";
    const file = .{ "src/game/system/hit.zig", text };
    const scanned = (try test_scan(state.allocator(), &.{file}))[0];
    try std.testing.expectEqual(1, count_kind(scanned, .@"test"));
}

test "cycles: one through a folder is hit; one folder's files, x.zig or Xs.zig with x/ may loop" {
    var state: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer state.deinit();
    const scanned = (try test_scan(state.allocator(), &.{
        .{ "src/game/Game.zig", "const system_lap = @import(\"system/lap.zig\");" },
        .{ "src/game/system/lap.zig", "const Game = @import(\"../Game.zig\");" },
        .{ "src/game/entity/Mobs.zig", "const mob_kind = @import(\"mob/kind.zig\");" },
        .{ "src/game/entity/mob/kind.zig", "const Mobs = @import(\"../Mobs.zig\");" },
        .{ "src/game/entity/Status.zig", "const StatusBurn = @import(\"Status/Burn.zig\");" },
        .{ "src/game/entity/Status/Burn.zig", "const Status = @import(\"../Status.zig\");" },
        .{ "src/game/entity/mob/act.zig", "const world_a = @import(\"../../world/a.zig\");" },
        .{ "src/game/world/a.zig", "const EntityMobs = @import(\"../entity/Mobs.zig\");" },
        .{ "src/game/entity/Dummy.zig", "const Onlooker = @import(\"Onlooker.zig\");" },
        .{ "src/game/entity/Onlooker.zig", "const Dummy = @import(\"Dummy.zig\");" },
        .{ "src/game/view/mob.zig", "const art_mob_crab = @import(\"../art/mob/crab.zig\");" },
    }))[0];
    try std.testing.expectEqual(4, count_kind(scanned, .cycle));
    try std.testing.expectEqual(0, count_kind(scanned, .name));
}

test "graph: every game and engine import is a link, HEAD's pairs mark the new ones" {
    var state: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer state.deinit();
    const arena = state.allocator();
    const scanned = (try test_scan(arena, &.{
        .{ "src/game/Game.zig", "const system_lap = @import(\"system/lap.zig\");" },
        .{ "src/game/view/mob.zig", "const engine_cull = @import(\"engine:cull.zig\");" },
        .{ "src/game/entity/Mobs.zig", "const mob_kind = @import(\"mob/kind.zig\");" },
        .{ "src/game/entity/mob/x.zig", "test {\n    _ = @import(\"../Mobs.zig\");\n}\n" },
    }))[0];
    const t = std.testing;
    try t.expectEqual(3, scanned.links.items.len);
    try t.expectEqualStrings("src/engine/cull.zig", scanned.links.items[1].to);
    try t.expectEqual(null, scanned.links.items[1].key);
    try t.expectEqual(null, scanned.links.items[2].key);
    try t.expect(scanned.links.items[0].key != null);

    const pairs = try grep_pairs(arena, "HEAD:src/game/Game.zig:3:const system_lap = " ++
        "@import(\"system/lap.zig\"); // @import(\"x.zig\")\n" ++
        "HEAD:src/game/view/mob.zig:7:const engine_cull = @import(\"engine:cull.zig\");\n");
    try t.expectEqual(2, pairs.count());
    try t.expect(pairs.contains("src/game/Game.zig src/game/system/lap.zig"));
    try t.expect(pairs.contains("src/game/view/mob.zig src/engine/cull.zig"));
}

test "import names: the path below the folder importer and file share" {
    var state: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer state.deinit();
    const arena = state.allocator();
    const cases = [_][3][]const u8{
        .{ "art_mob_crab", "game/view/mob.zig", "game/art/mob/crab.zig" },
        .{ "mob_kind", "game/entity/Mobs.zig", "game/entity/mob/kind.zig" },
        .{ "kind", "game/entity/mob/act.zig", "game/entity/mob/kind.zig" },
        .{ "MobRoll", "game/entity/Mobs.zig", "game/entity/mob/Roll.zig" },
        .{ "Game", "game/system/fight/hit.zig", "game/Game.zig" },
        .{ "control_input", "game/dev/x.zig", "game/dev/Control/input.zig" },
    };
    for (cases) |case| {
        const name = try path_name(arena, case[1], case[2]);
        try std.testing.expectEqualStrings(case[0], name);
    }
    const crab = "const crab = @import(\"../art/mob/crab.zig\");";
    const game_import = "    pub const Game = @import(\"Game.zig\");";
    try std.testing.expect(try misnamed(arena, "src/game/view/mob.zig", crab) != null);
    try std.testing.expect(try misnamed(arena, "src/game/x.zig", game_import) == null);
    const roster_member = "    pub const grazer = @import(\"mob/grazer.zig\");";
    try std.testing.expect(try misnamed(arena, "src/game/entity/mob.zig", roster_member) == null);
    const grid = "pub const Grid = @import(\"art/Grid.zig\");";
    try std.testing.expect(try misnamed(arena, "tool/art.zig", grid) == null);
    try std.testing.expect(try misnamed(arena, "tool/derive.zig", grid) != null);
}

test "unused: an alias no code names is reported (paths and comments are no use), pub kept" {
    const t = std.testing;
    var w: std.Io.Writer.Allocating = .init(t.allocator);
    defer w.deinit();
    const text = "const std = @import(\"std\");\nconst Vec2 = @import(\"engine\").vec.Vec2;\n" ++
        "const max = types.max;\npub const Kept = @import(\"k.zig\");\nconst n = 3;\n" ++
        "const grid = @import(\"grid.zig\");\nconst cells = @import(\"grid/cells.zig\");\n" ++
        "// grid and cells in a comment\nfn f() void { _ = std; _ = cells.x; }\n" ++
        "const moon = @import(\"moon.zig\");\nconst low = @import(\"low.zig\");\n" ++
        "fn g() void { _ = .moon; _ = game.moon; for (0..low.n) |_| {} }\n";
    try t.expectEqual(@as(usize, 4), try unused(&w.writer, "x.zig", text));
    try t.expect(std.mem.indexOf(u8, w.written(), "moon is never used") != null);
    try t.expect(std.mem.indexOf(u8, w.written(), "x.zig:6: grid is never used") != null);
    try t.expect(std.mem.indexOf(u8, w.written(), "Vec2 is never used") != null);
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
    try t.expect(is_nested("game/entity/mob/mob.zig"));
    try t.expect(is_nested("engine/audio/Audio.zig"));
    try t.expect(!is_nested("game/entity/Mobs.zig"));
    try t.expect(!is_nested("game/Game.zig"));
    try t.expectEqual(@as(?u8, 8), rank_of("Player.zig"));
    try t.expectEqual(@as(?u8, 13), rank_of("View.zig"));
}
