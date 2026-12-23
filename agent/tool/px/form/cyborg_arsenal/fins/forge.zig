//! take a, the forge: sparks where strands of smoke cross, a burst that throws glowing plates

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const flight = @import("flight.zig");
const burst = @import("burst.zig");
const volley = @import("volley.zig");
const launch = @import("launch.zig");

const Color = palette.Color;
const float = form_fx.float;
const noise = form_fx.noise;
const ground = form_fx.ground;

const heats = [_]Color{ .snow, .sand, .orange, .rust };

// px of the way from one crossing to the next, by level; a lone strand only drops its cinders
const crossing = [3]f64{ 19, 8.5, 30 };

/// struck off each crossing as the rocket has just passed it, thrown square to the way
pub fn sparks(c: Canvas, shot: *const flight.Shot, t: usize, level: usize, tail: f64) void {
    if (t <= shot.lit) return;
    const flown = shot.flown(t, tail) - 2;
    var i: usize = 1;
    while (float(i) * crossing[level - 1] < flown) : (i += 1) {
        const spot = shot.spot_at(float(i) * crossing[level - 1]);
        const age = float(t) - spot.born - 0.6;
        if (age < 0 or age > 9) continue;
        const both: usize = if (level == 1) 1 else 2;
        for (0..both) |n| {
            const way: f64 = if ((i + n) % 2 == 0) 1 else -1;
            const seed = i * 5 + n + shot.lit * 31;
            const speed = (1.3 + 1.3 * noise(seed, 3)) * way;
            const drift = (noise(seed, 8) - 0.5) * 1.2;
            const life = (if (level == 3) @as(f64, 4.5) else 6) + 3 * noise(seed, 6);
            if (age > life) continue;
            const head = thrown(spot, speed, drift, age);
            const back = thrown(spot, speed, drift, @max(0, age - 2));
            const heat: usize = @intFromFloat(age / life * 3.9);
            c.line(back[0], back[1], head[0], head[1], &.{heats[@min(3, heat + 1)]});
            c.put(head[0], head[1], heats[heat]);
        }
    }
}

fn thrown(spot: flight.Spot, speed: f64, drift: f64, age: f64) [2]f64 {
    const far = speed * 4.4 * (1 - @exp(-age / 3.2)) + (if (speed > 0) @as(f64, 1.5) else -1.5);
    return .{
        spot.at[0] + spot.side[0] * far + drift * age,
        spot.at[1] + spot.side[1] * far + 0.075 * age * age,
    };
}

/// the star stands behind its foe, off the shell it struck; only what flies wide is in front
pub fn blast(c: Canvas, seen: volley.Seen, part: volley.Part) !void {
    const size = (6.6 + float(seen.level)) * seen.big;
    switch (part) {
        .behind => {
            try burst.flare(seen.arena, c, .{
                .at = seen.at,
                .size = size,
                .ramp = seen.fire,
                .seed = seen.seed,
                .blown = -112,
                .tongues = 8 + seen.level,
            }, seen.age);
        },
        .before => {
            burst.dust(c, seen.at[0], ground + 2, 0.3 + size * 0.05, seen.age, .{
                .peach, .rust, .wine,
            });
            shards(c, seen);
        },
    }
}

const shard_rows = [_][]const []const u8{
    Canvas.rows(&.{ "kkk...", "kWWkk.", ".kWyyk", "..kkkk" }),
    Canvas.rows(&.{ "..kk", ".kWk", "kWyk", "kyk.", "kk.." }),
    Canvas.rows(&.{ "...kkk", ".kkWyk", "kWWyk.", "kkkk.." }),
    Canvas.rows(&.{ "kkk.", "kWWk", ".kyk", "..kk" }),
};

const glows = [_][2]Color{
    .{ .sand, .orange }, .{ .orange, .red }, .{ .orange, .rust }, .{ .rust, .wine },
    .{ .wine, .ink },
};

/// torn corners of its hull, glowing: they spin off flat to both sides, bounce, lie in the grass
/// and cool
fn shards(c: Canvas, seen: volley.Seen) void {
    if (seen.age < 2) return;
    const count: usize = ([3]usize{ 2, 3, 3 })[seen.level - 1];
    const k = float(seen.age - 2);
    for (0..count) |i| {
        const roll = noise(i, seen.seed + 20);
        // never back over his head
        const near = seen.at[0] < launch.spots[1] - 14;
        const side: f64 = if (near or (i + seen.seed) % 2 == 0) 1 else -1;
        const kept: f64 = if (side < 0 and seen.at[0] < launch.spots[1]) 0.5 else 1;
        const out = side * kept * (1.5 + 0.2 * float(seen.level) + 0.9 * roll);
        const from = [2]f64{ seen.at[0] + side * 11, seen.at[1] + 2 };
        const up = 1.4 + 1.6 * noise(seen.seed + 20, i);
        const fall = 0.3;
        const floor = ground + 1 + @round(roll * 3);
        const land = (up + @sqrt(up * up + 2 * fall * (floor - from[1]))) / fall;
        const leap = 6.0;
        const lain = k - land - leap;
        if (lain > 11) continue;
        const flown = @min(k, land);
        const x = from[0] + out * flown + out * 0.4 * std.math.clamp(k - land, 0, leap);
        const bounced = floor - 0.33 * @max(0, k - land) * @max(0, -lain);
        const y = if (k < land) from[1] - up * flown + fall * flown * flown / 2 else bounced;
        const step: usize = @intFromFloat(@min(k, land + leap) / 2);
        const tones = glows[@intFromFloat(@min(4, k / 6))];
        var pen = c;
        var map: [16]Color = undefined;
        for (&map, 0..) |*to, index| to.* = @fromBackingInt(@as(u4, @intCast(index)));
        map[@backingInt(Color.snow)] = tones[0];
        map[@backingInt(Color.sky)] = tones[1];
        pen.remap = &map;
        if (lain > 7) {
            c.line(x - 1, y - 1, x + 1, y - 1, &.{tones[1]});
            continue;
        }
        // two loose embers behind it, never a tail
        if (k > 2 and k < land) for ([2]f64{ 2.6, 4.4 }, [2]Color{ .orange, .rust }) |late, tone| {
            const then = k - late;
            if (then < 0) continue;
            c.put(from[0] + out * then, from[1] - up * then + fall * then * then / 2, tone);
        };
        form_fx.stamp(pen, shard_rows[(i + step) % shard_rows.len], x, y - 2, 1);
        if (seen.level == 3 and k >= land and k < land + 4) for ([2]f64{ -1, 1 }) |way| {
            const far = 2 + (k - land) * 1.4;
            c.line(x + way * far, floor - far * 0.8, x + way * (far + 2), floor - far - 1, &.{
                if (k < land + 2) .sand else .orange,
            });
        };
    }
}
