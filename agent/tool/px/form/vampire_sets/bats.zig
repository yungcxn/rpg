//! set b, the bats: flick, the sent cloud (levels 1 and 2), roost (blind), carry (lift)

const std = @import("std");
const Env = @import("../Env.zig");
const Canvas = @import("../Canvas.zig");
const FormStrip = @import("../Strip.zig");
const form_fx = @import("../fx.zig");
const vampire_sets = @import("../vampire_sets.zig");

const float = form_fx.float;
const noise = form_fx.noise;
const gy = vampire_sets.side_ground;

const flick_cycle = 18;
const flick_frames = [flick_cycle]u8{ 0, 0, 1, 1, 1, 2, 2, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5 };
const flick_out = 5;
const flight = 7;
const nip = 3;
const home = 8;

/// three flicks: a bat out of the coat at the crab ahead, a nip, its drop flies home; the
/// third drop makes a stack
fn flick(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "flick");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 40;
    const mob_x: f64 = 134;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(21);
        const cycle: usize = @min(t / flick_cycle, 2);
        const local = t - cycle * flick_cycle;
        const frame: usize = if (t >= 3 * flick_cycle) 5 else flick_frames[local];
        var caught: usize = 0;
        for (0..3) |k| if (t >= k * flick_cycle + flick_out + flight + nip + home) {
            caught += 1;
        };
        const stacks: f64 = if (caught == 3) 1 else 0;
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        var struck: ?usize = null;
        for (0..3) |k| if (vampire_sets.since(t, k * flick_cycle + flick_out + flight)) |age| {
            if (age < nip + 2) struck = age;
        };
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = mob_x,
            .gy = gy,
            .hurt = if (struck) |a| (if (a < 4) a / 2 else null) else null,
            .flash = struck == 0,
        });
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const chest = [2]f64{ cx + 2, gy - 13 };
        for (0..3) |k| {
            const start = k * flick_cycle + flick_out;
            const age = vampire_sets.since(t, start) orelse continue;
            const hand = cast.vampire.mark("hand", 2, cx, gy);
            const target = [2]f64{ mob_x - 6, gy - 14 };
            if (age < flight) {
                const u = vampire_sets.ease_out(float(age) / flight);
                const at = vampire_sets.arc_at(.{ hand.x + 2, hand.y }, target, 10, u);
                vampire_sets.bat(c.*, at[0], at[1], vampire_sets.bat_beat(t, k));
                if (age < 2) c.mist(hand.x + 1, hand.y, 3, 2, 0.6, float(t));
            } else if (age < flight + nip) {
                const a = float(age - flight) * 2.1;
                vampire_sets.bat(
                    c.*,
                    target[0] + @cos(a) * 3,
                    target[1] + 2 + @sin(a) * 2,
                    age % 3,
                );
                vampire_sets.hit(c.*, target[0] + 1, target[1] + 5, age - flight, false);
            } else if (age < flight + nip + home) {
                const back = age - flight - nip;
                const u = float(back) / home;
                vampire_sets.bat(
                    c.*,
                    target[0] + 6 + float(back) * 3,
                    target[1] - 4 - float(back) * 3,
                    vampire_sets.bat_beat(t, k),
                );
                vampire_sets.arc_drop(
                    c.*,
                    .{ target[0], target[1] + 6 },
                    chest,
                    12,
                    vampire_sets.ease_in(u),
                );
            } else if (age < flight + nip + home + 6) {
                vampire_sets.pop(c.*, chest[0], chest[1], age - flight - nip - home);
            }
        }
        vampire_sets.pending(c.*, cx, gy, caught % 3, t);
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

const cloud_keys = vampire_sets.timeline(&.{
    .{ 0, 2 }, .{ 1, 8 }, .{ 2, 10 }, .{ 3, 2 }, .{ 4, 4 },
    .{ 5, 6 }, .{ 6, 4 }, .{ 7, 4 },  .{ 8, 1 },
});
const gather_from = 2;
const stage_two = 10;
const release = 20;
const sweep = 18;

// where a bat clings on the coat while the cloud gathers (dx, dy from the feet)
const perches = [_][2]f64{
    .{ -5, -14 }, .{ 4, -12 }, .{ -3, -6 }, .{ 5, -5 },  .{ -6, -9 },
    .{ 2, -17 },  .{ 6, -9 },  .{ -1, -3 }, .{ 0, -10 },
};

/// the sent cloud: the bats gather on the coat in two stages, then sweep out 5 tiles along
/// the facing nipping every crab they pass; level 2 more bats, a wider fan, they turn and come
/// home, each healing as it dives into the coat
fn cloud_strip(env: Env, comptime level: u2) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "cloud");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 34;
    const crabs = [_]f64{ 86, 118, 150 };
    const count: usize = if (level == 1) 9 else 14;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(22);
        const frame = cloud_keys[t];
        const lead = vampire_sets.ease_out(float(t -| release) / sweep);
        const front_x = cx + 10 + lead * 92;
        var drops: usize = 0;
        for (crabs) |mx| if (t >= release and front_x > mx - 4) {
            drops += 1;
        };
        const passed = [3]?usize{ passing(
            t,
            crabs[0],
            cx,
        ), passing(t, crabs[1], cx), passing(t, crabs[2], cx) };
        const stacks: f64 = if (drops == 3 and t > release + sweep) 1 else 0;
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        for (crabs, passed) |mx, age| {
            const hurt: ?usize = if (age) |a| (if (a < 6) a / 2 else null) else null;
            try vampire_sets.crab(
                c.*,
                env.arena,
                cast,
                t,
                .{ .x = mx, .gy = gy, .hurt = hurt, .flash = age == 0 },
            );
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        for (0..count) |b| {
            const arrive = gather_from + (if (b < 4) b * 2 else stage_two - gather_from + (b - 4));
            if (t < arrive) continue;
            if (t < release) {
                const perch = perches[b % perches.len];
                const settle = vampire_sets.ease_out(float(t - arrive) / 5);
                const from = [2]f64{ cx - 30 + noise(b, 1) * 60, gy - 40 };
                const x = vampire_sets.lerp(from[0], cx + perch[0], settle);
                const y = vampire_sets.lerp(from[1], gy + perch[1], settle);
                if (settle < 1) vampire_sets.bat(
                    c.*,
                    x,
                    y,
                    vampire_sets.bat_beat(t, b),
                ) else vampire_sets.bat_clinging(c.*, x + float(t % 3 / 2), y);
                continue;
            }
            const spread = if (level == 1) 6.0 else 6.0 + lead * 10;
            const lag = noise(b, 7) * 18;
            const x = front_x - lag;
            const wobble = @sin(float(t) * 0.7 + float(b) * 1.9) * 2;
            var y = gy - 14 + (noise(b, 3) - 0.5) * 2 * spread + wobble;
            var bx = x;
            if (level == 1 and t > release + sweep) {
                const away = float(t - release - sweep);
                bx += away * (1.5 + noise(b, 4));
                y -= away * away * 0.18 * (0.6 + noise(b, 5));
            }
            if (level == 2 and t > release + sweep - 2) {
                const back = vampire_sets.ease_in(float(t - release - sweep + 2) / 14);
                const loop = back * std.math.pi;
                bx = vampire_sets.lerp(x, cx + 2, back) + @sin(loop) * 10;
                y = vampire_sets.lerp(y, gy - 12, back) - @sin(loop) * (16 + noise(b, 6) * 8);
                if (back >= 1) continue;
                if (back > 0.88) vampire_sets.hit(
                    c.*,
                    cx + 2 + (noise(b, 8) - 0.5) * 8,
                    gy - 12,
                    0,
                    false,
                );
            }
            vampire_sets.bat(c.*, bx, y, vampire_sets.bat_beat(t, b));
        }
        for (crabs, passed) |mx, age| {
            const a = age orelse continue;
            vampire_sets.hit(c.*, mx - 5, gy - 9, a, false);
            vampire_sets.arc_drop(
                c.*,
                .{ mx - 4, gy - 8 },
                .{ cx + 2, gy - 13 },
                14,
                vampire_sets.ease_in(float(a) / 10),
            );
            if (a >= 10) vampire_sets.pop(c.*, cx + 2, gy - 13, a - 10);
        }
        if (level == 2 and t > release + sweep + 8) {
            const heal = t - release - sweep - 8;
            for (0..3) |k| {
                const y = gy - 20 - float((heal + k * 3) % 9);
                if (heal % 2 == 0) c.put(cx - 5 + float(k) * 5, y, .pink);
                c.put(cx - 5 + float(k) * 5, y + 1, .snow);
            }
        }
        vampire_sets.pending(c.*, cx, gy, if (stacks > 0) 0 else drops, t);
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

fn passing(t: usize, mob_x: f64, cx: f64) ?usize {
    var k: usize = release;
    while (k <= t) : (k += 1) {
        const front = cx + 10 + vampire_sets.ease_out(float(k - release) / sweep) * 92;
        if (front > mob_x - 4) return t - k;
    }
    return null;
}

fn cloud(env: Env) ![]Canvas {
    return cloud_strip(env, 1);
}

fn cloud2(env: Env) ![]Canvas {
    return cloud_strip(env, 2);
}

const roost_keys = vampire_sets.timeline(
    &.{ .{ 0, 2 }, .{ 1, 4 }, .{ 2, 4 }, .{ 3, 4 }, .{ 4, 4 }, .{ 5, 1 } },
);
const roost_leave = 6;
const roost_land = 15;
const roost_turn = 20;
const roost_jab = 26;
const roost_free = 44;

/// roost: a knot of bats clings round a crab's head; blind, it turns away and jabs its
/// neighbour; the bats leave, each with a drop
fn roost(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "roost");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 40;
    const blind_x: f64 = 112;
    const other_x: f64 = 150;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(23);
        const frame = roost_keys[t];
        var caught: usize = 0;
        for (0..5) |b| if (t >= roost_free + b * 2 + 8) {
            caught += 1;
        };
        const stacks: f64 = if (caught >= 3) 1 else 0;
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        const struck = vampire_sets.since(t, roost_jab + 3);
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = other_x,
            .gy = gy,
            .hurt = if (struck) |a| (if (a < 6) a / 2 else null) else null,
            .flash = struck == 0,
        });
        const turned = t >= roost_turn and t < roost_free + 6;
        const stumble: f64 = if (t >= roost_land and t < roost_free) @sin(
            float(t) * 0.9,
        ) * 1.5 else 0;
        if (vampire_sets.since(t, roost_jab)) |age| if (age < 8) {
            vampire_sets.fx_shadow(c.*, blind_x, gy, 7);
            try cast.jab.put(env.arena, c.*, @min(3, age / 2), blind_x + 4, gy, .{});
        } else {
            try vampire_sets.crab(
                c.*,
                env.arena,
                cast,
                t,
                .{ .x = blind_x + stumble, .gy = gy, .flip = !turned },
            );
        } else {
            try vampire_sets.crab(
                c.*,
                env.arena,
                cast,
                t,
                .{ .x = blind_x + stumble, .gy = gy, .flip = !turned },
            );
        }
        if (struck) |age| vampire_sets.hit(c.*, other_x - 10, gy - 8, age, true);
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hand = cast.vampire.mark("hand", 2, cx, gy);
        const head = [2]f64{ blind_x + stumble + (if (turned) @as(f64, 3) else -3), gy - 16 };
        for (0..5) |b| {
            const age = vampire_sets.since(t, roost_leave + b) orelse continue;
            const fly = roost_land - roost_leave;
            if (age < fly) {
                const u = vampire_sets.ease_out(float(age) / float(fly));
                const at = vampire_sets.arc_at(
                    .{ hand.x + 2, hand.y - 2 },
                    head,
                    6 + float(b) * 3,
                    u,
                );
                vampire_sets.bat(c.*, at[0], at[1], vampire_sets.bat_beat(t, b));
            } else if (t < roost_free + b * 2) {
                const a = float(t) * 0.8 + float(b) * std.math.tau / 5;
                const ring = [2]f64{ head[0] + @cos(a) * 6, head[1] + @sin(a) * 3 };
                if (b % 2 == 0) vampire_sets.bat(
                    c.*,
                    ring[0],
                    ring[1],
                    (t + b) % 3,
                ) else vampire_sets.bat_clinging(
                    c.*,
                    head[0] - 4 + float(b) * 2,
                    head[1] + 2,
                );
            } else {
                const back = t - roost_free - b * 2;
                const u = float(back) / 8;
                vampire_sets.bat(
                    c.*,
                    head[0] + float(back) * 2,
                    head[1] - float(back) * 4,
                    vampire_sets.bat_beat(t, b),
                );
                if (back < 8) vampire_sets.arc_drop(
                    c.*,
                    .{ head[0], head[1] + 4 },
                    .{ cx + 2, gy - 13 },
                    12,
                    vampire_sets.ease_in(u),
                ) else if (back < 14) vampire_sets.pop(c.*, cx + 2, gy - 13, back - 8);
            }
        }
        vampire_sets.pending(c.*, cx, gy, caught % 3, t);
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

const carry_keys = vampire_sets.timeline(&.{
    .{ 0, 2 }, .{ 1, 3 }, .{ 2, 5 }, .{ 3, 5 }, .{ 2, 5 },
    .{ 3, 5 }, .{ 5, 3 }, .{ 6, 6 }, .{ 7, 4 }, .{ 8, 1 },
});
const ring_from = 5;
const command_at = 25;
const grab_at = 30;
const carried_at = 38;
const drop_at = 45;

/// carry: a ring of bats circles overhead, snatches the crab, lifts it, carries it ahead
/// and lets go over another: both struck by the fall
fn carry(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "carry");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 40;
    const start_x: f64 = 84;
    const end_x: f64 = 138;
    const under_x: f64 = 142;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(24);
        const frame = carry_keys[t];
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        const landed = vampire_sets.since(t, drop_at + 3);
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = under_x + (if (landed) |a| @min(6, float(a) * 2) else 0),
            .gy = gy,
            .hurt = if (landed) |a| (if (a < 8) a / 3 else 2) else null,
            .flash = landed == 0,
        });
        var lift: f64 = 0;
        var mx = start_x;
        if (vampire_sets.since(t, grab_at)) |age| lift = vampire_sets.ease_out(float(age) / 8) * 24;
        if (vampire_sets.since(t, carried_at)) |age| mx = vampire_sets.lerp(
            start_x,
            end_x,
            vampire_sets.ease_out(float(age) / 7),
        );
        if (vampire_sets.since(t, drop_at)) |age| lift = 24 * (1 - vampire_sets.ease_in(
            float(age) / 3,
        ));
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = mx,
            .gy = gy,
            .lift = @max(0, lift),
            .hurt = if (t >= grab_at) (t / 3) % 3 else null,
            .flash = landed == 0,
        });
        if (landed) |a| {
            vampire_sets.dust(c.*, end_x + 2, gy, a, 16);
            vampire_sets.hit(c.*, end_x, gy - 8, a, true);
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const top = [2]f64{ mx - 2, gy - lift - 16 };
        for (0..8) |b| {
            const appear = ring_from + b * 2;
            if (t < appear) continue;
            const a = float(t) * 0.35 + float(b) * std.math.tau / 8;
            const ring = [2]f64{ cx + 1 + @cos(a) * 13, gy - 33 + @sin(a) * 4 };
            if (t < command_at) {
                const settle = vampire_sets.ease_out(float(t - appear) / 4);
                vampire_sets.bat(
                    c.*,
                    vampire_sets.lerp(cx + 30, ring[0], settle),
                    vampire_sets.lerp(gy - 50, ring[1], settle),
                    vampire_sets.bat_beat(t, b),
                );
            } else if (t < grab_at) {
                const u = vampire_sets.ease_in(float(t - command_at) / float(grab_at - command_at));
                const spot = [2]f64{ top[0] - 6 + float(b % 4) * 4, top[1] - float(b / 4) * 3 };
                const at = vampire_sets.arc_at(ring, spot, 6, u);
                vampire_sets.bat(c.*, at[0], at[1], vampire_sets.bat_beat(t, b));
            } else if (t < drop_at + 1) {
                const flap = (t * 2 + b) % 3;
                vampire_sets.bat(
                    c.*,
                    top[0] - 6 + float(b % 4) * 4,
                    top[1] - float(b / 4) * 3 - float(flap) * 0.5,
                    flap,
                );
            } else {
                const away = float(t - drop_at);
                vampire_sets.bat(
                    c.*,
                    top[0] - 6 + float(b % 4) * 4 + away * (noise(b, 2) - 0.3) * 3,
                    top[1] - away * 3 - float(b / 4) * 3,
                    vampire_sets.bat_beat(t, b),
                );
            }
        }
        if (t >= ring_from and t < ring_from + 6) {
            const neck = cast.vampire.mark("neck", frame, cx, gy);
            c.put(neck.x, neck.y - 6 - float(t - ring_from), .sky);
        }
        if (lift > 2) for (0..3) |k| {
            if ((t + k) % 3 == 0) c.put(mx - 4 + float(k) * 4, gy - lift + 2 + float(k % 2), .sky);
        };
    }
    return out;
}

const w = vampire_sets.side_w;
const h = vampire_sets.side_h;

pub const strips = [_]FormStrip{
    .{ .name = "set_flick", .frames = vampire_sets.frames, .make = flick, .w = w, .h = h },
    .{ .name = "set_cloud", .frames = vampire_sets.frames, .make = cloud, .w = w, .h = h },
    .{ .name = "set_cloud2", .frames = vampire_sets.frames, .make = cloud2, .w = w, .h = h },
    .{ .name = "set_roost", .frames = vampire_sets.frames, .make = roost, .w = w, .h = h },
    .{ .name = "set_carry", .frames = vampire_sets.frames, .make = carry, .w = w, .h = h },
};
