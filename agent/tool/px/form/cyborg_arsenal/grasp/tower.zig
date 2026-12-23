//! heavy b, the tower: foes stacked on his palm, it sways, let go as it leans ahead it is felled

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const palm_parts = @import("palm_parts.zig");
const tossed = @import("tossed.zig");
const aftermath = @import("aftermath.zig");
const grasp_thrower = @import("thrower.zig");

const float = palm_parts.float;
const ground = palm_parts.ground;
const Key = cyborg_ideas.Key;
const tower = "bare_hn_tower";
const most = 4;

/// a press each, then the hold: he lets go as it leans farthest ahead
const Run = struct {
    picks: []const usize,
    held: usize,
    loose: usize,
    lean: f64,
    // the hand over his shoulder, a body over a body: four must fit over him
    palm: f64,
    step_up: f64,
};
const runs = [3]Run{
    .{
        .picks = &.{ 8, 24 },
        .held = 40,
        .loose = 74,
        .lean = 0.34,
        .palm = 13,
        .step_up = 9,
    },
    .{
        .picks = &.{ 8, 22, 36 },
        .held = 50,
        .loose = 84,
        .lean = 0.46,
        .palm = 12,
        .step_up = 9,
    },
    .{
        .picks = &.{ 8, 20, 32, 44 },
        .held = 56,
        .loose = 90,
        .lean = 0.56,
        .palm = 7,
        .step_up = 7,
    },
};
const rises = 7;
const falls = 9;
/// one behind the other on the grass
const step_out = 14;

fn keys_of(comptime run: Run) []const Key {
    var all: []const Key = &.{.{ .move = "idle", .frame = 0, .hold = run.picks[0] - 4 }};
    for (run.picks, 0..) |pick, n| {
        const next = if (n + 1 < run.picks.len) run.picks[n + 1] else run.held;
        all = all ++ [_]Key{
            .{ .move = tower, .frame = 0, .hold = 5, .go = 6, .out = .cubic },
            .{ .move = tower, .frame = 1, .hold = 4 },
            .{ .move = "bare_hn_under", .frame = n % 2 * 2, .hold = next - pick - 9, .go = 5 },
        };
    }
    const third = (run.loose - run.held) / 3;
    return all ++ [_]Key{
        .{ .move = tower, .frame = 3, .hold = third - 2, .go = 3 },
        .{ .move = tower, .frame = 1, .hold = 3 },
        .{ .move = tower, .frame = 2, .hold = third - 1, .go = -4, .out = .cubic },
        .{ .move = tower, .frame = 1, .hold = 3, .go = 1 },
        .{ .move = tower, .frame = 3, .hold = run.loose - run.held - 2 * third - 1, .go = 5 },
        .{ .move = tower, .frame = 4, .hold = falls + 8, .go = 5, .out = .cubic },
        .{ .move = "bare_hn_hurl", .frame = 1, .hold = 7, .go = -2 },
        .{ .move = "idle", .frame = 0, .hold = 10 },
    };
}

pub fn heavy(comptime level: usize, comptime walled: bool) fn (
    cyborg_ideas.Cast,
    []Canvas,
) anyerror!void {
    return struct {
        const keys = keys_of(runs[level - 1]);
        fn draw(cast: cyborg_ideas.Cast, out: []Canvas) anyerror!void {
            try stacking(cast, out, level, keys, walled);
        }
    }.draw;
}

/// how far it leans: ahead a little, back, ahead the farthest
fn lean_of(run: Run, t: usize) f64 {
    if (t < run.held) return 0.05 * @sin(float(t) * 0.5);
    const u = palm_parts.part(t, run.held, run.loose - run.held);
    return run.lean * (0.45 + 0.55 * u) * @sin(u * std.math.pi * 2.5);
}

fn stacking(
    cast: cyborg_ideas.Cast,
    out: []Canvas,
    level: usize,
    keys: []const Key,
    walled: bool,
) !void {
    const run = runs[level - 1];
    const poses = cyborg_ideas.plan(26, keys);
    const count = run.picks.len;
    const base = poses[run.loose + falls].x + 17;
    var stacked: [most]tossed.Foe = undefined;
    for (&stacked, 0..) |*foe, k| foe.* = .{ .x = 0, .gone = k >= count };
    var row = [2]tossed.Foe{
        .{ .x = base + step_out * float(count) - 22 },
        .{ .x = base + step_out * float(count) + 1 },
    };
    var big: tossed.Big = .{ .x = base + 38 };
    const landed = run.loose + falls;
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const acting = t >= run.picks[0] - 4 and t < landed + 15;
        const held = t < run.loose;
        const root = if (acting) cast.mark("paul", pose) else .{ pose.x, ground - 12 };
        const palm: [2]f64 = .{ root[0] + 1, root[1] - run.palm };
        const lean = lean_of(run, t);
        const ripe = t + 6 >= run.loose and held;
        const u = palm_parts.part(t, run.loose, falls);
        const felled = u * u;
        for (stacked[0..count], run.picks, 0..) |*foe, pick, k| {
            const home = poses[pick].x + 19;
            foe.rim = if (ripe and k + 1 == count) .snow else null;
            if (t < pick) {
                // they come at him one by one
                foe.x = home + 0.7 * float(pick - t);
                foe.walks = true;
                continue;
            }
            const high = run.step_up * float(k);
            const bend = high * high / 70 + high * 0.5;
            const swayed = [2]f64{ palm[0] + bend * @sin(lean) * 2, palm[1] - high * @cos(lean) };
            if (held) {
                const up = palm_parts.part(t, pick, rises);
                // each new one presses the rest down a little
                const sunk: f64 = press: {
                    for (run.picks) |own| {
                        const lies = own + rises;
                        if (own > pick and t >= lies and t < lies + 3) break :press 1;
                    }
                    break :press 0;
                };
                foe.hold(
                    palm_parts.mix(home, swayed[0], up),
                    palm_parts.mix(0, ground - swayed[1] - sunk, up) + 9 * @sin(up * std.math.pi),
                    std.math.pi / 2.0 * @floor(up * 4) * @floor(2 - up),
                );
                if (up < 1) continue;
                // it looks where the tower goes
                const ahead: f64 = if (lean > 0.1) std.math.pi else std.math.pi / 2.0;
                foe.angle = if (lean < -0.1) 0 else ahead;
                continue;
            }
            if (t < landed) {
                const from = [2]f64{ run_top(run, high)[0], run_top(run, high)[1] };
                const far = base + step_out * (float(k) + 0.4) - palm[0];
                const a = std.math.pi / 2.0 * (1 - felled);
                const r = palm_parts.mix(std.math.hypot(from[0], from[1]), far, felled);
                const start = std.math.atan2(from[1], from[0]);
                const now = @min(start, a);
                const lift = (ground - palm[1]) * (1 - felled) + @sin(now) * r;
                foe.hold(palm[0] + @cos(now) * r, @max(0, lift), std.math.pi);
                continue;
            }
            if (t == landed + k) {
                foe.lift = 0;
                foe.hit(0.5 + 0.35 * float(k), 1.9 + 0.35 * float(k));
                foe.flash = 0;
            }
        }
        if (t >= landed) for (&row, 0..) |*foe, k| if (t == landed + 1 + 2 * k and !walled)
            foe.hit(2.2 + 0.5 * float(level) + float(k), 3 + 0.5 * float(level));
        if (walled) for (0..count) |k| if (t == landed - 1 + 3 * k) {
            big.hit(1.6 + 0.9 * float(k));
        };
        const tip = base + step_out * float(count);
        if (palm_parts.since(t, landed)) |age| fell(c, base, tip, age, level);
        if (palm_parts.since(t, run.loose + 3)) |age| if (age < 13)
            sweep(c, root, tip, age, level);
        for (&row) |*foe| foe.step();
        big.step();
        if (walled) try big.show(c, cast, t, false) else for (row, 0..) |foe, k|
            foe.show(c, cast, t + 4 * k);
        for (stacked[0..count]) |*foe| foe.step();
        const over = t >= run.picks[0] and held;
        if (!over) for (stacked[0..count], 0..) |foe, k| foe.show(c, cast, t + k * 5);
        if (acting) {
            const arm = palm_parts.man(c, cast, pose, .{});
            const picking = for (run.picks) |pick| {
                if (t + 4 >= pick and t < pick) break true;
            } else false;
            const above = [2]f64{ palm[0], palm[1] + 1 };
            const open = [2]f64{ arm[0] + 10, arm[1] - 8 };
            const lifted = if (t < run.loose + 4) above else open;
            const free = picking or t >= run.loose + 6;
            const grip = if (free) cast.mark("fist", pose) else lifted;
            palm_parts.machine(c, arm, grip, .{ .rows = palm_parts.palm });
        } else cyborg_ideas.body(c, cast, pose, null);
        if (over) for (stacked[0..count], 0..) |foe, k| foe.show(c, cast, t + k * 5);
        for (run.picks[0..count]) |pick| if (palm_parts.since(t, pick)) |age| {
            const x = poses[pick].x + 11;
            palm_parts.rays(c, .{ x, ground - 9 }, age, 5, grasp_thrower.accents[0], pick);
            const foot = [2]f64{ x + 6, ground + 1 };
            palm_parts.puff(c, age, foot, pick, .{ .push = 1, .size = 2.6 });
        };
        if (t >= run.held and t < run.loose) strain(c, pose.x, t - run.held, level);
        if (palm_parts.since(t, run.loose -| 6)) |age| if (age < 7) {
            const top = stacked[count - 1];
            kit.click(c, .{ top.x, ground - 9 - top.lift }, age % 4, .snow);
        };
        if (palm_parts.since(t, landed)) |age| for (0..count) |k| if (age >= k) {
            const at = [2]f64{ base + step_out * (float(k) + 0.7), ground - 3 };
            aftermath.bits(c, at, age - k, k * 7 + 3, level, 0.7 + 0.25 * float(k));
        };
    }
}

/// the body's place over the palm as he lets go
fn run_top(run: Run, high: f64) [2]f64 {
    const bend = high * high / 70 + high * 0.5;
    return .{ bend * @sin(run.lean) * 2, high * @cos(run.lean) + 1 };
}

/// the wide crescent the top of the tower draws as it comes down
fn sweep(c: Canvas, root: [2]f64, tip: f64, age: usize, level: usize) void {
    const far = tip - root[0] - 6;
    const done = @min(1, float(age + 1) / 6);
    const high = 24 + 5 * float(level);
    tossed.swing(c, .{ root[0], ground - 3 }, .{
        .r = .{ far, high },
        .from = -1.45,
        .to = -1.45 + 1.4 * done * done,
        .wide = 6 + 4 * float(level),
        .ramp = grasp_thrower.accents[level - 1],
        .seed = level,
    }, age -| 6, .all);
}

/// the whole length strikes at once: a broken seam in the grass, dust to both ends, at the third
/// level the seam runs on past the tip and burns
fn fell(c: Canvas, base: f64, tip: f64, age: usize, level: usize) void {
    if (age > 34) return;
    const far = tip + if (level == 3) @min(30, 6 * float(age)) else 0;
    const keep = 1.6 - float(age) / 24;
    var x = base - 6;
    var k: usize = 0;
    while (x < far) : (x += 1) {
        k += 1;
        if (palm_parts.noise(k / 3, 4) > keep) continue;
        const y = ground + @round(2.4 * (palm_parts.noise(k / 4, 7) - 0.5));
        c.put(x, y, .ink);
        c.put(x, y + 1, if (age < 6) grasp_thrower.accents[level - 1][1] else .wine);
        if (k % 9 == 0) c.line(x, y, x + 3, y + if (k % 2 == 0) @as(f64, 4) else -3, &.{.wine});
    }
    if (age < 8) for (0..level + 2) |n| {
        // spikes of earth and light stand up along the seam, the tallest at the tip
        const at = base + (tip - base) * float(n + 1) / float(level + 2);
        const long = (15 + 4 * float(level) + 4 * float(n)) * (1 - float(age) / 10);
        const ramp = grasp_thrower.accents[level - 1];
        palm_parts.blade(c, .{ at, ground }, palm_parts.up + 0.35, long, 8, .ink);
        palm_parts.blade(c, .{ at, ground }, palm_parts.up + 0.35, long - 1, 6, ramp[2]);
        palm_parts.blade(c, .{ at, ground }, palm_parts.up + 0.35, long * 0.7, 3.4, ramp[0]);
    };
    palm_parts.puff(c, age, .{ base, ground + 1 }, 5, .{ .push = -2, .size = 3 });
    const cloud = 3 + float(level);
    palm_parts.puff(c, age, .{ tip + 4, ground + 1 }, 8, .{ .push = 2.6, .size = cloud });
    if (level == 3) {
        palm_parts.glow(c, (base + tip) / 2 + 8, 40 * @min(1, 2 - float(age) / 17), .orange, age);
        for (0..9) |n| {
            const at = base + (far - base) * float(n) / 8;
            const long = (5 + 9 * palm_parts.noise(n, age / 3)) * (1 - float(age) / 34);
            aftermath.tongue(c, .{ at, ground + 1 + float(n % 2) }, palm_parts.up + 0.15, long);
        }
    }
}

/// the weight goes through him into the grass
fn strain(c: Canvas, x: f64, age: usize, level: usize) void {
    for (0..2) |side| {
        const way: f64 = if (side == 0) -1 else 1;
        const from = x + way * 6;
        c.line(from, ground + 1, from + way * (2 + float(age % 12) / 3), ground + 2, &.{.wine});
        if (age % 12 < 7) kit.clods(c, .{ from, ground }, age % 12, age / 12 * 7 + side, .{
            .n = level,
            .up = 1.6,
            .lean = way * 0.7,
            .grass = true,
            .rest = 3,
        });
    }
}
