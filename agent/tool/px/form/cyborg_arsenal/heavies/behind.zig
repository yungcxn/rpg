//! behind you: under the rearing crab on his back, round in the skid, up through it from behind

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const hew = @import("hew.zig");

const float = hew.float;
const since = hew.since;
const ground = hew.ground;

const beats = hew.rest(1) ++ [_]hew.Beat{
    .{ .move = "hv_behind", .frame = 0, .hold = 6, .go = -2, .lean = 3 },
    .{ .move = "hv_behind", .frame = 0, .hold = 5, .go = 20, .lean = 9 },
    .{ .move = "hv_behind", .frame = 1, .hold = 6, .go = 34, .lean = -7 },
    .{ .move = "hv_behind", .frame = 2, .hold = 6, .go = 27, .lean = -9 },
    .{ .move = "hv_front", .frame = 2, .hold = 3, .go = 8, .lean = -3 },
    .{ .move = "hv_behind", .frame = 3, .hold = 9, .go = 10, .lean = 5, .face = -1, .out = .cubic },
    .{ .move = "hv_behind", .frame = 4, .hold = 2, .go = -10, .lean = 8, .face = -1 },
    .{
        .move = "hv_behind",
        .frame = 5,
        .hold = 12,
        .go = -7,
        .lift = 13,
        .lean = -3,
        .face = -1,
        .out = .cubic,
    },
    .{ .move = "hv_behind", .frame = 5, .hold = 4, .go = 1, .lean = -2, .face = -1 },
    .{ .move = "hv_behind", .frame = 3, .hold = 8, .lean = 4, .face = -1 },
    .{ .face = -1, .hold = 18 },
} ++ hew.turned_rest(2);

const slide = hew.start_of(&beats, 3);
const skid = hew.start_of(&beats, 5);
const cut = hew.start_of(&beats, 8);
const crab_x = 88.0;
const airtime = 25;

pub fn draw(cast: hew.Cast, out: []Canvas) !void {
    const poses = hew.plan(32, &beats);
    for (out, 0..) |c, t| {
        const pose = poses[t];
        burning(c, &poses, t);
        if (t >= cut and t < cut + 9) hew.glow(c, crab_x + 8, 38, 1 - hew.part(t, cut, 9));
        crab(c, cast, t);
        if (t > slide and t < skid + 4) hew.echoes(c, cast, &poses, t, slide, 2);
        const rising = since(t, cut);
        if (rising) |age| if (age < 8) {
            const top = try hew.sheet(cast, c);
            hew.crescent(top, .{
                .x = poses[cut].x - 1,
                .y = ground - 17,
                .rx = 31,
                .ry = 34,
                .a0 = 62,
                .a1 = 272,
                .thick = 0.6 - float(age) * 0.03,
                .eat = ([8]f64{ 0, 0, 0.14, 0.32, 0.5, 0.66, 0.8, 0.9 })[age],
                .cool = ([8]f64{ -0.25, -0.05, 0.05, 0.15, 0.25, 0.35, 0.45, 0.6 })[age],
                .seed = age / 2,
                .floor = ground + 2,
            });
            hew.lay(c, top, .wine);
        };
        hew.body(c, cast, pose, null);
        const at = hew.hand(cast, pose, "hand");
        const deg: f64 = switch (pose.key) {
            1 => 160,
            2 => 172,
            3, 4 => 164,
            5 => 120,
            6 => 20 - float(pose.age) * 1.5,
            7 => 60,
            8 => -110 + float(@min(pose.age, 6)) * 4,
            9 => -80,
            10 => 30,
            11 => 180 - hew.over_shoulder,
            else => hew.over_shoulder,
        };
        try hew.blade(c, cast, at, deg, 14);
        for (0..9) |k| if (since(t, slide + k * 2)) |age| {
            const spot = poses[slide + k * 2].x - 9;
            hew.spray(c, .{
                .x = spot,
                .y = ground,
                .age = age,
                .count = 5,
                .deg = -155,
                .fan = 22,
                .speed = 3.6,
                .life = 15,
                .seed = k,
            });
            if (k % 2 == 0) hew.spray(c, .{
                .x = spot + 10,
                .y = ground,
                .age = age,
                .count = 3,
                .deg = -110,
                .fan = 40,
                .speed = 2.4,
                .life = 26,
                .fall = 0.11,
                .bit = .grass,
                .seed = k + 30,
            });
        };
        if (since(t, skid + 2)) |age| hew.dust(c, poses[skid + 5].x + 4, age, 1, 3.6, 4);
        if (rising) |age| {
            hew.splinters(c, .{ crab_x + 6, ground - 12 }, age, -100, 17, 6);
            hew.spray(c, .{
                .x = crab_x + 6,
                .y = ground - 10,
                .age = age,
                .count = 18,
                .deg = -100,
                .fan = 45,
                .speed = 5.2,
                .life = 20,
                .seed = 77,
            });
        }
    }
}

// it rears for the blow, he is gone under it; it looks round too late
fn crab(c: Canvas, cast: hew.Cast, t: usize) void {
    const down = cut + airtime;
    if (since(t, cut)) |age| {
        const fly = hew.part(t, cut, airtime);
        const again = hew.part(t, down, 8);
        hew.crab(c, cast, t, .{
            .x = crab_x - 34 * fly - 5 * again,
            .lift = 36 * 4 * fly * (1 - fly) + 4 * 4 * again * (1 - again) + 1,
            .turn = -fly * std.math.pi * 3,
            .hurt = if (fly < 1) 1 else (t / 4) % 3,
            .solid = if (age < 3) .snow else null,
            .face = 1,
        });
        if (since(t, down)) |old| hew.dust(c, crab_x - 34, old, 0, 3.4, 3);
        return;
    }
    const rears = hew.eased(.cubic, t, slide - 6, 7) * (1 - hew.eased(.quart, t, skid - 1, 4));
    hew.crab(c, cast, t, .{
        .x = crab_x + rears * 2,
        .lift = rears * 13,
        .turn = rears * 0.5,
        .face = if (t >= cut - 5) 1 else -1,
    });
    if (since(t, skid + 2)) |age| hew.dust(c, crab_x - 6, age, -1, 2.4, 5);
}

// the reversed blade drags along: a burning line under the whole slide
fn burning(c: Canvas, poses: []const hew.Pose, t: usize) void {
    if (t < slide) return;
    const healed = hew.part(t, 106, 20);
    for (slide..@min(t, skid + 5)) |then| {
        var x = poses[then].x - 11;
        const end = poses[then + 1].x - 11;
        const old = t - then;
        while (x < end) : (x += 1) {
            if (!Canvas.keep_at(x, ground, 1.05 - healed)) continue;
            const hot: hew.Color = pick: {
                if (old < 4) break :pick .snow;
                if (old < 11) break :pick .sand;
                break :pick .orange;
            };
            const cold: hew.Color = if (old < 40) .red else .wine;
            c.put(x, ground + 1, if (old < 20) hot else cold);
            c.put(x, ground + 2, .ink);
            const lick = 4 * hew.noise(@intFromFloat(x), t / 3) - float(old) * 0.13;
            const color: hew.Color = if (old < 8) .sand else .orange;
            if (lick > 0.6) c.line(x, ground, x, ground - lick, &.{color});
        }
    }
}
