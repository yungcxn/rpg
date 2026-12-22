//! the flywheel slings them: they ride round his raised fist, let go off its rim one by one

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const flight = @import("flight.zig");
const burst = @import("burst.zig");
const mount = @import("mount.zig");
const salvo = @import("salvo.zig");

const Color = palette.Color;
const Key = cyborg_ideas.Key;
const float = form_fx.float;
const noise = form_fx.noise;
const since = cyborg_ideas.since;
const ground = form_fx.ground;

// stubby and striped, a thing for a feast night
const looks = [3]flight.Look{
    .{ .long = 5.5, .half = 1.2, .nose = 2, .fin = 1, .tip = .red, .vane = .red },
    .{
        .long = 7,
        .half = 1.5,
        .nose = 2.6,
        .fin = 1.2,
        .tip = .red,
        .vane = .purple,
        .band = .red,
        .striped = true,
    },
    .{
        .long = 8,
        .half = 1.6,
        .nose = 3,
        .fin = 1.5,
        .hull = .{ .snow, .peach },
        .tip = .sand,
        .vane = .purple,
        .band = .purple,
        .striped = true,
    },
};

const ropes = [3][4]Color{
    .{ .snow, .sky, .blue, .navy },
    .{ .snow, .sand, .orange, .rust },
    .{ .snow, .peach, .pink, .purple },
};

const raise = 5;
const gaps = [3]usize{ 7, 7, 6 };

const rims = [3]f64{ 10, 11, 13 };
// the frames it spins up before the first goes
const winding = [3]usize{ 17, 15, 14 };
const fly = 24;

fn keys(comptime level: usize) []const Key {
    const count = mount.counts(level);
    var out: []const Key = &mount.opening;
    out = out ++ &[_]Key{.{ .move = "rk_sling", .frame = 0, .hold = raise }};
    // the hips go round under the fist, quicker as the wheel does
    const holds = [_]u8{ 4, 4, 3, 3 };
    for (0..winding[level - 1]) |i| {
        const at = cyborg_ideas.start_of(out, out.len) - mount.ready - raise;
        if (at >= winding[level - 1]) break;
        const left = winding[level - 1] - at;
        const hold: u8 = @min(left, if (i < holds.len) holds[i] else 2);
        out = out ++ &[_]Key{.{ .move = "rk_sling", .frame = 1 + i % 4, .hold = hold }};
    }
    const gap = gaps[level - 1];
    for (0..count) |i| {
        const last = i + 1 == count;
        out = out ++ &[_]Key{
            .{ .move = "rk_sling", .frame = 1, .hold = 3, .go = if (last) 4 else 1 },
        };
        if (last) break;
        out = out ++ &[_]Key{
            .{ .move = "rk_sling", .frame = 3, .hold = 2, .go = -1 },
            .{ .move = "rk_sling", .frame = 4, .hold = gap - 5 },
        };
    }
    out = out ++ &[_]Key{
        .{ .move = "rk_sling", .frame = 5, .hold = 12 },
        .{ .move = "cannon", .frame = 7, .hold = 5, .go = -4 },
    };
    return out ++ &cyborg_ideas.stand("idle", 6);
}

pub fn draw(comptime level: usize) fn (cyborg_ideas.Cast, []Canvas) anyerror!void {
    return struct {
        const count = mount.counts(level);
        const look = looks[level - 1];
        const rim = rims[level - 1];
        const gap = gaps[level - 1];
        // laps between two starts: thirds and fifths, so the seats lie evenly, and few enough a
        // frame that the eye sees which way it turns
        const whole = ([3]f64{ 0.7, 2.0 / 3.0, 0.4 })[level - 1];
        const up_at = mount.ready + raise;
        const first = up_at + winding[level - 1];

        fn draw(cast: cyborg_ideas.Cast, out: []Canvas) anyerror!void {
            const moves = comptime keys(level);
            var spent: [count]usize = undefined;
            // out of the back onto the rim, one after the other
            for (&spent, 0..) |*gone, i| gone.* = up_at + i;
            var act: mount.Act = .{
                .cast = cast,
                .level = level,
                .poses = cyborg_ideas.plan(mount.home, moves),
                .spent = &spent,
                .last = first + (count - 1) * gap,
            };
            const arena = cast.env.arena;
            const fire = mount.fires[level - 1];
            var shots: [count]flight.Shot = undefined;
            var bursts: [count]burst.Blast = undefined;
            var smoke: [count]flight.Smoke = undefined;
            const goals = [5]f64{
                mount.near_x + 12, mount.far_x - 2,   mount.near_x + 18,
                mount.far_x + 4,   mount.near_x + 24,
            };
            for (&shots, &bursts, &smoke, 0..) |*shot, *b, *trail, i| {
                const go = first + i * gap;
                shot.* = .{ .born = go, .lit = go, .hit = go + fly + (i % 2) * 3 };
                const long = float(shot.hit - go);
                const from = rider(hub_at(cast, act.poses[go]), i, go);
                const goal = [2]f64{ goals[i], ground - 12 };
                // it still turns as it flies: loops along its way, tighter toward the end
                for (go..@min(flight.frames, shot.hit + 1)) |t| {
                    const u = float(t - go) / long;
                    const w = 0.7 * u + 0.3 * u * u;
                    const wide = wide_at(i, u);
                    const turn = -std.math.pi / 2.0 + u * 3 * std.math.tau;
                    const start = from[1] + wide_at(i, 0);
                    const sag = (goal[1] - start) * w * w;
                    shot.at[t] = .{
                        from[0] + (goal[0] - from[0]) * w + @cos(turn) * wide * 1.15,
                        start + sag + @sin(turn) * wide,
                    };
                }
                shot.head();
                b.* = .{
                    .at = shot.at[shot.hit],
                    .size = 5.5 + 1.2 * float(level),
                    .ramp = fire,
                    .seed = i * 11 + 2,
                    .cone = 0,
                    .tongues = 8 + level,
                    .plates = 2,
                    .life = 18,
                };
                trail.* = .{
                    .thick = 0.6 + 0.15 * float(level),
                    .swell = 1.2,
                    .life = 19 + 2.5 * float(level),
                    .curl = 1.6,
                    .rise = 0.05,
                    .tones = ropes[if (level == 3) 1 + i % 2 else level - 1],
                    .seed = i + 1,
                    .glow = fire[0..2],
                };
            }
            const to = [2]f64{ 0.6, 1.2 + 0.5 * float(level) };
            const spin: f64 = if (level == 1) 0 else -11;
            const near = try salvo.blows(arena, &shots, 0, to, spin, level == 3);
            const far = try salvo.blows(arena, &shots, 1, to, spin, level == 3);
            const volley: salvo.Order = .{
                .arena = arena,
                .shots = &shots,
                .bursts = &bursts,
                .look = look,
                .smoke = &smoke,
                .fire = fire,
                .big = 0.9 + 0.12 * float(level),
                .crabs = .{
                    mount.tumble(mount.near_x, near, 102),
                    mount.tumble(mount.far_x, far, 100),
                },
            };
            for (out, 0..) |c, t| {
                const pose = act.poses[t];
                volley.under(c, cast, t);
                const riding = t >= up_at and t < act.last;
                if (riding) {
                    const grown = @min(1, float(t - up_at) / 10);
                    burst.light(c, hub_at(cast, pose)[0], (18 + 5 * float(level)) * grown, .lime);
                }
                // behind him, his hand before it
                if (t >= up_at) try wheel(arena, c, cast, &act, t, fire);
                try act.draw(c, t, false);
                const slings = cyborg_ideas.is(pose.move, "rk_sling");
                const arm = slings and pose.frame > 0 and pose.frame < 5;
                const hung = [2]f64{ pose.x + 10, ground - 5 };
                if (arm) mount.raised(c, cast, "rk_sling", pose.frame, hung);
                if (riding) fist(c, hub_at(cast, pose), t, fire);
                try volley.over(c, t);
                for (&shots, bursts) |*shot, b| if (since(t, shot.hit)) |age| {
                    burst.sparks(c, b, float(age), 8 + 4 * level, 11 + 3 * float(level));
                };
            }
        }

        // the radius of its loops
        fn wide_at(i: usize, u: f64) f64 {
            const most = 6.5 + 0.8 * float(level) - 1.5 * float(i % 2);
            return most * @min(1, (1 - u) * 2.2) * (1 - 0.3 * u);
        }

        /// the middle of the wheel: the fist held up before him
        fn hub_at(cast: cyborg_ideas.Cast, pose: cyborg_ideas.Pose) [2]f64 {
            const m = cast.rig("rk_sling").mark("fist", 2, pose.x + 12, ground - 6);
            return .{ @round(m.x), @round(m.y) };
        }

        // the turns made by frame `t`: slow first, then each seat at the top as its turn comes
        fn turns(t: f64) f64 {
            const wind = float(winding[level - 1]);
            const age = t - up_at;
            const full = whole / float(gap);
            if (age < wind) return full * (age * age / (2 * wind));
            return full * (wind / 2 + (age - wind));
        }

        /// where the rider `i` is: at the top of the rim, going right, on the frame it is let go
        fn angle(i: usize, t: f64) f64 {
            const go = float(first + i * gap);
            return -std.math.pi / 2.0 + (turns(t) - turns(go)) * std.math.tau;
        }

        fn rider(hub: [2]f64, i: usize, t: usize) [2]f64 {
            const a = angle(i, float(t));
            const out = rim * @min(1, (float(t -| (up_at + i)) + 2) / 8);
            return .{ hub[0] + @cos(a) * out, hub[1] + @sin(a) * out };
        }

        /// the riders and the wheel of sparks and smoke they draw behind them
        fn wheel(
            arena: std.mem.Allocator,
            c: Canvas,
            cast: cyborg_ideas.Cast,
            act: *mount.Act,
            t: usize,
            fire: []const Color,
        ) !void {
            const hub = hub_at(cast, act.poses[t]);
            const layer = try flight.blank(arena, c);
            const tail: f64 = if (level == 3) 6.5 else 7;
            const thrown = ([3]f64{ 0.5, 0.9, 1.5 })[level - 1];
            for ([3]usize{ 0, 1, 2 }) |pass| for (0..count) |i| {
                const go = first + i * gap;
                if (t < act.spent[i] or t >= go + 9) continue;
                // the arc behind it: hot at the rocket, then smoke that slips outward and tears
                var back: f64 = 0;
                while (back < tail) : (back += 0.12) {
                    const then = float(t) - back;
                    if (then < float(act.spent[i]) or then > float(go)) continue;
                    const a = angle(i, then);
                    const opened = @min(1, (then - float(act.spent[i]) + 2) / 8);
                    const out = rim * opened + back * thrown;
                    const cell: usize = @intFromFloat(then * 8);
                    const torn = noise(cell / 3, i);
                    if (back > tail * 0.45 and torn < (back / tail - 0.45) * 1.8) continue;
                    const r = (0.8 + 0.25 * float(level)) * (1 - back / tail * 0.7) + torn * 0.5;
                    const x = hub[0] + @cos(a) * out;
                    const y = hub[1] + @sin(a) * out;
                    const cooled: usize = @intFromFloat(back / tail * 4.5);
                    const heat = @min(fire.len - 2, cooled);
                    switch (pass) {
                        0 => layer.disc(x, y, r + 1, .wine, 1),
                        1 => layer.disc(x, y, r, fire[heat + 1], 1),
                        else => layer.disc(x, y, r * 0.5, fire[heat], 1),
                    }
                }
            };
            flight.lay(c, layer);
            for (0..count) |i| {
                const go = first + i * gap;
                if (t < act.spent[i] or t >= go) continue;
                const at = rider(hub, i, t);
                const deg = std.math.radiansToDegrees(angle(i, float(t))) + 90;
                const speed = @min(1, float(t - up_at) / float(winding[level - 1]));
                flight.flame(c, look, at, deg, t + i, 0.6 + 0.6 * speed, fire);
                flight.rocket(c, look, at, deg);
                spat(c, at, t, i, speed, fire);
            }
        }

        /// sparks the rim throws off, on arcs down to the grass
        fn spat(
            c: Canvas,
            at: [2]f64,
            t: usize,
            i: usize,
            speed: f64,
            fire: []const Color,
        ) void {
            for (0..3 + level) |k| {
                const life = float((t + k * 4 + i * 3) % 11);
                if (life > 9 or speed < 0.3) continue;
                const seed = (t + k * 4 + i * 3) / 11 + k * 7 + i;
                const a = noise(seed, 2) * std.math.tau;
                const far = (3 + 6 * noise(seed, 6)) * speed * (1 - @exp(-life / 3)) + 2;
                const x = at[0] + @cos(a) * far;
                const y = at[1] + @sin(a) * far + 0.09 * life * life;
                const tone = fire[@min(fire.len - 2, @as(usize, @intFromFloat(life / 2.6)))];
                c.line(x, y, x - @cos(a) * 1.6, y - @sin(a) * 1.2 - life * 0.1, &.{tone});
            }
        }

        // the wheel in his hand: the hub with a notch, spokes of light that flick by
        fn fist(c: Canvas, hub: [2]f64, t: usize, fire: []const Color) void {
            const turn = turns(float(t)) * std.math.tau;
            for (0..count + 2) |k| {
                const a = turn + float(k) / float(count + 2) * std.math.tau;
                const long = rim * 0.55;
                if ((t + k) % 2 == 0) form_fx.ray(
                    c,
                    hub[0] + @cos(a) * 3.5,
                    hub[1] + @sin(a) * 3.5,
                    a,
                    long - 3,
                    &.{ fire[1], fire[2] },
                );
            }
            form_fx.stamp(c, hub_rows, hub[0] + 0.5, hub[1] + 0.5, 1);
            c.put(hub[0] + @round(@cos(turn)), hub[1] + @round(@sin(turn)), .snow);
        }
    }.draw;
}

const hub_rows = Canvas.rows(&.{ ".kkk.", "ksiik", "kskpk", "kippk", ".kkk." });
