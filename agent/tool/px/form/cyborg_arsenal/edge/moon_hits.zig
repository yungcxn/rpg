//! where the moons of a strip stand: the whole swing thin, a sliver a bite, the fat one at the last

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const cutout = @import("cutout.zig");
const crescent_light = @import("crescent_light.zig");
const HitReel = @import("HitReel.zig");

const float = kit.float;
const Moon = crescent_light.Moon;

/// all moons that hang in the air now, the oldest below
pub fn draw(c: Canvas, reel: *const HitReel, t: usize, look: crescent_light.Look) !void {
    if (reel.steps[t].ribbon) |r| if (r.to - r.from == HitReel.wind_up) {
        // he draws the blade back past his legs: a thin one, flat on the grass
        try one(c, reel.cast, look, reel.level, .{
            .at = r.center,
            .ahead = reel.reach() + 3,
            .up = (reel.reach() + 3) * HitReel.ribbon_flat,
            .down = (reel.reach() + 3) * HitReel.ribbon_flat,
            .from = r.from - 30,
            .to = r.to,
            .thick = 2.2 + 0.4 * float(reel.level),
            .age = 1,
            .life = 5,
        });
    };
    for (reel.bites[0..reel.bite_count]) |bite| {
        const age = kit.since(t, bite.at) orelse continue;
        if (bite.flown) continue;
        const moon = of(reel, bite, age);
        if (age >= moon.life) continue;
        if (bite.last or bite.nth == 0) {
            try swing(c, reel.cast, look, reel.level, moon);
        } else try one(c, reel.cast, look, reel.level, slim(look, reel.level, moon));
    }
}

/// a whole swing: all the moons its level has
pub fn swing(c: Canvas, cast: kit.Cast, look: crescent_light.Look, level: usize, moon: Moon) !void {
    switch (look) {
        .full => {
            try nested(c, cast, level, moon);
            if (level < 2) try one(c, cast, look, level, moon);
        },
        .fang => {
            var toothed = high(moon);
            toothed.thick *= if (moon.fat) 1.5 else 1.65;
            // room for the long fangs between the rim and the star
            if (level == 2) toothed.up += 0.6 * moon.thick;
            try one(c, cast, look, level, toothed);
        },
        .eclipse => try one(c, cast, look, level, closed(moon, level)),
    }
}

// a small bite's: the same light on a piece of the swing, broad enough to show what it is made of
fn slim(look: crescent_light.Look, level: usize, moon: Moon) Moon {
    var out = moon;
    out.thick *= switch (look) {
        .full => if (level == 2) 1.4 else 1,
        .fang => 2.3,
        .eclipse => 1.9,
    };
    return out;
}

// the star stands before the end of a swing: its belly is above it
fn high(moon: Moon) Moon {
    var out = moon;
    if (moon.from == -moon.to) return out;
    out.belly = if (moon.to > moon.from) 0.42 else 0.58;
    return out;
}

// the dark one is round: the same foremost point, its horns curl in; at level 3 they meet
fn closed(moon: Moon, level: usize) Moon {
    var out = high(moon);
    const way: f64 = if (moon.to > moon.from) 1 else -1;
    const more = ([3]f64{ 8, 34, 96 })[level];
    if (moon.from == -moon.to) {
        out.from -= way * more * 0.8;
        out.to += way * more * 0.8;
    } else {
        const front = moon.at[0] + moon.ahead;
        out.ahead = moon.ahead * ([3]f64{ 0.9, 0.84, 0.72 })[level];
        out.at[0] = front - out.ahead;
        // the upper horn only: the lower one lies on the grass
        if (way > 0) out.from -= more else out.to -= more;
    }
    out.thick = moon.thick * @as(f64, if (moon.fat) 1.25 else 1.4);
    return out;
}

fn one(c: Canvas, cast: kit.Cast, look: crescent_light.Look, level: usize, moon: Moon) !void {
    const layer = try kit.fresh(cast);
    crescent_light.draw(layer, look, level, moon);
    kit.lay(c, layer, cutout.ramps[level][3], crescent_light.floor);
}

// level 2: a second horn crosses the first; level 3: a claw, three fat horns of one belly
fn nested(c: Canvas, cast: kit.Cast, level: usize, moon: Moon) !void {
    if (level == 0) return;
    var horn = turned(moon, -18, 13);
    horn.thick *= 0.55;
    horn.seed += 7;
    if (level == 1) return one(c, cast, .full, level, horn);
    const layer = try kit.fresh(cast);
    for (claw(moon)) |each| crescent_light.draw(layer, .full, level, each);
    kit.lay(c, layer, cutout.ramps[level][3], crescent_light.floor);
}

// laid as one body, so no line runs between them where they grow together: the two at its sides
// come out of the belly and have no lower end of their own
fn claw(moon: Moon) [3]Moon {
    const chop = moon.to > moon.from;
    const thrust = moon.from == -moon.to;
    var out: [3]Moon = @splat(high(moon));
    if (!moon.fat) for (&out) |*each| {
        each.thick *= 1.35;
    };
    for ([_]f64{ 13, -17 }, [_]f64{ 0.6, 0.66 }, out[0..2], 0..) |by, wide, *each, k| {
        each.* = turned(each.*, -28, by);
        each.thick *= wide;
        // the lowest is the shortest: it ends over his head
        const shorter: f64 = if (thrust) 34 else 14;
        const less = if (k == 0) 0 else shorter;
        const tip = less + if (chop) moon.from else moon.to;
        // past the point it is swung on the lowest would stand out of the rim
        const root: f64 = if (k == 0) -8 else -30;
        each.belly = if (chop) 0.62 else 0.38;
        each.from = if (chop) tip else root;
        each.to = if (chop) root else tip;
    }
    return out;
}

// swung on the point of its edge at `angle`
fn turned(moon: Moon, angle: f64, by: f64) Moon {
    const unit = kit.polar(.{ 0, 0 }, angle, 1);
    const tall = if (unit[1] < 0) moon.up else moon.down;
    const hinge = [2]f64{ moon.at[0] + unit[0] * moon.ahead, moon.at[1] + unit[1] * tall };
    const arm = [2]f64{ moon.at[0] - hinge[0], moon.at[1] - hinge[1] };
    const turn = kit.polar(.{ 0, 0 }, by, 1);
    var out = moon;
    out.at = .{
        hinge[0] + arm[0] * turn[0] - arm[1] * turn[1],
        hinge[1] + arm[0] * turn[1] + arm[1] * turn[0],
    };
    out.tilt += by;
    return out;
}

fn of(reel: *const HitReel, bite: HitReel.Bite, age: usize) Moon {
    const grown = float(reel.level);
    const him = reel.steps[bite.at].pose.x;
    const foe = reel.spot(bite.foe, bite.at);
    const half: f64 = if (bite.foe == .heavy) 9 else 10;
    const first = bite.nth == 0;
    // the fat one stands clear of the foe, the slivers hug it
    const past: f64 = if (bite.last) 10 + grown else 5;
    var moon: Moon = .{
        .at = .{ him + 8, kit.ground - 14 },
        .ahead = foe + half + past - him - 8,
        .up = if (bite.last) ([3]f64{ 27, 29, 26 })[reel.level] else 24,
        .down = 17,
        .from = -138,
        .to = 82,
        .thick = 3 + grown * 0.5,
        .belly = 0.6,
        .age = age,
        .life = if (bite.last) 9 else 4,
        .seed = bite.at,
    };
    if (first) moon.thick = 5 + grown;
    if (bite.last) moon.thick = 11 + 2 * grown;
    moon.fat = bite.last;
    switch (bite.cut) {
        // the green one is wide: its horn would leave the picture
        .chop, .saw => if (reel.level == 2) {
            moon.from = -122;
        },
        .back => {
            moon.from = 82;
            moon.to = -142;
            moon.belly = 0.5;
        },
        .lance => {
            const run = ([8]f64{ 0, 3, 5, 6, 7, 7, 8, 8 })[@min(7, age)];
            moon.at = .{ foe - 6 + if (bite.last) run else 0, kit.ground - 11 };
            // the rims of the green one stay clear of who stands behind
            moon.ahead = half + 11 - 2 * grown;
            moon.up = if (bite.last) 22 + 2 * grown else 15 + grown;
            moon.down = 15;
            moon.from = -125;
            moon.to = 125;
            moon.belly = 0.5;
        },
    }
    if (first or bite.last or bite.cut == .lance) return moon;
    // the blade is stuck: only the piece of the swing round it
    const middle = bite.angle;
    const way: f64 = if (bite.cut == .back) -1 else 1;
    moon.from = middle - way * 62;
    moon.to = middle + way * 50;
    return moon;
}
