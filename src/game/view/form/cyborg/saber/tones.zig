//! a light brought down to the sprites it may cost: its tones run together, its shape and edge stay

const std = @import("std");
const palette = @import("palette");
const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");
const base_run = @import("../../../../art/base/run.zig");
const Layer = @import("../../../fight/Layer.zig");
const Purse = @import("../Purse.zig");

const runs_most = 2048;
const nothing = 0;

const Run = struct { row: u16, from: u16, long: u16, color: u5 };

/// as Purse.pay for what `edge` is laid round: a tone too short for a sprite of its own takes the
/// longer one's beside it, so where a horn thins out it is fill to the end
pub fn pay(purse: *Purse, key: f32, most: usize, edge: palette.Color) void {
    const layer = purse.layer;
    var all: [runs_most]Run = undefined;
    const n = listed(layer, &all) orelse return purse.pay(key, most, .{});
    const own = @backingInt(edge);
    const left = joined(all[0..n], @min(purse.left, most), own);
    // no tone left to give: it is worth more than its share
    var out: Out = .{ .purse = purse, .key = key };
    out.laid(all[0..left], own);
    layer.begin(.{ @floatFromInt(layer.corner[0]), @floatFromInt(layer.corner[1]) });
}

const Out = struct {
    purse: *Purse,
    key: f32,

    // the edges of a row are one line under its fill: a sprite, not one on either side of a horn
    fn laid(out: *Out, all: []const Run, edge: u5) void {
        var at: usize = 0;
        while (at < all.len) {
            const end = at + section(all[at..]);
            defer at = @max(end, at + 1);
            const whole = all[at..end];
            const under = saved(whole, edge) > 0;
            if (under) out.run(.{
                .row = whole[0].row,
                .from = whole[0].from,
                .long = length(whole),
                .color = edge,
            });
            for (whole) |one| if (!under or one.color != edge) out.run(one);
        }
    }

    fn run(out: *Out, one: Run) void {
        const purse = out.purse;
        var done: usize = 0;
        while (done < one.long) : (done += base_run.lengths) {
            if (purse.left == 0) return;
            const long = @min(base_run.lengths, one.long - done);
            const shown = purse.layer.sprite(one.from + done, one.row, long, one.color);
            purse.sorted.add_keyed(shown, out.key);
            purse.left -= 1;
        }
    }
};

// the runs from the first on with nothing empty between them, 0: it is empty itself
fn section(all: []const Run) usize {
    for (all, 0..) |run, at| {
        if (run.color == nothing or run.row != all[0].row) return at;
    }
    return all.len;
}

fn length(whole: []const Run) u16 {
    const last = whole[whole.len - 1];
    return last.from + last.long - whole[0].from;
}

// the sprites one line under a section takes less than its edges by themselves
fn saved(whole: []const Run, edge: u5) usize {
    if (whole.len < 2) return 0;
    var edges: usize = 0;
    for (whole) |run| if (run.color == edge) {
        edges += cost(run.long);
    };
    return edges -| cost(length(whole));
}

fn total_of(all: []const Run, edge: u5) usize {
    var total: usize = 0;
    var at: usize = 0;
    while (at < all.len) {
        const end = at + section(all[at..]);
        for (all[at..end]) |run| total += cost(run.long);
        total -= if (end > at) saved(all[at..end], edge) else 0;
        at = @max(end, at + 1);
    }
    return total;
}

fn cost(long: usize) usize {
    return (long + base_run.lengths - 1) / base_run.lengths;
}

// null: more than there is room for
fn listed(layer: *const Layer, all: *[runs_most]Run) ?usize {
    var n: usize = 0;
    for (&layer.px, &layer.spans, 0..) |*line, span, row| {
        if (span.from > span.to) continue;
        var x: usize = span.from;
        while (x <= span.to) {
            const from = x;
            while (x <= span.to and line[x] == line[from]) x += 1;
            if (n == all.len) return null;
            all[n] = .{
                .row = @intCast(row),
                .from = @intCast(from),
                .long = @intCast(x - from),
                .color = line[from],
            };
            n += 1;
        }
    }
    return n;
}

const widest = 8;

/// how long each tone's runs are from row to row, by the part of the row they lie in: a rim a px
/// wider in one row than in the next goes in both or in none
const Widths = struct {
    // a light is far smaller than this on every side: what lies a round farther shares a place
    of: [rows]@Vector(tones * parts, u8),
    // the longest of the rows about it
    about: [rows]@Vector(tones * parts, u8),

    const rows = 256;
    const tones = 16;
    const parts = 8;
    const part_px = 32;
    const rows_about = 6;

    fn of_runs(widths: *Widths, all: []const Run) void {
        const first: usize = all[0].row;
        const last: usize = all[all.len - 1].row;
        for (first -| rows_about..last + rows_about + 1) |row| widths.of[row % rows] = @splat(0);
        for (all) |run| widths.note(run);
        for (first..last + 1) |row| {
            var longest = widths.of[row % rows];
            for (row -| rows_about..row + rows_about + 1) |beside| {
                longest = @max(longest, widths.of[beside % rows]);
            }
            widths.about[row % rows] = longest;
        }
    }

    fn place(run: Run, part: usize) usize {
        return @as(usize, run.color % tones) * parts + part % parts;
    }

    fn note(widths: *Widths, run: Run) void {
        const middle: usize = run.from + run.long / 2;
        const part = middle / part_px;
        const long: u8 = @intCast(@min(run.long, 255));
        const row: *[tones * parts]u8 = @ptrCast(&widths.of[run.row % rows]);
        // near its border it counts in the next part too
        const beside = if (middle % part_px < part_px / 2) part -| 1 else part + 1;
        for ([_]usize{ place(run, part), place(run, beside) }) |at| row[at] = @max(row[at], long);
    }

    fn near(widths: *const Widths, run: Run) usize {
        const row: *const [tones * parts]u8 = @ptrCast(&widths.about[run.row % rows]);
        return @max(run.long, row[place(run, (run.from + run.long / 2) / part_px)]);
    }
};

// the runs that are left
fn joined(all: []Run, room: usize, edge: u5) usize {
    var total = total_of(all, edge);
    var n = all.len;
    if (total <= room) return n;
    var widths: Widths = undefined;
    widths.of_runs(all);
    // each one gone saves two sprites at most: what can not be enough is not tried by itself
    var gone: [widest + 1]usize = @splat(0);
    for (all) |run| {
        const near = widths.near(run);
        const own = run.color != nothing and run.color != edge;
        if (own and near <= widest) gone[near] += 1;
    }
    var saves: usize = 0;
    for (1..widest + 1) |wide| {
        saves += 2 * gone[wide];
        if (saves < total -| room and wide < widest) continue;
        if (total <= room) return n;
        var kept: usize = 0;
        for (0..n) |at| {
            var run = all[at];
            const own = run.color != nothing and run.color != edge;
            const before = if (kept > 0) fill_of(all[kept - 1], run, edge) else 0;
            const after = if (at + 1 < n) fill_of(all[at + 1], run, edge) else 0;
            // two of a tone have met
            const met = own and before > 0 and all[kept - 1].color == run.color;
            const thin = own and run.long <= wide and @max(before, after) > 0;
            const short = thin and widths.near(run) <= wide;
            if (met or (short and before >= after)) {
                total -= joins(&all[kept - 1], run);
                continue;
            }
            if (short) run.color = all[at + 1].color;
            all[kept] = run;
            kept += 1;
        }
        n = kept;
    }
    return n;
}

// px of the fill `beside` is, 0: another row's, the edge or nothing
fn fill_of(beside: Run, run: Run, edge: u5) usize {
    if (beside.row != run.row or beside.color == nothing or beside.color == edge) return 0;
    return beside.long;
}

// the sprites it saves
fn joins(to: *Run, run: Run) usize {
    const apart = cost(to.long) + cost(run.long);
    to.long += run.long;
    return apart - cost(to.long);
}

test "tones: past its room a horn keeps its fill to the tip and its edge, only tones go" {
    const t = std.testing;
    var layer: Layer = .{};
    var buffers: Sorted.Buffers(1024, 0) = .{};
    var sorted = buffers.sorted();
    layer.begin(.{ 0, 0 });
    const pen = layer.pen();
    // three horns side by side, each thinner row by row: edge, three tones, edge
    for (0..36) |row| for (0..3) |horn| {
        var x: usize = 20 + horn * 14;
        const y: f64 = @floatFromInt(row + 10);
        pen.put(@floatFromInt(x), y, .ink);
        for ([_]palette.Color{ .snow, .lime, .navy }, 0..) |color, tone| {
            for (0..(39 - row) / (4 + 3 * tone)) |_| {
                x += 1;
                pen.put(@floatFromInt(x), y, color);
            }
        }
        pen.put(@floatFromInt(x + 1), y, .ink);
    };
    const was = layer.px;
    for ([_]usize{ 900, 250 }) |room| {
        layer.px = was;
        for (layer.spans[10..46]) |*span| span.* = .{ .from = 20, .to = 80 };
        sorted.n = 0;
        var purse: Purse = .{ .sorted = &sorted, .layer = &layer, .left = 1000 };
        pay(&purse, 7, room, .ink);
        try t.expect(sorted.n <= room and sorted.n == 1000 - purse.left);
        // as the sprites lie over one another
        var shown: [46][80]u4 = @splat(@splat(0));
        for (sorted.items[0..sorted.n]) |item| {
            const cell: layout.Cell = @bitCast(item.s.cell);
            const size: layout.Size = @bitCast(item.s.size);
            const row: usize = @intFromFloat(item.s.y + base_run.row);
            const from: usize = @intFromFloat(item.s.x);
            @memset(shown[row][from..][0 .. cell.tx - base_run.tx + 1], size.tint);
        }
        var changed: usize = 0;
        for (10..46) |y| for (was[y][20..80], shown[y][20..80]) |before, after| {
            try t.expectEqual(before == 0, after == 0);
            try t.expectEqual(before == 1, after == 1);
            changed += @intFromBool(before != after);
        };
        try t.expect((changed > 20) == (room == 250));
    }
}

test "tones: a rim a px wider in every other row stays or goes as one, it is no comb" {
    const t = std.testing;
    var layer: Layer = .{};
    var buffers: Sorted.Buffers(1024, 0) = .{};
    layer.begin(.{ 0, 0 });
    const pen = layer.pen();
    for (0..60) |row| {
        const rim = 1 + row / 12 + row % 2;
        for (20..50) |x| {
            const color: palette.Color = if (x < 20 + rim) .snow else .lime;
            pen.put(@floatFromInt(x), @floatFromInt(row + 10), color);
        }
    }
    const was = layer.px;
    var parted: usize = 0;
    for ([_]usize{ 170, 160, 150, 140, 130, 120 }) |room| {
        layer.px = was;
        for (layer.spans[10..70]) |*span| span.* = .{ .from = 20, .to = 49 };
        var sorted = buffers.sorted();
        var purse: Purse = .{ .sorted = &sorted, .layer = &layer, .left = 1000 };
        pay(&purse, 7, room, .ink);
        var rimmed: [71]bool = @splat(false);
        for (sorted.items[0..sorted.n]) |item| {
            const size: layout.Size = @bitCast(item.s.size);
            if (size.tint != @backingInt(palette.Color.snow)) continue;
            rimmed[@as(usize, @intFromFloat(item.s.y + base_run.row))] = true;
        }
        var turns: usize = 0;
        for (rimmed[0..70], rimmed[1..]) |one, next| turns += @intFromBool(one != next);
        try t.expect(turns <= 2);
        parted += @intFromBool(turns == 2 and !rimmed[10]);
    }
    try t.expect(parted > 0);
}
