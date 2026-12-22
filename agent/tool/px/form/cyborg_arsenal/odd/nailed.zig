//! a knife through the shadow: the crab is held by it, hurt through it, and dies without it

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const slash = @import("../../slash.zig");
const ease = @import("engine:ease.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const lab = @import("lab.zig");

const float = form_fx.float;
const ground = form_fx.ground;
const since = cyborg_ideas.since;
const Cast = cyborg_ideas.Cast;
const Key = cyborg_ideas.Key;
const Color = palette.Color;

const start = 24;
const mob = 128;
const nail = [2]f64{ 92, ground + 5 };
const tall = 18;
const keys = cyborg_ideas.stand("idle", 1) ++ [_]Key{
    .{ .move = "od_nail", .frame = 0, .hold = 8, .go = -2 },
    .{ .move = "od_nail", .frame = 1, .hold = 7, .go = 6, .out = .cubic },
    .{ .move = "od_nail", .frame = 2, .hold = 12 },
} ++ cyborg_ideas.dash("dash", 42) ++ [_]Key{
    .{ .move = "od_reap", .frame = 0, .hold = 8, .go = 4 },
    .{ .move = "od_reap", .frame = 1, .hold = 12, .go = 5, .out = .cubic },
    .{ .move = "od_reap", .frame = 2, .hold = 9, .go = 3 },
    .{ .move = "od_reap", .frame = 3, .hold = 16, .go = -9, .out = .cubic },
    .{ .move = "od_reap", .frame = 4, .hold = 11, .go = -2 },
} ++ cyborg_ideas.stand("idle", 2);
const thrown = cyborg_ideas.start_of(&keys, 2);
const pinned = thrown + 4;
const cut_at = cyborg_ideas.start_of(&keys, 9);
const ripped = cyborg_ideas.start_of(&keys, 11);
const flung = cyborg_ideas.start_of(&keys, 12);

pub fn draw(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(start, &keys);
    const still = try lab.layer(cast);
    try lab.crab(still, cast, 0, mob, .{ .shaded = false });
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const walk = 26 * (1 - lab.part(t, 0, pinned));
        const x = mob + walk + if (since(t, pinned)) |age| tug(age) else 0;
        if (t < ripped) {
            const head = if (t < pinned) [2]f64{ x - 36, nail[1] } else nail;
            shadow(c, still, x, head, t);
        } else scar(c, t - ripped);
        try sufferer(c, cast, still, t, x);
        if (t >= pinned and t < ripped + 2) knife(
            c,
            nail,
            118,
            if (t < pinned + 9 and t % 2 == 0) 1 else 0,
        );
        if (since(t, pinned)) |age| {
            if (age < 3) form_fx.star(
                c,
                nail[0],
                nail[1],
                7 - float(age) * 2,
                4,
                &.{ .snow, .pink },
            );
            lab.chips(
                c,
                age,
                nail[0],
                nail[1],
                .{ .count = 6, .life = 16, .colors = &.{ .lime, .rust, .purple } },
            );
        }
        cyborg_ideas.trail(c, cast, &poses, t);
        cyborg_ideas.body(c, cast, pose, null);
        const hand = cast.mark("fist", pose);
        if (t >= 14 and t < thrown) knife(c, .{ hand[0] + 5, hand[1] - 5 }, -45, 0);
        if (t >= thrown and t < pinned) {
            const u = float(t - thrown + 1) / 4;
            const at = lab.mix_at(.{ hand[0] + 4, hand[1] }, nail, u);
            for (0..3) |k| {
                const y = at[1] - 3 + float(k) * 2;
                c.line(
                    at[0] - 26 + float(k * 5),
                    y - 6,
                    at[0] - 9,
                    y - 1,
                    &.{if (k == 1) .snow else .pink},
                );
            }
            knife(c, at, 12, 0);
        }
        if (t >= cut_at - 6 and t < ripped - 6) sword(c, hand, t);
        if (since(t, cut_at)) |age| carve(c, age);
        if (since(t, ripped)) |age| cloth(c, still, hand, age, since(t, flung));
    }
}

// it pulls to get away, is yanked back, pulls again, weaker
fn tug(age: usize) f64 {
    const beat = float(age % 13) / 13;
    const strong = @max(1.5, 8 - float(age) * 0.09);
    if (age > ripped - pinned) return 0;
    return strong * if (beat < 0.75) ease.out(.cubic, beat / 0.75) else 1 - (beat - 0.75) * 4;
}

fn sufferer(c: Canvas, cast: Cast, still: Canvas, t: usize, x: f64) !void {
    if (since(t, ripped + 5)) |age| return ash(c, still, age);
    const cut = since(t, cut_at + 2);
    const hurt = cut != null and cut.? < 12 or t >= pinned and t < pinned + 5 or t >= ripped;
    try lab.crab(c, cast, t, x, .{
        .walks = true,
        .flip = t < pinned + 6,
        .hurt = if (hurt) (t / 3) % 3 else null,
        .solid = if (t == pinned or t == cut_at + 2 or t == cut_at + 3) .snow else null,
        .shaded = false,
    });
    if (cut) |age| if (age < 9) {
        const long = 17 - float(age);
        const lanes: []const Color = if (age < 3) &.{
            .pink,
            .snow,
            .snow,
            .pink,
        } else &.{ .purple, .pink };
        c.line(x - long, ground - 15, x + long, ground - 3, lanes);
        lab.chips(
            c,
            age,
            x,
            ground - 9,
            .{
                .count = 9,
                .way = -150,
                .fan = 140,
                .life = 16,
                .colors = &.{ .snow, .pink, .purple },
            },
        );
    };
}

// its shape laid over the grass to the head's point, stretched as it pulls
fn shadow(c: Canvas, still: Canvas, x: f64, head: [2]f64, t: usize) void {
    var up: f64 = 0;
    while (up < tall) : (up += 0.25) {
        const u = up / tall;
        const middle = lab.mix_at(.{ x, ground + 1 }, head, u);
        const thin = 1 - u * 0.25;
        var dx: f64 = -13;
        while (dx <= 13) : (dx += 0.5) {
            const index = still.index_at(mob + dx, ground - up) orelse 0;
            if (index == 0) continue;
            const px = middle[0] + dx * thin * 0.75;
            const py = middle[1] + dx * 0.24;
            const lit = t >= cut_at and t < cut_at + 3;
            c.put(px, py, pick: {
                if (lit) break :pick .pink;
                if (u > 0.8) break :pick .ink;
                break :pick .navy;
            });
        }
    }
}

// bare earth where the shadow lay
fn scar(c: Canvas, age: usize) void {
    var x: f64 = nail[0] - 6;
    while (x < mob + 8) : (x += 1) {
        for (0..5) |row| {
            const y = ground + 1 + float(row);
            const edge = (x - nail[0]) / (mob - nail[0]);
            if (@abs(y - lab.mix(nail[1], ground + 1, edge)) > 2.2) continue;
            if (lab.torn(x, y, 3, float(age) / 34)) continue;
            lab.turf(c, x, y, if (row % 2 == 0) .rust else .wine);
        }
    }
}

fn knife(c: Canvas, at: [2]f64, deg: f64, quiver: f64) void {
    const a = std.math.degreesToRadians(deg);
    const ux = @cos(a);
    const uy = @sin(a);
    const grip = [2]f64{ at[0] - ux * 9 + quiver * 2, at[1] - uy * 9 };
    const neck = [2]f64{ at[0] - ux * 5 + quiver, at[1] - uy * 5 };
    c.line(grip[0] - ux, grip[1] - uy, at[0] + ux, at[1] + uy, &.{ .ink, .ink, .ink, .ink });
    c.line(neck[0], neck[1], at[0], at[1], &.{ .snow, .pink });
    c.line(grip[0], grip[1], neck[0], neck[1], &.{ .purple, .purple });
    c.line(neck[0] + uy * 2, neck[1] - ux * 2, neck[0] - uy * 2, neck[1] + ux * 2, &.{.sand});
}

fn sword(c: Canvas, hand: [2]f64, t: usize) void {
    const down = t >= cut_at;
    const deg: f64 = if (down) 38 else -118;
    const long: f64 = if (t + 2 >= ripped - 6) 6 else 14;
    const a = std.math.degreesToRadians(deg);
    const tip = [2]f64{ hand[0] + @cos(a) * long, hand[1] + @sin(a) * long };
    c.line(hand[0], hand[1], tip[0], tip[1], &.{ .ink, .purple, .purple, .ink });
    c.line(hand[0], hand[1], tip[0] + @cos(a), tip[1] + @sin(a), &.{ .pink, .snow });
}

// the blow on the ground: a flat crescent and a lit wound in the shadow
fn carve(c: Canvas, age: usize) void {
    if (age < 5) slash.sweep(c, .{
        .cx = nail[0] - 16,
        .cy = ground - 8,
        .r0 = 19,
        .r1 = 25,
        .a0 = -118,
        .a1 = 46,
        .thick = 8 - float(age) * 1.5,
        .bands = if (age < 2) &.{ .snow, .snow, .pink, .purple } else &.{ .pink, .pink, .purple },
        .eat = ([_]f64{ 0, 0.1, 0.42, 0.68, 0.86 })[age],
        .breaks = @min(1, age / 2),
        .feather = 4,
        .floor = ground + 6,
    });
    if (age < 12) {
        const long = 13 - float(age) * 0.7;
        c.line(
            nail[0] + 8 - long,
            ground + 1,
            nail[0] + 8 + long,
            ground + 6,
            if (age < 4) &.{ .snow, .snow } else &.{.pink},
        );
    }
    lab.chips(
        c,
        age,
        nail[0] + 6,
        ground + 3,
        .{ .count = 10, .way = -70, .fan = 130, .colors = &.{ .pink, .purple, .navy, .navy } },
    );
}

// the shadow torn up by its head: it leaves the ground from the fist on, hangs, is flung away
fn cloth(c: Canvas, still: Canvas, hand: [2]f64, age: usize, away: ?usize) void {
    const old = float(age);
    const swing = if (away) |f| ease.out(.cubic, @min(1, float(f + 1) / 6)) else 0;
    const gone = if (away) |f| (float(f) - 5) / 12 else 0;
    if (gone >= 1) return;
    const root = [2]f64{ hand[0] + 2, hand[1] - 2 };
    var up: f64 = 0;
    while (up < tall) : (up += 0.2) {
        const u = up / tall;
        const from = lab.mix_at(.{ mob, ground + 1 }, nail, u);
        const loose = std.math.clamp((old - (1 - u) * 6) / 4, 0, 1);
        const hang = (1 - u) * 30;
        const flap = @sin(old * 0.55 - hang * 0.28) * hang * 0.13;
        const a = lab.mix(0.35 + 0.9 * @min(1, old / 14), 2.75, swing);
        const to = [2]f64{
            root[0] + @cos(a) * hang + flap * @sin(a),
            root[1] + @sin(a) * hang * 0.9 + flap * @cos(a),
        };
        const middle = lab.mix_at(from, to, ease.out(.cubic, loose));
        const wide = 0.9 * (0.45 + 0.65 * (1 - u));
        var dx: f64 = -13;
        while (dx <= 13) : (dx += 0.5) {
            const index = still.index_at(mob + dx, ground - up) orelse 0;
            if (index == 0) continue;
            if (lab.torn(dx, up, 3, gone)) continue;
            const across = dx * wide;
            const px = middle[0] + across * lab.mix(1, @sin(a), loose);
            const py = middle[1] - across * lab.mix(0, @cos(a), loose);
            const rim = (still.index_at(mob + dx - 1, ground - up) orelse 0) == 0;
            const fold = @sin(old * 0.55 - hang * 0.28 + dx * 0.35);
            c.put(
                px,
                py,
                pick: {
                    if (rim) break :pick .pink;
                    if (fold > 0.55) break :pick .purple;
                    if (fold < -0.6) break :pick .ink;
                    break :pick .navy;
                },
            );
        }
    }
    if (age < 14) lab.chips(
        c,
        age,
        nail[0] + 14,
        ground + 2,
        .{ .count = 12, .fan = 160, .speed = 3, .colors = &.{ .lime, .rust, .wine } },
    );
}

// without its shadow it has no weight: pale, then flakes that the air carries up
fn ash(c: Canvas, still: Canvas, age: usize) void {
    const old = float(age);
    if (age > 40) return;
    var y: f64 = ground - 20;
    while (y < ground + 2) : (y += 1) {
        var x: f64 = mob - 16;
        while (x < mob + 16) : (x += 1) {
            const index = still.index_at(x, y) orelse continue;
            if (index == 0) continue;
            const column: usize = @intFromFloat(@floor(x / 3));
            const row: usize = @intFromFloat(@floor(y / 2));
            const late = (x - mob + 16) * 0.35 + (y - ground + 20) * 0.35 + form_fx.noise(
                column,
                row,
            ) * 6;
            const free = @max(0, old - 6 - late);
            const color: Color = pick: {
                if (index == lab.index_of(.ink)) break :pick (if (free > 4) .navy else .blue);
                if (free > 8) break :pick .blue;
                if (free > 0 or index == lab.index_of(.navy)) break :pick .sky;
                break :pick .snow;
            };
            if (free > 13 + form_fx.noise(row, column) * 5) continue;
            const drift = free * (0.7 + form_fx.noise(row, column + 4));
            c.put(
                x + drift,
                y - free * free * 0.05 - @sin(free * 0.5 + float(column)) * @min(3, free * 0.4),
                color,
            );
        }
    }
}
