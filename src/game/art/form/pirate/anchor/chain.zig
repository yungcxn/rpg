//! the anchor's chain: links flat and on edge in turn, a rope at his hand on the first

const std = @import("std");
const palette = @import("palette");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const Rope = @import("Rope.zig");
const Color = palette.Color;

/// px from link to link, by level - 1
pub const gaps = [3]f64{ 3.9, 3.9, 4.7 };
/// strip frames newly lit links are white
pub const fresh_frames = 5;

const hots = [3][3]Color{
    .{ .sand, .orange, .red }, .{ .snow, .sand, .orange }, .{ .snow, .snow, .sky },
};

const colds = [3][2]Color{ .{ .sky, .blue }, .{ .sky, .green }, .{ .blue, .navy } };

pub const Look = struct {
    level: u2,
    /// three links by his hand glow for each blow that landed
    lit: u2 = 0,
    /// the last of them is under `fresh_frames` old
    fresh: bool = false,
    /// strip frames, any count
    t: u32 = 0,
    /// off for a hand of it with no rope tied to it: the bodies' marks
    roped: bool = true,
};

/// all of it, or what lies between two lines of the field, the far one its own: foes stand there
pub const Which = union(enum) { all, between: [2]f64 };

/// `links`: `Rope.way`, from his hand on, `gaps` apart. lit by the hour, but its hot links
pub fn draw(pen: anytype, links: []const Rope.Link, look: Look, which: Which) void {
    if (links.len == 0) return;
    var low = links[0].at;
    var high = links[0].at;
    for (links[1..]) |link| for (&low, &high, link.at) |*least, *most, own| {
        least.* = @min(least.*, own);
        most.* = @max(most.*, own);
    };
    const room = 6;
    var weave: Weave = undefined;
    weave.begin(.{ low[0] - room, low[1] - room }, .{ high[0] + room, high[1] + room });
    for ([2]bool{ true, false }) |on_edge| for (links, 0..) |link, i| {
        const from_end = links.len - 1 - i;
        const lit = i > 0 and i < @as(usize, look.lit) * 3;
        const tied = look.level == 1 and look.roped and links.len > 5 and
            cyborg_ink.float(i) < cyborg_ink.float(links.len) * 0.4;
        if (tied) {
            if (!on_edge) hemp(&weave, link, lit);
            continue;
        }
        if ((from_end % 2 == 1) != on_edge) continue;
        // a light that runs along it
        const run = look.level == 3 and (from_end + look.t / 3) % 9 < 2;
        const hot = &hots[look.level - 1];
        var tones = colds[look.level - 1];
        var edge: Color = .navy;
        if (run) {
            tones = .{ .snow, .sky };
            edge = .sky;
        }
        if (lit) {
            tones = if (look.fresh) .{ .snow, hot[0] } else hot[0..2].*;
            edge = hot[2];
        }
        one(&weave, link, look.level == 3, .{
            .tones = tones,
            .edge = edge,
            .glows = lit or run,
            .on_edge = on_edge,
        });
    };
    switch (which) {
        .all => weave.lay(cyborg_ink.in_light(pen, &.{}), pen, .ink, Weave.no_floor),
        .between => |lines| {
            const own: Sorted(@TypeOf(pen)) = .{
                .pen = pen,
                .links = links,
                .lines = lines,
            };
            weave.lay(own.in_light(&.{}), own, .ink, Weave.no_floor);
        },
    }
}

/// strip frames
pub const sparks_life = 17;

/// off his hand as three more links light up: gold, white gold, white water
pub fn sparks(
    pen: anytype,
    hand: [3]f64,
    level: u2,
    which: crumbs.Which,
    age: u32,
    seed: u32,
) void {
    if (age >= sparks_life) return;
    crumbs.draw(pen, .{ hand[0], hand[1] }, .{
        .kind = ([3]crumbs.Kind{ .goo, .spark, .water })[level - 1],
        .count = 6,
        .power = 1.6,
        .up = hand[2],
        .lift = 1,
        .life = 14,
        .long = 3,
    }, which, age + 1, seed);
}

const Shape = struct { tones: [2]Color, edge: Color, glows: bool, on_edge: bool };

fn one(weave: *Weave, link: Rope.Link, big: bool, shape: Shape) void {
    const long: f64 = if (big) 3.7 else 3.1;
    const per_long: f64 = if (big) 1.0 / 3.7 else 1.0 / 3.1;
    const per_half: f64 = if (big) 1.0 / 2.4 else 0.5;
    var px: Near = .init(link);
    while (px.next()) |at| {
        if (shape.on_edge) {
            if (@abs(at.along) <= long * 0.8 and @abs(at.across) <= 0.8)
                px.put(weave, shape.edge, shape.glows);
            continue;
        }
        const u = at.along * per_long;
        const v = at.across * per_half;
        if (u * u + v * v > 1) continue;
        const hole = @abs(at.along) < long * 0.38 and @abs(at.across) < 0.7;
        const tone = shape.tones[@intFromBool(at.across >= 0.4)];
        px.put(weave, if (hole) .ink else tone, shape.glows and !hole);
    }
}

// laid of two strands
fn hemp(weave: *Weave, link: Rope.Link, lit: bool) void {
    var px: Near = .init(link);
    while (px.next()) |at| {
        if (@abs(at.along) > 2.4 or @abs(at.across) > 0.8) continue;
        const strand = @as(u32, @intFromFloat(at.along + 9)) % 3;
        px.put(weave, if (lit or strand != 0) .sand else .rust, lit);
    }
}

// the px round a link, each with where on it that is
const Near = struct {
    link: Rope.Link,
    middle: [2]f64,
    x: f64 = -reach - 1,
    y: f64 = -reach,

    const reach = 4;

    fn init(link: Rope.Link) Near {
        return .{
            .link = link,
            .middle = .{ number.half_even(link.at[0]), number.half_even(link.at[1]) },
        };
    }

    fn next(near: *Near) ?struct { along: f64, across: f64 } {
        near.x += 1;
        if (near.x > reach) {
            near.x = -reach;
            near.y += 1;
            if (near.y > reach) return null;
        }
        const way = near.link.way;
        return .{
            .along = near.x * way[0] + near.y * way[1],
            .across = near.y * way[0] - near.x * way[1],
        };
    }

    fn put(near: *const Near, weave: *Weave, color: Color, glows: bool) void {
        weave.put(near.middle[0] + near.x, near.middle[1] + near.y, color, glows);
    }
};

// a pen that keeps the px whose link lies between two lines of the field
fn Sorted(comptime Pen: type) type {
    return struct {
        pen: Pen,
        links: []const Rope.Link,
        lines: [2]f64,

        const Self = @This();

        pub fn put(self: Self, x: f64, y: f64, color: Color) void {
            var nearest = std.math.inf(f64);
            var line: f64 = 0;
            for (self.links) |link| {
                const across = link.at[0] - x;
                const down = link.at[1] - y;
                const far = across * across + down * down;
                if (far < nearest) {
                    nearest = far;
                    line = link.line;
                }
            }
            if (line >= self.lines[0] and line < self.lines[1]) self.pen.put(x, y, color);
        }

        pub fn in_light(self: Self, burning: []const Color) Self {
            var out = self;
            out.pen = cyborg_ink.in_light(self.pen, burning);
            return out;
        }
    };
}

test "chain: it keeps the px compared with the picked strips' own, in three parts it is whole" {
    const t = std.testing;
    const Count = struct {
        n: *usize,
        pub fn put(count: @This(), _: f64, _: f64, _: Color) void {
            count.n.* += 1;
        }
    };
    var sum: u64 = 0;
    var links: [Rope.most_links]Rope.Link = undefined;
    for (1..4) |level| {
        var rope: Rope = .init(.{ 0, 50, 12 }, .{ 40, 70, 2 }, 60);
        for (0..12) |i| {
            rope.step(.{ 0, 50, 12 }, .{ 40, 70, 2 });
            const all = rope.way(gaps[level - 1], &links);
            const look: Look = .{
                .level = @intCast(level),
                .lit = @intCast(i % 4),
                .fresh = i % 2 == 0,
                .t = @intCast(i),
            };
            draw(PxSum{ .sum = &sum }, all, look, .all);
            var px: [2]usize = @splat(0);
            draw(Count{ .n = &px[0] }, all, look, .all);
            for ([_][2]f64{ .{ 0, 55 }, .{ 55, 60 }, .{ 60, 99 } }) |lines|
                draw(Count{ .n = &px[1] }, all, look, .{ .between = lines });
            try t.expectEqual(px[0], px[1]);
        }
    }
    try t.expectEqual(@as(u64, 4928288053568837893), sum);
}
