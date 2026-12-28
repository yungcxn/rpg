//! checks: imports one way, no cycle across folder levels, names by path, none unused, file case

// the rules: kb/design/code.txt layout and imports; the newer ones (Kind) ratchet against
// allow_path

const std = @import("std");
const Ratchet = @import("Ratchet.zig");

const root = "src";
const game = "src/game/";
const roots = [_][]const u8{ root, "tool", "test", "agent/tool" };
const engine_dir = "src/engine/";
const engine_prefix = "engine:";
const cycle_roots = [_][]const u8{ game, engine_dir };
const allow_path = "agent/tool/layer/allow.txt";
const graph_path = "agent/scratch/graph.js";
const usage = "usage: zig run agent/tool/layer.zig [-- --lower | --graph | --fix]\n" ++
    "--lower: writes the allow-list counts down to the hits left (never up)\n" ++
    "--fix: renames misnamed imports in place; a name already in use is reported, kept\n" ++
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
    names: Names,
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
    var fix = false;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    while (args.next()) |arg| {
        if (std.mem.eql(u8, arg, "--lower")) {
            lower = true;
        } else if (std.mem.eql(u8, arg, "--graph")) {
            graph = true;
        } else if (std.mem.eql(u8, arg, "--fix")) {
            fix = true;
        } else {
            try out.writeAll(usage);
            try out.flush();
            std.process.exit(2);
        }
    }

    const paths = try zig_files(io, arena);
    var scan: Scan = .{ .arena = arena, .names = try .init(arena, paths) };
    var hits = try twins(out, arena, paths);
    var codes: std.ArrayList(Code) = .empty;
    for (roots) |top| {
        var dir = try std.Io.Dir.cwd().openDir(io, top, .{ .iterate = true });
        defer dir.close(io);
        var walker = try dir.walk(arena);
        defer walker.deinit();
        while (try walker.next(io)) |entry| {
            if (entry.kind != .file or !std.mem.endsWith(u8, entry.basename, ".zig")) continue;
            const data = try dir.readFileAlloc(io, entry.path, arena, .unlimited);
            try codes.append(arena, .{
                .path = try std.fs.path.join(arena, &.{ top, entry.path }),
                .data = try arena.dupeSentinel(u8, data, 0),
            });
        }
    }
    if (fix) try fix_names(io, scan, out, codes.items);
    for (codes.items) |code| {
        hits += try imports(&scan, out, code.path, code.data);
        const graphed = in_graph(code.path) and !is_test_file(code.path);
        if (graphed) try scan.files.append(arena, code.path);
        hits += try file_case(out, code.path, code.data);
        if (!std.mem.startsWith(u8, code.path, root ++ "/")) continue;
        hits += try unused(out, code.path, code.data);
        hits += try nested(out, code.path);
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

    const rosters = try roster_lines(arena, data);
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
        const roster_member = rosters.contains(line_number);
        if (!roster_member) if (try misnamed(arena, scan.names, path, code)) |wrong| {
            const message = try std.fmt.allocPrint(arena, "{s} imports {s}: name it {s} " ++
                "(kb/design/code.txt import names)", .{ wrong.name, wrong.target, wrong.want });
            try scan.hit(.name, path, try line_text(arena, path, line_number, message));
        };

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

const Misnamed = struct { name: []const u8, target: []const u8, want: []const u8, public: bool };

// the lines (from 1) of the imports a container below the file's own holds: a roster's members,
// named for their tag (const files = struct {...}, pub const grazer = ...), never by their path
fn roster_lines(arena: std.mem.Allocator, data: []const u8) !std.AutoHashMapUnmanaged(usize, void) {
    const tree = try std.zig.Ast.parse(arena, try arena.dupeSentinel(u8, data, 0), .{});
    var lines: std.AutoHashMapUnmanaged(usize, void) = .empty;
    var buffer: [2]std.zig.Ast.Node.Index = undefined;
    for (0..tree.nodes.len) |index| {
        const node: std.zig.Ast.Node.Index = @fromBackingInt(@intCast(index));
        if (tree.nodeTag(node) == .root) continue;
        const container = tree.fullContainerDecl(&buffer, node) orelse continue;
        for (container.ast.members) |member| {
            const declaration = tree.fullVarDecl(member) orelse continue;
            const value = declaration.ast.init_node.unwrap() orelse continue;
            if (!std.mem.eql(u8, tree.tokenSlice(tree.nodeMainToken(value)), "@import")) continue;
            try lines.put(arena, tree.tokenLocation(0, declaration.ast.mut_token).line + 1, {});
        }
    }
    return lines;
}

// kb/design/code.txt import names: `const name = @import("x.zig");` (pub or not, no roster
// member: roster_lines) is named by the shortest tail of its path no other file shares; null
// when it is
fn misnamed(arena: std.mem.Allocator, names: Names, path: []const u8, code: []const u8) !?Misnamed {
    const trimmed = std.mem.trimStart(u8, code, " ");
    const public = std.mem.startsWith(u8, trimmed, "pub ");
    const body = if (public) trimmed[4..] else trimmed;
    const head = "const ";
    const open = " = @import(\"";
    const tail = ".zig\");";
    if (!std.mem.startsWith(u8, body, head) or !std.mem.endsWith(u8, body, tail)) return null;
    const equals_at = std.mem.indexOf(u8, body, open) orelse return null;
    const name = body[head.len..equals_at];
    const imported = body[equals_at + open.len .. body.len - 3];
    const target = (try import_target(arena, std.fs.path.dirname(path) orelse "", imported)).?;
    const want = try names.of(arena, target, if (public) path else null);
    if (std.mem.eql(u8, name, want)) return null;
    return .{ .name = name, .target = target, .want = want, .public = public };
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

// every tracked .zig and every new one git does not ignore, none deleted
fn zig_files(io: std.Io, arena: std.mem.Allocator) ![]const []const u8 {
    const listed = try git_lines(io, arena, &.{ "-co", "--exclude-standard" });
    const deleted = try git_lines(io, arena, &.{"-d"});
    var gone: std.StringHashMapUnmanaged(void) = .empty;
    for (deleted) |path| try gone.put(arena, path, {});
    var paths: std.ArrayList([]const u8) = .empty;
    for (listed) |path| if (!gone.contains(path)) try paths.append(arena, path);
    return paths.items;
}

fn git_lines(io: std.Io, arena: std.mem.Allocator, flags: []const []const u8) ![]const []const u8 {
    const argv = try std.mem.concat(arena, []const u8, &.{
        &.{ "git", "ls-files", "-z" }, flags, &.{ "--", "*.zig" },
    });
    const result = try std.process.run(arena, io, .{ .argv = argv });
    if (result.term != .exited or result.term.exited != 0) return error.GitLsFiles;
    var lines: std.ArrayList([]const u8) = .empty;
    var paths = std.mem.tokenizeScalar(u8, result.stdout, 0);
    while (paths.next()) |path| try lines.append(arena, path);
    return lines.items;
}

// every tail of every file's path without .zig ("grid", "tile/grid"), and how many files end in
// it; case counts: Player.zig and art/player.zig share no tail (the user 2026-12-19)
const Names = struct {
    tails: std.StringHashMapUnmanaged(u32) = .empty,

    fn init(arena: std.mem.Allocator, paths: []const []const u8) !Names {
        var names: Names = .{};
        for (paths) |path| {
            const bare = path[0 .. path.len - ".zig".len];
            var cut = bare.len;
            while (true) {
                const slash = std.mem.lastIndexOfScalar(u8, bare[0..cut], '/');
                const tail = bare[if (slash) |at| at + 1 else 0..];
                const entry = try names.tails.getOrPut(arena, tail);
                if (!entry.found_existing) entry.value_ptr.* = 0;
                entry.value_ptr.* += 1;
                cut = slash orelse break;
            }
        }
        return names;
    }

    // the shortest tail no other file shares, its folders joined to the stem: TitleCase for a
    // TitleCase file (MobRoll), snake_case otherwise (tile_grid); a module root's pub import
    // (importer set) drops a leading folder naming the module: the root's stem or its folder
    fn of(
        names: Names,
        arena: std.mem.Allocator,
        target: []const u8,
        importer: ?[]const u8,
    ) ![]const u8 {
        const bare = target[0 .. target.len - ".zig".len];
        var cut = bare.len;
        var start = while (true) {
            const slash = std.mem.lastIndexOfScalar(u8, bare[0..cut], '/');
            const start = if (slash) |at| at + 1 else 0;
            if ((names.tails.get(bare[start..]) orelse 1) <= 1) break start;
            cut = slash orelse break 0;
        };
        if (importer) |root_file| if (std.mem.indexOfScalarPos(u8, bare, start, '/')) |slash| {
            const folder = bare[start..slash];
            const module_folder = std.fs.path.basename(std.fs.path.dirname(root_file) orelse "");
            const names_module = std.mem.eql(u8, folder, std.fs.path.stem(root_file)) or
                std.mem.eql(u8, folder, module_folder);
            if (names_module) start = slash + 1;
        };
        const stem = std.fs.path.basename(bare);
        const title_case = std.ascii.isUpper(stem[0]);
        var name: std.ArrayList(u8) = .empty;
        var folders = std.mem.tokenizeScalar(u8, bare[start .. bare.len - stem.len], '/');
        while (folders.next()) |folder| {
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
};

// kb/design/code.txt import names: two files of one folder whose stems differ only in case
fn twins(out: *std.Io.Writer, arena: std.mem.Allocator, paths: []const []const u8) !usize {
    var hits: usize = 0;
    var seen: std.StringHashMapUnmanaged([]const u8) = .empty;
    for (paths) |path| {
        const entry = try seen.getOrPut(arena, try std.ascii.allocLowerString(arena, path));
        if (!entry.found_existing) {
            entry.value_ptr.* = path;
            continue;
        }
        try out.print("{s}:1: case twin of {s} in one folder: rename one (kb/design/code.txt " ++
            "import names)\n", .{ path, entry.value_ptr.* });
        hits += 1;
    }
    return hits;
}

// a module root's pub import renamed: its users spell it <module>.<old> (a build module is
// named as its file, kb/design/code.txt)
const Public = struct { root: []const u8, module: []const u8, old: []const u8, new: []const u8 };

// a file read once: what the fix writes, what the checks read
const Code = struct { path: []const u8, data: [:0]const u8, changed: bool = false };

// --fix: each file's misnamed imports renamed (fixed_names), then the users of each renamed pub
// import of a module root; the changed files written
fn fix_names(io: std.Io, scan: Scan, out: *std.Io.Writer, codes: []Code) !void {
    const arena = scan.arena;
    var publics: std.ArrayList(Public) = .empty;
    for (codes) |*code| {
        code.data = try fixed_names(scan, out, code.path, code.data, &publics) orelse continue;
        code.changed = true;
    }
    for (publics.items) |public| for (codes) |*code| {
        const source: Source = try .parse(arena, code.data);
        code.data = try source.renamed_members(arena, code.path, public) orelse continue;
        code.changed = true;
    };
    for (codes) |code| if (code.changed)
        try std.Io.Dir.cwd().writeFile(io, .{ .sub_path = code.path, .data = code.data });
}

// path's misnamed imports renamed (uses only: never a field or enum tag, a member, a string or
// a comment), the pub ones of a module root added to publics; null when nothing changed; a
// wanted name the file already spells is a clash a person settles (the local is renamed)
fn fixed_names(
    scan: Scan,
    out: *std.Io.Writer,
    path: []const u8,
    data: [:0]const u8,
    publics: *std.ArrayList(Public),
) !?[:0]const u8 {
    const arena = scan.arena;
    var renames: std.ArrayList(Misnamed) = .empty;
    const rosters = try roster_lines(arena, data);
    var line_number: usize = 0;
    var lines = std.mem.splitScalar(u8, data, '\n');
    while (lines.next()) |line| {
        line_number += 1;
        if (rosters.contains(line_number)) continue;
        const code = line[0 .. std.mem.indexOf(u8, line, "//") orelse line.len];
        try renames.append(arena, try misnamed(arena, scan.names, path, code) orelse continue);
    }
    var text = data;
    var progress = true;
    while (progress) {
        progress = false;
        var left: usize = 0;
        for (renames.items) |wrong| {
            const source: Source = try .parse(arena, text);
            if (source.named(wrong.want)) {
                renames.items[left] = wrong;
                left += 1;
                continue;
            }
            text = try source.renamed(arena, wrong.name, wrong.want);
            progress = true;
            if (wrong.public) try publics.append(arena, .{
                .root = path,
                .module = std.fs.path.stem(path),
                .old = wrong.name,
                .new = wrong.want,
            });
        }
        renames.items.len = left;
    }
    for (renames.items) |wrong| try out.print("{s}: {s} wants {s}, already used in the file: " ++
        "rename that one\n", .{ path, wrong.name, wrong.want });
    return if (text.ptr != data.ptr) text else null;
}

// a file's syntax tree, the tokens naming a field, an enum tag or a nested container's decl (a
// declaration, never a use) and the fields of a nested container
const Source = struct {
    tree: std.zig.Ast,
    member_names: std.DynamicBitSetUnmanaged,
    nested_names: std.DynamicBitSetUnmanaged,
    arena: std.mem.Allocator,

    fn parse(arena: std.mem.Allocator, text: [:0]const u8) !Source {
        const tree = try std.zig.Ast.parse(arena, text, .{});
        var member_names = try std.DynamicBitSetUnmanaged.initEmpty(arena, tree.tokens.len);
        var nested_names = try std.DynamicBitSetUnmanaged.initEmpty(arena, tree.tokens.len);
        var buffer: [2]std.zig.Ast.Node.Index = undefined;
        for (0..tree.nodes.len) |index| {
            const node: std.zig.Ast.Node.Index = @fromBackingInt(@intCast(index));
            const container = tree.fullContainerDecl(&buffer, node) orelse continue;
            // a bare member of an enum or union is a tag, of a struct a tuple's type (a use)
            const keyword = tree.tokenTag(container.ast.main_token);
            const tags = keyword == .keyword_enum or keyword == .keyword_union;
            // a nested container's decls are reached as members (Carrier.mob), never bare
            const nested_container = tree.nodeTag(node) != .root;
            var proto_buffer: [1]std.zig.Ast.Node.Index = undefined;
            for (container.ast.members) |member| {
                if (tree.fullContainerField(member)) |field| {
                    if (field.ast.tuple_like and !tags) continue;
                    member_names.set(field.ast.main_token);
                    if (nested_container) nested_names.set(field.ast.main_token);
                } else if (nested_container) {
                    if (tree.fullFnProto(&proto_buffer, member)) |proto| {
                        member_names.set(proto.name_token orelse continue);
                    } else if (tree.fullVarDecl(member)) |declaration| {
                        member_names.set(declaration.ast.mut_token + 1);
                    }
                }
            }
        }
        return .{
            .tree = tree,
            .member_names = member_names,
            .nested_names = nested_names,
            .arena = arena,
        };
    }

    // any identifier spelling name but a member (a.name, .name) or a nested container's field:
    // a decl (a nested one is ambiguous inside its struct), root field or local fails to compile
    fn named(source: Source, name: []const u8) bool {
        const tags = source.tree.tokens.items(.tag);
        for (tags, 0..) |tag, index| {
            if (tag != .identifier or index > 0 and tags[index - 1] == .period) continue;
            if (source.nested_names.isSet(index)) continue;
            if (std.mem.eql(u8, source.tree.tokenSlice(@intCast(index)), name)) return true;
        }
        return false;
    }

    // the identifier tokens using name: no field or tag declaration, no member (a.name, .name)
    fn uses(source: Source, name: []const u8) []const std.zig.Ast.TokenIndex {
        var found: std.ArrayList(std.zig.Ast.TokenIndex) = .empty;
        const tags = source.tree.tokens.items(.tag);
        for (tags, 0..) |tag, index| {
            const token: std.zig.Ast.TokenIndex = @intCast(index);
            if (tag != .identifier or source.member_names.isSet(index)) continue;
            if (index > 0 and tags[index - 1] == .period) continue;
            if (!std.mem.eql(u8, source.tree.tokenSlice(token), name)) continue;
            found.append(source.arena, token) catch @panic("out of memory");
        }
        return found.items;
    }

    fn renamed(source: Source, arena: std.mem.Allocator, old: []const u8, new: []const u8) ![:0]u8 {
        const text = source.tree.source;
        const starts = source.tree.tokens.items(.start);
        var result: std.ArrayList(u8) = .empty;
        var from: usize = 0;
        for (source.uses(old)) |token| {
            try result.appendSlice(arena, text[from..starts[token]]);
            try result.appendSlice(arena, new);
            from = starts[token] + old.len;
        }
        try result.appendSlice(arena, text[from..]);
        return result.toOwnedSliceSentinel(arena, 0);
    }

    // public.old renamed where it follows the root: <name>. for a const <name> =
    // @import("<module>" or the root's path), or such an @import(...). inline; null for none
    fn renamed_members(
        source: Source,
        arena: std.mem.Allocator,
        path: []const u8,
        public: Public,
    ) !?[:0]u8 {
        const tree = source.tree;
        const tags = tree.tokens.items(.tag);
        var roots_named: std.DynamicBitSetUnmanaged = try .initEmpty(arena, tags.len);
        var aliases: std.ArrayList([]const u8) = .empty;
        for (tags, 0..) |tag, index| {
            if (tag != .string_literal) continue;
            const literal = tree.tokenSlice(@intCast(index));
            const imported = literal[1 .. literal.len - 1];
            const by_module = std.mem.eql(u8, imported, public.module);
            const dir = std.fs.path.dirname(path) orelse "";
            const target = try import_target(arena, dir, imported);
            const by_path = target != null and std.mem.eql(u8, target.?, public.root);
            if (!by_module and !by_path) continue;
            roots_named.set(index);
            if (index < 4 or tags[index - 3] != .equal or tags[index - 4] != .identifier) continue;
            try aliases.append(arena, tree.tokenSlice(@intCast(index - 4)));
        }
        const starts = tree.tokens.items(.start);
        var result: std.ArrayList(u8) = .empty;
        var from: usize = 0;
        for (tags, 0..) |tag, index| {
            if (tag != .identifier or index < 3 or tags[index - 1] != .period) continue;
            const token: std.zig.Ast.TokenIndex = @intCast(index);
            if (!std.mem.eql(u8, tree.tokenSlice(token), public.old)) continue;
            const before = tree.tokenSlice(token - 2);
            const by_alias = tags[index - 2] == .identifier and for (aliases.items) |alias| {
                if (std.mem.eql(u8, alias, before)) break true;
            } else false;
            const inline_import = tags[index - 2] == .r_paren and roots_named.isSet(index - 3);
            if (!by_alias and !inline_import) continue;
            try result.appendSlice(arena, tree.source[from..starts[index]]);
            try result.appendSlice(arena, public.new);
            from = starts[index] + public.old.len;
        }
        if (from == 0) return null;
        try result.appendSlice(arena, tree.source[from..]);
        return try result.toOwnedSliceSentinel(arena, 0);
    }
};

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

fn unused(out: *std.Io.Writer, path: []const u8, data: []const u8) !usize {
    var hits: usize = 0;
    var line_number: usize = 0;
    var lines = std.mem.splitScalar(u8, data, '\n');
    while (lines.next()) |line| {
        line_number += 1;
        const name = alias_name(line) orelse continue;
        if (used_beside(data, line, name)) continue;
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

// whether another line than `own`, a slice of data, holds a use of `word`: the first one ends it
fn used_beside(data: []const u8, own: []const u8, word: []const u8) bool {
    const own_at = own.ptr - data.ptr;
    var from: usize = 0;
    while (word_at(data, from, word)) |at| {
        const start = if (std.mem.lastIndexOfScalar(u8, data[0..at], '\n')) |last| last + 1 else 0;
        const end = std.mem.indexOfScalarPos(u8, data, at, '\n') orelse data.len;
        if (start != own_at and code_count(data[start..end], word) > 0) return true;
        from = end;
    }
    return false;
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
    while (word_at(data, from, word)) |at| : (from = at + word.len) n += 1;
    return n;
}

// the next use of word in data from from on: a whole word, never a member
fn word_at(data: []const u8, start: usize, word: []const u8) ?usize {
    var from = start;
    while (std.mem.indexOfPos(u8, data, from, word)) |at| : (from = at + word.len) {
        const member = at >= 1 and data[at - 1] == '.' and (at < 2 or data[at - 2] != '.');
        const before = at == 0 or (!is_word(data[at - 1]) and !member);
        const end = at + word.len;
        const after = end == data.len or !is_word(data[end]);
        if (before and after) return at;
    }
    return null;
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
    var paths: std.ArrayList([]const u8) = .empty;
    for (files) |file| try paths.append(arena, file[0]);
    var scan: Scan = .{ .arena = arena, .names = try .init(arena, paths.items) };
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
        .{ "src/game/Game.zig", "const lap = @import(\"system/lap.zig\");" },
        .{ "src/game/system/lap.zig", "const Game = @import(\"../Game.zig\");" },
        .{ "src/game/entity/Mobs.zig", "const kind = @import(\"mob/kind.zig\");" },
        .{ "src/game/entity/mob/kind.zig", "const Mobs = @import(\"../Mobs.zig\");" },
        .{ "src/game/entity/Status.zig", "const Burn = @import(\"Status/Burn.zig\");" },
        .{ "src/game/entity/Status/Burn.zig", "const Status = @import(\"../Status.zig\");" },
        .{ "src/game/entity/mob/act.zig", "const a = @import(\"../../world/a.zig\");" },
        .{ "src/game/world/a.zig", "const Mobs = @import(\"../entity/Mobs.zig\");" },
        .{ "src/game/entity/Dummy.zig", "const Onlooker = @import(\"Onlooker.zig\");" },
        .{ "src/game/entity/Onlooker.zig", "const Dummy = @import(\"Dummy.zig\");" },
        .{ "src/game/view/mob.zig", "const crab = @import(\"../art/mob/crab.zig\");" },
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

test "import names: the shortest tail no other file shares, case counts, twins per folder" {
    var state: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer state.deinit();
    const arena = state.allocator();
    const t = std.testing;
    const paths = [_][]const u8{
        "src/game/art/mob/crab.zig",    "src/game/entity/mob/kind.zig",
        "src/game/entity/mob/Roll.zig", "src/game/Game.zig",
        "src/engine/tile/grid.zig",     "src/game/world/grid.zig",
        "tool/art/Grid.zig",            "src/game/dev/Control/input.zig",
        "src/engine/input.zig",         "src/game/view/mob.zig",
        "src/game/entity/mob.zig",      "src/a/x/same.zig",
        "tool/a/x/same.zig",            "src/game/Player.zig",
        "src/game/art/player.zig",      "src/game/view/player.zig",
    };
    const names: Names = try .init(arena, &paths);
    const cases = [_][2][]const u8{
        .{ "crab", "src/game/art/mob/crab.zig" },
        .{ "kind", "src/game/entity/mob/kind.zig" },
        .{ "Roll", "src/game/entity/mob/Roll.zig" },
        .{ "Game", "src/game/Game.zig" },
        .{ "tile_grid", "src/engine/tile/grid.zig" },
        .{ "world_grid", "src/game/world/grid.zig" },
        .{ "Grid", "tool/art/Grid.zig" },
        .{ "Player", "src/game/Player.zig" },
        .{ "art_player", "src/game/art/player.zig" },
        .{ "control_input", "src/game/dev/Control/input.zig" },
        .{ "engine_input", "src/engine/input.zig" },
        .{ "view_mob", "src/game/view/mob.zig" },
        .{ "entity_mob", "src/game/entity/mob.zig" },
        .{ "src_a_x_same", "src/a/x/same.zig" },
    };
    for (cases) |case| try t.expectEqualStrings(case[0], try names.of(arena, case[1], null));

    const crab = "const art_mob_crab = @import(\"../art/mob/crab.zig\");";
    const wrong = (try misnamed(arena, names, "src/game/view/mob.zig", crab)).?;
    try t.expectEqualStrings("crab", wrong.want);
    try t.expect(!wrong.public);
    const engine_grid = "pub const grid = @import(\"engine:tile/grid.zig\");";
    try t.expect((try misnamed(arena, names, "src/game/x.zig", engine_grid)).?.public);
    const game_import = "const Game = @import(\"../Game.zig\");";
    try t.expect(try misnamed(arena, names, "src/game/system/hit.zig", game_import) == null);
    const rostered = "const a = @import(\"a.zig\");\nconst files = struct {\n" ++
        "    const b = @import(\"b.zig\");\n    pub const c = @import(\"c.zig\");\n};\n" ++
        "test {\n    const d = @import(\"d.zig\");\n}\n";
    const rosters = try roster_lines(arena, rostered);
    try t.expectEqual(2, rosters.count());
    try t.expect(rosters.contains(3) and rosters.contains(4));

    var w: std.Io.Writer.Allocating = .init(arena);
    const twin_paths = [_][]const u8{ "tool/art/Grid.zig", "tool/art/grid.zig", "tool/Grid.zig" };
    try t.expectEqual(1, try twins(&w.writer, arena, &twin_paths));
}

test "fix: uses renamed, never a field, tag, member, string, comment or roster member" {
    var state: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer state.deinit();
    const arena = state.allocator();
    const t = std.testing;
    const paths = [_][]const u8{ "src/game/art/mob/crab.zig", "src/game/world/moon.zig" };
    const scan: Scan = .{ .arena = arena, .names = try .init(arena, &paths) };
    const text = "const art_mob_crab = @import(\"../art/mob/crab.zig\");\n" ++
        "const world_moon = @import(\"../world/moon.zig\");\n" ++
        "const files = struct {\n    const moon = @import(\"../world/moon.zig\");\n};\n" ++
        "const Tag = enum { art_mob_crab, b };\n" ++
        "const Pair = struct { art_mob_crab: u8, crab: u8 };\n" ++
        "const Tuple = struct { art_mob_crab, u8 };\n" ++
        "const Carrier = enum { a, _, fn art_mob_crab() void {} };\n" ++
        "fn f(moon: u8) void { _ = art_mob_crab.x; _ = a.art_mob_crab; _ = \"art_mob_crab\"; }" ++
        " // art_mob_crab\n";
    var w: std.Io.Writer.Allocating = .init(arena);
    var publics: std.ArrayList(Public) = .empty;
    const fixed = (try fixed_names(scan, &w.writer, "src/game/view/x.zig", text, &publics)).?;
    const want = "const crab = @import(\"../art/mob/crab.zig\");\n" ++
        "const world_moon = @import(\"../world/moon.zig\");\n" ++
        "const files = struct {\n    const moon = @import(\"../world/moon.zig\");\n};\n" ++
        "const Tag = enum { art_mob_crab, b };\n" ++
        "const Pair = struct { art_mob_crab: u8, crab: u8 };\n" ++
        "const Tuple = struct { crab, u8 };\n" ++
        "const Carrier = enum { a, _, fn art_mob_crab() void {} };\n" ++
        "fn f(moon: u8) void { _ = crab.x; _ = a.art_mob_crab; _ = \"art_mob_crab\"; }" ++
        " // art_mob_crab\n";
    try t.expectEqualStrings(want, fixed);
    try t.expect(std.mem.indexOf(u8, w.written(), "world_moon wants moon") != null);
}

test "fix: a module root's pub import drops the module's folder and renames its users" {
    var state: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer state.deinit();
    const arena = state.allocator();
    const t = std.testing;
    const paths = [_][]const u8{ "src/game/item.zig", "tool/item.zig", "src/game/sim.zig" };
    const scan: Scan = .{ .arena = arena, .names = try .init(arena, &paths) };
    var publics: std.ArrayList(Public) = .empty;
    var w: std.Io.Writer.Allocating = .init(arena);
    const root_text = "pub const game_item = @import(\"item.zig\");\nconst n = game_item.n;\n";
    const fixed = (try fixed_names(scan, &w.writer, "src/game/sim.zig", root_text, &publics)).?;
    try t.expectEqualStrings("pub const item = @import(\"item.zig\");\nconst n = item.n;\n", fixed);
    try t.expectEqual(1, publics.items.len);
    const user = "const sim = @import(\"sim\");\nconst a = sim.game_item.Id;\n" ++
        "const b = @import(\"sim\").game_item;\nconst c = other.game_item;\n";
    const source: Source = try .parse(arena, user);
    const renamed = (try source.renamed_members(arena, "test/x.zig", publics.items[0])).?;
    try t.expectEqualStrings("const sim = @import(\"sim\");\nconst a = sim.item.Id;\n" ++
        "const b = @import(\"sim\").item;\nconst c = other.game_item;\n", renamed);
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

test "file case: fields make a type, a type function file is lower case (pool.Of)" {
    const t = std.testing;
    var w: std.Io.Writer.Allocating = .init(t.allocator);
    defer w.deinit();
    const fields = "const std = @import(\"std\");\nhp: u8 = 0,\npub fn hit() void {}\n";
    const namespace = "pub fn hit(g: *Game) void {\n    _ = g;\n}\n";
    const maker = "const std = @import(\"std\");\npub fn Of(comptime T: type) type {}\n";
    try t.expectEqual(@as(usize, 0), try file_case(&w.writer, "a/Mob.zig", fields));
    try t.expectEqual(@as(usize, 1), try file_case(&w.writer, "a/mob.zig", fields));
    try t.expectEqual(@as(usize, 0), try file_case(&w.writer, "a/hits.zig", namespace));
    try t.expectEqual(@as(usize, 1), try file_case(&w.writer, "a/Hits.zig", namespace));
    try t.expectEqual(@as(usize, 1), try file_case(&w.writer, "a/Pool.zig", maker));
    try t.expectEqual(@as(usize, 0), try file_case(&w.writer, "a/pool.zig", maker));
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
