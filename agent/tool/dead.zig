//! dead: decls used nowhere, pub ones only their own file uses (matched by name: report to judge)

const std = @import("std");
const shell = @import("shell.zig");
const sources = @import("sources.zig");
const Ratchet = @import("Ratchet.zig");

const usage =
    \\usage: zig run agent/tool/dead.zig [-- --lower | --report]
    \\  the pub decls of src and tool that no file names (used nowhere) or only their own file
    \\  names (drop the pub), the private ones no file names (zig never reports them); uses
    \\  count by name over src, tool, test, agent/tool and build.zig, so a field or decl of the
    \\  same name elsewhere hides a dead one; a name some string holds is never reported
    \\  (reflection: @hasDecl(T, "dump_skip") reaches across files).
    \\  A gate step: counts per file ratchet against agent/tool/dead/allow.txt (decls kept on
    \\  purpose or walked by std.meta.declarations from another file)
    \\  --lower: writes the allow-list counts down to the hits left (never up)
    \\  --report: every hit, allowed or not, exit 0
    \\
;

const decl_roots = [_][]const u8{ "src", "tool" };
const use_roots = decl_roots ++ [_][]const u8{ "test", "agent/tool", "build.zig" };
const allow_path = "agent/tool/dead/allow.txt";
// zig itself calls these, never by name
const entry_points = [_][]const u8{ "main", "panic", "std_options", "build" };

pub const Use = enum { nowhere, own_file };

pub const Unused = struct { path: []const u8, line: usize, name: []const u8, use: Use };

pub fn main(init: std.process.Init) !void {
    run(init) catch |err| return shell.end(err, usage);
}

fn run(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    if (shell.asks_help(args)) return error.Help;
    if (args.len > 2) return error.Usage;
    const flag = if (args.len == 2) args[1] else "";
    const lower = std.mem.eql(u8, flag, "--lower");
    const report = std.mem.eql(u8, flag, "--report");
    if (args.len == 2 and !lower and !report) return error.Usage;

    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writerStreaming(io, &buffer);
    const out = &stdout.interface;
    defer out.flush() catch {};
    const found = try find(arena, try sources.read(io, arena, &use_roots));
    const hits = try arena.alloc(Ratchet.Hit, found.len);
    for (hits, found) |*hit, dead| {
        const what = switch (dead.use) {
            .nowhere => "used nowhere",
            .own_file => "only in its own file: drop the pub",
        };
        hit.* = .{
            .key = try std.fmt.allocPrint(arena, "{t} {s}", .{ dead.use, dead.path }),
            .text = try std.fmt.allocPrint(arena, "{s}:{d}: {s}: {s}", .{
                dead.path, dead.line, dead.name, what,
            }),
        };
        if (report) try out.print("{s}\n", .{hit.text});
    }
    if (report) return;
    const ratchet = try Ratchet.load(io, arena, allow_path, "dead.zig");
    const fails = try ratchet.check(arena, out, hits, lower);
    if (lower) try ratchet.write_lowered(io, arena, hits);
    if (fails != 0) return error.Failed;
}

/// the pub decls in the decl roots whose name no other file names
pub fn find(arena: std.mem.Allocator, all: []const sources.Source) ![]Unused {
    const Decl = struct {
        source: usize,
        offset: usize,
        name: []const u8,
        public: bool,
        own: u32 = 0,
    };
    var decls: std.ArrayList(Decl) = .empty;
    var total: std.StringHashMapUnmanaged(u32) = .empty;
    var local: std.StringHashMapUnmanaged(u32) = .empty;
    var reflected: std.StringHashMapUnmanaged(void) = .empty;
    for (all, 0..) |source, source_index| {
        local.clearRetainingCapacity();
        const first_decl = decls.items.len;
        const declares = in_roots(source.path, &decl_roots);
        var tokenizer = std.zig.Tokenizer.init(source.text);
        // at a statement's start, pub, inline or noinline, then fn, const or var: the next name
        // is a decl (a private one zig never reports unused: a hook without its pub)
        var at_start = true;
        var seen_pub = false;
        var naming = false;
        while (true) {
            const token = tokenizer.next();
            const tag = token.tag;
            if (tag == .eof) break;
            const text = source.text[token.loc.start..token.loc.end];
            if (tag == .string_literal and is_name(text[1 .. text.len - 1])) {
                try reflected.put(arena, text[1 .. text.len - 1], {});
            } else if (tag == .identifier) {
                const name = bare(text);
                if (naming and declares and !is_entry_point(name)) {
                    try decls.append(arena, .{
                        .source = source_index,
                        .offset = token.loc.start,
                        .name = name,
                        .public = seen_pub,
                    });
                } else try count(arena, &local, name);
                at_start, seen_pub, naming = .{ false, false, false };
            } else if (tag == .keyword_pub) {
                seen_pub = at_start;
            } else if (tag == .keyword_fn or tag == .keyword_const or tag == .keyword_var) {
                naming = at_start;
                at_start = false;
            } else if (tag != .keyword_inline and tag != .keyword_noinline) {
                at_start = tag == .semicolon or tag == .l_brace or tag == .r_brace or
                    tag == .doc_comment or tag == .container_doc_comment;
                seen_pub = false;
                naming = false;
            }
        }
        for (decls.items[first_decl..]) |*decl| decl.own = local.get(decl.name) orelse 0;
        var names = local.iterator();
        while (names.next()) |entry| {
            const sum = try total.getOrPut(arena, entry.key_ptr.*);
            const before = if (sum.found_existing) sum.value_ptr.* else 0;
            sum.value_ptr.* = before + entry.value_ptr.*;
        }
    }

    var found: std.ArrayList(Unused) = .empty;
    for (decls.items) |decl| {
        const uses = total.get(decl.name) orelse 0;
        if (uses > decl.own or reflected.contains(decl.name)) continue;
        if (!decl.public and uses > 0) continue;
        const source = all[decl.source];
        try found.append(arena, .{
            .path = source.path,
            .line = sources.line_of(source.text, decl.offset),
            .name = decl.name,
            .use = if (uses == 0) .nowhere else .own_file,
        });
    }
    return found.items;
}

fn count(
    arena: std.mem.Allocator,
    names: *std.StringHashMapUnmanaged(u32),
    name: []const u8,
) !void {
    const entry = try names.getOrPut(arena, name);
    entry.value_ptr.* = if (entry.found_existing) entry.value_ptr.* + 1 else 1;
}

fn is_name(text: []const u8) bool {
    if (text.len == 0 or std.ascii.isDigit(text[0])) return false;
    for (text) |char| if (!std.ascii.isAlphanumeric(char) and char != '_') return false;
    return true;
}

// an identifier without its @"" quoting
fn bare(text: []const u8) []const u8 {
    if (std.mem.startsWith(u8, text, "@\"")) return text[2 .. text.len - 1];
    return text;
}

fn is_entry_point(name: []const u8) bool {
    for (entry_points) |entry| if (std.mem.eql(u8, entry, name)) return true;
    return false;
}

fn in_roots(path: []const u8, roots: []const []const u8) bool {
    for (roots) |top| if (std.mem.startsWith(u8, path, top) and
        path.len > top.len and path[top.len] == '/') return true;
    return false;
}

test "dead: pub decls named nowhere or in their file alone, private ones nowhere; abi, strings" {
    var state: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer state.deinit();
    const found = try find(state.allocator(), &.{
        .{ .path = "src/a.zig", .text = "pub fn used() void {}\npub inline fn gone() void {}\n" ++
            "pub const mine = 1;\nfn twice() u8 { return mine; }\n" ++
            "pub export fn abi() void {}\npub fn main() void {}\npub const dump_skip = 1;\n" ++
            "const s = @hasDecl(@This(), \"dump_skip\");\n" },
        .{ .path = "test/b.zig", .text = "const a = @import(\"a.zig\");\n" ++
            "test { a.used(); }\npub fn helper() void {}\n" },
    });
    const t = std.testing;
    try t.expectEqual(4, found.len);
    try t.expectEqualStrings("gone", found[0].name);
    try t.expectEqual(Use.nowhere, found[0].use);
    try t.expectEqual(2, found[0].line);
    try t.expectEqualStrings("mine", found[1].name);
    try t.expectEqual(Use.own_file, found[1].use);
    // private decls nothing names: zig reports neither (a hook written without its pub)
    try t.expectEqualStrings("twice", found[2].name);
    try t.expectEqualStrings("s", found[3].name);
    try t.expectEqual(Use.nowhere, found[3].use);
}
