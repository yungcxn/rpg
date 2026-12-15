//! dupes: token runs repeated in the code (copy and paste), the most tokens saved first

const std = @import("std");
const shell = @import("shell.zig");
const sources = @import("sources.zig");

const usage =
    \\usage: zig run agent/tool/dupes.zig [-- --min N] [--count N] [--top N] [--tests] [--all]
    \\  runs of at least --min tokens (50) found --count times (2) or more in src and tool, the
    \\  most tokens saved first (--top 30); names and literals match exactly, comments skip
    \\  --tests: test blocks and test files too; --all: test/ and agent/tool too
    \\
;

const roots = [_][]const u8{ "src", "tool" };
const all_roots = roots ++ [_][]const u8{ "test", "agent/tool" };
// a file's end and a cut test block: no run crosses it
const boundary = std.math.maxInt(u32);
const hash_base: u64 = 0x100000001b3;
// a run of fewer distinct tokens than its length over this is a table, not code
const table_ratio = 5;

const Token = struct { id: u32, source: u32, start: u32, end: u32 };
const cut: Token = .{ .id = boundary, .source = 0, .start = 0, .end = 0 };

pub const Options = struct { min: u32 = 50, count: u32 = 2, tests: bool = false };

/// a run's place: its source and byte range
pub const Spot = struct { source: u32, start: u32, end: u32 };

pub const Repeat = struct { tokens: u32, spots: []const Spot };

pub fn main(init: std.process.Init) !void {
    run(init) catch |err| return shell.end(err, usage);
}

fn run(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    if (shell.asks_help(args)) return error.Help;
    var options: Options = .{};
    var top: usize = 30;
    var every_root = false;
    var at: usize = 1;
    while (at < args.len) : (at += 1) {
        const arg = args[at];
        if (std.mem.eql(u8, arg, "--tests")) {
            options.tests = true;
        } else if (std.mem.eql(u8, arg, "--all")) {
            every_root = true;
        } else {
            at += 1;
            if (at == args.len) return error.Usage;
            const value = std.fmt.parseInt(u32, args[at], 10) catch return error.Usage;
            if (std.mem.eql(u8, arg, "--min")) {
                options.min = @max(value, 2);
            } else if (std.mem.eql(u8, arg, "--count")) {
                options.count = @max(value, 2);
            } else if (std.mem.eql(u8, arg, "--top")) {
                top = value;
            } else return error.Usage;
        }
    }

    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writerStreaming(io, &buffer);
    const out = &stdout.interface;
    const all = try sources.read(io, arena, if (every_root) &all_roots else &roots);
    const repeats = try find(arena, all, options);
    var saved: usize = 0;
    for (repeats) |repeat| saved += repeat.tokens * (repeat.spots.len - 1);
    for (repeats[0..@min(top, repeats.len)]) |repeat| {
        try out.print("{d} tokens x{d}:", .{ repeat.tokens, repeat.spots.len });
        for (repeat.spots) |spot| {
            const text = all[spot.source].text;
            try out.print(" {s}:{d}-{d}", .{
                all[spot.source].path,
                sources.line_of(text, spot.start),
                sources.line_of(text, spot.end),
            });
        }
        try out.writeByte('\n');
    }
    try out.print("dupes: {d} runs, {d} tokens repeated\n", .{ repeats.len, saved });
    try out.flush();
}

const Window = struct { hash: u64, at: u32 };

/// the repeated runs, each as long as all its spots agree, the most tokens saved first
pub fn find(arena: std.mem.Allocator, all: []const sources.Source, options: Options) ![]Repeat {
    var tokens: std.MultiArrayList(Token) = .empty;
    var ids: std.StringHashMapUnmanaged(u32) = .empty;
    for (all, 0..) |source, source_index| {
        if (!options.tests and sources.is_test_file(source.path)) continue;
        var tokenizer = std.zig.Tokenizer.init(source.text);
        var depth: usize = 0;
        var in_test = false;
        while (true) {
            const token = tokenizer.next();
            if (token.tag == .eof) break;
            if (token.tag == .doc_comment or token.tag == .container_doc_comment) continue;
            if (token.tag == .l_brace) depth += 1;
            if (token.tag == .r_brace) depth -|= 1;
            if (!options.tests and token.tag == .keyword_test and depth == 0) in_test = true;
            if (in_test) {
                if (token.tag == .r_brace and depth == 0) {
                    in_test = false;
                    try tokens.append(arena, cut);
                }
                continue;
            }
            const text = source.text[token.loc.start..token.loc.end];
            const entry = try ids.getOrPut(arena, text);
            if (!entry.found_existing) entry.value_ptr.* = @intCast(ids.count() - 1);
            try tokens.append(arena, .{
                .id = entry.value_ptr.*,
                .source = @intCast(source_index),
                .start = @intCast(token.loc.start),
                .end = @intCast(token.loc.end),
            });
        }
        try tokens.append(arena, cut);
    }
    const id = tokens.items(.id);
    const width = options.min;

    // every window of width tokens inside one run, by a rolling hash, sorted to group equals
    var windows: std.ArrayList(Window) = .empty;
    var oldest_weight: u64 = 1;
    for (1..width) |_| oldest_weight *%= hash_base;
    var hash: u64 = 0;
    var valid: u32 = 0;
    for (id, 0..) |token, i| {
        if (token == boundary) {
            hash = 0;
            valid = 0;
            continue;
        }
        if (valid >= width) hash -%= @as(u64, id[i - width]) *% oldest_weight;
        hash = hash *% hash_base +% token;
        valid += 1;
        if (valid < width) continue;
        try windows.append(arena, .{ .hash = hash, .at = @intCast(i + 1 - width) });
    }
    std.mem.sort(Window, windows.items, {}, by_hash);

    var repeats: std.ArrayList(Repeat) = .empty;
    var group: std.ArrayList(u32) = .empty;
    var first: usize = 0;
    while (first < windows.items.len) {
        var last = first + 1;
        while (last < windows.items.len and windows.items[last].hash == windows.items[first].hash)
            last += 1;
        defer first = last;
        if (last - first < options.count) continue;

        // equal windows that do not overlap (a hash collision or a self repeat drops out)
        group.clearRetainingCapacity();
        const lead = id[windows.items[first].at..][0..width];
        for (windows.items[first..last]) |window| {
            if (!std.mem.eql(u32, id[window.at..][0..width], lead)) continue;
            if (group.items.len > 0 and window.at < group.items[group.items.len - 1] + width)
                continue;
            try group.append(arena, window.at);
        }
        if (group.items.len < options.count) continue;
        if (agree(id, group.items, -1)) continue;

        // a run ends where the next spot starts (a self repeat would run on into it)
        var gap: u32 = std.math.maxInt(u32);
        for (group.items[1..], group.items[0 .. group.items.len - 1]) |at, before|
            gap = @min(gap, at - before);
        var length = width;
        while (length < gap and agree(id, group.items, length)) length += 1;
        if (is_table(arena, id[group.items[0]..][0..length])) continue;
        const spots = try arena.alloc(Spot, group.items.len);
        for (spots, group.items) |*spot, at| spot.* = .{
            .source = tokens.items(.source)[at],
            .start = tokens.items(.start)[at],
            .end = tokens.items(.end)[at + length - 1],
        };
        try repeats.append(arena, .{ .tokens = length, .spots = spots });
    }
    std.mem.sort(Repeat, repeats.items, {}, by_saving);
    return repeats.items;
}

// the token at offset from every spot is one and the same, inside the code
fn agree(id: []const u32, group: []const u32, offset: i64) bool {
    const lead = @as(i64, group[0]) + offset;
    if (lead < 0 or lead >= id.len or id[@intCast(lead)] == boundary) return false;
    for (group[1..]) |at| {
        const spot = @as(i64, at) + offset;
        if (spot < 0 or spot >= id.len or id[@intCast(spot)] != id[@intCast(lead)]) return false;
    }
    return true;
}

fn is_table(arena: std.mem.Allocator, run_ids: []const u32) bool {
    const sorted = arena.dupe(u32, run_ids) catch return false;
    std.mem.sort(u32, sorted, {}, std.sort.asc(u32));
    var distinct: usize = 1;
    for (sorted[1..], sorted[0 .. sorted.len - 1]) |now, before|
        distinct += @intFromBool(now != before);
    return distinct * table_ratio < sorted.len;
}

fn by_hash(_: void, a: Window, b: Window) bool {
    return a.hash < b.hash or (a.hash == b.hash and a.at < b.at);
}

fn by_saving(_: void, a: Repeat, b: Repeat) bool {
    return a.tokens * (a.spots.len - 1) > b.tokens * (b.spots.len - 1);
}

test "dupes: a copied body is one run as long as both agree; tests and files cut runs" {
    var state: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer state.deinit();
    const body = "{ const x = a + b * c; if (x > limit) return x - limit; return x; }\n";
    const found = try find(state.allocator(), &.{
        .{ .path = "src/a.zig", .text = "fn one(a: u8, b: u8, c: u8) u8 " ++ body ++
            "test \"t\" { _ = one " ++ body ++ "}\n" },
        .{ .path = "src/b.zig", .text = "fn two(a: u8, b: u8, c: u8) u8 " ++ body },
        .{ .path = "src/test_c.zig", .text = "fn three(a: u8, b: u8, c: u8) u8 " ++ body },
    }, .{ .min = 8 });
    const t = std.testing;
    try t.expectEqual(1, found.len);
    try t.expectEqual(2, found[0].spots.len);
    // the names differ: from the parameters' ( through the body's closing brace
    try t.expectEqual(39, found[0].tokens);
    try t.expectEqual(1, found[0].spots[1].source);
}
