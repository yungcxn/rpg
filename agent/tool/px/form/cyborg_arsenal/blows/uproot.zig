//! uproot: he tears a slab out of the meadow, tosses it up and punches it to boulders

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const anvil = @import("anvil.zig");

const float = anvil.float;
const ground = anvil.ground;
const Key = cyborg_ideas.Key;
const move = "bare_pn_uproot";

const keys = [_]Key{
    .{ .move = "idle", .frame = 0, .hold = 8 },
    .{ .move = move, .frame = 0, .hold = 9 },
    .{ .move = move, .frame = 1, .hold = 7, .go = 3, .out = .cubic },
    .{ .move = move, .frame = 2, .hold = 17 },
    .{ .move = move, .frame = 3, .hold = 4 },
    .{ .move = move, .frame = 4, .hold = 7 },
    .{ .move = move, .frame = 5, .hold = 12, .go = -5, .out = .cubic },
    .{ .move = move, .frame = 6, .hold = 11, .go = 15, .out = .quart },
    .{ .move = move, .frame = 7, .hold = 8, .go = 2 },
    .{ .move = "idle", .frame = 0, .hold = 14 },
    .{ .move = "idle", .frame = 1, .hold = 14 },
    .{ .move = "idle", .frame = 0, .hold = 14 },
};
const reach_at = cyborg_ideas.start_of(&keys, 1);
const dig_at = cyborg_ideas.start_of(&keys, 2);
const pull_at = cyborg_ideas.start_of(&keys, 3);
const heave_at = cyborg_ideas.start_of(&keys, 4);
const toss_at = cyborg_ideas.start_of(&keys, 5);
const coil_at = cyborg_ideas.start_of(&keys, 6);
const hit_at = cyborg_ideas.start_of(&keys, 7);
const rest_at = cyborg_ideas.start_of(&keys, 8);
const idle_at = cyborg_ideas.start_of(&keys, 9);
const broken = 3;
const hole = 47;

const slab = Canvas.rows(&.{
    "....l...l......l.....",
    ".l.ll.l.ll.l..ll.l...",
    ".llglllglllglllgll.l.",
    "kglgglgglgglgglgglglk",
    "kggngggnggngggnggggnk",
    "kunggnunggnunggnugnuk",
    "ksunuuusunuuuuunusuwk",
    "kosuuuwwuuuuosuuuuuwk",
    "kosuuwkkwuuuosuuuuwwk",
    ".kouuwkkwuuuuuuuwuwk.",
    ".kouuuwwuuwuuuuuuuwk.",
    ".kosuuuuuuuwwuuosuwk.",
    "..kouuuosuuwkwuuuwk..",
    "..kuuuuosuuuwwuuwwk..",
    "...kuwuuuuuuuuuwwk...",
    "...kkwuuuwwuuuwwkk...",
    "....kkwuukkwuuwk.....",
    "....w.kkkk.kkkk.w....",
    "...w...w....w...w....",
    "........w..w.........",
});
const boulder = Canvas.rows(&.{
    "..kkkkk...",
    ".ksoosukk.",
    "ksoouuuuwk",
    "kosuuwuuwk",
    "kouuuuuuwk",
    "kuuwuuuwwk",
    ".kuuuwwwk.",
    "..kkkkkk..",
});
const sod = Canvas.rows(&.{
    ".l.ll..l..",
    "llgllglll.",
    "kgglgglggk",
    "kungnugnuk",
    "kosuuuuuwk",
    ".kouuwuwk.",
    ".kkuuwwk..",
    "...kkkk...",
});

const Rock = struct { rows: []const []const u8, angle: f64, speed: f64, pull: f64, spin: f64 };
const rocks = [_]Rock{
    .{ .rows = boulder, .angle = 0.06, .speed = 8.5, .pull = 0.02, .spin = 0.5 },
    .{ .rows = sod, .angle = -0.36, .speed = 6.4, .pull = 0.3, .spin = -0.4 },
    .{ .rows = boulder, .angle = -0.2, .speed = 7.6, .pull = 0.2, .spin = 0.7 },
    .{ .rows = sod, .angle = -0.75, .speed = 4.4, .pull = 0.3, .spin = 0.3 },
    .{ .rows = boulder, .angle = -1.1, .speed = 4, .pull = 0.3, .spin = -0.6 },
};
const mobs = [3]struct { x: f64, late: usize, flight: anvil.Flight }{
    .{ .x = 104, .late = 5, .flight = .{ .from = 104, .to = 124, .high = 24, .long = 20 } },
    .{ .x = 130, .late = 9, .flight = .{ .from = 130, .to = 146, .high = 11, .long = 13 } },
    .{ .x = 155, .late = 13, .flight = .{ .from = 155, .to = 196, .high = 18, .long = 18 } },
};

pub fn draw(cast: anvil.Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(34, &keys);
    const hang = poses[hit_at + 3].x + 20;
    for (out, 0..) |c, t| {
        const pose = poses[t];
        if (t >= dig_at) pit(c, t);
        for (mobs, 0..) |own, k| {
            var mob: anvil.Mob = .{ .x = own.x };
            if (anvil.since(t, hit_at + broken + own.late)) |age| {
                if (age < 2) mob.solid = .snow;
                anvil.hurl(&mob, age, own.flight);
                if (mob.x < 190) anvil.mob(c, cast, t + k * 4, mob);
                anvil.rays(c, .{ own.x - 5, ground - 10 }, age, 7, &.{ .snow, .sand, .orange }, k);
                anvil.scatter(c, age, .{ own.x - 5, ground - 9 }, k + 40, .{ .count = 5 });
            } else anvil.mob(c, cast, t + k * 4, mob);
        }
        if (t < reach_at or t >= idle_at) {
            cyborg_ideas.body(c, cast, pose, null);
        } else act(c, cast, pose, t, hang);
        for ([2]usize{ dig_at, heave_at + 1 }, 0..) |at, k| if (anvil.since(t, at)) |age| {
            for ([2]f64{ -1, 1 }) |side| anvil.puff(c, age, .{ hole + side * 6, ground + 2 }, k, .{
                .push = side * (1.3 + float(k) * 0.7),
                .size = 3 + float(k) * 1.6,
            });
            anvil.scatter(c, age, .{ hole, ground - 2 }, k + 3, .{ .count = 5 + k * 6 });
        };
        if (anvil.since(t, hit_at + broken)) |age| {
            for (rocks) |rock| {
                const pull = rock.pull + 0.001;
                const from = [2]f64{ hang + 3, ground - 12 };
                const at = anvil.fall(from, rock.angle, rock.speed, pull, float(age));
                if (age > 40) continue;
                anvil.turned(c, rock.rows, .{ at[0], @min(ground - 2, at[1]) }, .{
                    .angle = if (at[1] >= ground) 0 else @round(float(age) * rock.spin * 2) / 2,
                    .scale = if (age > 32) 0.7 else 1,
                });
            }
            anvil.scatter(c, age, .{ hang + 4, ground - 12 }, 9, .{
                .count = 16,
                .angle = -0.4,
                .spread = 1.9,
                .speed = 4.5,
            });
            anvil.puff(c, age, .{ hang + 2, ground - 4 }, 12, .{ .size = 6.5, .push = 2.6 });
            anvil.puff(
                c,
                age,
                .{ hang, ground - 12 },
                13,
                .{ .size = 5, .push = 1.2, .rise = 0.7 },
            );
        }
    }
}

fn act(c: Canvas, cast: anvil.Cast, pose: anvil.Pose, t: usize, hang: f64) void {
    var shown = pose;
    const straining = t >= pull_at + 3 and t < heave_at;
    if (straining and t % 4 < 2) shown.x -= 1;
    if (t < heave_at and t >= dig_at) rising(c, t);
    const shoulder = anvil.man(c, cast, shown, .{});
    const low: [2]f64 = .{ hole, ground };
    var hand: [2]f64 = .{ shoulder[0] + 7, shoulder[1] + 2 };
    if (t < dig_at) {
        const u = anvil.eased(.cubic, t, reach_at, 6);
        hand = anvil.polar(shoulder, anvil.mix(0.4, -1.9, u), 8 + 3 * u);
    } else if (t < heave_at) {
        hand = .{ low[0], low[1] - lift_of(t) * 0.5 };
    } else if (t < coil_at) {
        hand = .{ slab_at(t, hang)[0] - 5, @min(shoulder[1], slab_at(t, hang)[1] + 9) };
        if (t > toss_at + 2) hand = anvil.polar(shoulder, -1.1, 10);
    } else if (t < hit_at) {
        hand = anvil.polar(shoulder, 2.8, 4 + 3 * anvil.eased(.cubic, t, coil_at, 8));
    } else if (t < rest_at) {
        hand = .{ @max(shoulder[0] + 7, hang + 5), ground - 12 };
    }
    const struck = anvil.since(t, hit_at);
    if (t >= heave_at and t < hit_at + broken) {
        const at = slab_at(t, hang);
        const wild = if (t < hit_at) float(t - heave_at) / float(hit_at - heave_at) else 1;
        const spin = anvil.mix(-0.5, 0, wild * 1.4);
        const jolt: f64 = if (struck != null) 2 else 0;
        anvil.turned(c, slab, .{ at[0] + jolt, at[1] }, .{ .angle = spin });
        if (struck != null) split(c, .{ at[0] + 2, at[1] });
    }
    anvil.machine(c, shoulder, hand, .{
        .scale = if (struck) |age| if (age < 6) 1.4 else 1 else 1,
        .solid = if (struck) |age| if (age < 2) .snow else null else null,
        .rows = if (t >= dig_at - 6 and t < coil_at) anvil.palm else anvil.fist,
    });
    if (struck) |age| anvil.rays(c, hand, age, 10, &.{ .snow, .sand, .orange }, 2);
}

// how far the slab is out of the ground while he strains: a jerk, a stop, a jerk
fn lift_of(t: usize) f64 {
    return 2 * anvil.eased(.cubic, t, pull_at + 2, 4) + 3 * anvil.eased(.cubic, t, pull_at + 9, 4);
}

fn rising(c: Canvas, t: usize) void {
    const high: usize = @intFromFloat(3 + lift_of(t));
    if (t < pull_at) return;
    for (slab[0..high], 0..) |row, j| for (row, 0..) |index, i| {
        c.put_index(hole - 10 + float(i), ground + 2 - float(high) + float(j), index);
    };
}

// thrown up, hung a breath, back down before his chest
fn slab_at(t: usize, hang: f64) [2]f64 {
    const u = anvil.part(t, heave_at, hit_at - heave_at - 1);
    const x = anvil.mix(hole, hang, ease_in_out(u));
    const high = 26 * std.math.pow(f64, 4 * u * (1 - u), 0.8);
    return .{ x, anvil.mix(ground - 6, ground - 12, u) - high };
}

fn ease_in_out(u: f64) f64 {
    return u * u * (3 - 2 * u);
}

// white seams from the fist to the rim of the slab
fn split(c: Canvas, at: [2]f64) void {
    for (0..6) |k| {
        var a = float(k) * std.math.tau / 6 + 0.4;
        var p = at;
        for (0..5) |s| {
            a += (anvil.noise(k, s + 2) - 0.5) * 1.6;
            const next = anvil.polar(p, a, 2.4);
            c.line(p[0], p[1], next[0], next[1], &.{.snow});
            p = next;
        }
    }
}

// the hole stays behind, its rim of clods too
fn pit(c: Canvas, t: usize) void {
    anvil.cracks(c, hole, @min(17, float(t - dig_at) * 5), 8, 6, 1.6 - float(t -| 92) / 24);
    if (t < heave_at) return;
    const wide = 11 * (1 - anvil.part(t, 112, 14));
    var dy: f64 = -3;
    while (dy <= 3) : (dy += 1) {
        const half = wide * @sqrt(1 - dy * dy / 10.5);
        var dx = -half;
        while (dx <= half) : (dx += 1) {
            const rim = @abs(dx) > half - 1.5;
            c.put(hole + dx, ground + 1 + dy, pick: {
                if (dy == 3 or rim) break :pick .rust;
                if (dy < -1) break :pick .ink;
                break :pick .wine;
            });
        }
    }
}
