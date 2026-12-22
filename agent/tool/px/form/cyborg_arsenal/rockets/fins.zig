//! every fin of his back is a rocket: kicked up cold, hung in a row, sent by his hand

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const flight = @import("flight.zig");
const burst = @import("burst.zig");
const mount = @import("mount.zig");
const salvo = @import("salvo.zig");
const ease = @import("engine:ease.zig");

const float = form_fx.float;
const Key = cyborg_ideas.Key;
const since = cyborg_ideas.since;
const ground = form_fx.ground;

const looks = [3]flight.Look{
    .{ .long = 7, .half = 1, .nose = 2.4, .fin = 1.6, .hull = .{ .pink, .purple }, .tip = .sand },
    .{ .long = 8.5, .half = 1.5, .nose = 3, .fin = 2, .hull = .{ .pink, .purple }, .tip = .sand },
    .{
        .long = 9.5,
        .half = 1.6,
        .nose = 3.4,
        .fin = 2.6,
        .hull = .{ .pink, .purple },
        .tip = .sand,
        .band = .snow,
        .vane = .wine,
    },
};
const kick_step = 4;
const kicked = 9;

fn keys(comptime level: usize) []const Key {
    const count = mount.counts(level);
    var out: []const Key = &mount.opening;
    out = out ++ &[_]Key{.{ .move = "rk_bow", .frame = 0, .hold = 3 }};
    for (0..count) |_| out = out ++ &[_]Key{
        .{ .move = "rk_bow", .frame = 1, .hold = 3 },
        .{ .move = "rk_bow", .frame = 0, .hold = kick_step - 3 },
    };
    out = out ++ &[_]Key{
        .{ .move = "rk_bow", .frame = 0, .hold = 2 },
        .{ .move = "rk_bow", .frame = 2, .hold = 7 },
        .{ .move = "rk_bow", .frame = 3, .hold = 5, .go = 4, .out = .cubic },
        .{ .move = "rk_bow", .frame = 4, .hold = 6 + count * 4 },
        .{ .move = "cannon", .frame = 7, .hold = 5, .go = -4 },
    };
    return out ++ &cyborg_ideas.stand("idle", 6);
}

pub fn draw(comptime level: usize) fn (cyborg_ideas.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: cyborg_ideas.Cast, out: []Canvas) anyerror!void {
            const count = comptime mount.counts(level);
            const plan = comptime keys(level);
            const first = mount.ready + 3;
            const sent = first + count * kick_step + 2 + 7;
            var spent: [count]usize = undefined;
            for (&spent, 0..) |*gone, i| gone.* = first + i * kick_step;
            var act: mount.Act = .{
                .cast = cast,
                .level = level,
                .poses = cyborg_ideas.plan(mount.home, plan),
                .spent = &spent,
                .last = spent[count - 1],
            };
            const targets = [5]f64{
                mount.near_x + 14, mount.far_x,       mount.near_x + 18,
                mount.far_x + 4,   mount.near_x + 26,
            };
            var shots: [count]flight.Shot = undefined;
            for (&shots, 0..) |*shot, i| {
                const lit = sent + (count - 1 - i) * 4;
                const long: usize = 14 + (i % 2) * 2;
                shot.* = .{ .born = spent[i], .lit = lit, .hit = lit + long };
                act.tilt = 34;
                const fin = act.fin_of(spent[i], i);
                const over = float(i) - float(count - 1) / 2;
                const hang = [2]f64{ mount.home + 11 + over * 14, 19 + over * over * 1.6 };
                const goal = [2]f64{ targets[i], ground - 7 };
                const high = hang[1] - 26 + float((i * 3) % 5) * 8;
                const bow = [2]f64{ hang[0] + 26 + float(i) * 7, high };
                for (shot.born..shot.hit + 1) |t| {
                    if (t >= flight.frames) break;
                    if (t <= lit) {
                        const age = float(t - shot.born);
                        const u = ease.out(.cubic, @min(1, age / kicked));
                        // up off the back first, over his head only after
                        const side = ease.smoothstep(@floatCast(@max(0, age - 1.5) / 9));
                        const sink = @max(0, age - kicked) * 0.14 + @sin(age * 0.5) * 0.5;
                        shot.at[t] = .{
                            fin.foot[0] - 5 + (hang[0] - fin.foot[0] + 5) * side,
                            fin.foot[1] - 4 + (hang[1] - fin.foot[1] + 4) * u + sink,
                        };
                        // it leaves nose back, rolls over once and finds the crab
                        const over_roll = -140 - 220 * u;
                        const look = float(t) - float(lit) + 7;
                        shot.deg[t] = if (look > 0) -360 + look * 1.5 else over_roll;
                        continue;
                    }
                    const u = float(t - lit) / float(long);
                    const w = 0.12 * u + 0.88 * std.math.pow(f64, u, 1.7);
                    shot.at[t] = curve(shot.at[lit], bow, goal, w);
                }
                const cold = shot.deg[lit];
                shot.head();
                shot.deg[lit] = cold;
            }
            act.tilt = 0;
            const fire = mount.fires[level - 1];
            var bursts: [count]burst.Blast = undefined;
            var smoke: [count]flight.Smoke = undefined;
            for (&bursts, &smoke, &shots, 0..) |*b, *trail, *shot, i| {
                b.* = .{
                    .at = shot.at[shot.hit],
                    .size = 4 + 2 * float(level),
                    .ramp = fire,
                    .seed = i * 7 + 3,
                    .tongues = 6 + level,
                    .plates = level + 1,
                    .clods = level + 1,
                };
                trail.* = .{
                    .thick = 0.6 + 0.2 * float(level),
                    .life = 16 + 4 * float(level),
                    .seed = i + 1,
                    .glow = fire[1..3],
                };
            }
            const arena = cast.env.arena;
            const to = [2]f64{ 0.6, 1.2 + 0.6 * float(level) };
            const spin: f64 = if (level == 1) 0 else -11;
            const near = try salvo.blows(arena, &shots, 0, to, spin, level == 3);
            const far = try salvo.blows(arena, &shots, 1, to, spin, level == 3);
            const volley: salvo.Order = .{
                .arena = arena,
                .shots = &shots,
                .bursts = &bursts,
                .look = looks[level - 1],
                .smoke = &smoke,
                .fire = fire,
                .big = 1 + 0.15 * float(level),
                .crabs = .{
                    mount.tumble(mount.near_x, near, 102),
                    mount.tumble(mount.far_x, far, 106),
                },
            };
            for (out, 0..) |c, t| {
                volley.under(c, cast, t);
                const pose = act.poses[t];
                const bowed = cyborg_ideas.is(pose.move, "rk_bow") and pose.frame < 2;
                act.tilt = if (bowed) 34 else 0;
                try act.draw(c, t, false);
                if (cyborg_ideas.is(pose.move, "rk_bow") and pose.frame == 2) {
                    const high: f64 = if (pose.age < 2) 2 else 5;
                    mount.raised(c, cast, "rk_tube", 2, .{ pose.x + 5, ground - high });
                }
                for (&shots, 0..) |*shot, i| if (since(t, shot.born)) |age| {
                    act.tilt = 34;
                    const foot = act.fin_of(shot.born, i).foot;
                    flight.cough(c, foot, 30, age, 0.8, .{ .snow, .sky, .blue, .navy }, i);
                };
                try volley.over(c, t);
            }
        }
    }.draw;
}

pub fn curve(a: [2]f64, b: [2]f64, c: [2]f64, u: f64) [2]f64 {
    const v = 1 - u;
    return .{
        v * v * a[0] + 2 * u * v * b[0] + u * u * c[0],
        v * v * a[1] + 2 * u * v * b[1] + u * u * c[1],
    };
}
