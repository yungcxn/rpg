//! the hot arm itself: a long gun arm whose barrel slams back, its slug, its fire at the lips

const palette = @import("palette");
const cyborg_ink = @import("../ink.zig");
const metal = @import("metal.zig");
const iron_fire = @import("fire.zig");

const Color = palette.Color;
const Stamp = metal.Stamp;
const Fx = metal.Fx;
const float = cyborg_ink.float;

const sleeve: Stamp = .{ .pivot = .{ 4, 4 }, .rows = &.{
    "..yyyy.....",
    ".kkkkkkkk..",
    "kpppppppnn.",
    "kp......pn.",
    "pp......nn.",
    "pn......nn.",
    ".nnnnnnnnn.",
    "..oo..oo...",
} };

const barrel: Stamp = .{ .pivot = .{ 0, 3 }, .rows = &.{
    "......yo..",
    "......ky..",
    "kkkkkkkpp.",
    "pppppppnee",
    "nnnnnnnnee",
    "......no..",
    "......oo..",
} };

// from the front: the mouth open to the viewer under the short sleeve, a horn of the fork a side
const front_sleeve: Stamp = .{ .pivot = .{ 4, 3 }, .rows = &.{
    "..kkkkk..",
    ".kpppppn.",
    "ykp...pno",
    "ykp...pno",
    ".kp...pn.",
    "..nnnnn..",
} };
const front_barrel: Stamp = .{ .pivot = .{ 4, 0 }, .rows = &.{
    "..kpppn..",
    "..kpppn..",
    "yykkkppoo",
    ".ykeeeno.",
    "..peeen..",
    "..peeen..",
    "...nnn...",
} };

// from behind: the sleeve's back before the barrel, no bore, the horns past its end
const back_sleeve: Stamp = .{ .pivot = .{ 4, 3 }, .rows = &.{
    "..kkkkk..",
    ".kp...pn.",
    "ykp...pno",
    "ykp...pno",
    ".kpppppn.",
    "..nnnnn..",
} };
const back_barrel: Stamp = .{ .pivot = .{ 4, 5 }, .rows = &.{
    "y.kkkkk.o",
    "yykpppnoo",
    "..kpppn..",
    "..kpppn..",
    "..kpppn..",
    "..kpppn..",
} };

pub const core: Stamp = .{ .pivot = .{ 3, 2 }, .rows = &.{
    ".22222.",
    "2111112",
    "1111110",
    ".00000.",
} };

/// px from his hand to the lips, by the way he faces: down and up are shorter to the eye
pub const muzzle = 14;
const muzzle_down = 9;
const muzzle_up = 8;

pub const Hand = struct { at: [2]f64, deg: f64 };

/// a core of this heat in it, or none; frames since its last shot; how far a heavy has it opened,
/// 0 to 1; dead it is iron without life
pub const Arm = struct {
    heat: ?usize,
    shot: usize = 99,
    load: f64 = 0,
    dead: bool = false,
};

pub fn lips(pane: anytype, hand: Hand) [2]f64 {
    if (pane.ahead[1] > 0) return .{ hand.at[0], hand.at[1] + muzzle_down };
    if (pane.ahead[1] < 0) return .{ hand.at[0], hand.at[1] - muzzle_up };
    return metal.local(hand.at, hand.deg, muzzle, 0);
}

/// the barrel stands back at a shot and eases out; the window lengthens and the seam lights by heat
pub fn arm(pane: anytype, hand: Hand, how: Arm) void {
    const heat = how.heat orelse 0;
    const ramp = metal.heats[heat];
    const slam: f64 = if (how.shot < 10)
        ([10]f64{ 5, 5, 5, 4, 4, 3, 2, 2, 1, 1 })[how.shot]
    else
        0;
    const paint: Stamp.Paint = .{
        .ramp = ramp,
        .bore = if (how.heat != null and heat > 1) ramp[1] else .ink,
        .level = pane.level,
    };
    const lit = if (how.heat == null) 0 else ([4]usize{ 2, 3, 5, 6 })[heat];
    if (pane.ahead[1] == 0) {
        aside(pane, hand, how, .{ .paint = paint, .slam = slam, .lit = lit });
    } else upright(pane, hand, .{ .paint = paint, .slam = slam, .lit = lit });
    if (heat > 1 and !how.dead) metal.smoke(pane.c, lips(pane, hand), pane.t, 0.5);
}

// px under his soles' line the barrel may reach, more than it ever does
const lies_down = 24;

const Shown = struct { paint: Stamp.Paint, slam: f64, lit: usize };

fn aside(pane: anytype, hand: Hand, how: Arm, shown: Shown) void {
    const at = metal.local(hand.at, hand.deg, 5 - shown.slam, 0);
    const steel = cyborg_ink.in_light(pane.c, &.{});
    barrel.put(pane.layer, at, hand.deg, shown.paint);
    sleeve.put(pane.layer, hand.at, hand.deg, shown.paint);
    window(pane.layer, hand, how, shown);
    // pointed at the grass it lies on it, whole: the ground cuts nothing off
    pane.layer.lay(steel, .ink, pane.ground + lies_down);
    if (how.heat == null) return;
    // what glows, once more: it burns whatever the hour
    window(pane.c, hand, how, shown);
}

fn window(pen: anytype, hand: Hand, how: Arm, shown: Shown) void {
    const heat = how.heat orelse 0;
    const ramp = shown.paint.ramp;
    for (0..6) |i| for (0..3) |down| {
        const own: Color = if (heat == 0) .purple else ramp[2 - down];
        const p = metal.local(hand.at, hand.deg, float(i) - 2, float(down) - 1);
        pen.put(p[0], p[1], if (i < shown.lit) own else .ink);
    };
    if (how.load > 0 or heat == 3) for (0..6) |i| {
        const p = metal.local(hand.at, hand.deg, 6 + float(i), 0);
        if (float(i) < 6 * @max(how.load, 0.7)) pen.put(p[0], p[1], ramp[2]);
    };
}

fn upright(pane: anytype, hand: Hand, shown: Shown) void {
    const front = pane.ahead[1] > 0;
    const at = [2]f64{ @round(hand.at[0]), @round(hand.at[1]) };
    const steel = cyborg_ink.in_light(pane.c, &.{});
    const slam = @round(shown.slam * 0.6);
    if (front) {
        front_barrel.put(pane.layer, .{ at[0], at[1] + 3 - slam }, 0, shown.paint);
        front_sleeve.put(pane.layer, at, 0, shown.paint);
    } else {
        back_barrel.put(pane.layer, .{ at[0], at[1] - 3 + slam }, 0, shown.paint);
        back_sleeve.put(pane.layer, at, 0, shown.paint);
    }
    const rows = (shown.lit + 1) / 2;
    const top: f64 = if (front) -1 else -2;
    const mouth: ?f64 = if (front and shown.paint.bore != .ink) 6 - slam else null;
    for ([2]bool{ false, true }) |burns| {
        for (0..3) |row| for (0..3) |column| {
            const lit = if (front) row < rows else row >= 3 - rows;
            if (burns and !lit) continue;
            const own = if (shown.paint.ramp[2] == .purple) .purple else shown.paint.ramp[2 - row];
            const x = at[0] + float(column) - 1;
            const y = at[1] + top + float(row);
            const tone: Color = if (lit) own else .ink;
            if (burns) pane.c.put(x, y, tone) else pane.layer.put(x, y, tone);
        };
        if (!burns) pane.layer.lay(steel, .ink, pane.ground + 2);
    }
    if (mouth) |y| for (0..3) |row| for (0..3) |column| {
        const deep = row == 1 and column == 1;
        const tone = if (deep) shown.paint.ramp[2] else shown.paint.bore;
        pane.c.put(at[0] + float(column) - 1, at[1] + y + float(row), tone);
    };
}

/// the slug anywhere, turned, with its light on the grass
pub fn lump(pane: anytype, at: [2]f64, deg: f64, heat: usize) void {
    const near = 1 - @min(1, (pane.ground - at[1]) / 40);
    if (heat > 0) pane.glow(at[0], (5 + 4 * float(heat)) * near, metal.light(heat));
    const paint: Stamp.Paint = .{ .ramp = metal.heats[heat], .level = pane.level };
    core.put(pane.layer, at, deg, paint);
    const pen = cyborg_ink.in_light(pane.c, metal.burning(heat));
    pane.layer.lay(pen, metal.edge(heat), pane.ground + 2);
}

/// a tongue ahead and two short ones thrown back out of the fork: the brake at work
pub fn flare(pane: anytype, fx: Fx) void {
    const s = 11 + 6 * float(fx.heat);
    const lamp = metal.along(pane, fx.at, 6);
    if (fx.age < 5) pane.glow(lamp[0], s * 1.5, metal.light(fx.heat));
    const spits = [3][3]f64{ .{ -125, 0.7, 3 }, .{ 125, 0.5, 5 }, .{ 0, 1.2, 0 } };
    for (spits) |spit| iron_fire.tongue(pane, fx.at, fx.aim + spit[0], fx.age, .{
        .long = s * spit[1],
        .heat = fx.heat,
        .seed = fx.seed + @as(usize, @intFromFloat(spit[2])),
    });
    iron_fire.star(pane.c, fx.at, fx.age, s * 0.6, 0, metal.light(fx.heat));
}

/// the slug drives on: the fire goes through the foe and out behind it
pub fn strike(pane: anytype, fx: Fx) void {
    const s = fx.size * (0.75 + 0.28 * float(fx.heat));
    if (fx.age < 6) pane.glow(fx.at[0], s * 1.7, metal.light(fx.heat));
    iron_fire.boom(pane, fx.at, fx.age, .{
        .size = s,
        .heat = fx.heat,
        .seed = fx.seed,
        .aim = fx.aim,
    });
    metal.motes(pane, fx.at, fx.age, fx.seed, .{
        .n = 3 + 2 * fx.heat,
        .aim = if (pane.ahead[1] == 0) -50 else -90,
        .fan = 60,
        .speed = 2.4 + 0.5 * float(fx.heat),
    });
}

test "breech: pointed at the grass before him the whole barrel shows, the ground cuts none of it" {
    const t = @import("std").testing;
    const Scratch = @import("../Scratch.zig");
    const Tally = struct {
        n: *usize,
        pub fn put(tally: @This(), _: f64, _: f64, _: Color) void {
            tally.n.* += 1;
        }
        pub fn kept(_: @This(), _: f64, _: f64, _: f64) bool {
            return false;
        }
    };
    const Pane = struct {
        c: Tally,
        layer: *Scratch,
        ground: f64,
        t: usize = 0,
        level: usize = 3,
        ahead: [2]f64 = .{ 1, 0 },
    };
    var scratch: Scratch = undefined;
    for ([_]f64{ 0, 20, 45, 60, 90 }) |deg| for ([_]?usize{ null, 1 }) |heat| {
        var drawn: [2]usize = @splat(0);
        // his fist at his soles, and high over them
        for (&drawn, [_]f64{ 60, 150 }) |*n, ground| {
            scratch.begin(.{ 0, 0 }, .{ 120, 120 });
            const pane: Pane = .{ .c = .{ .n = n }, .layer = &scratch, .ground = ground };
            arm(pane, .{ .at = .{ 60, 58 }, .deg = deg }, .{ .heat = heat });
        }
        try t.expect(drawn[1] > 100);
        try t.expectEqual(drawn[1], drawn[0]);
    };
}
