//! the readability rules: self of its own type, no 3+ branch if value, no enum else, stutter, init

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
    const hits = try self_types(out, path, &tree, names) + try inits(out, path, &tree, names);
    try enum_elses(arena, path, &tree, elses);
    const stutters = try own_names(out, path, &tree) + try import_stutters(out, path, &tree);
    const readability = try if_values(gpa, out, path, &tree) + try type_names(out, path, &tree);
    return hits + stutters + readability;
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

// kb/design/code.txt files and names: init builds an instance of its own type, deinit ends
// one; a variant init_<what> sits beside an init or another variant, never alone
fn inits(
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
        var has_init = false;
        var variants: usize = 0;
        var variant_token: Ast.TokenIndex = 0;
        for (members) |member| {
            var proto_buffer: [1]Ast.Node.Index = undefined;
            const proto = tree.fullFnProto(&proto_buffer, member) orelse continue;
            const name_token = proto.name_token orelse continue;
            const name = tree.tokenSlice(name_token);
            const is_init = std.mem.eql(u8, name, "init");
            const is_variant = std.mem.startsWith(u8, name, "init_");
            const is_deinit = std.mem.eql(u8, name, "deinit");
            if (is_init) has_init = true;
            if (is_variant) {
                variants += 1;
                variant_token = name_token;
            }

            const location = tree.tokenLocation(0, name_token);
            if (is_init or is_variant) {
                if (builds_own(tree, members, own_name, proto)) continue;
                try out.print("{s}:{d}: {s} builds no {s}: init is the constructor only\n", .{
                    path,
                    location.line + 1,
                    name,
                    own_name orelse "instance of its container",
                });
                hits += 1;
            } else if (is_deinit) {
                var parameters = proto.iterate(tree);
                const first = parameters.next();
                const type_node = if (first) |parameter| parameter.type_expr else null;
                if (type_node) |node| {
                    if (is_own_type(tree, members, own_name, base_type(tree, node))) continue;
                }
                try out.print("{s}:{d}: deinit ends no instance of its container: rename it\n", .{
                    path,
                    location.line + 1,
                });
                hits += 1;
            }
        }
        if (variants == 1 and !has_init) {
            const location = tree.tokenLocation(0, variant_token);
            try out.print("{s}:{d}: {s} alone: name it init\n", .{
                path,
                location.line + 1,
                tree.tokenSlice(variant_token),
            });
            hits += 1;
        }
    }
    return hits;
}

// returns its container's type, or fills one in place through its first parameter
fn builds_own(
    tree: *const Ast,
    members: []const Ast.Node.Index,
    own_name: ?[]const u8,
    proto: Ast.full.FnProto,
) bool {
    if (proto.ast.return_type.unwrap()) |returned| {
        const value = base_type(tree, unwrapped(tree, returned));
        if (is_own_type(tree, members, own_name, value)) return true;
    }
    var parameters = proto.iterate(tree);
    const first = parameters.next() orelse return false;
    const type_node = first.type_expr orelse return false;
    return tree.fullPtrType(type_node) != null and
        is_own_type(tree, members, own_name, base_type(tree, type_node));
}

// the payload of an error union return (E!T)
fn unwrapped(tree: *const Ast, node: Ast.Node.Index) Ast.Node.Index {
    if (tree.nodeTag(node) != .error_union) return node;
    return tree.nodeData(node).node_and_node[1];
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

// kb/design/code.txt files and names: no pub decl is named as its file (x.X, x.x); a file's own
// type function is Of
fn own_names(out: *std.Io.Writer, path: []const u8, tree: *const Ast) !usize {
    const stem = std.fs.path.stem(path);
    var hits: usize = 0;
    for (tree.rootDecls()) |member| {
        const name_token = pub_name(tree, member) orelse continue;
        const name = tree.tokenSlice(name_token);
        if (!same_name(name, stem) or entry_point(name)) continue;
        const location = tree.tokenLocation(0, name_token);
        const fix = if (returns_type(tree, member)) "name it Of" else "name it for what it is";
        try out.print("{s}:{d}: {s} stutters its file: {s}\n", .{
            path,
            location.line + 1,
            name,
            fix,
        });
        hits += 1;
    }
    return hits;
}

// an import bound to a name and read as Name.Name
fn import_stutters(out: *std.Io.Writer, path: []const u8, tree: *const Ast) !usize {
    var hits: usize = 0;
    for (0..tree.nodes.len) |index| {
        const node: Ast.Node.Index = @fromBackingInt(@intCast(index));
        if (tree.nodeTag(node) != .field_access) continue;
        const object, const field_token = tree.nodeData(node).node_and_token;
        if (tree.nodeTag(object) != .identifier) continue;
        const object_name = tree.tokenSlice(tree.nodeMainToken(object));
        if (!same_name(object_name, tree.tokenSlice(field_token))) continue;
        if (!bound_import(tree, object_name)) continue;
        const location = tree.tokenLocation(0, field_token);
        try out.print("{s}:{d}: {s}.{s} stutters: name the decl for what it is\n", .{
            path,
            location.line + 1,
            object_name,
            tree.tokenSlice(field_token),
        });
        hits += 1;
    }
    return hits;
}

fn pub_name(tree: *const Ast, member: Ast.Node.Index) ?Ast.TokenIndex {
    if (tree.fullVarDecl(member)) |decl| {
        return if (decl.visib_token == null) null else decl.ast.mut_token + 1;
    }
    var buffer: [1]Ast.Node.Index = undefined;
    const proto = tree.fullFnProto(&buffer, member) orelse return null;
    return if (proto.visib_token == null) null else proto.name_token;
}

fn returns_type(tree: *const Ast, member: Ast.Node.Index) bool {
    var buffer: [1]Ast.Node.Index = undefined;
    const proto = tree.fullFnProto(&buffer, member) orelse return false;
    const return_type = proto.ast.return_type.unwrap() orelse return false;
    return std.mem.eql(u8, tree.tokenSlice(tree.nodeMainToken(return_type)), "type");
}

fn bound_import(tree: *const Ast, name: []const u8) bool {
    for (tree.rootDecls()) |member| {
        const decl = tree.fullVarDecl(member) orelse continue;
        if (!std.mem.eql(u8, tree.tokenSlice(decl.ast.mut_token + 1), name)) continue;
        const value = decl.ast.init_node.unwrap() orelse return false;
        return std.mem.eql(u8, tree.tokenSlice(tree.nodeMainToken(value)), "@import");
    }
    return false;
}

// zig's own entry points keep the names it looks for
fn entry_point(name: []const u8) bool {
    return std.mem.eql(u8, name, "main") or std.mem.eql(u8, name, "build");
}

// case blind and without underscores: MobRoll, mob_roll and mobroll are one name
fn same_name(a: []const u8, b: []const u8) bool {
    var i: usize = 0;
    var j: usize = 0;
    while (true) {
        while (i < a.len and a[i] == '_') i += 1;
        while (j < b.len and b[j] == '_') j += 1;
        if (i == a.len or j == b.len) return i == a.len and j == b.len;
        if (std.ascii.toLower(a[i]) != std.ascii.toLower(b[j])) return false;
        i += 1;
        j += 1;
    }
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

test "a pub decl named as its file stutters, a type function too; main and a private one do not" {
    const gpa = std.testing.allocator;
    var state: std.heap.ArenaAllocator = .init(gpa);
    defer state.deinit();
    const arena = state.allocator();
    var elses: std.ArrayList(Ratchet.Hit) = .empty;
    var buffer: [1024]u8 = undefined;
    var out: std.Io.Writer = .fixed(&buffer);
    const stutters =
        \\pub const MobRoll = struct {};
        \\pub fn mob_roll() void {}
        \\const mobroll = 1;
        \\pub fn main() void {}
    ;
    try std.testing.expectEqual(2, try check(gpa, arena, &out, "x/mob_roll.zig", stutters, &elses));
    try std.testing.expect(std.mem.indexOf(u8, out.buffered(), "mob_roll.zig:1: MobRoll") != null);
    try std.testing.expect(std.mem.indexOf(u8, out.buffered(), "mob_roll.zig:2: mob_roll") != null);

    const generic = "pub fn Pool(comptime T: type) type {\n    return struct { t: T };\n}\n";
    try std.testing.expectEqual(1, try check(gpa, arena, &out, "a/Pool.zig", generic, &elses));
    const named_of = "Pool stutters its file: name it Of";
    try std.testing.expect(std.mem.indexOf(u8, out.buffered(), named_of) != null);
    const of = "pub fn Of(comptime T: type) type {\n    return struct { t: T };\n}\n";
    try std.testing.expectEqual(0, try check(gpa, arena, &out, "a/pool.zig", of, &elses));
}

test "a bound import read as Name.Name stutters, a local's field does not" {
    const gpa = std.testing.allocator;
    var state: std.heap.ArenaAllocator = .init(gpa);
    defer state.deinit();
    const arena = state.allocator();
    var elses: std.ArrayList(Ratchet.Hit) = .empty;
    var buffer: [512]u8 = undefined;
    var out: std.Io.Writer = .fixed(&buffer);
    const source =
        \\const Bank = @import("Bank.zig");
        \\const a = Bank.Bank(u8);
        \\fn f(hit: Hit) u8 {
        \\    return hit.hit;
        \\}
    ;
    try std.testing.expectEqual(1, try check(gpa, arena, &out, "x/use.zig", source, &elses));
    try std.testing.expect(std.mem.indexOf(u8, out.buffered(), "use.zig:2: Bank.Bank") != null);
}

test "init and deinit build and end their own type; one init_<what> alone is refused" {
    const gpa = std.testing.allocator;
    var state: std.heap.ArenaAllocator = .init(gpa);
    defer state.deinit();
    const arena = state.allocator();
    var elses: std.ArrayList(Ratchet.Hit) = .empty;
    var buffer: [1024]u8 = undefined;
    var out: std.Io.Writer = .fixed(&buffer);
    const good =
        \\x: u8,
        \\pub fn init() Pool { return .{ .x = 0 }; }
        \\pub fn init_full() !Pool { return .{ .x = 9 }; }
        \\pub fn fill(self: *Pool) void { self.x = 1; }
        \\pub fn deinit(self: *Pool) void { self.x = 0; }
        \\const Inner = struct {
        \\    pub fn init_a() Inner { return .{}; }
        \\    pub fn init_b() ?Inner { return null; }
        \\};
    ;
    try std.testing.expectEqual(0, try check(gpa, arena, &out, "a/Pool.zig", good, &elses));
    const in_place = "x: u8,\npub fn init(self: *Pool) void { self.x = 0; }\n";
    try std.testing.expectEqual(0, try check(gpa, arena, &out, "a/Pool.zig", in_place, &elses));

    const bad =
        \\x: u8,
        \\fn init_surface() u32 { return 0; }
        \\pub fn deinit() void {}
        \\const Inner = struct {
        \\    pub fn init_only() Inner { return .{}; }
        \\};
    ;
    try std.testing.expectEqual(4, try check(gpa, arena, &out, "a/Pool.zig", bad, &elses));
    for ([_][]const u8{
        "Pool.zig:2: init_surface builds no Pool",
        "Pool.zig:2: init_surface alone",
        "Pool.zig:3: deinit ends no instance",
        "Pool.zig:5: init_only alone",
    }) |hit| try std.testing.expect(std.mem.indexOf(u8, out.buffered(), hit) != null);
}
