//! the turning staff's rim: the shots it caught, what the light on it loses

const palette = @import("palette");
const cyborg_ink = @import("../ink.zig");
const shaft = @import("shaft.zig");
const staff_fire = @import("staff_fire.zig");

const Color = palette.Color;
const float = cyborg_ink.float;

/// px from the hand to the shots on the rim
pub const radius = 23;

/// a shot in the air, a drop with a tail along `way`; `ours`: thrown back in the staff's light
pub fn spit(pen: anytype, at: [2]f64, way: [2]f64, t: usize, ours: bool) void {
    const rim: Color = if (ours) .sky else .orange;
    const tail: Color = if (ours) .purple else .rust;
    cyborg_ink.disc(pen, at[0], at[1], 2.5, .ink, 1);
    cyborg_ink.disc(pen, at[0], at[1], 1.6, rim, 1);
    pen.put(at[0] + way[0], at[1] + way[1], .snow);
    pen.put(at[0], at[1] - 1, .snow);
    for (0..3) |k| {
        const back = 4 + float(k) * 2;
        const wave: f64 = (if ((t / 2 + k) % 2 == 0) @as(f64, 0) else 1) - 0.5;
        const sway = [2]f64{ @abs(way[1]) * wave, @abs(way[0]) * wave };
        pen.put(at[0] - way[0] * back + sway[0], at[1] - way[1] * back + sway[1], tail);
        const near = back - 1;
        const tone = if (k == 0) rim else tail;
        pen.put(at[0] - way[0] * near + sway[0], at[1] - way[1] * near + sway[1], tone);
    }
}

/// a caught shot, hotter than it came
pub fn ball(pen: anytype, at: [2]f64) void {
    cyborg_ink.disc(pen, at[0], at[1], 4, .ink, 1);
    cyborg_ink.disc(pen, at[0], at[1], 3, .orange, 1);
    cyborg_ink.disc(pen, at[0], at[1], 1.6, .snow, 1);
}

/// going round at `deg` with its tail behind it; `sense` 1: the angles grow
pub fn carried(pen: anytype, hub: [2]f64, deg: f64, sense: f64) void {
    for (0..5) |k| {
        const back = shaft.tip(hub, deg - sense * 11 * float(5 - k), radius);
        const tone: Color = if (k < 3) .orange else .snow;
        cyborg_ink.disc(pen, back[0], back[1], 0.6 + 0.35 * float(k), tone, 1);
    }
    ball(pen, shaft.tip(hub, deg, radius));
}

/// what the turning light loses: leaves flung off its top, or bolts that leap from leaf to leaf
pub fn sheds(pen: anytype, hub: [2]f64, age: usize, level: usize, ground: f64) void {
    if (level == 0) return;
    if (level == 2) {
        const beat = age / 5;
        if (age % 5 > 2) return;
        const from = 200 + 70 * float(beat % 3);
        const a = shaft.tip(hub, from, 25);
        const b = shaft.tip(hub, from + 48, 27);
        return staff_fire.arc(pen, a, b, beat * 3 + age % 5, age % 5 == 2);
    }
    const every = 9;
    for (0..5) |back| {
        if (age / every < back) break;
        const thrown = age / every - back;
        const from: f64 = if (thrown % 2 == 0) -60 else -120;
        staff_fire.shed(pen, shaft.tip(hub, from, 22), age - thrown * every, .{
            .ground = ground,
            .n = 1,
            .seed = thrown * 11 + 3,
            .dir = from,
            .far = 13,
            .level = level,
        });
    }
}

/// frames a shot knocked down falls, then burns out in the grass
pub const falls = 7;
pub const burns = 26;

/// knocked off the leaf into the grass: `up` px over `at` when it was hit; `t` waves its tail
pub fn knocked(
    pen: anytype,
    at: [2]f64,
    up: f64,
    ahead: f64,
    age: usize,
    t: usize,
) void {
    const x = at[0] + float(@min(age, falls)) * 0.4 * ahead;
    if (age < falls) {
        const y = at[1] - up - 1.2 * float(age) + 0.55 * float(age * age);
        return spit(pen, .{ x, @min(y, at[1]) }, .{ ahead, 0 }, t, true);
    }
    const lain = age - falls;
    staff_fire.earth(pen, .{ x, at[1] }, ahead, lain, 9, 0.7);
    if (lain >= burns) return;
    const burnt = 5 - float(lain) * 0.12;
    cyborg_ink.line(pen, x - burnt, at[1] + 1, x + burnt, at[1] + 1, &.{.navy});
    if (lain < 16) cyborg_ink.disc(pen, x, at[1], 2.4 - float(lain) * 0.1, .sky, 1);
    if (lain < 8) pen.put(x, at[1] - 1, .snow);
}
