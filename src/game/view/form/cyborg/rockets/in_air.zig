//! a rocket off his back: coughed out, cold, lit, the smoke it leaves along the way it flew

const std = @import("std");
const trig = @import("engine:trig.zig");
const Rockets = @import("../../../../system/weapon/Rockets.zig");
const braid = @import("../../../../art/form/cyborg/rockets/braid.zig");
const hull = @import("../../../../art/form/cyborg/rockets/hull.zig");
const Loom = @import("../../../../art/form/cyborg/rockets/Loom.zig");
const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const Purse = @import("../Purse.zig");

const Rocket = Rockets.Rocket;
const frame_ticks = Rockets.frame_ticks;
const float = cyborg_ink.float;

const hull_most = 90;
const cough_most = 90;
const sparks_most = 60;
/// two and three strands of a long way, by level
const smoke_most = [3]usize{ 130, 330, 260 };
// before all who stand near it, behind the one it blew up
const before = 2;
const behind = 0.6;
const cough_big = 0.75;
// gone twice as fast: it would lie on his back as a shawl
const cough_up = .{ .deg = 50, .aside = 4 };
// facing down the row is behind him: what hangs and what it leaves stays there, one that flies
// passes before him this many px past his feet
const past_px = 12;

fn screen(at: [3]f32) [2]f64 {
    return .{ at[0], at[1] - at[2] };
}

fn frames_since(tick: u32, at: u32) f64 {
    return float(tick -% at) / frame_ticks;
}

// `feet_key`: his as he is shown, null: no cyborg
fn behind_him(rocket: *const Rocket, feet_key: ?f32) f32 {
    return @min(rocket.from[1], feet_key orelse rocket.from[1]) - behind;
}

fn key_of(rocket: *const Rocket, feet_key: ?f32) f32 {
    const ground = rocket.ground();
    const over_him = rocket.phase != .spent and rocket.at[1] < rocket.from[1] + past_px;
    if (rocket.dir == .down and over_him) return behind_him(rocket, feet_key);
    if (rocket.phase == .spent) return ground[1] - behind;
    return @max(rocket.from[1], @max(rocket.hang[1], ground[1])) + before;
}

fn smoke_key(rocket: *const Rocket, feet_key: ?f32) f32 {
    if (rocket.dir == .down) return behind_him(rocket, feet_key);
    return key_of(rocket, feet_key);
}

pub fn body(purse: *Purse, rocket: *const Rocket, tick: u32, feet_key: ?f32) void {
    if (!rocket.flying()) return;
    const pen = purse.layer.pen();
    const at = screen(rocket.at);
    const look = hull.looks[rocket.level];
    const lit = rocket.phase == .flies;
    if (lit) {
        const age: usize = (tick -% rocket.lit) / frame_ticks;
        const beat = tick / frame_ticks + rocket.nth;
        const big = hull.flame_size(@as(usize, rocket.level) + 1, age, speed(rocket));
        hull.flame(pen, look, at, rocket.deg, beat, big, hull.fires[rocket.level]);
    }
    hull.rocket(
        // its own flame is light enough to see it by
        if (lit) pen else purse.layer.lit_pen(),
        if (lit) look else look.folded(),
        at,
        rocket.deg,
    );
    purse.pay(key_of(rocket, feet_key), hull_most, .{});
}

// px in the last frame
fn speed(rocket: *const Rocket) f64 {
    const n = rocket.trail_n;
    if (n < 2) return 0;
    const now = screen(rocket.trail[n - 1]);
    const was = screen(rocket.trail[n - 2]);
    return trig.hypot(now[0] - was[0], now[1] - was[1]) * frame_ticks;
}

/// on the grass
pub fn shade(purse: *Purse, rocket: *const Rocket) void {
    if (rocket.phase != .flies) return;
    hull.shade(purse.layer.pen(), rocket.at[0], @round(rocket.at[1]) + 1);
}

/// the smoke of the kick, blown off behind him
pub fn cough(purse: *Purse, rocket: *const Rocket, tick: u32, feet_key: f32) void {
    if (rocket.phase == .none) return;
    const age: usize = (tick -% rocket.born) / frame_ticks;
    if (age > hull.cough_frames) return;
    const aside: f64 = if (rocket.nth % 2 == 0) -1 else 1;
    const deg: f64 = switch (rocket.dir) {
        .right => 160,
        .left => 20,
        .down => -90,
        .up => 90 - aside * cough_up.deg,
    };
    var at = screen(rocket.from);
    if (rocket.dir == .up) at[0] += aside * cough_up.aside;
    const older = if (rocket.dir == .up) 2 * age else age;
    hull.cough(purse.layer.pen(), at, deg, older, cough_big, rocket.nth);
    const over: f32 = if (rocket.dir == .up) 0.1 else -0.1;
    purse.pay(feet_key + over, cough_most, .{});
}

const spots_most = braid.spots_most / 2;

/// the way it flew, as far as anything of its smoke or sparks is left
const Flown = struct {
    spots: [spots_most]braid.Spot,
    n: usize,
    // px behind it, all of it
    run: f64,
    low: [2]f64,
    high: [2]f64,

    // set in place: it is 24 KB
    fn trace(flown: *Flown, rocket: *const Rocket, tick: u32, frames: f64) void {
        flown.n = 0;
        flown.run = 0;
        flown.low = @splat(std.math.inf(f64));
        flown.high = @splat(-std.math.inf(f64));
        const trail = rocket.trail[0..rocket.trail_n];
        for (trail[0..trail.len -| 1], trail[@min(1, trail.len)..], 0..) |last, next, i| {
            const from = screen(last);
            const to = screen(next);
            const way = [2]f64{ to[0] - from[0], to[1] - from[1] };
            const long = trig.hypot(way[0], way[1]);
            if (long == 0) continue;
            defer flown.run += long;
            const left = frames_since(tick, rocket.lit) - float(i) / frame_ticks;
            if (left - 1.0 / @as(f64, frame_ticks) > frames) continue;
            const steps = @ceil(long);
            const born = (float(rocket.lit) + float(i)) / frame_ticks;
            var k: f64 = 0;
            while (k < steps and flown.n < spots_most) : (k += 1) {
                const share = k / steps;
                flown.spots[flown.n] = .{
                    .at = .{ from[0] + way[0] * share, from[1] + way[1] * share },
                    .side = .{ -way[1] / long, way[0] / long },
                    .run = flown.run + long * share,
                    .born = born + share / frame_ticks,
                };
                flown.n += 1;
            }
            for (0..2) |axis| {
                flown.low[axis] = @min(flown.low[axis], @min(from[axis], to[axis]));
                flown.high[axis] = @max(flown.high[axis], @max(from[axis], to[axis]));
            }
        }
    }
};

// px of all their strands together that a frame can pay for, by level
const strands_px = [3]f64{ 300, 380, 300 };

/// the share of its life the smoke is given: many at once lose their ends the sooner, by and by, so
/// that none is ever cut
pub fn lasting(list: []const Rocket, tick: u32) f64 {
    var asked: f64 = 0;
    for (list) |*rocket| {
        if (rocket.phase != .flies and rocket.phase != .spent) continue;
        const life = braid.lives[rocket.level] * frame_ticks;
        const trail = rocket.trail[0..rocket.trail_n];
        var px: f64 = 0;
        for (trail[0..trail.len -| 1], trail[@min(1, trail.len)..], 0..) |last, next, i| {
            const age = float(tick -% rocket.lit) - float(i);
            // one about to go counts for less, so the sum never jumps
            const left = @max(0, 1 - age / life);
            const way = [2]f64{ next[0] - last[0], next[1] - next[2] - last[1] + last[2] };
            px += trig.hypot(way[0], way[1]) * @min(1, left * 4);
        }
        asked += px * float(@as(usize, rocket.level) + 1) / strands_px[rocket.level];
    }
    return if (asked > 1) 1 / asked else 1;
}

pub fn smoke(
    purse: *Purse,
    loom: *Loom,
    rocket: *const Rocket,
    tick: u32,
    lasts: f64,
    feet_key: ?f32,
) void {
    if (rocket.phase != .flies and rocket.phase != .spent) return;
    const level = @as(usize, rocket.level) + 1;
    const life = braid.lives[rocket.level] * lasts;
    const pen = purse.layer.pen();
    var flown: Flown = undefined;
    flown.trace(rocket, tick, @max(life * braid.gone, braid.spark_life + 1));
    if (flown.n == 0) return;
    const spots = flown.spots[0..flown.n];
    const now = float(tick) / frame_ticks;
    const tied = rocket.phase == .flies;
    const whole = if (tied) flown.run - hull.looks[rocket.level].tail() else flown.run;
    const seed = @as(usize, rocket.nth) + @as(usize, rocket.volley) * 5;
    const rim = braid.wide;
    loom.begin(.{ flown.low[0] - rim, flown.low[1] - rim }, .{
        @intFromFloat(flown.high[0] - flown.low[0] + 2 * rim),
        @intFromFloat(flown.high[1] - flown.low[1] + 2 * rim),
    });
    braid.weave_in(loom, spots, .{
        .count = level,
        .life = life,
        .seed = seed,
        .now = now,
        .whole = whole,
        .tied = tied,
    });
    loom.lay(pen);
    const key = smoke_key(rocket, feet_key);
    purse.pay(key, smoke_most[rocket.level], .{});

    const apart = braid.crossing[rocket.level];
    var crossing: usize = @intFromFloat(@max(1, @ceil(spots[0].run / apart)));
    for (spots) |spot| {
        if (spot.run >= whole - 2) break;
        if (spot.run < float(crossing) * apart) continue;
        braid.sparks(pen, spot, now, level, crossing, seed);
        crossing += 1;
    }
    const over = if (rocket.dir == .down) key else @max(key, rocket.hang[1] + before);
    purse.pay(over, sparks_most, .{});
}

test "rockets drawn: facing down the kicked fin and all smoke are behind him, facing up not" {
    const t = std.testing;
    const fixed = @import("engine:fixed.zig");
    const test_rockets = @import("../../../../system/weapon/test_rockets.zig");
    const test_wheel = @import("../../../../system/weapon/test_wheel.zig");
    for ([_]bool{ false, true }) |down| for ([_]i32{ 30, 64 }) |far| {
        var game = test_rockets.armed(.staff, 3, if (down) .down else .up);
        test_wheel.placed(&game, .crab, 1, .{.{ far, 0 }});
        test_rockets.fill(&game, 3);
        var hung: usize = 0;
        for (0..200) |_| {
            game.mobs.hp[0] = 10_000;
            game.step(.empty);
            const feet = fixed.to_float(game.player.feet_middle());
            for (&game.runs.rockets.list) |*rocket| {
                if (rocket.phase == .none) continue;
                const hangs = rocket.phase == .hangs;
                hung += @intFromBool(hangs);
                if (hangs) try t.expectEqual(down, key_of(rocket, feet[1]) < feet[1]);
                if (down) try t.expect(smoke_key(rocket, feet[1]) < feet[1]);
                const past = rocket.phase == .flies and rocket.at[1] > feet[1] + past_px;
                if (past and down) try t.expect(key_of(rocket, feet[1]) > feet[1]);
            }
        }
        try t.expect(hung > 60);
    };
}
