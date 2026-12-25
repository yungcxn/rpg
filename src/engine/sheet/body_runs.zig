//! bodies packed as runs of one colour, and a body unpacked into the texels of the two sheet images

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const bevel = @import("engine:sheet/bevel.zig");

const tile = layout.tile_px;
/// the widest and tallest body in tiles
pub const max_tiles = 5;

const row_texels = @divExact(@sizeOf(u64), @sizeOf(u32));
const low_texels = @divExact(tile, layout.material_px);

/// a body's runs start at a multiple of this in the store's bytes
pub const run_step = 2;
/// `step`: where its first run lies, in run steps; its box in tiles
pub const Body = packed struct(u32) {
    step: u26,
    w: u3,
    h: u3,

    pub fn first_run(body: Body) usize {
        return @as(usize, body.step) * run_step;
    }
};
/// most bytes the runs may take
pub const max_runs = run_step << @bitSizeOf(@FieldType(Body, "step"));
comptime {
    std.debug.assert(max_tiles <= std.math.maxInt(@FieldType(Body, "w")));
}

/// a run: a palette index and the px it covers less one, over the box row by row
const Run = packed struct(u8) { color: u4, more: u4 };
const longest = 1 << @bitSizeOf(@FieldType(Run, "more"));
comptime {
    // a run then ends in the tile row it starts in or the next one
    std.debug.assert(longest <= tile);
}

/// every body; a tile's row of px is a u64 of 4 bit palette indices, the leftmost lowest
pub const Kept = struct {
    bodies: []const Body = &.{},
    runs: []const u8 = &.{},
    hash: u64 = 0,

    /// the baked file linked beside the game as an object, `bytes` its head alone: embedded whole
    /// it would pass through every compile, twice into a debug binary (kb/perf.txt compile loop)
    pub fn linked(comptime bytes: *const [@sizeOf(Header)]u8) Kept {
        const head = std.mem.bytesToValue(Header, bytes);
        if (head.stamp != packing) @compileError("bodies packed another way than here");
        const File = extern struct {
            head: Header,
            bodies: [head.bodies]Body,
            runs: [head.runs]u8,
        };
        const file = @extern(*const File, .{ .name = symbol, .visibility = .hidden });
        return .{ .bodies = &file.bodies, .runs = &file.runs, .hash = head.hash };
    }

    /// body `id`'s px, its rows w tiles each
    pub fn rows(kept: Kept, id: usize, buffer: *Rows) []const u64 {
        const body = kept.bodies[id];
        const out = buffer[0 .. @as(usize, body.w) * body.h * tile];
        unpack(kept.runs[body.first_run()..], out);
        return out;
    }
};

/// the baked file (tool/bodies.zig): this, the bodies, their runs
pub const Header = extern struct {
    /// of the packing: a file of another one is refused
    stamp: u64,
    /// of the content: a reload tells new bodies by it
    hash: u64,
    bodies: u32,
    runs: u32,

    pub fn of(bodies: []const Body, runs: []const u8) Header {
        var hasher = std.hash.Wyhash.init(0);
        hasher.update(std.mem.sliceAsBytes(bodies));
        hasher.update(runs);
        return .{
            .stamp = packing,
            .hash = hasher.final(),
            .bodies = @intCast(bodies.len),
            .runs = @intCast(runs.len),
        };
    }
};

const packing = blk: {
    @setEvalBranchQuota(10_000);
    var hasher = std.hash.Fnv1a_64.init();
    hasher.update(&.{run_step});
    for ([_]type{ Body, Run, Header }) |T| {
        const info = @typeInfo(T).@"struct";
        for (info.field_names, info.field_types) |name, Field| {
            hasher.update(name ++ @typeName(Field));
        }
    }
    break :blk hasher.final();
};

/// the baked file's name in its object: one packed another way does not link
pub const symbol = std.fmt.comptimePrint("body_store_{x}", .{packing});

/// room for the biggest body
pub const Rows = [max_tiles * max_tiles * tile]u64;

/// appends the runs of a body's palette indices
pub fn pack(gpa: std.mem.Allocator, runs: *std.ArrayList(u8), px: []const u8) !void {
    var from: usize = 0;
    while (from < px.len) {
        var to = from + 1;
        while (to < px.len and to - from < longest and px[to] == px[from]) to += 1;
        const run: Run = .{ .color = @intCast(px[from]), .more = @intCast(to - from - 1) };
        try runs.append(gpa, @bitCast(run));
        from = to;
    }
}

fn unpack(runs: []const u8, out: []u64) void {
    const every_px = std.math.maxInt(u64) / std.math.maxInt(u4);
    var row: u64 = 0;
    var filled: usize = 0;
    var done: usize = 0;
    for (runs) |byte| {
        const run: Run = @bitCast(byte);
        const px = @as(usize, run.more) + 1;
        const color = @as(u64, run.color) * every_px;
        // the px past the run are written over by the next ones: `row` keeps what is filled
        row = row & low_px(filled) | color << shift_of(filled);
        filled += px;
        if (filled < tile) continue;
        filled -= tile;
        out[done] = row;
        done += 1;
        if (done == out.len) return;
        row = color;
    }
    unreachable;
}

fn shift_of(px: usize) u6 {
    return @intCast(px * layout.color_bits);
}

fn low_px(px: usize) u64 {
    return (@as(u64, 1) << shift_of(px)) - 1;
}

/// writes a body of `w` x `h` tiles as the sheet's texels, its bevel as the material's, both tight
pub fn texels(rows: []const u64, w: usize, h: usize, colors: []u32, material: []u32) void {
    for (0..h) |ty| for (0..w) |tx| {
        const first = ty * tile * w + tx;
        var ink: [tile]u16 = undefined;
        for (&ink, 0..) |*inks, y| {
            const row = rows[first + y * w];
            colors[(first + y * w) * row_texels ..][0..row_texels].* = @bitCast(row);
            inks.* = inked(row);
        }
        const low = bevel.of(ink);
        for (low, 0..) |row, y| {
            const wide: @Vector(tile, u16) = @as(@Vector(tile, u8), row);
            material[(first + y * w) * low_texels ..][0..low_texels].* = @bitCast(wide);
        }
    };
}

fn inked(row: u64) u16 {
    const px: @Vector(tile, u4) = @bitCast(row);
    return @bitCast(px != @as(@Vector(tile, u4), @splat(0)));
}

test "bodies of every box come back px for px, in runs longer than one byte holds and in ones" {
    const t = std.testing;
    var rng: std.Random.DefaultPrng = .init(7);
    const random = rng.random();
    for (1..max_tiles + 1) |w| for (1..max_tiles + 1) |h| for ([_]u8{ 1, 3, 40 }) |mean| {
        var px: [max_tiles * max_tiles * tile * tile]u8 = undefined;
        const body = px[0 .. w * h * tile * tile];
        var color: u8 = 0;
        for (body) |*p| {
            if (random.uintLessThan(u8, mean) == 0) color = random.uintLessThan(u8, 16);
            p.* = color;
        }
        var runs: std.ArrayList(u8) = .empty;
        defer runs.deinit(t.allocator);
        try runs.appendSlice(t.allocator, &.{ 9, 9 });
        try pack(t.allocator, &runs, body);
        const bodies = [_]Body{.{ .step = 1, .w = @intCast(w), .h = @intCast(h) }};
        const kept: Kept = .{ .bodies = &bodies, .runs = runs.items };
        var buffer: Rows = undefined;
        const rows = kept.rows(0, &buffer);
        for (body, 0..) |p, i| {
            try t.expectEqual(p, rows[i / tile] >> shift_of(i % tile) & 15);
        }
    };
}
