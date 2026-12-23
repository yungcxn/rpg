//! take b, the firecracker: a burst of stars, then crackles that run back along the braid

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

// px of the braid the crackles eat a frame, and how far apart they go off, by level
const speed = [3]f64{ 8, 8, 20 };
const apart = [3]f64{ 9, 7, 13 };

/// the frames from one bang of a rocket to the next
pub const beat = 3;

/// the smoke keeps until the crackles have come for it
pub fn lasting(shot: *const flight.Shot, t: usize, level: usize, i: usize) flight.Braid {
    const eaten = @max(0, float(t) - float(shot.bang) - 1) * speed[level - 1];
    return .{ .strands = level, .life = 60, .seed = i, .upto = shot.long() - eaten };
}

/// a bang's colours: rim, body, heart
const bangs = [3][3]Color{
    .{ .rust, .sand, .snow }, .{ .red, .orange, .sand }, .{ .purple, .pink, .peach },
};

/// a bang frame by frame: a hard knot, its needles, then only their tips fly on
const opens = [4]struct { reach: f64, fat: f64, hollow: f64 = 0 }{
    .{ .reach = 1.5, .fat = 0.55 },
    .{ .reach = 2.3, .fat = 0.42 },
    .{ .reach = 2.5, .fat = 0.3, .hollow = 0.4 },
    .{ .reach = 2.6, .fat = 0.2, .hollow = 0.72 },
};

pub fn blast(c: Canvas, shot: *const flight.Shot, seen: volley.Seen, part: volley.Part) !void {
    const size = (6.6 + 0.6 * float(seen.level)) * seen.big;
    switch (part) {
        // the first stands behind the foe it lifts, the others go off beside it, a strand each
        .behind => flower(c, seen.at, size, seen.age, bangs[0], seen.seed),
        .before => {
            burst.dust(c, seen.at[0], ground + 2, 0.5, seen.age, .{ .peach, .rust, .wine });
            // the last one never goes off where the next rocket comes down, to the right
            const left_first = seen.level < 3 or seen.at[0] > launch.spots[1] + 10;
            for (1..seen.level) |n| {
                if (seen.age < n * beat) continue;
                const side: f64 = if ((n == 1) == left_first) -1 else 1;
                const foe = seen.mob[@min(volley.frames - 1, seen.bang + n * beat)];
                const at = [2]f64{ foe.x + side * 17, ground - 11 - foe.up - 5 * float(n - 1) };
                // the third is a small one, over before the next rocket's hit
                const small: f64 = if (n == 2) 0.4 else 0.55;
                flower(c, at, size * small, seen.age - n * beat, bangs[n], seen.seed + n * 5);
            }
            run_back(c, shot, seen);
        },
    }
}

/// a hard star with a dark rim, whole at once, then its rays fly apart as darts that end in
/// small stars
fn flower(c: Canvas, at: [2]f64, size: f64, age: usize, tones: [3]Color, seed: usize) void {
    const k = float(age);
    if (age > 13) return;
    if (age < opens.len) {
        const now = opens[age];
        const reach = size * now.reach;
        for (tones[0..2], [2]f64{ 1.3, 0 }) |tone, grown| for (0..8) |i| {
            const a = float(i) * std.math.tau / 8 + float(seed);
            const long = reach * (if (i % 2 == 0) @as(f64, 1) else 0.55);
            const from = @max(0, reach * now.hollow - grown);
            const fat = size * now.fat + grown;
            if (long > from) burst.thorn(c, at, a, from, long + 2 * grown, fat, tone);
        };
        if (now.hollow == 0) c.disc(at[0], at[1], @max(1.2, size * 0.32), tones[2], 1);
    }
    if (age < 2) return;
    const rays = 7;
    for (0..rays) |i| {
        const a = (float(i) + noise(i, seed) * 0.6) / rays * std.math.tau;
        const far = size * (2 + 1.1 * noise(seed, i));
        const life = 6 + 4 * noise(i, seed + 4);
        if (k > life) continue;
        const head = dart(at, a, far, k);
        const back = dart(at, a, far, @max(0, k - 1.8));
        const old = k / life;
        c.line(back[0], back[1], head[0], head[1], &.{tones[if (old < 0.6) 1 else 0]});
        if (old > 0.5 and i % 2 == 0) spark_star(c, head, 0, .{ tones[2], tones[1], tones[0] });
    }
}

fn dart(at: [2]f64, a: f64, far: f64, k: f64) [2]f64 {
    const u = far * (1 - @exp(-k / 3.0));
    return .{ at[0] + @cos(a) * u * 1.15, at[1] + @sin(a) * u + 0.045 * k * k };
}

const star_rows = [3][]const []const u8{
    Canvas.rows(&.{ ".y.", "yWy", ".y." }),
    Canvas.rows(&.{ "..y..", "..W..", "yWWWy", "..W..", "..y.." }),
    Canvas.rows(&.{ "...b...", "...y...", "...W...", "byW.Wyb", "...W...", "...y...", "...b..." }),
};
const torn_rows = Canvas.rows(&.{
    "...y...", "...b...", ".......", "yb...by", ".......", "...b...", "...y...",
});

fn spark_star(c: Canvas, at: [2]f64, size: usize, tones: [3]Color) void {
    stamp_in(c, star_rows[size], at, tones);
}

fn stamp_in(c: Canvas, rows: []const []const u8, at: [2]f64, tones: [3]Color) void {
    var map: [16]Color = undefined;
    for (&map, 0..) |*to, index| to.* = @fromBackingInt(@as(u4, @intCast(index)));
    map[@backingInt(Color.sky)] = tones[1];
    map[@backingInt(Color.blue)] = tones[2];
    var pen = c;
    pen.remap = &map;
    form_fx.stamp(pen, rows, @round(at[0]), @round(at[1]), 1);
}

/// from the crab back up the braid: each strand goes off star by star
fn run_back(c: Canvas, shot: *const flight.Shot, seen: volley.Seen) void {
    const long = shot.long();
    const step = apart[seen.level - 1];
    // the one that runs ahead and eats the smoke
    const ahead = long - (float(seen.age) - 1) * speed[seen.level - 1];
    if (seen.age > 1 and ahead > 2) {
        const at = shot.spot_at(ahead).at;
        const tones = flight.ropes[(seen.age / 2) % seen.level];
        c.disc(at[0], at[1], 2.6, tones[1], 1);
        spark_star(c, at, if (seen.age % 2 == 0) 2 else 1, tones);
    }
    var i: usize = 1;
    while (float(i) * step < long - 2) : (i += 1) {
        const run = long - float(i) * step;
        const age = float(seen.age) - 1 - float(i) * step / speed[seen.level - 1];
        if (age < 0 or age >= 5) continue;
        const strand = i % seen.level;
        const spot = shot.spot_at(run);
        const off = flight.off_of(seen.level, strand, run);
        const far = off[0] * 1.8 + (noise(i, seen.seed) - 0.5) * 4;
        const at = [2]f64{ spot.at[0] + spot.side[0] * far, spot.at[1] + spot.side[1] * far };
        const tones = flight.ropes[strand];
        const big = i % 2 == 0;
        if (age < 1) {
            spark_star(c, at, 1, tones);
        } else if (age < 2.5) {
            spark_star(c, at, if (big) 2 else 1, tones);
        } else if (age < 4) {
            stamp_in(c, torn_rows, at, tones);
        } else for ([2]f64{ -1, 1 }) |side| {
            const x = at[0] + side * (age - 0.5);
            const y = at[1] + (age - 4) * (age - 1) * 0.6;
            c.line(x, y, x, y + 1, &.{tones[2]});
        }
    }
}
