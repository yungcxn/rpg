//! stored cuts: thin seams stay in the air; the click that puts the blade out opens them all

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const hew = @import("hew.zig");

const float = hew.float;
const since = hew.since;
const ground = hew.ground;

const beats = hew.rest(1) ++ [_]hew.Beat{
    .{ .move = "hv_stored", .frame = 0, .hold = 6, .lean = -2, .go = 2 },
    .{ .move = "hv_stored", .frame = 1, .hold = 6, .go = 14, .lean = 8, .out = .cubic },
    .{ .move = "hv_stored", .frame = 3, .hold = 5, .go = 15, .lean = 7 },
    .{ .move = "hv_back", .frame = 1, .hold = 3, .go = 5, .lift = 3, .face = -1 },
    .{ .move = "hv_stored", .frame = 2, .hold = 7, .go = 7, .lift = 11, .lean = -4, .out = .cubic },
    .{ .move = "hv_stored", .frame = 3, .hold = 5, .go = 15, .lean = 6 },
    .{ .move = "hv_front", .frame = 2, .hold = 3, .go = 5, .face = -1 },
    .{ .move = "hv_stored", .frame = 0, .hold = 2, .go = 3, .lean = -3 },
    .{ .move = "hv_stored", .frame = 1, .hold = 7, .go = 14, .lean = 9, .out = .cubic },
    .{ .move = "hv_stored", .frame = 4, .hold = 17, .go = 16, .lean = -1, .out = .cubic },
    .{ .move = "hv_stored", .frame = 5, .hold = 8, .lean = 2 },
    .{ .move = "hv_stored", .frame = 6, .hold = 14, .lean = -2 },
} ++ hew.rest(3);

const Seam = struct { x: f64, y: f64, deg: f64, at: usize, long: f64 };
const cuts = [3]Seam{
    .{ .x = 47, .y = ground - 10, .deg = 24, .at = hew.start_of(&beats, 2), .long = 17 },
    .{ .x = 84, .y = ground - 14, .deg = -76, .at = hew.start_of(&beats, 5), .long = 18 },
    .{ .x = 119, .y = ground - 10, .deg = -28, .at = hew.start_of(&beats, 9), .long = 17 },
};
const click = hew.start_of(&beats, 11) + 5;
const still = 6;
const opened = click + still;
const walk_end = click - 3;

pub fn draw(cast: hew.Cast, out: []Canvas) !void {
    const poses = hew.plan(50, &beats);
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const held = t >= click and t < opened + 3;
        if (t >= opened and t < opened + 14) for (cuts) |s| {
            hew.glow(c, s.x, 30, 1 - hew.part(t, opened, 14));
        };
        for (cuts, 0..) |s, k| crab(c, cast, s, k, t);
        if (pose.key == 3 or pose.key == 6 or pose.key == 5) hew.echoes(c, cast, &poses, t, 12, 2);
        const puff = t >= opened and t < opened + 2;
        hew.body(c, cast, pose, if (puff) .pink else null);
        const at = hew.hand(cast, pose, "hand");
        const off = hew.part(t, click - 4, 4);
        const deg: f64 = switch (pose.key) {
            1, 8 => 160,
            2, 9 => 20,
            3, 6 => 168,
            4, 7 => 100,
            5 => -70,
            10 => -84,
            11 => -80,
            else => hew.over_shoulder,
        };
        const lit = if (t < click) 1 - off else hew.eased(.cubic, t, opened + 22, 6);
        try hew.blade(c, cast, at, deg, 14 * lit);
        for (cuts, 0..) |s, k| if (since(t, s.at)) |age| if (age < 6) {
            const wide: f64 = if (k == 1) 0.75 else 1;
            hew.crescent(c, .{
                .x = pose.x - 2,
                .y = ground - 11 - pose.lift,
                .rx = 21 * wide,
                .ry = if (k == 1) 24 else 13,
                .a0 = if (k == 1) 110 else -200,
                .a1 = if (k == 1) -80 else 30,
                .thick = 0.26,
                .ramp = &.{ .pink, .red, .wine, .navy },
                .eat = float(age) * 0.17,
                .cool = float(age) * 0.12,
                .seed = k,
            });
        };
        if (held) form_fx.dim(c);
        for (cuts, 0..) |s, k| try seam(cast, c, s, k, t);
        if (since(t, click)) |age| {
            if (age < 5) form_fx.star(c, at[0], at[1] - 2, 6 - float(age), 4 - float(age) * 0.6, &.{
                .snow,
                .sand,
            });
        }
    }
}

fn crab(c: Canvas, cast: hew.Cast, s: Seam, k: usize, t: usize) void {
    const left = float(walk_end -| t);
    const age = since(t, opened);
    const fly = hew.part(t, opened + 5, 14);
    const way: f64 = pick: {
        if (k == 0) break :pick -1;
        if (k == 1) break :pick 0.2;
        break :pick 0.5;
    };
    const frozen = t >= click and age == null;
    hew.crab(c, cast, if (frozen) click else t, .{
        .x = s.x - 1 - left * 1.55 + way * 15 * hew.eased(.cubic, t, opened + 5, 14),
        .face = 1,
        .walks = t < walk_end,
        .lift = 4 * fly * (1 - fly) * 14,
        .turn = std.math.copysign(@as(f64, hew.tau), way) * fly,
        .hurt = if (age != null and t < opened + 28) 1 else null,
        .solid = if (age) |a| (if (a < 2) .ink else null) else null,
        .slip = if (age) |a| 3.4 * (1 - hew.part(a, 4, 7)) else 0,
        .cut_deg = s.deg,
    });
    if (since(t, opened + 19)) |down| hew.dust(c, s.x + way * 15, down, 0, 2.6, k);
}

fn seam(cast: hew.Cast, c: Canvas, s: Seam, k: usize, t: usize) !void {
    const born = since(t, s.at + 2) orelse return;
    const cos = @cos(s.deg * hew.rad);
    const sin = @sin(s.deg * hew.rad);
    const age = since(t, opened) orelse {
        const grown = @min(1, float(born + 1) / 4);
        // a glint runs down each now and then, all of them at the click
        const idle_glint = @mod(float(born) / 9 + float(k) * 0.3, 2.6) - 1;
        const last_glint = float(t -| click) / still * 2 - 1;
        const glint = if (t >= click) last_glint else idle_glint;
        var d = -s.long * grown;
        while (d <= s.long * grown) : (d += 0.5) {
            const u = d / s.long;
            const bright = @abs(u - glint) < 0.16;
            const px = s.x + cos * d;
            const py = s.y + sin * d;
            if (py > ground + 1) continue;
            if (@abs(u) < 0.75) c.put(px, py + 1, .ink);
            const cold: hew.Color = if (@abs(u) < 0.6) .pink else .red;
            c.put(px, py, if (bright or t >= click) .snow else cold);
        }
        if (@abs(glint) < 1) {
            const at = glint * s.long;
            form_fx.star(c, s.x + cos * at, s.y + sin * at, 2, 2, &.{ .snow, .pink });
        }
        return;
    };
    if (age < 11) {
        const top = try hew.sheet(cast, c);
        const long = s.long * (1.35 + 0.7 * hew.eased(.quart, t, opened, 5));
        const wide = ([11]f64{ 4, 8.5, 9, 7.5, 6, 4.6, 3.4, 2.4, 1.6, 1, 0.6 })[age];
        const shut = float(age -| 3) / 8;
        var d = -long;
        while (d <= long) : (d += 0.4) {
            const u = @abs(d) / long;
            const torn = @min(1, float(age) / 3) * 1.6;
            const ragged = (hew.noise(@intFromFloat(d + long), k + age / 2) - 0.5) * torn;
            const half = wide * (1 - std.math.pow(f64, u, 1.5)) * 0.5 + ragged * (1 - u);
            var e = -half;
            while (e <= half) : (e += 0.4) {
                const depth = @abs(e) / @max(0.3, half) + shut * 0.8;
                const rim: hew.Color = if (depth < 0.85) .pink else .red;
                const color = if (depth < 0.55) .snow else rim;
                const py = s.y + sin * d + cos * e;
                if (py < ground + 3) top.put(s.x + cos * d - sin * e, py, color);
            }
        }
        hew.lay(c, top, .wine);
        // the cut goes on past the crab as a scratch in the air
        const far = long * (1.05 + float(age) * 0.05);
        if (age < 6) for ([2]f64{ -1, 1 }) |side| {
            const from = hew.point(.{ s.x, s.y }, s.deg, side * long);
            const to = hew.point(.{ s.x, s.y }, s.deg, side * (far + 6));
            c.line(from[0], from[1], to[0], to[1], &.{.snow});
        };
    }
    hew.spray(c, .{
        .x = s.x,
        .y = s.y,
        .age = age,
        .count = 10,
        .deg = s.deg,
        .fan = 14,
        .speed = 5.5,
        .life = 18,
        .seed = k + 3,
    });
    hew.spray(c, .{
        .x = s.x,
        .y = s.y,
        .age = age,
        .count = 10,
        .deg = s.deg + 180,
        .fan = 14,
        .speed = 5.5,
        .life = 18,
        .seed = k + 13,
    });
    hew.spray(c, .{
        .x = s.x,
        .y = ground,
        .age = age,
        .count = 7,
        .deg = -90,
        .fan = 60,
        .speed = 2.6,
        .life = 26,
        .fall = 0.1,
        .bit = .grass,
        .seed = k + 23,
    });
}
