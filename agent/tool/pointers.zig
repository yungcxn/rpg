//! pointers: every stored pointer in src (fields of *T, [*]T, []T, fn pointers) and wide ints

// the dumped state holds none (engine/dump.zig refuses them at compile time), so what is
// listed lives outside it: the engine's devices, the session, a call's bundle of borrows
// (kb/perf.txt stored pointers)

const std = @import("std");
const Ast = std.zig.Ast;
const sources = @import("sources.zig");

const roots = [_][]const u8{"src"};
const usage = "usage: zig run agent/tool/pointers.zig [-- --wide]\n" ++
    "  every container field whose type holds a pointer: file:line container.field kind type\n" ++
    "  --wide: also the fields of usize, isize, u64 or i64, optional or arrays of them\n";

const Kind = enum { one, many, slice, function, wide };
const Pointer = struct { token: Ast.TokenIndex, kind: Kind };
const Hit = struct { line: usize, text: []const u8 };

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writerStreaming(io, &buffer);
    const out = &stdout.interface;

    var wide = false;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    while (args.next()) |arg| {
        if (!std.mem.eql(u8, arg, "--wide")) {
            try out.writeAll(usage);
            try out.flush();
            std.process.exit(2);
        }
        wide = true;
    }

    var counts: std.enums.EnumArray(Kind, usize) = .initFill(0);
    for (try sources.read(io, arena, &roots)) |source| {
        try scan(arena, out, source, wide, &counts);
    }
    try out.print("total:", .{});
    for (std.enums.values(Kind)) |kind| {
        if (kind == .wide and !wide) continue;
        try out.print(" {s} {d}", .{ @tagName(kind), counts.get(kind) });
    }
    try out.writeAll("\n");
    try out.flush();
}

fn scan(
    arena: std.mem.Allocator,
    out: *std.Io.Writer,
    source: sources.Source,
    wide: bool,
    counts: *std.enums.EnumArray(Kind, usize),
) !void {
    var tree = try Ast.parse(arena, source.text, .{});
    if (tree.errors.len != 0) return;

    var pointers: std.ArrayList(Pointer) = .empty;
    for (0..tree.nodes.len) |index| {
        const node: Ast.Node.Index = @fromBackingInt(@intCast(index));
        const pointer = tree.fullPtrType(node) orelse continue;
        const kind: Kind = switch (pointer.size) {
            .one => if (is_function(&tree, pointer.ast.child_type)) .function else .one,
            .many, .c => .many,
            .slice => .slice,
        };
        try pointers.append(arena, .{ .token = tree.firstToken(node), .kind = kind });
    }

    var hits: std.ArrayList(Hit) = .empty;
    for (0..tree.nodes.len) |index| {
        const container: Ast.Node.Index = @fromBackingInt(@intCast(index));
        var buffer: [2]Ast.Node.Index = undefined;
        const members = members: {
            if (container == .root) break :members tree.rootDecls();
            const declaration = tree.fullContainerDecl(&buffer, container) orelse continue;
            break :members declaration.ast.members;
        };
        const name = container_name(&tree, source.path, container);

        for (members) |member| {
            const field = tree.fullContainerField(member) orelse continue;
            const type_node = field.ast.type_expr.unwrap() orelse continue;
            // a struct written in place lists its own fields
            if (tree.fullContainerDecl(&buffer, type_node) != null) continue;
            const kind = field_kind(&tree, pointers.items, type_node) orelse continue;
            if (kind == .wide and !wide) continue;
            counts.getPtr(kind).* += 1;

            const first = tree.tokenStart(tree.firstToken(type_node));
            const last = tree.lastToken(type_node);
            const end = tree.tokenStart(last) + tree.tokenSlice(last).len;
            try hits.append(arena, .{
                .line = sources.line_of(source.text, tree.tokenStart(field.ast.main_token)),
                .text = try std.fmt.allocPrint(arena, "{s}.{s} {s} {s}", .{
                    name,
                    tree.tokenSlice(field.ast.main_token),
                    @tagName(kind),
                    source.text[first..end],
                }),
            });
        }
    }

    std.mem.sort(Hit, hits.items, {}, by_line);
    for (hits.items) |hit| try out.print("{s}:{d}: {s}\n", .{ source.path, hit.line, hit.text });
}

fn by_line(_: void, a: Hit, b: Hit) bool {
    return a.line < b.line;
}

// the outermost pointer of the type wins (a slice of pointers is a slice); null holds none
fn field_kind(tree: *const Ast, pointers: []const Pointer, type_node: Ast.Node.Index) ?Kind {
    var found: ?Kind = null;
    const first = tree.firstToken(type_node);
    const last = tree.lastToken(type_node);
    for (pointers) |pointer| {
        if (pointer.token < first or pointer.token > last) continue;
        if (found == null or pointer.token == first) found = pointer.kind;
    }
    if (found != null) return found;

    var element = type_node;
    while (true) {
        if (tree.nodeTag(element) == .optional_type) {
            element = tree.nodeData(element).node;
        } else if (tree.fullArrayType(element)) |array| {
            element = array.ast.elem_type;
        } else break;
    }
    if (tree.nodeTag(element) != .identifier) return null;
    const wide_names = [_][]const u8{ "usize", "isize", "u64", "i64" };
    const type_name = tree.tokenSlice(tree.nodeMainToken(element));
    for (wide_names) |wide_name| if (std.mem.eql(u8, type_name, wide_name)) return .wide;
    return null;
}

fn is_function(tree: *const Ast, node: Ast.Node.Index) bool {
    var buffer: [1]Ast.Node.Index = undefined;
    return tree.fullFnProto(&buffer, node) != null;
}

// the name a container is bound to (const Name = struct, or a field: struct), the file's stem
// for the root
fn container_name(tree: *const Ast, path: []const u8, container: Ast.Node.Index) []const u8 {
    if (container == .root) return std.fs.path.stem(path);
    const token = tree.firstToken(container);
    if (token < 2 or tree.tokenTag(token - 2) != .identifier) return "(anon)";
    const binds = tree.tokenTag(token - 1) == .equal or tree.tokenTag(token - 1) == .colon;
    return if (binds) tree.tokenSlice(token - 2) else "(anon)";
}

test "the outermost pointer names a field's kind" {
    const source =
        \\const Row = struct {
        \\    one: ?*const Row,
        \\    many: [*]u8,
        \\    slice: []const *Row,
        \\    array: [4 * 2]*u8,
        \\    call: *const fn () void,
        \\    index: usize,
        \\    held: ?[2]u64,
        \\    inner: struct { list: std.ArrayList(*u8) },
        \\    plain: u16,
        \\};
    ;
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    var buffer: [1024]u8 = undefined;
    var out: std.Io.Writer = .fixed(&buffer);
    var counts: std.enums.EnumArray(Kind, usize) = .initFill(0);
    const file: sources.Source = .{ .path = "row.zig", .text = source };
    try scan(arena_state.allocator(), &out, file, true, &counts);
    try std.testing.expectEqualStrings(
        \\row.zig:2: Row.one one ?*const Row
        \\row.zig:3: Row.many many [*]u8
        \\row.zig:4: Row.slice slice []const *Row
        \\row.zig:5: Row.array one [4 * 2]*u8
        \\row.zig:6: Row.call function *const fn () void
        \\row.zig:7: Row.index wide usize
        \\row.zig:8: Row.held wide ?[2]u64
        \\row.zig:9: inner.list one std.ArrayList(*u8)
        \\
    , out.buffered());
}
