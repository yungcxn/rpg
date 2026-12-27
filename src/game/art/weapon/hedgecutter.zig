//! the Hedgecutter by rule: billhook, wire slasher, saw back, their edge as bright as it is whetted

// ported from agent/workfiles/art/weapons/hedgecutter.py steel, the look the user picked: along
// from the hand to the tip, across, the cutting side positive
const std = @import("std");
const cyborg_ink = @import("../form/cyborg/ink.zig");
const trig = @import("engine:trig.zig");
const Color = @import("palette").Color;
const Cutout = @import("Cutout.zig");
const grain = @import("../base/grain.zig");

const outlines = [3][]const [2]f64{
    &.{
        .{ 5, -2.2 }, .{ 13, -3.6 },  .{ 18.5, -3 },  .{ 21, 0.5 }, .{ 20.6, 5 },
        .{ 17.6, 8 }, .{ 17.4, 4.4 }, .{ 14.6, 2.6 }, .{ 10, 3 },   .{ 5, 2 },
    },
    &.{
        .{ 8, -1.4 }, .{ 22, -2.2 }, .{ 23, -6 },  .{ 25.5, -2 }, .{ 29, -0.4 },
        .{ 29.6, 4 }, .{ 27, 6.4 },  .{ 26.6, 3 }, .{ 24, 2.2 },  .{ 8, 2 },
    },
    &.{
        .{ 7, -3 },     .{ 12, -5 },  .{ 27, -5.6 }, .{ 32.5, -3.4 },
        .{ 34.4, 2 },   .{ 32.6, 8 }, .{ 28.6, 11 }, .{ 28.8, 6.4 },
        .{ 25.6, 4.4 }, .{ 16, 5 },   .{ 7, 3 },
    },
};
const edges = [3][]const [2]f64{
    &.{ .{ 5, 2.2 }, .{ 10, 3 }, .{ 14.6, 2.8 }, .{ 17.2, 4.6 }, .{ 17.6, 8 } },
    &.{ .{ 8, 2 }, .{ 24, 2.2 }, .{ 26.8, 3.4 }, .{ 27, 6.4 } },
    &.{ .{ 7, 3 }, .{ 16, 5 }, .{ 25.6, 4.4 }, .{ 28.8, 6.4 }, .{ 28.6, 11 } },
};
const edge_wide = [3]f64{ 1.3, 1.2, 1.9 };
const dull_edge = [3][3]Color{
    .{ .rust, .wine, .rust },
    .{ .rust, .navy, .rust },
    .{ .wine, .rust, .wine },
};
const grip_long = [3]f64{ 6, 9, 9 };
const grip_wide = [3]f64{ 1.2, 1, 1.5 };
// what a rule can color at all, the edge to either side
const boxes = [3]Cutout.Box{
    .{ .from = -6, .to = 21, .across = 8 },
    .{ .from = -9, .to = 29.6, .across = 6.4 },
    .{ .from = -9, .to = 34.4, .across = 11 },
};

/// px from the hand to the tip
pub const reach = [3]f64{ 20, 28, 33 };

pub const Seen = struct {
    level: u2,
    degrees: f64,
    /// how far from the hilt the edge is whetted, 0 to 1
    bright: f64 = 0,
    /// the edge looks the other way round
    turned: bool = false,
    /// raised before or behind his head: the loose wire falls to the lower side, never over it
    hangs: bool = false,
    /// its own clock, a step every 4 ticks: the thong swings, the wire springs, the bramble grows
    beat: f64 = 0,
};

pub fn draw(out: *Cutout, seen: Seen) void {
    const turn: Cutout.Turn = .of(seen.degrees);
    var hung: Cutout = undefined;
    hung.begin();
    switch (seen.level) {
        0 => thong(&hung, turn, seen.beat),
        1 => wire(&hung, turn, seen),
        else => bramble(&hung, turn, seen),
    }
    hung.outline();
    var steel: Cutout = undefined;
    steel.begin();
    steel.shape(turn, boxes[seen.level], Steel{ .seen = seen });
    steel.outline();
    // the thong hangs behind the steel, wire and bramble grow round it
    const behind, const before = if (seen.level == 0) .{ &hung, &steel } else .{ &steel, &hung };
    out.lay(behind);
    out.lay(before);
}

const Steel = struct {
    seen: Seen,

    pub fn color(self: Steel, along: f64, straight: f64) Color {
        const level = self.seen.level;
        const across = if (self.seen.turned) -straight else straight;
        if (inside(outlines[level], .{ along, across })) return self.blade(along, across);
        if (level == 2 and saw_tooth(along, across)) {
            return if ((along - 9) / 22 < self.seen.bright) .snow else .rust;
        }
        const heel = outlines[level][0][0] + 1;
        if (along < -grip_long[level] or along >= heel) return .clear;
        if (@abs(across) >= grip_wide[level]) return .clear;
        const at: i32 = @trunc(along);
        if (level == 0 and (along > 4.4 or at == -5)) return .sand;
        const wound = switch (level) {
            0 => @rem(at, 3) == 0,
            1 => cyborg_ink.wrap(@floor(along), 4) == 0,
            else => false,
        };
        if (wound) return if (level == 0) .wine else .navy;
        const lit_side = switch (level) {
            0 => true,
            1 => across < 0,
            else => across <= 0,
        };
        return if (lit_side) .rust else .wine;
    }

    fn blade(self: Steel, along: f64, across: f64) Color {
        const level = self.seen.level;
        const bright = self.seen.bright;
        const off, const share = nearest(edges[level], .{ along, across });
        const whetted = share < bright;
        const whetted_wide: f64 = if (whetted) 0.5 else 0;
        const at: i32 = @trunc(along);
        const beside: i32 = @trunc(across);
        if (off < edge_wide[level] + whetted_wide) {
            return if (whetted) .snow else dull_edge[level][@intCast(@mod(at, 3))];
        }
        if (level == 0) {
            if (across < -1.6 or grain.at(at, beside, 3) < 0.2) return .rust;
            return if (off < 2.4 and whetted) .sand else .orange;
        }
        if (level == 1) {
            const seam = (at == 13 or at == 18) and across > -0.5;
            if (across < -1 or seam) return .navy;
            return if (off < 2.3) .sky else .blue;
        }
        if (across < -2.8 and (along - 9) / 22 < bright) return if (across < -3.6) .snow else .sky;
        if (across < -3.4) return .wine;
        const groove = across > -1.4 and across < -0.2 and along > 11 and along < 27;
        if (groove and @mod(at, 8) != 3) return .ink;
        return if (grain.at(at, beside, 8) < 0.12) .wine else .navy;
    }
};

fn saw_tooth(along: f64, across: f64) bool {
    if (along <= 9 or along >= 31 or across >= -3) return false;
    return -5 - (3.4 - cyborg_ink.wrap(along - 9, 4) * 1.15) < across;
}

fn thong(out: *Cutout, turn: Cutout.Turn, beat: f64) void {
    const from = turn.at(-6, 0);
    for (0..5) |i| {
        const down: f64 = @floatFromInt(i);
        const aside: i32 = @intFromFloat(@round(trig.sin(beat * 0.5 + down * 0.5) * down * 0.5));
        const at = [2]i32{ from[0] + aside, from[1] + @as(i32, @intCast(i)) };
        out.set(at, if (i > 2) .red else .wine);
    }
}

fn wire(out: *Cutout, turn: Cutout.Turn, seen: Seen) void {
    const way: f64 = if (seen.turned) -1 else 1;
    for (0..2) |coil| for (0..7) |i| {
        const across = @as(f64, @floatFromInt(i)) - 3;
        const along = 10 + @as(f64, @floatFromInt(coil)) * 4 + across * 0.35;
        out.set(turn.at(along, across * way), if (across < 0) .snow else .sky);
    };
    const spring = 1 + 0.35 * trig.sin(seen.beat * 0.8);
    const lower: f64 = if (trig.cos(std.math.degreesToRadians(seen.degrees)) > 0) -1 else 1;
    const side = if (seen.hangs) lower else way;
    for (0..26) |i| {
        const step: f64 = @floatFromInt(i);
        const out_by = step * 0.24;
        const along = 9 - out_by * 1.1 + 2.2 * trig.cos(step * 0.52) * spring;
        const across = -4 - out_by * 0.9 * spring + 2.2 * trig.sin(step * 0.52);
        out.set(turn.at(along, across * side), if (i % 6 == 0) .snow else .sky);
    }
}

fn bramble(out: *Cutout, turn: Cutout.Turn, seen: Seen) void {
    const way: f64 = if (seen.turned) -1 else 1;
    const grown: u32 = @intFromFloat(12 + @round(10 * (0.5 - 0.5 * trig.cos(seen.beat * 0.16))));
    for (0..grown) |i| {
        const step: f64 = @floatFromInt(i);
        const along = step - 6;
        const across = 2.6 * trig.sin(step * 0.62);
        out.set(turn.at(along, across * way), .green);
        out.set(turn.at(along, (across + 1) * way), .lime);
        if (i % 6 != 3) continue;
        const outward: f64 = if (across > 0) 1 else -1;
        for ([_][2]f64{ .{ 0, 2 }, .{ 1, 2 }, .{ 1, 3 }, .{ 2, 3 } }) |leaf| {
            const at = turn.at(along + leaf[0], (across + outward * leaf[1]) * way);
            out.set(at, if (leaf[0] == 0) .lime else .green);
        }
    }
    const last: f64 = @floatFromInt(grown);
    const along = last - 6;
    const across = 2.6 * trig.sin(last * 0.62);
    for ([_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |petal| {
        out.set(turn.at(along + petal[0], (across + petal[1]) * way), .snow);
    }
    out.set(turn.at(along, across * way), .sand);
}

pub fn inside(outline: []const [2]f64, at: [2]f64) bool {
    var within = false;
    var before = outline[outline.len - 1];
    for (outline) |corner| {
        if ((corner[1] > at[1]) != (before[1] > at[1])) {
            const share = (at[1] - corner[1]) / (before[1] - corner[1]);
            if (at[0] < (before[0] - corner[0]) * share + corner[0]) within = !within;
        }
        before = corner;
    }
    return within;
}

// px to the nearest piece of a line of points, and the share of it that lies before that place
fn nearest(line: []const [2]f64, at: [2]f64) struct { f64, f64 } {
    // squared until the nearest is known
    var best: f64 = 99 * 99;
    var share: f64 = 0;
    for (line[0 .. line.len - 1], line[1..], 0..) |from, to, i| {
        const way = [2]f64{ to[0] - from[0], to[1] - from[1] };
        const off = [2]f64{ at[0] - from[0], at[1] - from[1] };
        const long = way[0] * way[0] + way[1] * way[1];
        const along = std.math.clamp((off[0] * way[0] + off[1] * way[1]) / long, 0, 1);
        const aside = [2]f64{ off[0] - along * way[0], off[1] - along * way[1] };
        const far = aside[0] * aside[0] + aside[1] * aside[1];
        if (far >= best) continue;
        best = far;
        share = (@as(f64, @floatFromInt(i)) + along) / @as(f64, @floatFromInt(line.len - 1));
    }
    return .{ @sqrt(best), share };
}

test "whetted from hilt to tip: a dull edge shows no snow, a bright one a line of it" {
    for (0..2) |level| {
        var before: usize = 0;
        for ([_]f64{ 0, 0.34, 0.67, 1.01 }) |bright| {
            const steel: Steel = .{
                .seen = .{ .level = @intCast(level), .degrees = 0, .bright = bright },
            };
            var cutout: Cutout = .{};
            cutout.shape(.of(0), boxes[level], steel);
            var snow: usize = 0;
            for (cutout.px[cutout.from[0]..cutout.to[0]]) |*line| {
                snow += std.mem.count(Color, line[cutout.from[1]..cutout.to[1]], &.{.snow});
            }
            try std.testing.expect(if (bright == 0) snow == 0 else snow > before);
            before = snow;
        }
    }
}

test "raised before his head the loose wire hangs on the lower side of the shaft" {
    for ([_]f64{ -22, -62, -118, -140 }) |degrees| for ([_]bool{ false, true }) |turned| {
        var hung: Cutout = .{};
        const seen: Seen = .{ .level = 1, .degrees = degrees, .turned = turned, .hangs = true };
        wire(&hung, .of(degrees), seen);
        var above: usize = 0;
        var below: usize = 0;
        const slope = @tan(std.math.degreesToRadians(degrees));
        for (hung.from[0]..hung.to[0]) |row| for (hung.from[1]..hung.to[1]) |column| {
            if (hung.px[row][column] == .clear) continue;
            const across = @as(f64, @floatFromInt(column)) - Cutout.middle;
            const down = @as(f64, @floatFromInt(row)) - Cutout.middle - across * slope;
            if (down > 0) {
                below += 1;
            } else {
                above += 1;
            }
        };
        try std.testing.expect(below > 2 * above);
    };
}
