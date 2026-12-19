//! checks the readability rules: self of its own type, no 3+ branch if value, no enum else

// kb/design/code.txt readability and switches (the enum elses of wide enums ratchet against
// allow_path); the rest of the style is the reviewer's eye

const std = @import("std");
const Ast = std.zig.Ast;
const Ratchet = @import("Ratchet.zig");

const roots = [_][]const u8{ "src", "tool", "test", "agent/tool" };
const allow_path = "agent/tool/style/allow.txt";
const usage = "usage: zig run agent/tool/style.zig [-- --lower]\n" ++
    "--lower: writes the allow-list counts down to the hits left (never up)\n";

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.gpa;
    const arena = init.arena.allocator();
    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writerStreaming(io, &buffer);
    const out = &stdout.interface;

    var lower = false;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    while (args.next()) |arg| {
        if (!std.mem.eql(u8, arg, "--lower")) {
            try out.writeAll(usage);
            try out.flush();
            std.process.exit(2);
        }
        lower = true;
    }

    var hits: usize = 0;
    var elses: std.ArrayList(Ratchet.Hit) = .empty;
    for (roots) |top| {
        var dir = try std.Io.Dir.cwd().openDir(io, top, .{ .iterate = true });
        defer dir.close(io);
        var walker = try dir.walk(gpa);
        defer walker.deinit();

        while (try walker.next(io)) |entry| {
            if (entry.kind != .file or !std.mem.endsWith(u8, entry.basename, ".zig")) continue;
            const limit: std.Io.Limit = .unlimited;
            const source = try dir.readFileAllocOptions(io, entry.path, gpa, limit, .of(u8), 0);
            defer gpa.free(source);
            const path = try std.fs.path.join(arena, &.{ top, entry.path });
            hits += try check(gpa, arena, out, path, source, &elses);
        }
    }
    const ratchet = try Ratchet.load(io, arena, allow_path, "style.zig");
    hits += try ratchet.check(arena, out, elses.items, lower);
    if (lower) try ratchet.write_lowered(io, arena, elses.items);
    try out.flush();
    if (hits != 0) std.process.exit(1);
}

// the hard rules print and count; the enum elses go to the ratchet
fn check(
    gpa: std.mem.Allocator,
    arena: std.mem.Allocator,
    out: *std.Io.Writer,
    path: []const u8,
    source: [:0]const u8,
    elses: *std.ArrayList(Ratchet.Hit),
) !usize {
    var tree = try Ast.parse(gpa, source, .{});
    defer tree.deinit(gpa);
    if (tree.errors.len != 0) return 0;

    const names = try container_names(gpa, &tree);
    defer gpa.free(names);
    const hits = try self_types(out, path, &tree, names);
    try enum_elses(arena, path, &tree, elses);
    return hits + try if_values(gpa, out, path, &tree) + try type_names(out, path, &tree);
}

// the name each container is bound to (const Name = struct {...}), null when unnamed; the root
// is the file's struct when the file is TitleCase
fn container_names(gpa: std.mem.Allocator, tree: *const Ast) ![]?[]const u8 {
    const names = try gpa.alloc(?[]const u8, tree.nodes.len);
    @memset(names, null);

    for (0..tree.nodes.len) |index| {
        const node: Ast.Node.Index = @fromBackingInt(@intCast(index));
        const declaration = tree.fullVarDecl(node) orelse continue;
        const init_node = declaration.ast.init_node.unwrap() orelse continue;
        var buffer: [2]Ast.Node.Index = undefined;
        if (tree.fullContainerDecl(&buffer, init_node) == null) continue;
        names[@backingInt(init_node)] = tree.tokenSlice(declaration.ast.mut_token + 1);
    }
    return names;
}

// kb/design/code.txt readability: a parameter named self has its container's type
fn self_types(
    out: *std.Io.Writer,
    path: []const u8,
    tree: *const Ast,
    names: []const ?[]const u8,
) !usize {
    var hits: usize = 0;
    for (0..tree.nodes.len) |index| {
        const container: Ast.Node.Index = @fromBackingInt(@intCast(index));
        var buffer: [2]Ast.Node.Index = undefined;
        const members = members: {
            if (container == .root) break :members tree.rootDecls();
            const declaration = tree.fullContainerDecl(&buffer, container) orelse continue;
            break :members declaration.ast.members;
        };

        const own_name = if (container == .root) root_name(path) else names[index];
        for (members) |member| {
            if (tree.nodeTag(member) != .fn_decl) continue;
            var proto_buffer: [1]Ast.Node.Index = undefined;
            const proto = tree.fullFnProto(&proto_buffer, member).?;
            var parameters = proto.iterate(tree);
            while (parameters.next()) |parameter| {
                const name_token = parameter.name_token orelse continue;
                if (!std.mem.eql(u8, tree.tokenSlice(name_token), "self")) continue;
                const type_node = parameter.type_expr orelse continue;
                if (is_own_type(tree, members, own_name, base_type(tree, type_node))) continue;
                const location = tree.tokenLocation(0, name_token);
                try out.print("{s}:{d}: self is not this container's type: name it after its " ++
                    "type (game)\n", .{ path, location.line + 1 });
                hits += 1;
            }
        }
    }
    return hits;
}

fn root_name(path: []const u8) ?[]const u8 {
    const stem = std.fs.path.stem(path);
    return if (std.ascii.isUpper(stem[0])) stem else null;
}

// the type under pointers and optionals
fn base_type(tree: *const Ast, type_node: Ast.Node.Index) Ast.Node.Index {
    var node = type_node;
    while (true) {
        if (tree.fullPtrType(node)) |pointer| {
            node = pointer.ast.child_type;
        } else if (tree.nodeTag(node) == .optional_type) {
            node = tree.nodeData(node).node;
        } else return node;
    }
}

// the container's own name, @This() or a member bound to @This()
fn is_own_type(
    tree: *const Ast,
    members: []const Ast.Node.Index,
    own_name: ?[]const u8,
    type_node: Ast.Node.Index,
) bool {
    if (is_this(tree, type_node)) return true;
    if (tree.nodeTag(type_node) != .identifier) return false;

    const name = tree.tokenSlice(tree.nodeMainToken(type_node));
    if (own_name) |own| if (std.mem.eql(u8, name, own)) return true;
    for (members) |member| {
        const declaration = tree.fullVarDecl(member) orelse continue;
        const init_node = declaration.ast.init_node.unwrap() orelse continue;
        if (!is_this(tree, init_node)) continue;
        if (std.mem.eql(u8, tree.tokenSlice(declaration.ast.mut_token + 1), name)) return true;
    }
    return false;
}

fn is_this(tree: *const Ast, node: Ast.Node.Index) bool {
    const tag = tree.nodeTag(node);
    if (tag != .builtin_call_two and tag != .builtin_call_two_comma) return false;
    return std.mem.eql(u8, tree.tokenSlice(tree.nodeMainToken(node)), "@This");
}

// kb/design/code.txt readability: an if-else that yields a value over 3+ branches is a switch or
// named locals; an if chain standing as a statement is plain control flow
fn if_values(
    gpa: std.mem.Allocator,
    out: *std.Io.Writer,
    path: []const u8,
    tree: *const Ast,
) !usize {
    const statement = try gpa.alloc(bool, tree.nodes.len);
    defer gpa.free(statement);
    @memset(statement, false);
    const chained = try gpa.alloc(bool, tree.nodes.len);
    defer gpa.free(chained);
    @memset(chained, false);

    for (0..tree.nodes.len) |index| {
        const node: Ast.Node.Index = @fromBackingInt(@intCast(index));
        var buffer: [2]Ast.Node.Index = undefined;
        if (tree.blockStatements(&buffer, node)) |statements| {
            for (statements) |child| mark_statement(tree, statement, child);
        } else if (tree.fullIf(node)) |branch| {
            const otherwise = branch.ast.else_expr.unwrap() orelse continue;
            if (tree.fullIf(otherwise) != null) chained[@backingInt(otherwise)] = true;
        }
    }

    var hits: usize = 0;
    for (0..tree.nodes.len) |index| {
        if (statement[index] or chained[index]) continue;
        const node: Ast.Node.Index = @fromBackingInt(@intCast(index));
        if (branch_count(tree, node) < 3) continue;
        const location = tree.tokenLocation(0, tree.nodeMainToken(node));
        try out.print("{s}:{d}: if-else value of 3+ branches: a switch or named locals\n", .{
            path,
            location.line + 1,
        });
        hits += 1;
    }
    return hits;
}

// kb/design/code.txt imports: a const that names a builtin type (@Vector, a primitive, an array
// of a plain number of items) hides the type the reader knows; it is spelled at every use; an
// array sized by named constants keeps its name, it holds the size (the user 2026-12-19)
fn type_names(out: *std.Io.Writer, path: []const u8, tree: *const Ast) !usize {
    var hits: usize = 0;
    for (0..tree.nodes.len) |index| {
        const node: Ast.Node.Index = @fromBackingInt(@intCast(index));
        const decl = tree.fullVarDecl(node) orelse continue;
        if (tree.tokenTag(decl.ast.mut_token) != .keyword_const) continue;
        const value = decl.ast.init_node.unwrap() orelse continue;
        if (!builtin_type(tree, value)) continue;
        const location = tree.tokenLocation(0, decl.ast.mut_token);
        try out.print("{s}:{d}: a name for a builtin type: spell the type at each use\n", .{
            path,
            location.line + 1,
        });
        hits += 1;
    }
    return hits;
}

fn builtin_type(tree: *const Ast, node: Ast.Node.Index) bool {
    const tag = tree.nodeTag(node);
    const name = tree.tokenSlice(tree.nodeMainToken(node));
    if (tree.fullArrayType(node)) |array| {
        return tree.nodeTag(array.ast.elem_count) == .number_literal;
    }
    if (tag == .identifier) return std.zig.primitives.isPrimitive(name) and !is_value(name);
    const builtin = tag == .builtin_call_two or tag == .builtin_call_two_comma or
        tag == .builtin_call or tag == .builtin_call_comma;
    return builtin and std.mem.eql(u8, name, "@Vector");
}

fn is_value(name: []const u8) bool {
    for ([_][]const u8{ "true", "false", "null", "undefined" }) |value| {
        if (std.mem.eql(u8, name, value)) return true;
    }
    return false;
}

// a statement's if and loop bodies are statements too
fn mark_statement(tree: *const Ast, statement: []bool, node: Ast.Node.Index) void {
    statement[@backingInt(node)] = true;
    if (tree.fullIf(node)) |branch| {
        mark_statement(tree, statement, branch.ast.then_expr);
        if (branch.ast.else_expr.unwrap()) |otherwise| mark_statement(tree, statement, otherwise);
    } else if (tree.fullWhile(node)) |loop| {
        mark_statement(tree, statement, loop.ast.then_expr);
        if (loop.ast.else_expr.unwrap()) |otherwise| mark_statement(tree, statement, otherwise);
    } else if (tree.fullFor(node)) |loop| {
        mark_statement(tree, statement, loop.ast.then_expr);
        if (loop.ast.else_expr.unwrap()) |otherwise| mark_statement(tree, statement, otherwise);
    }
}

// an if chain's branches when it ends in a plain else, else 0 (no value without one)
fn branch_count(tree: *const Ast, node: Ast.Node.Index) usize {
    var branches: usize = 0;
    var current = node;
    while (tree.fullIf(current)) |branch| {
        branches += 1;
        current = branch.ast.else_expr.unwrap() orelse return 0;
    }
    return if (branches == 0) 0 else branches + 1;
}

// kb/design/code.txt switches: an enum literal prong marks a switch over an enum or a union
// without types; its else (inline or not) hides a new tag; a lone inline else is a dispatch
fn enum_elses(
    arena: std.mem.Allocator,
    path: []const u8,
    tree: *const Ast,
    elses: *std.ArrayList(Ratchet.Hit),
) !void {
    const key = try std.fmt.allocPrint(arena, "else {s}", .{path});
    for (0..tree.nodes.len) |index| {
        const node: Ast.Node.Index = @fromBackingInt(@intCast(index));
        const full = tree.fullSwitch(node) orelse continue;
        var else_token: ?Ast.TokenIndex = null;
        var named = false;
        for (full.ast.cases) |case_node| {
            const case = tree.fullSwitchCase(case_node).?;
            const fallback = case.ast.values.len == 0 and !refuses(tree, case.ast.target_expr);
            if (fallback) else_token = case.ast.arrow_token;
            for (case.ast.values) |value| named = named or tree.nodeTag(value) == .enum_literal;
        }

        const token = else_token orelse continue;
        if (!named) continue;
        const line = tree.tokenLocation(0, token).line + 1;
        const text = try std.fmt.allocPrint(arena, "{s}:{d}: else in a switch over an enum: " ++
            "name every tag (a membership check over a wide enum may keep it)", .{ path, line });
        try elses.append(arena, .{ .key = key, .text = text });
    }
}

// an else that fails the build (@compileError) already stops a new tag
fn refuses(tree: *const Ast, node: Ast.Node.Index) bool {
    const tag = tree.nodeTag(node);
    if (tag != .builtin_call_two and tag != .builtin_call_two_comma) return false;
    return std.mem.eql(u8, tree.tokenSlice(tree.nodeMainToken(node)), "@compileError");
}

test "self of a free function and a 3+ branch if value are reported, statements are not" {
    const gpa = std.testing.allocator;
    var state: std.heap.ArenaAllocator = .init(gpa);
    defer state.deinit();
    var elses: std.ArrayList(Ratchet.Hit) = .empty;
    var buffer: [1024]u8 = undefined;
    var out: std.Io.Writer = .fixed(&buffer);
    const source =
        \\const Game = @import("Game.zig");
        \\fn step(self: *Game) void { _ = self; }
        \\const Pool = struct {
        \\    const Self = @This();
        \\    fn take(self: *Self) void { _ = self; }
        \\    fn give(self: *const Pool) void { _ = self; }
        \\};
        \\fn mode(a: bool, b: bool) u8 {
        \\    if (a) return 1 else if (b) return 2 else return 3;
        \\    const m: u8 = if (a) 1 else if (b) 2 else 3;
        \\    const two: u8 = if (a) 1 else 2;
        \\    return m + two;
        \\}
    ;
    const arena = state.allocator();
    try std.testing.expectEqual(2, try check(gpa, arena, &out, "x/play.zig", source, &elses));
    try std.testing.expect(std.mem.indexOf(u8, out.buffered(), "play.zig:2: self") != null);
    try std.testing.expect(std.mem.indexOf(u8, out.buffered(), "play.zig:10: if-else") != null);
}

test "a name for @Vector, a primitive or a plain number array is reported, a sized one is not" {
    const gpa = std.testing.allocator;
    var state: std.heap.ArenaAllocator = .init(gpa);
    defer state.deinit();
    var elses: std.ArrayList(Ratchet.Hit) = .empty;
    var buffer: [1024]u8 = undefined;
    var out: std.Io.Writer = .fixed(&buffer);
    const source =
        \\pub const Vec = @Vector(2, i32);
        \\const Small = i5;
        \\const Rgb = [3]f32;
        \\const cells = 8;
        \\const Cells = [cells]u32;
        \\const at = @Vector(2, f32){ 3, 4 };
        \\const on = true;
        \\const table = [_]u8{ 1, 2 };
    ;
    const arena = state.allocator();
    try std.testing.expectEqual(3, try check(gpa, arena, &out, "x/types.zig", source, &elses));
    for ([_]u8{ '1', '2', '3' }) |line| {
        const hit = [_]u8{ ':', line, ':', ' ', 'a' };
        try std.testing.expect(std.mem.indexOf(u8, out.buffered(), &hit) != null);
    }
}

test "a TitleCase file's root functions may take self of the file's type" {
    const gpa = std.testing.allocator;
    var state: std.heap.ArenaAllocator = .init(gpa);
    defer state.deinit();
    var elses: std.ArrayList(Ratchet.Hit) = .empty;
    var buffer: [256]u8 = undefined;
    var out: std.Io.Writer = .fixed(&buffer);
    const source = "x: u8,\nfn get(self: Pool) u8 { return self.x; }\n";
    const arena = state.allocator();
    try std.testing.expectEqual(0, try check(gpa, arena, &out, "a/Pool.zig", source, &elses));
}

test "an else beside an enum literal prong is ratcheted; compile errors, ints, dispatch are not" {
    var state: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer state.deinit();
    const arena = state.allocator();
    var elses: std.ArrayList(Ratchet.Hit) = .empty;
    const source =
        \\fn f(e: E, n: u8, u: U) u8 {
        \\    const a: u8 = switch (e) { .a => 1, else => 2 };
        \\    const b: u8 = switch (e) { .a => 1, inline else => |t| @intFromEnum(t) };
        \\    const c: u8 = switch (e) { .a => 1, else => @compileError("no") };
        \\    const d: u8 = switch (n) { 0 => 1, else => 2 };
        \\    const g: u8 = switch (u) { inline else => |x| x };
        \\    return a + b + c + d + g;
        \\}
    ;
    var tree = try Ast.parse(arena, source, .{});
    try enum_elses(arena, "x/f.zig", &tree, &elses);
    try std.testing.expectEqual(2, elses.items.len);
    try std.testing.expectEqualStrings("else x/f.zig", elses.items[0].key);
    try std.testing.expect(std.mem.startsWith(u8, elses.items[0].text, "x/f.zig:2: else"));
    try std.testing.expect(std.mem.startsWith(u8, elses.items[1].text, "x/f.zig:3: else"));
}
