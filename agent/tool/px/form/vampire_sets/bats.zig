//! set b, the bats: flick, the sent cloud; heavy and heavy hold options (round 3 page)

const std = @import("std");
const palette = @import("palette");
const Env = @import("../Env.zig");
const Canvas = @import("../Canvas.zig");
const FormStrip = @import("../Strip.zig");
const form_fx = @import("../fx.zig");
const vampire_sets = @import("../vampire_sets.zig");

const float = form_fx.float;
const noise = form_fx.noise;
const gy = vampire_sets.side_ground;
const tau = std.math.tau;

/// a bat drawn with its flight fx, its step taken from where its path put it a frame before
fn fly(c: Canvas, at: [2]f64, before: [2]f64, t: usize, seed: usize) void {
    vampire_sets.flyer(c, at[0], at[1], at[0] - before[0], at[1] - before[1], t, seed, gy);
}

const flick_cycle = 18;
const flick_frames = [flick_cycle]u8{ 0, 0, 1, 1, 1, 2, 2, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5 };
const flick_out = 5;
const flight = 7;
const nip_frames = 3;
const home = 9;

/// where a flicked bat is `age` frames after it left the hand, or null once gone
fn flick_at(age: usize, hand: [2]f64, target: [2]f64) ?[2]f64 {
    if (age < flight) {
        return vampire_sets.arc_at(hand, target, 10, vampire_sets.ease_out(float(age) / flight));
    }
    if (age < flight + nip_frames) {
        const a = float(age - flight) * 2.1;
        return .{ target[0] + @cos(a) * 3, target[1] + 2 + @sin(a) * 2 };
    }
    if (age < flight + nip_frames + home) {
        const back = float(age - flight - nip_frames);
        return .{ target[0] + 6 + back * 3, target[1] - 4 - back * back * 0.5 };
    }
    return null;
}

/// three flicks: a bat bursts from the sleeve at the crab ahead, a nip throws blood, its drop
/// flies home in the heal style; the third drop makes a stack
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
        const chest = [2]f64{ cx + 2, gy - 13 };
        var caught: usize = 0;
        for (0..3) |k| if (t >= k * flick_cycle + flick_out + flight + nip_frames + home) {
            caught += 1;
        };
        const stacks: f64 = float(caught) / 3;
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        var struck: ?usize = null;
        for (0..3) |k| if (vampire_sets.since(t, k * flick_cycle + flick_out + flight)) |age| {
            if (age < nip_frames + 2) struck = age;
        };
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = mob_x,
            .gy = gy,
            .hurt = if (struck) |a| (if (a < 4) a / 2 else null) else null,
            .flash = struck == 0,
            .dark = 0.08 * float(caught),
        });
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hand_mark = cast.vampire.mark("hand", 2, cx, gy);
        const hand = [2]f64{ hand_mark.x + 2, hand_mark.y };
        const target = [2]f64{ mob_x - 6, gy - 14 };
        for (0..3) |k| {
            const start = k * flick_cycle + flick_out;
            const age = vampire_sets.since(t, start) orelse continue;
            if (age < 8) vampire_sets.coat_burst(c.*, hand[0], hand[1], age, k + 1);
            if (flick_at(age, hand, target)) |at| {
                fly(c.*, at, flick_at(age -| 1, hand, target) orelse at, t, k);
            }
            if (vampire_sets.since(age, flight)) |bit| {
                if (bit < 12) vampire_sets.nip(c.*, target[0] + 1, target[1] + 5, gy, bit, k * 5);
                vampire_sets.drop_home(
                    c.*,
                    .{ target[0], target[1] + 6 },
                    chest,
                    vampire_sets.ease_in(float(bit) / 12),
                    12,
                );
                if (vampire_sets.since(bit, 12)) |p| vampire_sets.pop(c.*, chest[0], chest[1], p);
            }
        }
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

/// where the cloud's bats come from (the user 2026-12-20: "not just created")
pub const Origin = enum { coat, edge, crack, mist, shadow };
/// the hit area drawn over the sweep (sky, dashed): none, the swarm as one body, each bat,
/// the lane the front has swept
pub const Hitbox = enum { none, swarm, per_bat, lane };
const Cloud = struct { level: u2, cx: f64, origin: Origin = .coat };

/// the frames a gathering bat takes from where it is born to its perch
fn gather_flight(origin: Origin) f64 {
    return switch (origin) {
        .coat, .crack, .mist => 5,
        .edge => 7,
        .shadow => 4,
    };
}

/// where gathering bat `b` is born
fn born_at(b: usize, how: Cloud) [2]f64 {
    const cx = how.cx;
    return switch (how.origin) {
        .coat => .{ cx - 30 + noise(b, 1) * 60, gy - 40 },
        .edge => switch (b % 3) {
            0 => .{ -6, gy - 56 + noise(b, 1) * 40 },
            1 => .{ noise(b, 1) * 200, -6 },
            else => .{ 214, gy - 66 + noise(b, 1) * 44 },
        },
        .crack => .{ cx + 1 + (noise(b, 1) - 0.5) * 20, gy + 1 },
        .mist => .{ cx + (noise(b, 1) - 0.5) * 18, gy - 36 + noise(b, 2) * 4 },
        .shadow => .{ cx + (noise(b, 1) - 0.5) * 24, gy + 1 },
    };
}

/// the frame bat `b` reaches the coat: four in the first stage, the rest in the second
fn arrival(b: usize) usize {
    return gather_from + (if (b < 4) b * 2 else stage_two - gather_from + (b - 4));
}

fn front_at(t: usize, cx: f64) f64 {
    return cx + 10 + vampire_sets.ease_out(float(t -| release) / sweep) * 92;
}

/// where bat `b` of the cloud is at frame t: flying in, clinging (null: drawn folded), out on
/// the sweep, flying off (level 1) or looping home (level 2); gone is null too
fn cloud_at(t: usize, b: usize, how: Cloud) ?[2]f64 {
    const cx = how.cx;
    const arrive = arrival(b);
    if (t < arrive) return null;
    if (t < release) {
        const perch = perches[b % perches.len];
        const settle = vampire_sets.ease_out(float(t - arrive) / gather_flight(how.origin));
        if (settle >= 1) return null;
        const from = born_at(b, how);
        const sway = @sin(settle * std.math.pi) * (if (how.origin == .edge) @as(f64, 10) else 3);
        return .{
            vampire_sets.lerp(from[0], cx + perch[0], settle) + sway * (noise(b, 9) - 0.5),
            vampire_sets.lerp(from[1], gy + perch[1], settle) - sway,
        };
    }
    const lead = vampire_sets.ease_out(float(t - release) / sweep);
    const spread = if (how.level == 1) 6.0 else 6.0 + lead * 10;
    const x = front_at(t, cx) - noise(b, 7) * 18;
    const wobble = @sin(float(t) * 0.7 + float(b) * 1.9) * 2;
    const y = gy - 14 + (noise(b, 3) - 0.5) * 2 * spread + wobble;
    if (how.level == 1 and t > release + sweep) {
        const away = float(t - release - sweep);
        return .{ x + away * (1.5 + noise(b, 4)), y - away * away * 0.18 * (0.6 + noise(b, 5)) };
    }
    if (how.level == 2 and t > release + sweep - 2) {
        const back = vampire_sets.ease_in(float(t - release - sweep + 2) / 14);
        if (back >= 1) return null;
        const loop = back * std.math.pi;
        return .{
            vampire_sets.lerp(x, cx + 2, back) + @sin(loop) * 10,
            vampire_sets.lerp(y, gy - 12, back) - @sin(loop) * (16 + noise(b, 6) * 8),
        };
    }
    return .{ x, y };
}

/// the sent cloud: the bats gather on the coat in two stages, the coat bursts as they leave,
/// they sweep 5 tiles kicking dust, nipping every crab they pass; level 2 more bats, a wider
/// fan, they turn and dive home into the coat, healing
fn cloud_strip(
    env: Env,
    comptime level: u2,
    comptime origin: Origin,
    comptime hitbox: Hitbox,
) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "cloud");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 34;
    const crabs = [_]f64{ 86, 118, 150 };
    const count: usize = if (level == 1) 9 else 14;
    const how: Cloud = .{ .level = level, .cx = cx, .origin = origin };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(22);
        birth_ground(c.*, t, cx, count, how);
        const frame = cloud_keys[t];
        const front_x = front_at(t, cx);
        var drops: usize = 0;
        for (crabs) |mx| if (t >= release and front_x > mx - 4) {
            drops += 1;
        };
        const passed = [3]?usize{ passing(t, crabs[0], cx), passing(t, crabs[1], cx), passing(
            t,
            crabs[2],
            cx,
        ) };
        var stacks: f64 = 0;
        for (passed) |age| if (age) |a| {
            stacks += if (a >= 12) 1.0 / 3.0 else 0;
        };
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        if (t >= release and t < release + sweep) {
            for (0..5) |k| {
                const kick = float((t + k * 3) % 6);
                const fx = front_x - 4 - float(k) * 4 - kick;
                c.put(fx, gy - kick * 0.8 + 0.1 * kick * kick, if (k % 2 == 0) .lime else .green);
            }
        }
        for (crabs, passed) |mx, age| {
            const hurt: ?usize = if (age) |a| (if (a < 6) a / 2 else null) else null;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx,
                .gy = gy,
                .hurt = hurt,
                .flash = age == 0,
                .dark = if (age != null) 0.15 else 0,
            });
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (t >= gather_from and t < release) {
            const face = cast.vampire.mark("face", frame, cx, gy);
            vampire_sets.eyes_flare(c.*, face, t);
        }
        if (vampire_sets.since(t, release)) |age| {
            vampire_sets.coat_burst(c.*, cx + 4, gy - 14, age, 3);
            vampire_sets.coat_burst(c.*, cx - 2, gy - 8, age -| 1, 4);
        }
        for (0..count) |b| {
            if (cloud_at(t, b, how)) |at| {
                fly(c.*, at, cloud_at(t -| 1, b, how) orelse at, t, b);
            } else if (t < release) {
                const arrive = arrival(b);
                if (t < arrive) continue;
                const perch = perches[b % perches.len];
                vampire_sets.bat_clinging(c.*, cx + perch[0] + float(t % 3 / 2), gy + perch[1]);
            } else if (level == 2 and t < release + sweep + 14) {
                const back = t - (release + sweep + 12);
                vampire_sets.coat_burst(c.*, cx + 2 + (noise(b, 8) - 0.5) * 8, gy - 12, back, b);
            }
        }
        for (crabs, passed, 0..) |mx, age, k| {
            const a = age orelse continue;
            if (a < 12) vampire_sets.nip(c.*, mx - 5, gy - 9, gy, a, k * 3 + 1);
            vampire_sets.drop_home(
                c.*,
                .{ mx - 4, gy - 8 },
                .{ cx + 2, gy - 13 },
                vampire_sets.ease_in(float(a) / 12),
                14,
            );
            if (a >= 12) vampire_sets.pop(c.*, cx + 2, gy - 13, a - 12);
        }
        if (level == 2 and t > release + sweep + 8) {
            const heal = t - release - sweep - 8;
            for (0..4) |k| {
                const y = gy - 18 - float((heal + k * 3) % 10);
                const x = cx - 6 + float(k) * 4;
                if ((heal + k) % 2 == 0) form_fx.hoop(c.*, x, y, .pink);
                c.put(x, y, .snow);
            }
        }
        birth_air(c.*, t, cx, count, how);
        if (t >= gather_from and t < release) gather_motes(c.*, t, cx);
        draw_hitbox(c.*, t, cx, count, how, hitbox);
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

fn passing(t: usize, mob_x: f64, cx: f64) ?usize {
    var k: usize = release;
    while (k <= t) : (k += 1) {
        if (front_at(k, cx) > mob_x - 4) return t - k;
    }
    return null;
}

fn cloud(env: Env) ![]Canvas {
    return cloud_strip(env, 1, .coat, .none);
}

fn cloud2(env: Env) ![]Canvas {
    return cloud_strip(env, 2, .coat, .none);
}

fn cloud_edge(env: Env) ![]Canvas {
    return cloud_strip(env, 1, .edge, .none);
}

fn cloud_crack(env: Env) ![]Canvas {
    return cloud_strip(env, 1, .crack, .none);
}

fn cloud_mist(env: Env) ![]Canvas {
    return cloud_strip(env, 1, .mist, .none);
}

fn cloud_shadow(env: Env) ![]Canvas {
    return cloud_strip(env, 1, .shadow, .none);
}

fn hit_swarm(env: Env) ![]Canvas {
    return cloud_strip(env, 1, .coat, .swarm);
}

fn hit_bat(env: Env) ![]Canvas {
    return cloud_strip(env, 1, .coat, .per_bat);
}

fn hit_lane(env: Env) ![]Canvas {
    return cloud_strip(env, 1, .coat, .lane);
}

/// charge motes while the cloud gathers: specks of night drawn in to the coat from all round
fn gather_motes(c: Canvas, t: usize, cx: f64) void {
    for (0..10) |k| {
        const life = (t + k * 3) % 9;
        const a = noise(k, t / 9) * tau;
        const r = 26 * (1 - float(life) / 9) + 4;
        const x = cx + @cos(a) * r;
        const y = gy - 12 + @sin(a) * r * 0.6;
        const color: palette.Color = switch (k % 4) {
            0 => .red,
            1 => .purple,
            else => .navy,
        };
        c.put(x, y, color);
        if (life < 3) c.put(x + @cos(a), y + @sin(a) * 0.6, .ink);
    }
}

/// a bat's birth on the ground (drawn under the body): the crack's red light, the shadow
/// spreading and rippling
fn birth_ground(c: Canvas, t: usize, cx: f64, count: usize, how: Cloud) void {
    switch (how.origin) {
        .coat, .edge, .mist => {},
        .crack => {
            const open = @min(1, float(t -| gather_from) / 4) * (1 - @min(
                1,
                float(t -| (release + 4)) / 5,
            ));
            if (t < gather_from or open <= 0) return;
            const half = 12 * open;
            var x = cx - half;
            while (x <= cx + half) : (x += 1) {
                const zig: f64 = if (@mod(x, 4) < 2) 0 else 1;
                const hot = noise(@intFromFloat(@abs(x) + 50), t / 2) > 0.6;
                c.put(x, gy + zig, .ink);
                c.put(x, gy + 1 + zig, if (hot) .pink else .red);
                c.put(x, gy + 2 + zig, .ink);
                if (Canvas.keep_at(x, gy - 1 + zig, 0.35 * open)) c.put(x, gy - 1 + zig, .wine);
                if (Canvas.keep_at(x + 2, gy - 3, 0.25 * open)) c.put(x, gy - 3, .red);
                if (Canvas.keep_at(x, gy - 5, 0.12 * open)) c.put(x, gy - 5, .wine);
            }
            for (0..count) |b| if (vampire_sets.since(t, arrival(b))) |age| if (age < 6) {
                const from = born_at(b, how);
                vampire_sets.dust(c, from[0], gy, age, 4);
                c.put(from[0] + float(age) * 0.5, gy - float(age) * 2, .pink);
                c.put(from[0] - float(age) * 0.7, gy - float(age) * 1.6, .red);
            };
        },
        .shadow => {
            const spread = @min(
                1,
                float(t -| gather_from) / 5,
            ) * (1 - @min(1, float(t -| release) / 6));
            if (spread <= 0) return;
            form_fx.oval(c, cx, gy + 1, 6 + 12 * spread, 2 + 2.5 * spread, .ink, 0.85);
            form_fx.oval(c, cx, gy + 1, 4 + 8 * spread, 1.5 + 1.5 * spread, .navy, 0.3);
            const ripple = float((t * 2) % 14);
            form_fx.loop(
                c,
                cx,
                gy + 1,
                6 + ripple * 1.2 * spread,
                (2 + ripple * 0.3) * spread,
                .navy,
                3,
                float(t) * 0.2,
            );
            for (0..count) |b| {
                const leave = arrival(b);
                const from = born_at(b, how);
                if (t + 2 >= leave and t < leave) {
                    c.put(from[0], gy, .ink);
                    c.put(from[0], gy - 1, .ink);
                    if (t + 1 == leave) {
                        c.put(from[0], gy - 2, .navy);
                        c.put(from[0] - 1, gy - 2, .ink);
                        c.put(from[0] + 1, gy - 2, .ink);
                    }
                }
                if (vampire_sets.since(t, leave)) |age| if (age < 4) {
                    c.put(from[0] - 1, gy - 1 - float(age), .navy);
                    c.put(from[0] + 1, gy - 2 - float(age) * 1.5, .ink);
                };
            }
        },
    }
}

/// a bat's birth in the air (drawn over the body): motes blown in from the screen's edges, the
/// mist cloud over the head with red eyes opening in it
fn birth_air(c: Canvas, t: usize, cx: f64, count: usize, how: Cloud) void {
    switch (how.origin) {
        .coat, .crack, .shadow => {},
        .edge => {
            if (t < gather_from or t > release) return;
            for (0..count) |b| {
                const leave = arrival(b);
                const from = born_at(b, how);
                const age = vampire_sets.since(t, leave) orelse continue;
                if (age > 7) continue;
                for (0..3) |k| {
                    const u = float(age) / 7 - float(k) * 0.08;
                    if (u < 0) continue;
                    const x = vampire_sets.lerp(from[0], cx, u * 0.9) + (noise(b, k) - 0.5) * 8;
                    const y = vampire_sets.lerp(
                        from[1],
                        gy - 12,
                        u * 0.9,
                    ) + (noise(b, k + 4) - 0.5) * 8;
                    c.put(x, y, if (k == 0) .purple else .navy);
                }
            }
        },
        .mist => {
            const grow = @min(
                1,
                float(t -| (gather_from -| 1)) / 5,
            ) * (1 - @min(1, float(t -| release) / 6));
            if (grow <= 0) return;
            const my = gy - 36;
            vampire_sets.murk(c, cx, my - 2, 5 + 7 * grow, 4 + 4 * grow, 0.95, float(t) * 0.4);
            vampire_sets.murk(
                c,
                cx - 8,
                my + 2,
                4 + 4 * grow,
                3 + 2.5 * grow,
                0.85,
                float(t) * 0.3 + 2,
            );
            vampire_sets.murk(
                c,
                cx + 8,
                my + 1,
                4 + 4 * grow,
                3 + 2.5 * grow,
                0.85,
                float(t) * 0.5 + 5,
            );
            for (0..count) |b| {
                const leave = arrival(b);
                const from = born_at(b, how);
                if (t + 3 >= leave and t < leave) {
                    c.put(from[0] - 1, from[1], .red);
                    c.put(from[0] + 1, from[1], .red);
                }
                if (vampire_sets.since(t, leave)) |age| if (age < 5) {
                    for (0..3) |k| c.put(
                        from[0] + (float(k) - 1) * 2,
                        from[1] + 2 + float(age) * 1.5 + float(k % 2),
                        .navy,
                    );
                };
            }
            for (0..4) |k| {
                const fall = float((t + k * 5) % 12);
                c.put(cx - 9 + float(k) * 6, my + 4 + fall, if (fall < 5) .navy else .ink);
            }
        },
    }
}

/// the hit area over the sweep, dashed sky: the swarm as one body (a ground oval under the
/// cloud's middle), each bat's own small box at its ground shadow, or the swept lane
fn draw_hitbox(c: Canvas, t: usize, cx: f64, count: usize, how: Cloud, hitbox: Hitbox) void {
    if (t < release) return;
    switch (hitbox) {
        .none => {},
        .swarm => {
            var sum: f64 = 0;
            var lo: f64 = 999;
            var hi: f64 = -999;
            var bats_in: f64 = 0;
            for (0..count) |b| if (cloud_at(t, b, how)) |at| {
                sum += at[0];
                lo = @min(lo, at[0]);
                hi = @max(hi, at[0]);
                bats_in += 1;
            };
            if (bats_in == 0) return;
            const mid = sum / bats_in;
            const rx = (hi - lo) / 2 + 4;
            dashed_oval(c, mid, gy - 2, rx, 6, t);
            dashed_oval(c, mid, gy - 14, rx, 7, t);
        },
        .per_bat => for (0..count) |b| if (cloud_at(t, b, how)) |at| {
            var k: f64 = -2;
            while (k <= 2) : (k += 1) {
                if (@mod(k + float(t), 2) == 0) {
                    c.put(at[0] + k, at[1] - 3, .sky);
                    c.put(at[0] + k, at[1] + 3, .sky);
                    c.put(at[0] - 3, at[1] + k, .sky);
                    c.put(at[0] + 3, at[1] + k, .sky);
                }
            }
        },
        .lane => {
            const front = front_at(t, cx);
            var x = cx + 8;
            while (x <= front) : (x += 1) if (@mod(x + float(t), 3) < 1.5) {
                c.put(x, gy - 22, .sky);
                c.put(x, gy + 3, .sky);
            };
            var y = gy - 22;
            while (y <= gy + 3) : (y += 1) if (@mod(y, 3) < 1.5) {
                c.put(cx + 8, y, .sky);
                c.put(front, y, .sky);
            };
        },
    }
}

fn dashed_oval(c: Canvas, x: f64, y: f64, rx: f64, ry: f64, t: usize) void {
    const steps: usize = @intFromFloat(@round((rx + ry) * 3));
    for (0..steps) |s| {
        if ((s + t) % 3 == 0) continue;
        const a = float(s) / float(steps) * tau;
        c.put(x + @cos(a) * rx, y + @sin(a) * ry, .sky);
    }
}

const ward_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 4 }, .{ 2, 4 }, .{ 3, 4 }, .{ 2, 4 }, .{ 3, 4 }, .{ 2, 4 }, .{ 3, 4 },
    .{ 2, 4 }, .{ 3, 4 }, .{ 2, 4 }, .{ 3, 4 }, .{ 5, 4 }, .{ 6, 1 },
});
const ward_out = 7;
const ward_ring = 13;
const ward_in = 44;
const ward_bats = 10;
const shot_from = 14;
const shot_caught = 24;
const ward_touch = 33;

/// where ward bat `b` is: spiralling out of the coat, on the whirling ring, spiralling home
fn ward_at(t: usize, b: usize, center: [2]f64) ?[2]f64 {
    const out_at = ward_out + b / 2;
    if (t < out_at) return null;
    const spin = float(t) * 0.32 + float(b) * tau / ward_bats;
    const grow = vampire_sets.ease_out(float(t - out_at) / float(ward_ring - ward_out));
    const shrink = if (t > ward_in + b / 3) vampire_sets.ease_in(
        float(t - ward_in - b / 3) / 6,
    ) else 0;
    if (shrink >= 1) return null;
    const r = grow * (1 - shrink);
    const bob = @sin(float(t) * 0.5 + float(b)) * 1.5;
    return .{ center[0] + @cos(spin) * 18 * r, center[1] + @sin(spin) * 6 * r + bob };
}

/// the whirl ward (heavy a): the coat lifts, ten bats whirl round the body in a ring; a crab's
/// shot is caught and torn apart on the ring, a crab that walks in is nipped and thrown back;
/// the bats spiral home into the coat
fn ward(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "ward");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 70;
    const center = [2]f64{ cx, gy - 12 };
    const shooter_x: f64 = 170;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(23);
        const frame = ward_keys[t];
        const nipped: f64 = if (t >= ward_touch + 12) 1 else 0;
        vampire_sets.shield(c.*, cx, gy, nipped, t, .back);
        for (0..ward_bats) |b| {
            const at = ward_at(t, b, center) orelse continue;
            if (at[1] < center[1]) fly(c.*, at, ward_at(t -| 1, b, center) orelse at, t, b);
        }
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = shooter_x,
            .gy = gy,
            .hurt = if (t >= shot_from - 2 and t < shot_from + 2) 1 else null,
        });
        const walker = if (t < ward_touch) vampire_sets.lerp(
            124,
            96,
            float(t) / ward_touch,
        ) else vampire_sets.lerp(
            96,
            118,
            vampire_sets.ease_out(float(t - ward_touch) / 6),
        );
        const touched = vampire_sets.since(t, ward_touch);
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = walker,
            .gy = gy,
            .hurt = if (touched) |a| (if (a < 8) a / 3 else null) else null,
            .flash = touched == 0,
            .frame = if (touched == null) (t / 3) % 2 else null,
        });
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (vampire_sets.since(t, ward_out)) |age| {
            vampire_sets.coat_burst(c.*, cx, gy - 12, age, 5);
            if (t < ward_in) vampire_sets.eyes_flare(
                c.*,
                cast.vampire.mark("face", frame, cx, gy),
                t,
            );
        }
        if (vampire_sets.since(t, ward_in)) |age| vampire_sets.coat_burst(c.*, cx, gy - 10, age, 6);
        for (0..ward_bats) |b| {
            const at = ward_at(t, b, center) orelse continue;
            if (at[1] >= center[1]) fly(c.*, at, ward_at(t -| 1, b, center) orelse at, t, b);
        }
        if (t >= ward_ring and t < ward_in) {
            for (0..18) |k| {
                const a = float(k) / 18 * tau + float(t) * 0.32;
                if ((k + t) % 3 != 0) continue;
                c.put(center[0] + @cos(a) * 17, center[1] + @sin(a) * 5.5, .navy);
            }
        }
        if (t >= shot_from and t < shot_caught) {
            const u = float(t - shot_from) / float(shot_caught - shot_from);
            const sx = vampire_sets.lerp(shooter_x - 10, cx + 19, u);
            const sy = gy - 10 - @sin(u * std.math.pi) * 6;
            c.disc(sx, sy, 1.5, .orange, 1);
            c.put(sx, sy, .sand);
            c.put(sx + 2, sy, .rust);
            c.put(sx + 4, sy + 1, .rust);
        }
        if (vampire_sets.since(t, shot_caught)) |age| if (age < 8) {
            for (0..8) |k| {
                const a = float(k) / 8 * tau;
                const r = 1 + float(age) * 1.6;
                c.put(
                    cx + 19 + @cos(a) * r,
                    gy - 10 + @sin(a) * r * 0.8 + float(age) * 0.3,
                    if (k % 2 == 0) .orange else .sand,
                );
            }
            vampire_sets.hit(c.*, cx + 19, gy - 10, age, false);
        };
        if (touched) |age| {
            if (age < 12) vampire_sets.nip(c.*, walker - 8, gy - 9, gy, age, 41);
            vampire_sets.drop_home(
                c.*,
                .{ walker - 8, gy - 9 },
                .{ cx + 2, gy - 13 },
                vampire_sets.ease_in(float(age) / 12),
                10,
            );
            if (vampire_sets.since(age, 12)) |p| vampire_sets.pop(c.*, cx + 2, gy - 13, p);
        }
        vampire_sets.shield(c.*, cx, gy, nipped, t, .front);
    }
    return out;
}

const bomb_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 10 }, .{ 2, 5 }, .{ 3, 3 }, .{ 4, 6 }, .{ 5, 6 }, .{ 6, 1 },
});
const bomb_gather = 3;
const bomb_toss = 18;
const bomb_land = 30;
const knot_bats = 9;
const burst_bats = 14;

/// the bat bomb (heavy b): bats pour into the cupped hands as a squirming knot, wound back,
/// tossed on a high arc; it bursts on the crabs into a ring of bats that nip every crab in
/// reach, then they fly home, each with a drop
fn bomb(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "bomb");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 40;
    const spot = [2]f64{ 136, gy - 8 };
    const crabs = [_]f64{ 110, 140, 170 };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(24);
        const frame = bomb_keys[t];
        const landed = vampire_sets.since(t, bomb_land);
        const stacks: f64 = if (landed) |a| (if (a > 20) 1 else 0) else 0;
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        for (crabs, 0..) |mx, k| {
            const push: f64 = if (landed) |a| vampire_sets.ease_out(
                float(a) / 6,
            ) * (mx - spot[0]) * 0.25 else 0;
            const hit_age = if (landed) |a| (if (a >= k) a - k else null) else null;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx + push,
                .gy = gy,
                .hurt = if (hit_age) |a| (if (a < 8) a / 3 else null) else null,
                .flash = hit_age == 0,
                .dark = if (hit_age != null) 0.15 else 0,
            });
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hand = cast.vampire.mark("hand", frame, cx, gy);
        var knot = [2]f64{ hand.x + 2, hand.y - 1 };
        if (vampire_sets.since(t, bomb_toss)) |age| {
            const u = float(age) / float(bomb_land - bomb_toss);
            const from = cast.vampire.mark("hand", 3, cx, gy);
            knot = vampire_sets.arc_at(.{ from.x, from.y - 2 }, spot, 34, u);
            if (u < 1) {
                vampire_sets.fx_shadow(c.*, knot[0], gy, 4);
                for (1..4) |k| {
                    const back = vampire_sets.arc_at(
                        .{ from.x, from.y - 2 },
                        spot,
                        34,
                        u - float(k) * 0.035,
                    );
                    vampire_sets.murk(
                        c.*,
                        back[0],
                        back[1],
                        3 - float(k) * 0.6,
                        2,
                        0.6 - float(k) * 0.15,
                        float(t + k),
                    );
                }
            }
        }
        if (landed == null and t >= bomb_gather) {
            const filled = @min(knot_bats, (t - bomb_gather) / 1);
            const tight: f64 = if (t >= bomb_toss) 3 else 4.5;
            for (0..filled) |b| {
                const a = float(b) * 2.4 + float(t) * 0.9;
                const at = [2]f64{ knot[0] + @cos(a) * tight * noise(
                    b,
                    2,
                ), knot[1] + @sin(a) * tight * 0.7 * noise(b, 3) };
                if (b % 3 == 0) vampire_sets.bat_clinging(c.*, at[0], at[1]) else vampire_sets.bat(
                    c.*,
                    at[0],
                    at[1],
                    (t + b) % 3,
                );
            }
            if (t < bomb_toss) {
                vampire_sets.coat_burst(c.*, cx + 2, gy - 14, (t - bomb_gather) % 8, 7);
                vampire_sets.eyes_flare(c.*, cast.vampire.mark("face", frame, cx, gy), t);
            }
            if (t % 3 == 0) c.put(knot[0] + 1, knot[1] - 1, .red);
        }
        if (landed) |age| {
            vampire_sets.dust(c.*, spot[0], gy, age, 16);
            if (age < 6) c.ring(
                spot[0],
                spot[1],
                3 + float(age) * 4,
                if (age < 2) .snow else .purple,
                0.6,
            );
            vampire_sets.murk(
                c.*,
                spot[0],
                spot[1],
                8 + float(age),
                4,
                0.6 - float(age) * 0.04,
                float(t),
            );
            for (0..burst_bats) |b| {
                const a = float(b) / burst_bats * tau + noise(b, 9);
                const scatter = vampire_sets.ease_out(float(age) / 8) * (20 + noise(b, 4) * 10);
                const rise = if (age > 10) float(age - 10) * (1.5 + noise(b, 5)) else 0;
                const home_u = if (age > 14) vampire_sets.ease_in(float(age - 14) / 14) else 0;
                if (home_u >= 1) continue;
                const out_at = [2]f64{
                    spot[0] + @cos(a) * scatter,
                    spot[1] + @sin(a) * scatter * 0.4 - rise,
                };
                const at = [2]f64{ vampire_sets.lerp(out_at[0], cx + 2, home_u), vampire_sets.lerp(
                    out_at[1],
                    gy - 14,
                    home_u,
                ) - @sin(home_u * std.math.pi) * 14 };
                const prev_scatter = vampire_sets.ease_out(
                    float(age -| 1) / 8,
                ) * (20 + noise(b, 4) * 10);
                const before = [2]f64{
                    spot[0] + @cos(a) * prev_scatter,
                    spot[1] + @sin(a) * prev_scatter * 0.4,
                };
                fly(c.*, at, if (home_u > 0) .{ at[0] + 2, at[1] } else before, t, b);
            }
            for (crabs, 0..) |mx, k| {
                const a = vampire_sets.since(age, k) orelse continue;
                if (a < 12) vampire_sets.nip(c.*, mx - 4, gy - 10, gy, a, k * 7 + 2);
                vampire_sets.drop_home(
                    c.*,
                    .{ mx - 4, gy - 10 },
                    .{ cx + 2, gy - 13 },
                    vampire_sets.ease_in(float(a -| 4) / 14),
                    22,
                );
            }
            if (vampire_sets.since(age, 20)) |p| vampire_sets.pop(c.*, cx + 2, gy - 13, p);
        }
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

const vortex_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 4 }, .{ 2, 6 }, .{ 3, 3 }, .{ 2, 3 }, .{ 3, 3 }, .{ 2, 3 }, .{ 3, 3 },
    .{ 2, 3 }, .{ 3, 3 }, .{ 2, 3 }, .{ 3, 3 }, .{ 4, 6 }, .{ 5, 1 },
});
const vortex_go = 7;
const vortex_up = 16;
const vortex_end = 42;
const vortex_bats = 16;

/// where vortex bat `b` is: streaming to the spot, then on the funnel (wider as it rises,
/// turning), then thrown out when it breaks
fn vortex_at(t: usize, b: usize, hand: [2]f64, spot: [2]f64) ?[2]f64 {
    const leave = vortex_go + b / 2;
    if (t < leave) return null;
    const ring_y = -2 - float(b % 8) * 3.2;
    const r = 3 + float(b % 8) * 1.4;
    const spin = float(t) * 0.55 + float(b) * 1.7;
    const on = [2]f64{ spot[0] + @cos(spin) * r, spot[1] + ring_y + @sin(spin) * r * 0.3 };
    const arrive = 7;
    if (t < leave + arrive) {
        return vampire_sets.arc_at(hand, on, 8, vampire_sets.ease_out(float(t - leave) / arrive));
    }
    if (t < vortex_end) return on;
    const age = float(t - vortex_end);
    if (age > 12) return null;
    return .{ on[0] + @cos(spin) * age * 3, on[1] - age * (1 + noise(b, 2)) + 0.1 * age * age };
}

/// the vortex (heavy c): a point at a spot, bats stream out and wind into a funnel there,
/// dust and grass spinning at its foot; the crabs either side are dragged in, lifted a little
/// and spun; the funnel breaks, the bats scatter, the crabs drop in one heap
fn vortex(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "vortex");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 40;
    const spot = [2]f64{ 128, gy - 1 };
    const crabs = [_]f64{ 98, 156 };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(25);
        const frame = vortex_keys[t];
        const pull = vampire_sets.ease_in(float(t -| vortex_up) / float(vortex_end - vortex_up));
        const dropped = vampire_sets.since(t, vortex_end);
        const stacks: f64 = if (dropped) |a| (if (a > 14) 1 else 0) else 0;
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        const hand_mark = cast.vampire.mark("hand", 2, cx, gy);
        const hand = [2]f64{ hand_mark.x + 2, hand_mark.y };
        for (0..vortex_bats) |b| {
            const at = vortex_at(t, b, hand, spot) orelse continue;
            if (@sin(float(t) * 0.55 + float(b) * 1.7) < 0) fly(
                c.*,
                at,
                vortex_at(t -| 1, b, hand, spot) orelse at,
                t,
                b,
            );
        }
        if (t >= vortex_up and t < vortex_end) {
            const age = t - vortex_up;
            for (0..10) |k| {
                const a = float(k) * 0.63 + float(t) * 0.7;
                const r = 4 + float((k * 3 + age) % 9);
                const color: palette.Color = if (k % 3 == 0) .lime else .sand;
                c.put(spot[0] + @cos(a) * r, gy - @abs(@sin(a)) * 2 - float(k % 4), color);
            }
            vampire_sets.dust(c.*, spot[0], gy, age % 8, 8);
        }
        for (crabs, 0..) |mx, k| {
            const toward = vampire_sets.lerp(mx, spot[0] + (if (k == 0) @as(f64, -6) else 6), pull);
            const swirl = pull * 6 + @sin(float(t) * 0.8 + float(k)) * pull * 2;
            const fall = if (dropped) |a| (if (a < 4) 6 - float(a) * 1.5 else 0) else 0;
            const lift = if (dropped == null) swirl else fall;
            const spun = dropped == null and pull > 0.3 and (t / 3 + k) % 2 == 0;
            const landed_hit = if (dropped) |a| a == 4 else false;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = toward,
                .gy = gy,
                .lift = lift,
                .flip = !spun,
                .hurt = if (pull > 0.1 or dropped != null) (t / 3) % 3 else null,
                .flash = landed_hit,
                .dark = pull * 0.2,
            });
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (vampire_sets.since(t, vortex_go)) |age| vampire_sets.coat_burst(
            c.*,
            hand[0],
            hand[1],
            age,
            8,
        );
        if (t >= vortex_go and t < vortex_end) vampire_sets.eyes_flare(
            c.*,
            cast.vampire.mark("face", frame, cx, gy),
            t,
        );
        for (0..vortex_bats) |b| {
            const at = vortex_at(t, b, hand, spot) orelse continue;
            if (@sin(float(t) * 0.55 + float(b) * 1.7) >= 0) fly(
                c.*,
                at,
                vortex_at(t -| 1, b, hand, spot) orelse at,
                t,
                b,
            );
        }
        if (dropped) |age| {
            if (age >= 4) {
                vampire_sets.dust(c.*, spot[0], gy, age - 4, 14);
                vampire_sets.hit(c.*, spot[0], gy - 8, age - 4, true);
                vampire_sets.spray(c.*, spot[0], gy - 8, gy, age - 4, 61, 9, -1.57, 1.6);
                vampire_sets.drop_home(
                    c.*,
                    .{ spot[0], gy - 8 },
                    .{ cx + 2, gy - 13 },
                    vampire_sets.ease_in(float(age -| 6) / 10),
                    18,
                );
                if (vampire_sets.since(age, 16)) |p| vampire_sets.pop(c.*, cx + 2, gy - 13, p);
            }
        }
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

const rush_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 14 }, .{ 2, 1 },
});
const rush_burst = 17;
const rush_arrive = 31;
const rush_bats = 18;
const rush_from: f64 = 36;
const rush_to: f64 = 176;

fn rush_front(t: usize) f64 {
    return vampire_sets.lerp(
        rush_from,
        rush_to,
        vampire_sets.ease_in(float(t -| rush_burst) / float(rush_arrive - rush_burst)),
    );
}

/// where rush bat `b` is: in the stream behind its front, or folding into the reformed body
fn rush_at(t: usize, b: usize) ?[2]f64 {
    if (t < rush_burst or t > rush_arrive + 4) return null;
    const lag = noise(b, 3) * 22;
    const x = @max(rush_from + (noise(b, 6) - 0.3) * 10, rush_front(t) - lag);
    const wave = @sin(float(t) * 0.9 + float(b) * 1.3) * (3 + noise(b, 4) * 4);
    const y = gy - 12 + (noise(b, 5) - 0.5) * 12 + wave;
    if (t <= rush_arrive) return .{ x, y };
    const u = float(t - rush_arrive) / 4;
    return .{ vampire_sets.lerp(x, rush_to, u), vampire_sets.lerp(y, gy - 12, u) };
}

/// the bat rush (heavy hold a): crouched, eyes glinting in the coat while it charges, then the
/// body bursts into the colony: a dark stream of bats with a mist ribbon tears through the
/// crowd (untouchable), nipping each crab, and folds back into the vampire at the far end
fn rush(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "rush");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const crabs = [_]f64{ 88, 118, 148 };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(26);
        const reformed = vampire_sets.since(t, rush_arrive);
        const cx = if (t < rush_burst) rush_from else rush_to;
        var stacks: f64 = 0;
        if (reformed) |a| {
            if (a > 6) stacks = 1;
        }
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        const front = rush_front(t);
        for (crabs, 0..) |mx, k| {
            const struck = if (t >= rush_burst and front > mx - 4) blk: {
                var at: usize = rush_burst;
                while (rush_front(at) <= mx - 4) at += 1;
                break :blk t - at;
            } else null;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx + (if (struck) |a| @min(4, float(a)) else 0),
                .gy = gy,
                .hurt = if (struck) |a| (if (a < 8) a / 3 else null) else null,
                .flash = struck == 0,
                .dark = if (struck != null) 0.15 else 0,
            });
            if (struck) |a| {
                if (a < 12) vampire_sets.nip(c.*, mx - 4, gy - 9, gy, a, k * 11 + 4);
            }
        }
        if (t < rush_burst) {
            vampire_sets.fx_shadow(c.*, cx, gy, 6);
            try cast.vampire.put(env.arena, c.*, rush_keys[t], cx, gy, .{});
            if (t > 3) {
                form_fx.converge(c.*, t, 10, 8, 18, cx, gy - 12, 0, &.{ .purple, .navy, .ink }, 3);
                for (0..3) |k| if ((t + k * 2) % 5 < 3) {
                    c.put(cx - 4 + float(k) * 4, gy - 8 - float(k % 2) * 4, .red);
                };
                vampire_sets.eyes_flare(c.*, cast.vampire.mark("face", 1, cx, gy), t);
            }
        } else if (reformed) |age| {
            vampire_sets.fx_shadow(c.*, cx, gy, 6);
            const frame: usize = switch (age) {
                0...2 => 3,
                3...7 => 4,
                else => 5,
            };
            if (age >= 2) try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{ .flip = false });
            vampire_sets.coat_burst(c.*, cx, gy - 12, age, 9);
            if (age < 2) form_fx.ghost(c.*, cast.vampire, 3, cx, gy, .purple, 0.6);
        }
        if (vampire_sets.since(t, rush_burst)) |age| {
            vampire_sets.coat_burst(c.*, rush_from, gy - 12, age, 10);
            if (age < 1) try cast.vampire.put(env.arena, c.*, 2, rush_from, gy, .{});
            if (t <= rush_arrive) {
                var x = rush_from;
                while (x < front - 4) : (x += 1) {
                    const y = gy - 12 + @sin(x * 0.2 + float(t) * 0.5) * 3;
                    if (Canvas.keep_at(
                        x,
                        y,
                        0.35 + 0.4 * (x - rush_from) / (front - rush_from + 1),
                    )) c.put(x, y, .navy);
                    if (Canvas.keep_at(x, y + 1, 0.25)) c.put(x, y + 1, .purple);
                    if (@mod(x + float(t) * 3, 17) < 1) c.put(x, y - 1, .red);
                }
            }
        }
        for (0..rush_bats) |b| {
            const at = rush_at(t, b) orelse continue;
            fly(c.*, at, rush_at(t -| 1, b) orelse .{ at[0] - 4, at[1] }, t, b);
        }
        for (crabs) |mx| {
            if (front <= mx - 4) continue;
            var at: usize = rush_burst;
            while (rush_front(at) <= mx - 4) at += 1;
            const a = t - at;
            vampire_sets.drop_home(
                c.*,
                .{ mx - 4, gy - 9 },
                .{ rush_to + 2, gy - 13 },
                vampire_sets.ease_in(float(a -| 6) / 12),
                10,
            );
        }
        if (reformed) |age| if (age > 6) vampire_sets.pop(c.*, rush_to + 2, gy - 13, age - 6);
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

const canopy_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 3 }, .{ 2, 4 }, .{ 3, 4 }, .{ 4, 4 }, .{ 3, 4 }, .{ 4, 4 }, .{ 3, 4 },
    .{ 4, 4 }, .{ 3, 4 }, .{ 4, 4 }, .{ 5, 4 }, .{ 6, 3 }, .{ 7, 4 }, .{ 8, 1 },
});
const canopy_rise = 6;
const canopy_full = 18;
const canopy_end = 44;
const roof_bats = 22;
const roof_left: f64 = 70;
const roof_right: f64 = 184;
const roof_y: f64 = 26;

/// where roof bat `b` is: rising out of the coat, hanging in the roof (drifting), diving at a
/// crab now and then, or streaming home
fn canopy_at(t: usize, b: usize, cx: f64, crabs: []const f64) ?[2]f64 {
    const leave = canopy_rise + b / 2;
    if (t < leave) return null;
    const slot = [2]f64{
        roof_left + (float(b) + 0.5) / roof_bats * (roof_right - roof_left) + @sin(
            float(t) * 0.2 + float(b),
        ) * 3,
        roof_y + noise(b, 2) * 8 + @sin(float(t) * 0.4 + float(b) * 2) * 1.5,
    };
    const rise = 9;
    if (t < leave + rise) {
        return vampire_sets.arc_at(
            .{ cx, gy - 36 },
            slot,
            10,
            vampire_sets.ease_out(float(t - leave) / rise),
        );
    }
    if (t >= canopy_end) {
        const u = vampire_sets.ease_in(float(t - canopy_end) / 10);
        if (u >= 1) return null;
        return vampire_sets.arc_at(slot, .{ cx + 2, gy - 14 }, 6, u);
    }
    const dive_every = 14;
    const phase = (t + b * 5) % dive_every;
    if (b % 3 == 0 and t > canopy_full and phase < 6) {
        const mob = crabs[b / 3 % crabs.len];
        const u = @sin(float(phase) / 6 * std.math.pi);
        return .{ vampire_sets.lerp(slot[0], mob - 4, u), vampire_sets.lerp(slot[1], gy - 12, u) };
    }
    return slot;
}

/// the canopy (heavy hold b): arms raised, the bats pour up out of the coat and spread into a
/// roof over the crowd; the ground under it goes dark, red eyes glint in it, bats keep diving
/// at the crabs under it and their drops stream home; let go, the roof flows back into the coat
fn canopy(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "canopy");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 40;
    const crabs = [_]f64{ 100, 134, 168 };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(27);
        const frame = canopy_keys[t];
        const cover = if (t < canopy_end) vampire_sets.ease_out(
            float(t -| canopy_rise) / 14,
        ) else 1 - float(t - canopy_end) / 10;
        if (cover > 0) {
            for (0..c.h) |y| for (0..c.w) |x| {
                const xf = float(x);
                const yf = float(y);
                const depth = @abs(yf - (gy - 1)) / 9;
                if (depth > 1 or xf < roof_left - 6 or xf > roof_right + 6) continue;
                const edge = @min(1, @min(xf - roof_left + 6, roof_right + 6 - xf) / 14);
                if (!Canvas.keep_at(xf, yf, edge * cover * (0.75 - 0.5 * depth))) continue;
                const i = y * c.w + x;
                if (c.px[i] == @backingInt(
                    palette.Color.green,
                )) c.px[i] = @backingInt(palette.Color.navy);
                if (c.px[i] == @backingInt(
                    palette.Color.lime,
                )) c.px[i] = @backingInt(palette.Color.blue);
            };
        }
        var fed: f64 = 0;
        if (t > canopy_full + 12) fed = 1;
        if (t > canopy_full + 24) fed = 2;
        vampire_sets.shield(c.*, cx, gy, fed, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        for (crabs, 0..) |mx, k| {
            const dove = t > canopy_full and t < canopy_end and (t + k * 15) % 14 < 6;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx,
                .gy = gy,
                .hurt = if (dove) (t / 2) % 3 else null,
                .dark = cover * 0.25,
            });
            if (dove and (t + k * 15) % 14 == 3) vampire_sets.hit(c.*, mx - 4, gy - 10, 0, false);
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (vampire_sets.since(t, canopy_rise)) |age| {
            const hand = cast.vampire.mark(if (age % 2 == 0) "hand" else "hand_l", frame, cx, gy);
            if (age < 16) vampire_sets.coat_burst(c.*, hand.x, hand.y - 2, age % 8, 11 + age / 8);
            if (t < canopy_end) vampire_sets.eyes_flare(
                c.*,
                cast.vampire.mark("face", frame, cx, gy),
                t,
            );
        }
        for (0..roof_bats) |b| {
            const at = canopy_at(t, b, cx, &crabs) orelse continue;
            fly(c.*, at, canopy_at(t -| 1, b, cx, &crabs) orelse at, t, b);
            if (t > canopy_full and t < canopy_end and (t + b * 3) % 7 == 0) c.put(
                at[0] + 1,
                at[1] + 2,
                .red,
            );
        }
        if (t > canopy_full and t < canopy_end + 8) {
            var k: usize = canopy_full + 6;
            while (k < canopy_end) : (k += 5) {
                const age = vampire_sets.since(t, k) orelse break;
                const mob = crabs[(k / 5) % crabs.len];
                vampire_sets.drop_home(
                    c.*,
                    .{ mob - 4, gy - 10 },
                    .{ cx + 2, gy - 13 },
                    vampire_sets.ease_in(float(age) / 14),
                    16,
                );
            }
        }
        vampire_sets.shield(c.*, cx, gy, fed, t, .front);
    }
    return out;
}

const great_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 6 }, .{ 2, 8 }, .{ 3, 3 }, .{ 4, 12 }, .{ 5, 6 }, .{ 6, 1 },
});
const great_merge = 17;
const great_swoop = 23;
const great_end = 40;

/// the great bat's path: up from the coat, a deep swoop across the crabs, up and away
fn great_at(t: usize, cx: f64) [2]f64 {
    const u = std.math.clamp(float(t -| great_swoop) / float(great_end - great_swoop), 0, 1);
    const x = vampire_sets.lerp(cx + 26, 200, u);
    const dip = @sin(u * std.math.pi);
    return .{ x, gy - 34 + dip * 24 - u * 10 };
}

/// the great bat (heavy hold c): bats gather on the coat, the arms fling them out and they
/// merge in the air into one huge bat (small bats flickering at its edge); it swoops low in a
/// wide arc, its wings clip every crab (knocked flat, blood, wind lines), climbs and breaks
/// apart into bats again
fn great(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "greatbat");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 36;
    const crabs = [_]f64{ 96, 126, 156 };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(28);
        const frame = great_keys[t];
        const body = great_at(t, cx);
        var struck_n: usize = 0;
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        if (t >= great_merge and t < great_end) {
            const height = gy - body[1];
            vampire_sets.fx_shadow(c.*, body[0], gy, 18 - @min(12, height / 3));
        }
        for (crabs, 0..) |mx, k| {
            var struck: ?usize = null;
            var at: usize = great_swoop;
            while (at <= t) : (at += 1) {
                if (great_at(at, cx)[0] > mx - 6) {
                    struck = t - at;
                    break;
                }
            }
            if (struck != null) struck_n += 1;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx + (if (struck) |a| vampire_sets.ease_out(float(a) / 5) * 8 else 0),
                .gy = gy,
                .hurt = if (struck) |a| (if (a < 14) 2 else null) else null,
                .flash = struck == 0,
                .dark = if (struck != null) 0.2 else 0,
            });
            if (struck) |a| {
                vampire_sets.hit(c.*, mx - 2, gy - 10, a, true);
                vampire_sets.spray(c.*, mx, gy - 10, gy, a, k * 9 + 5, 8, -0.7, 1.8);
                vampire_sets.dust(c.*, mx, gy, a, 10);
                vampire_sets.drop_home(
                    c.*,
                    .{ mx, gy - 10 },
                    .{ cx + 2, gy - 13 },
                    vampire_sets.ease_in(float(a -| 4) / 14),
                    20,
                );
            }
        }
        const stacks: f64 = if (t > great_end + 6) 1 else 0;
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (t >= 3 and t < great_merge) {
            for (0..8) |b| {
                const perch = perches[b];
                if (t < 3 + b) continue;
                vampire_sets.bat_clinging(c.*, cx + perch[0] + float(t % 3 / 2), gy + perch[1]);
            }
            vampire_sets.eyes_flare(c.*, cast.vampire.mark("face", frame, cx, gy), t);
        }
        if (vampire_sets.since(t, great_merge)) |age| {
            vampire_sets.coat_burst(c.*, cx + 2, gy - 14, age, 12);
            if (age < 6) {
                for (0..10) |b| {
                    const u = float(age) / 6;
                    const from = [2]f64{ cx + (noise(
                        b,
                        1,
                    ) - 0.5) * 12, gy - 14 + (noise(b, 2) - 0.5) * 12 };
                    const to = [2]f64{ body[0] + (noise(
                        b,
                        3,
                    ) - 0.5) * 20 * (1 - u), body[1] + (noise(b, 4) - 0.5) * 8 * (1 - u) };
                    vampire_sets.bat(
                        c.*,
                        vampire_sets.lerp(from[0], to[0], u),
                        vampire_sets.lerp(from[1], to[1], u),
                        (t + b) % 3,
                    );
                }
            }
            if (age >= 3 and t < great_end) {
                const beat: f64 = switch ((t / 2) % 4) {
                    0 => -1,
                    1, 3 => 0,
                    else => 0.8,
                };
                const span = vampire_sets.lerp(8, 26, float(age - 3) / 4);
                if (t >= great_swoop) {
                    for (1..4) |k| {
                        const back = great_at(t -| k, cx);
                        for (0..3) |line| c.put(
                            back[0] - 6 - float(line) * 2,
                            back[1] + float(k) * 2 - 6 + float(line) * 4,
                            if (k == 1) .snow else .sky,
                        );
                    }
                }
                vampire_sets.great_bat(c.*, body[0], body[1], span, beat, 1);
                for (0..6) |b| {
                    const side: f64 = if (b % 2 == 0) 1 else -1;
                    const along = 0.5 + noise(b, t / 3) * 0.5;
                    vampire_sets.bat(
                        c.*,
                        body[0] + side * span * along,
                        body[1] + 2 + beat * span * 0.3 * along,
                        (t + b) % 3,
                    );
                }
            }
        }
        if (vampire_sets.since(t, great_end)) |age| if (age < 12) {
            for (0..14) |b| {
                const a = float(b) / 14 * tau;
                const r = 4 + float(age) * 2.5;
                const at = [2]f64{ great_at(
                    great_end,
                    cx,
                )[0] + @cos(a) * r, great_at(great_end, cx)[1] + @sin(a) * r * 0.6 - float(age) };
                vampire_sets.bat(c.*, at[0], at[1], (t + b) % 3);
            }
            vampire_sets.murk(
                c.*,
                great_at(great_end, cx)[0],
                great_at(great_end, cx)[1],
                10,
                5,
                0.6 - float(age) * 0.05,
                float(t),
            );
        };
        if (struck_n == 3 and t > great_end + 6) vampire_sets.pop(
            c.*,
            cx + 2,
            gy - 13,
            t - great_end - 6,
        );
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

// the ward's second hit mode (b): bats dart out of the ring at crabs within a wider reach
const dart_times = [_]usize{ 16, 21, 26, 31, 36, 41 };
const dart_len = 11;

/// a darting bat's path: out on an arc to the crab, a nip, back into the ring
fn dart_at(age: usize, ring: [2]f64, target: [2]f64) [2]f64 {
    if (age < 5) return vampire_sets.arc_at(ring, target, 8, vampire_sets.ease_out(float(age) / 5));
    if (age < 7) return .{ target[0] + @cos(float(age) * 2) * 2, target[1] + 1 };
    return vampire_sets.arc_at(target, ring, 6, vampire_sets.ease_in(float(age - 7) / 4));
}

/// the whirl ward, mode b: the ring stays round the body, its reach (dotted on the ground) much
/// wider; a bat leaves the ring at the nearest crab inside it, nips, and whirls back in
fn ward_dart(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "ward");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 62;
    const center = [2]f64{ cx, gy - 12 };
    const crabs = [_]f64{ 108, 138 };
    const reach: f64 = 82;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(23);
        const frame = ward_keys[t];
        var fed: f64 = 0;
        for (dart_times) |d| if (t >= d + dart_len + 8) {
            fed += 0.34;
        };
        vampire_sets.shield(c.*, cx, gy, fed, t, .back);
        if (t >= ward_ring and t < ward_in) {
            const steps: usize = 90;
            for (0..steps) |k| {
                if ((k + t / 2) % 4 != 0) continue;
                const a = float(k) / float(steps) * tau;
                c.put(cx + @cos(a) * reach, gy + 1 + @sin(a) * reach * 0.22, .navy);
            }
        }
        var darting: [ward_bats]bool = @splat(false);
        for (dart_times, 0..) |d, k| if (vampire_sets.since(t, d)) |age| {
            if (age < dart_len) darting[(k * 3) % ward_bats] = true;
        };
        for (0..ward_bats) |b| {
            if (darting[b]) continue;
            const at = ward_at(t, b, center) orelse continue;
            if (at[1] < center[1]) fly(c.*, at, ward_at(t -| 1, b, center) orelse at, t, b);
        }
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        for (crabs, 0..) |mx, ci| {
            var struck: ?usize = null;
            for (dart_times, 0..) |d, k| if (k % 2 == ci) if (vampire_sets.since(t, d + 5)) |a| {
                if (a < 6) struck = a;
            };
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx,
                .gy = gy,
                .hurt = if (struck) |a| a / 2 else null,
                .flash = struck == 0,
                .dark = 0.05 * float(t / 12),
            });
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (vampire_sets.since(t, ward_out)) |age| vampire_sets.coat_burst(
            c.*,
            cx,
            gy - 12,
            age,
            5,
        );
        if (vampire_sets.since(t, ward_in)) |age| vampire_sets.coat_burst(c.*, cx, gy - 10, age, 6);
        if (t >= ward_out and t < ward_in) vampire_sets.eyes_flare(
            c.*,
            cast.vampire.mark("face", frame, cx, gy),
            t,
        );
        for (0..ward_bats) |b| {
            if (darting[b]) continue;
            const at = ward_at(t, b, center) orelse continue;
            if (at[1] >= center[1]) fly(c.*, at, ward_at(t -| 1, b, center) orelse at, t, b);
        }
        for (dart_times, 0..) |d, k| {
            const age = vampire_sets.since(t, d) orelse continue;
            const b = (k * 3) % ward_bats;
            const ring = ward_at(d, b, center) orelse center;
            const target = [2]f64{ crabs[k % 2] - 6, gy - 12 };
            if (age < dart_len) {
                const at = dart_at(age, ring, target);
                fly(c.*, at, dart_at(age -| 1, ring, target), t, b);
            }
            if (vampire_sets.since(age, 5)) |bit| {
                if (bit < 12) vampire_sets.nip(c.*, target[0], target[1] + 3, gy, bit, k * 7 + 2);
                vampire_sets.drop_home(
                    c.*,
                    .{ target[0], target[1] + 3 },
                    .{ cx + 2, gy - 13 },
                    vampire_sets.ease_in(float(bit) / 12),
                    10,
                );
                if (vampire_sets.since(bit, 12)) |p| vampire_sets.pop(c.*, cx + 2, gy - 13, p);
            }
        }
        vampire_sets.shield(c.*, cx, gy, fed, t, .front);
    }
    return out;
}

const hold_frames = 132;
const hold_start = 5;
const charge_full = 74;
const gather_in = 80;
const burst_at = 81;
const rush_end = 97;
const reform_at = 99;
const hold_bats = 30;
const hold_cx: f64 = 30;
const rush_land: f64 = 186;

/// the frame ward bat `b` is born out of the coat while the heavy is held
fn hold_born(b: usize) usize {
    return hold_start + 2 + b * (charge_full - hold_start - 10) / hold_bats;
}

/// the colony's front while it rushes (slow, then a rip through the crowd, then a brake)
fn hold_front(t: usize) f64 {
    const u = std.math.clamp(float(t -| burst_at) / float(rush_end - burst_at), 0, 1);
    const eased = u * u * (3 - 2 * u);
    return vampire_sets.lerp(hold_cx + 6, rush_land + 8, eased);
}

/// where held bat `b` is: born out of the coat into its ring (inner rings first, each ring
/// wider, higher, turning the other way), drawn in tight at full charge, the arrowhead of the
/// rush, then the spiral it reforms the body in
fn hold_at(t: usize, b: usize) ?[2]f64 {
    const born = hold_born(b);
    if (t < born) return null;
    const ring = b / 10;
    const rx = 14 + 6 * float(ring);
    const ry = 4.5 + 1.8 * float(ring);
    const cy = gy - 11 - 2.5 * float(ring);
    const turn: f64 = if (ring % 2 == 0) 1 else -1;
    const a = float(t) * (0.3 - 0.05 * float(ring)) * turn + float(b % 10) * tau / 10 + float(ring);
    if (t < gather_in) {
        const grow = vampire_sets.ease_out(float(t - born) / 5);
        var tight: f64 = 1;
        if (t >= charge_full) {
            const drawn = float(t - charge_full) / float(gather_in - charge_full);
            tight = 1 - vampire_sets.ease_in(drawn);
        }
        const r = grow * tight;
        const bob = @sin(float(t) * 0.5 + float(b)) * 1.2;
        return .{ hold_cx + @cos(a) * rx * r, vampire_sets.lerp(
            gy - 12,
            cy,
            r,
        ) + @sin(a) * ry * r + bob };
    }
    if (t < burst_at) return null;
    const row = float(b / 6);
    const col = float(b % 6) - 2.5;
    const front = hold_front(t);
    if (t < reform_at) {
        const wobble = @sin(float(t) * 0.8 + float(b) * 1.7) * 1.5;
        return .{ front - row * 4 - @abs(col) * 3.5, gy - 13 + col * 2.6 + wobble };
    }
    const u = vampire_sets.ease_in(float(t - reform_at) / 10);
    if (u >= 1) return null;
    const spin = float(t) * 0.7 + float(b) * tau / 7;
    const r = (1 - u) * (8 + float(b % 5) * 2);
    const rise = float(b % 7) * 2 * (1 - u);
    return .{ rush_land + @cos(spin) * r, gy - 11 - rise + @sin(spin) * r * 0.35 };
}

/// the heavy held (the bats' heavy hold, the user 2026-12-20): the ward grows while held, a
/// bat born out of the coat every few frames (each one costs), the ring thickening into three;
/// no bat leaves the ring while charging; charge particles drawn in, grass swirling; full: a
/// flash, every bat drawn in tight into the body, the body bursts into the colony in an
/// arrowhead that tears through the crowd (wing streaks, a ribbon of night, shed motes, blood)
/// and reforms at the far end in a spiral, the body growing out of a silhouette
fn ward_hold(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "ward");
    const rush_rig = try env.rig("set_rush", @import("../Env.zig").vampire_spec);
    const out = try env.arena.alloc(Canvas, hold_frames);
    const crabs = [_]f64{ 100, 126, 152 };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(27);
        const charging = t >= hold_start and t < charge_full;
        const charge = std.math.clamp(
            float(t -| hold_start) / float(charge_full - hold_start),
            0,
            1,
        );
        var fed: f64 = 0;
        const front = hold_front(t);
        var hit_at: [3]?usize = .{ null, null, null };
        for (crabs, 0..) |mx, k| {
            if (t < burst_at or front < mx - 4) continue;
            var at: usize = burst_at;
            while (hold_front(at) < mx - 4) at += 1;
            hit_at[k] = t - at;
            if (t - at > 16) fed += 1;
        }
        const here = if (t < burst_at) hold_cx else rush_land;
        vampire_sets.shield(c.*, here, gy, fed, t, .back);

        // the charge: grass swirling round the feet, the glow under them, the rings' wind lines
        if (charging) {
            for (0..14) |k| {
                const a = float(t) * 0.35 + float(k) * tau / 14;
                const r = 10 + 12 * charge + float(k % 3) * 2;
                const lift = float((t + k * 2) % 5) * charge;
                const color: palette.Color = if (k % 3 == 0) .lime else .green;
                c.put(hold_cx + @cos(a) * r, gy + 1 + @sin(a) * r * 0.25 - lift, color);
            }
            form_fx.oval(
                c.*,
                hold_cx,
                gy + 1,
                6 + 10 * charge,
                1.5 + 2 * charge,
                .wine,
                0.12 + 0.2 * charge,
            );
        }
        for (0..hold_bats) |b| {
            const at = hold_at(t, b) orelse continue;
            if (t < gather_in and at[1] < gy - 12 - 2.5 * float(b / 10)) fly(
                c.*,
                at,
                hold_at(t -| 1, b) orelse at,
                t,
                b,
            );
        }
        if (t >= hold_start + 6 and t < charge_full) for (0..3) |ring| {
            const filled = charge * 3 - float(ring);
            if (filled <= 0) continue;
            const rx = 14 + 6 * float(ring);
            const ry = 4.5 + 1.8 * float(ring);
            const cy = gy - 11 - 2.5 * float(ring);
            const turn: f64 = if (ring % 2 == 0) 1 else -1;
            for (0..24) |k| {
                if ((k + t) % 3 != 0) continue;
                const a = float(k) / 24 * tau + float(t) * 0.3 * turn;
                if (@sin(a) < 0) continue;
                c.put(
                    hold_cx + @cos(a) * rx,
                    cy + @sin(a) * ry,
                    if (k % 6 == 0) .purple else .navy,
                );
            }
        };

        // the crabs wait outside; the rush tears through them
        for (crabs, hit_at, 0..) |mx, struck, k| {
            const knock = if (struck) |a| vampire_sets.ease_out(float(a) / 6) * 8 else 0;
            const tossed = if (struck) |a| a < 8 else false;
            const lift = if (tossed) @sin(float(struck.?) / 8 * std.math.pi) * 6 else 0;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx + knock,
                .gy = gy,
                .lift = lift,
                .hurt = if (struck) |a| (if (a < 9) a / 3 else null) else null,
                .flash = struck == 0,
                .dark = if (struck != null) 0.25 else 0,
            });
            if (struck) |a| {
                if (a < 14) vampire_sets.spray(
                    c.*,
                    mx + knock - 2,
                    gy - 10 - lift,
                    gy,
                    a,
                    k * 9 + 5,
                    9,
                    -2.2,
                    1.9,
                );
                if (a < 3) vampire_sets.hit(c.*, mx - 3, gy - 11, a, true);
                vampire_sets.drop_home(
                    c.*,
                    .{ mx + knock - 3, gy - 9 },
                    .{ rush_land - 2, gy - 13 },
                    vampire_sets.ease_in(float(a -| 8) / 12),
                    12,
                );
            }
        }

        // the body: the ward pose trembling as it fills, crouched and darkening at full,
        // gone in the burst, then grown back out of a silhouette in the spiral
        if (t < gather_in) {
            const frame: usize = switch (t) {
                0...1 => 0,
                2...hold_start - 1 => 1,
                hold_start...charge_full - 1 => 2 + (t / 4) % 2,
                else => 1,
            };
            const shake: f64 = if (t > 56 and t < charge_full and t % 2 == 0) 1 else 0;
            vampire_sets.fx_shadow(c.*, hold_cx, gy, 6);
            if (t < charge_full) {
                try cast.vampire.put(env.arena, c.*, frame, hold_cx + shake, gy, .{});
            } else {
                try rush_rig.put(env.arena, c.*, 1, hold_cx, gy, .{});
                form_fx.ghost(c.*, rush_rig, 1, hold_cx, gy, .navy, float(t - charge_full) / 6);
            }
            if (t >= hold_start) vampire_sets.eyes_flare(
                c.*,
                cast.vampire.mark("face", @min(frame, 3), hold_cx, gy),
                t,
            );
        } else if (t < burst_at + 3) {
            const age = t - gather_in;
            form_fx.ghost(c.*, rush_rig, 2, hold_cx, gy, .ink, 0.8 - float(age) * 0.25);
            vampire_sets.coat_burst(c.*, hold_cx, gy - 12, age, 11);
            vampire_sets.coat_burst(c.*, hold_cx + 4, gy - 6, age, 12);
        } else if (vampire_sets.since(t, reform_at + 4)) |age| {
            vampire_sets.fx_shadow(c.*, rush_land, gy, @min(6, 2 + float(age) * 0.6));
            const frame: usize = switch (age) {
                0...5 => 3,
                6...13 => 4,
                else => 5,
            };
            if (age < 4) {
                vampire_sets.body_above(c.*, rush_rig, 3, rush_land, gy, gy + 2, .navy, true);
                try rush_rig.put(
                    env.arena,
                    c.*,
                    3,
                    rush_land,
                    gy,
                    .{ .flip = true, .keep = float(age) / 4 },
                );
            } else try rush_rig.put(env.arena, c.*, frame, rush_land, gy, .{ .flip = true });
            if (age < 9) vampire_sets.coat_burst(c.*, rush_land, gy - 12, age, 14);
            if (age < 7) form_fx.loop(
                c.*,
                rush_land,
                gy - 11,
                4 + float(age) * 3,
                3 + float(age) * 2,
                if (age < 3) .pink else .purple,
                3,
                float(t),
            );
            if (age < 5) vampire_sets.dust(c.*, rush_land, gy, age, 12);
            const face = rush_rig.mark("face", frame, rush_land, gy);
            const eye_x = rush_land - (face.x - rush_land);
            if (age < 10 and age % 3 != 2) {
                c.put(eye_x - 1, face.y, .red);
                c.put(eye_x - 2, face.y - 1, .pink);
            }
        }

        // the full charge flash: a ring of light out of the body and a star
        if (vampire_sets.since(t, charge_full)) |age| if (age < 6) {
            form_fx.loop(
                c.*,
                hold_cx,
                gy - 12,
                6 + float(age) * 6,
                4 + float(age) * 3,
                if (age < 2) .snow else .pink,
                if (age < 2) 0 else 4,
                0,
            );
            if (age < 3) vampire_sets.hit(c.*, hold_cx, gy - 14, age, true);
        };

        // the rush trail: a ribbon of night along the path, its ground shadow, motes shed
        if (t >= burst_at and t < reform_at + 16) {
            const fade = 1 - std.math.clamp(float(t -| rush_end) / 14, 0, 1);
            var x = hold_cx + 4;
            const tail_end = @min(front - 6, rush_land);
            while (x < tail_end) : (x += 1) {
                const behind = (front - x) / 60;
                const keep = (0.75 - behind * 0.6) * fade;
                if (keep <= 0) continue;
                const y = gy - 13 + @sin(x * 0.18 - float(t) * 0.6) * 2.5;
                if (Canvas.keep_at(x, y, keep)) c.put(x, y, .navy);
                if (Canvas.keep_at(x, y - 1, keep * 0.6)) c.put(x, y - 1, .purple);
                if (Canvas.keep_at(x, y + 2, keep * 0.5)) c.put(x, y + 2, .ink);
                if (Canvas.keep_at(x + 1, gy + 1, keep * 0.6)) c.put(x, gy + 1, .navy);
                const seed: usize = @intFromFloat(x);
                if (seed % 6 == 0) {
                    const fall = (front - x) * 0.25;
                    if (fall < 12) c.put(
                        x - fall * 0.3,
                        y + 2 + fall,
                        if (seed % 12 == 0) .red else .purple,
                    );
                }
            }
        }
        for (0..hold_bats) |b| {
            const at = hold_at(t, b) orelse continue;
            if (t >= gather_in or at[1] >= gy - 12 - 2.5 * float(b / 10)) {
                const before = hold_at(t -| 1, b) orelse .{ at[0] - 5, at[1] };
                if (t >= burst_at and t < reform_at) {
                    var d: f64 = 3;
                    while (d < 11) : (d += 1) {
                        const color: palette.Color = if (d < 6) .purple else .navy;
                        if (Canvas.keep_at(
                            at[0] - d,
                            at[1],
                            1.1 - d / 11,
                        )) c.put(at[0] - d, at[1], color);
                    }
                }
                fly(c.*, at, before, t, b);
            }
        }
        for (0..hold_bats) |b| if (vampire_sets.since(t, hold_born(b))) |age| if (age < 5) {
            vampire_sets.coat_burst(c.*, hold_cx + (noise(b, 2) - 0.5) * 8, gy - 12, age, b + 20);
        };

        // charge motes drawn in from far out, more and faster as it fills
        if (charging) {
            const count: usize = 6 + @as(usize, @intFromFloat(charge * 14));
            for (0..count) |k| {
                const life = (t + k * 5) % 10;
                const a = noise(k, (t + k * 5) / 10) * tau;
                const r = (44 - 10 * charge) * (1 - float(life) / 10) + 3;
                const x = hold_cx + @cos(a) * r;
                const y = gy - 12 + @sin(a) * r * 0.55;
                const color: palette.Color = switch (k % 5) {
                    0 => .red,
                    1 => .pink,
                    2 => .purple,
                    else => .navy,
                };
                c.put(x, y, color);
                if (life < 4) c.put(x + @cos(a), y + @sin(a) * 0.55, .ink);
            }
            for (0..3) |k| {
                const rise = float((t + k * 4) % 12);
                c.put(
                    hold_cx - 4 + float(k) * 4,
                    gy - 6 - rise * 1.5,
                    if (rise < 6) .red else .wine,
                );
            }
        }
        if (vampire_sets.since(t, reform_at + 4)) |age| {
            var p: usize = 10;
            while (p < 40) : (p += 8) if (vampire_sets.since(age, p)) |pa| vampire_sets.pop(
                c.*,
                rush_land - 2,
                gy - 13,
                pa,
            );
        }
        vampire_sets.shield(c.*, here, gy, fed, t, .front);
    }
    return out;
}

const w = vampire_sets.side_w;
const h = vampire_sets.side_h;
const n = vampire_sets.frames;

pub const strips = [_]FormStrip{
    .{ .name = "set_flick", .frames = n, .make = flick, .w = w, .h = h },
    .{ .name = "set_cloud", .frames = n, .make = cloud, .w = w, .h = h },
    .{ .name = "set_cloud2", .frames = n, .make = cloud2, .w = w, .h = h },
    .{ .name = "set_cloud_edge", .frames = n, .make = cloud_edge, .w = w, .h = h },
    .{ .name = "set_cloud_crack", .frames = n, .make = cloud_crack, .w = w, .h = h },
    .{ .name = "set_cloud_mist", .frames = n, .make = cloud_mist, .w = w, .h = h },
    .{ .name = "set_cloud_shadow", .frames = n, .make = cloud_shadow, .w = w, .h = h },
    .{ .name = "set_hit_swarm", .frames = n, .make = hit_swarm, .w = w, .h = h },
    .{ .name = "set_hit_bat", .frames = n, .make = hit_bat, .w = w, .h = h },
    .{ .name = "set_hit_lane", .frames = n, .make = hit_lane, .w = w, .h = h },
    .{ .name = "set_ward", .frames = n, .make = ward, .w = w, .h = h },
    .{ .name = "set_ward_dart", .frames = n, .make = ward_dart, .w = w, .h = h },
    .{ .name = "set_ward_hold", .frames = hold_frames, .make = ward_hold, .w = w, .h = h },
    .{ .name = "set_bomb", .frames = n, .make = bomb, .w = w, .h = h },
    .{ .name = "set_vortex", .frames = n, .make = vortex, .w = w, .h = h },
    .{ .name = "set_rush", .frames = n, .make = rush, .w = w, .h = h },
    .{ .name = "set_canopy", .frames = n, .make = canopy, .w = w, .h = h },
    .{ .name = "set_great", .frames = n, .make = great, .w = w, .h = h },
};
