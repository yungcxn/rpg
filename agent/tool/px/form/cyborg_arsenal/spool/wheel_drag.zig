//! the loose wheel held, played out: the stick walks him, the wheel a step ahead drags the foes

const std = @import("std");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const press_bite = @import("press_bite.zig");

const float = kit.float;
pub const last = cyborg_ideas.frames;

/// where the stick points from frame `at` on, px a frame, down the screen is plus
pub const Stick = struct { at: usize, go: [2]f64 = .{ 0, 0 } };

/// the button, pressed and let go
pub const Hold = struct {
    press: usize,
    free: usize,
    // px a hot wheel flies, the frames it takes, saws on at the end and runs home in
    out: f64 = 0,
    flies: usize = 12,
    saws: usize = 6,
    home: usize = 10,
    // home alone over its own fire, else on the cable
    rail: bool = false,
};

pub const Foe = struct {
    x: f64,
    y: f64 = 0,
    dies: bool = false,
    // its claw comes down on him
    claws: ?usize = null,
};

pub const Scene = struct {
    level: usize,
    // his place, y in px down from the strip's ground line
    start: [2]f64,
    sticks: []const Stick,
    holds: []const Hold,
    foes: []const Foe,
    // frames of holding he can pay
    breath: f64 = 110,
};

pub const Phase = enum { away, held, ride, loose, sawing, homing };

pub const Wheel = struct {
    at: [2]f64 = .{ 0, 0 },
    phase: Phase = .away,
    heat: f64 = 0,
    spins: bool = false,
};

pub const Look = enum { idle, walk, hurt, jab, dead };

pub const Mob = struct {
    at: [2]f64,
    lift: f64 = 0,
    look: Look = .idle,
    // frames in this look
    age: usize = 0,
    // looks to the left
    flip: bool = true,
    hooked: bool = false,
    flash: bool = false,
};

pub const Him = struct { at: [2]f64, move: []const u8 = "idle", frame: u8 = 0, breath: f64 = 1 };

pub const most_foes = 4;
pub const Moment = struct { him: Him, wheel: Wheel, mobs: [most_foes]Mob };

pub const Bite = struct { bite: press_bite.Bite, met: [2]f64 };

pub const Run = struct {
    scene: Scene,
    moments: [last]Moment,
    bites: [96]Bite = undefined,
    bitten: usize = 0,

    fn bite(run: *Run, one: press_bite.Bite, wheel: Wheel, mob: Mob) void {
        const met = [2]f64{
            (wheel.at[0] + mob.at[0]) / 2 + 2 * one.lean,
            kit.ground + (wheel.at[1] + mob.at[1]) / 2 - mob.lift - 8,
        };
        run.bites[run.bitten] = .{ .bite = one, .met = met };
        run.bites[run.bitten].bite.floor = kit.ground + mob.at[1];
        run.bitten += 1;
    }
};

// the hub ahead of his middle
const ahead = 20;
const fall = 0.42;
const set_down = 4;
const winds_up = 5;
// they fly out with the loose wheel for so long before it cuts itself free
const carried = 3;
// foes on the spikes: before it, behind it up the field, below it
const hooks = [3][2]f64{ .{ 14, 0 }, .{ 10, -10 }, .{ 17, 6 } };
// the way each of them is thrown off the hot wheel
const scatter = [3]f64{ 1, -1.4, 1.7 };
const hottest = [3]f64{ 1.9, 3, 3 };

const Flight = struct { up: f64 = 0, go: f64 = 0, dies: bool = false, flies: bool = false };

const Play = struct {
    run: *Run,
    t: usize = 0,
    speed: [2]f64 = .{ 0, 0 },
    walked: f64 = 0,
    him: Him,
    wheel: Wheel = .{},
    from: [2]f64 = .{ 0, 0 },
    hot: bool = false,
    freed: ?usize = null,
    mobs: [most_foes]Mob,
    hook: [most_foes]usize = @splat(0),
    flights: [most_foes]Flight = @splat(.{}),
    // the last frame the loose wheel struck it
    struck: [most_foes]?usize = @splat(null),
    count: usize = 0,
    next_bite: usize = 0,
    nth: usize = 0,
    flinch: usize = 0,

    fn hold(play: *const Play) ?Hold {
        var found: ?Hold = null;
        for (play.run.scene.holds) |one| if (one.press <= play.t) {
            found = one;
        };
        return found;
    }

    fn stick(play: *const Play) [2]f64 {
        var go = [2]f64{ 0, 0 };
        for (play.run.scene.sticks) |one| if (one.at <= play.t) {
            go = one.go;
        };
        return go;
    }

    fn step(play: *Play) void {
        const t = play.t;
        const now = play.hold();
        const since = if (now) |one| t - one.press else 0;
        if (since == 0) play.freed = null;
        if (now) |one| if (play.freed == null) {
            const empty = play.him.breath <= 0;
            if (t == one.free or empty) {
                play.freed = t;
                play.hot = play.wheel.heat >= 1 and !empty;
            }
        };
        const rides = now != null and play.freed == null;
        const spent = play.run.scene.breath;
        play.him.breath += if (rides and since >= set_down) -1 / spent else 0.4 / spent;
        play.him.breath = @min(1, play.him.breath);
        play.walks(now != null and since < set_down);
        play.turns(now, since);
        play.catches(rides and since >= set_down);
        play.falls();
        play.run.moments[t] = .{ .him = play.him, .wheel = play.wheel, .mobs = play.mobs };
    }

    fn walks(play: *Play, sets: bool) void {
        const him = &play.him;
        const age = if (play.freed) |at| play.t - at else null;
        const shoves = if (age) |a| a < (if (play.hot) @as(usize, 18) else 9) else false;
        const want: [2]f64 = if (sets or shoves) .{ 0, 0 } else play.stick();
        for (0..2) |i| {
            play.speed[i] += (want[i] - play.speed[i]) * 0.4;
            if (@abs(play.speed[i]) < 0.08) play.speed[i] = 0;
        }
        // what hangs on the wheel weighs
        const load = 1 - 0.07 * float(play.count);
        him.at[0] += play.speed[0] * load;
        him.at[1] += play.speed[1] * load;
        play.walked += std.math.hypot(play.speed[0], play.speed[1]) * load;
        const steps: usize = @intFromFloat(play.walked / 4);
        if (sets) return play.pose("wh_push", 11);
        if (age) |a| if (shoves) {
            if (play.hot and (a == winds_up or a == winds_up + 1)) him.at[0] += 3;
            const pulls: usize = if (play.hot) winds_up else 2;
            const pushes: usize = if (play.hot) 13 else 7;
            const after: u8 = if (a < pushes) 8 else 9;
            return play.pose("wh_push", if (a < pulls) 7 else after);
        };
        const out = play.wheel.phase != .away and play.wheel.phase != .held;
        if (out and age != null) return play.pose("wh_push", if (play.homes() > 0.6) 10 else 9);
        if (play.flinch > 0) {
            play.flinch -= 1;
            return play.pose("wh_push", 6);
        }
        const moves = @abs(play.speed[0]) + @abs(play.speed[1]) > 0.3;
        if (!out) return if (moves)
            play.pose("wh_walk", @intCast(steps % 6))
        else
            play.pose("idle", @intCast(play.t / 12 % 2));
        if (!moves) return play.pose("wh_push", @intCast(play.t / 10 % 2 * 2));
        if (@abs(play.speed[1]) > @abs(play.speed[0]) * 1.2) {
            return play.pose("wh_side", @intCast(steps % 4));
        }
        play.pose(if (play.speed[0] < 0) "wh_back" else "wh_push", @intCast(steps % 6));
    }

    fn pose(play: *Play, move: []const u8, frame: u8) void {
        play.him.move = move;
        play.him.frame = frame;
    }

    fn homes(play: *const Play) f64 {
        const one = play.hold() orelse return 0;
        const age = play.t - (play.freed orelse return 0);
        return ease_in(age, winds_up + one.flies + one.saws, one.home);
    }

    fn turns(play: *Play, now: ?Hold, since: usize) void {
        const wheel = &play.wheel;
        const one = now orelse return;
        const lead = [2]f64{ play.him.at[0] + ahead, play.him.at[1] };
        const cap = hottest[play.run.scene.level];
        const freed = play.freed orelse {
            wheel.spins = since >= set_down;
            wheel.phase = if (since < set_down) .held else .ride;
            const u = @min(1, float(since + 1) / (set_down + 3));
            wheel.at[0] = play.him.at[0] + 8 + (ahead - 8) * u;
            // it leans into a step up or down a frame after him
            if (since < set_down) wheel.at[1] = lead[1];
            wheel.at[1] += (lead[1] - wheel.at[1]) * 0.5;
            wheel.heat = @min(cap, wheel.heat + 0.006 + 0.004 * float(play.count));
            return;
        };
        const age = play.t - freed;
        if (!play.hot) {
            const out = if (age < 3) float(age + 1) * 4 else @max(0, 12 - float(age - 2) * 2.2);
            wheel.at = .{ lead[0] + out, lead[1] };
            wheel.phase = if (age < 16) .held else .away;
            if (age < 9) wheel.phase = .ride;
            wheel.spins = age < 6;
            wheel.heat = @max(0, wheel.heat - 0.4);
            return;
        }
        if (age < winds_up) {
            wheel.at = .{ lead[0] - float(age) * 0.6, lead[1] };
            wheel.heat = @min(cap, wheel.heat + 0.1);
            play.from = wheel.at;
            return;
        }
        const flown = age - winds_up;
        if (flown < one.flies) {
            wheel.phase = .loose;
            const u = float(flown + 1) / float(one.flies);
            wheel.at = .{ play.from[0] + one.out * u * (2 - u), play.from[1] };
            return;
        }
        if (flown < one.flies + one.saws) {
            wheel.phase = .sawing;
            return;
        }
        const back = flown - one.flies - one.saws;
        if (back < one.home) {
            wheel.phase = .homing;
            const start = [2]f64{ play.from[0] + one.out, play.from[1] };
            const u = float(back + 1) / float(one.home);
            const pull = if (one.rail) (u + u * u) / 2 else u * u;
            wheel.at = kit.mix(start, .{ play.him.at[0] + 12, play.him.at[1] }, pull);
            if (!one.rail) wheel.heat = @max(0, wheel.heat - 0.12);
            return;
        }
        wheel.at = lead;
        wheel.heat = @max(0, wheel.heat - 0.22);
        wheel.spins = wheel.heat > 0;
        wheel.phase = if (back < one.home + 18) .held else .away;
    }

    fn catches(play: *Play, rides: bool) void {
        const t = play.t;
        const foes = play.run.scene.foes;
        const loose = switch (play.wheel.phase) {
            .loose, .sawing, .homing => true,
            .away, .held, .ride => false,
        };
        if (play.freed) |at| if (!play.hot and t == at + 1) play.drops();
        for (foes, 0..) |foe, k| {
            const mob = &play.mobs[k];
            if (mob.look == .dead) continue;
            if (mob.hooked and loose) {
                const order = play.hook[k];
                const flown = t - play.freed.? - winds_up;
                if (flown < order * 2 + carried) continue;
                play.flings(k, foe, order == 0, scatter[order], 4.3 - 0.5 * float(order));
                continue;
            }
            const across = @abs(play.wheel.at[0] - mob.at[0]);
            const reach: f64 = if (loose) 11 else 17;
            const touched = across < reach and @abs(play.wheel.at[1] - mob.at[1]) < 9;
            if (!touched or mob.lift > 15) continue;
            if (rides and !mob.hooked and play.count <= play.run.scene.level) {
                mob.hooked = true;
                play.flights[k] = .{};
                play.hook[k] = play.count;
                play.count += 1;
                play.next_bite = t;
            }
            if (!loose) continue;
            const waits: usize = if (play.wheel.phase == .sawing) 4 else 12;
            if (play.struck[k]) |then| if (t < then + waits) continue;
            const back = play.wheel.phase == .homing;
            play.flings(k, foe, back and foe.dies, if (back) -1 else 1, if (back) 2.6 else 3.6);
        }
        if (!rides or play.count == 0 or t < play.next_bite) return;
        const turn = play.nth % play.count;
        for (0..foes.len) |k| if (play.mobs[k].hooked and play.hook[k] == turn) {
            const small = @min(play.nth, 5);
            play.run.bite(.{ .at = t, .foe = k, .nth = small }, play.wheel, play.mobs[k]);
        };
        play.flinch = 2;
        play.nth += 1;
        play.next_bite = t + @max(4, 9 -| play.nth / 2 -| play.run.scene.level);
        const cap = hottest[play.run.scene.level];
        play.wheel.heat = @min(cap, play.wheel.heat + 0.34 + 0.06 * float(play.run.scene.level));
    }

    /// cold: a short shove throws them off the spikes
    fn drops(play: *Play) void {
        const empty = play.him.breath <= 0.05;
        for (&play.mobs, &play.flights) |*mob, *flight| if (mob.hooked) {
            mob.hooked = false;
            flight.* = .{ .up = 1.5, .go = if (empty) 0.3 else 2.4, .flies = true };
        };
        play.count = 0;
    }

    fn flings(play: *Play, k: usize, foe: Foe, great: bool, lean: f64, up: f64) void {
        const mob = &play.mobs[k];
        const saws = play.wheel.phase == .sawing and
            play.t + 4 < play.freed.? + winds_up + play.hold().?.flies + play.hold().?.saws;
        if (mob.hooked) play.count -= 1;
        mob.hooked = false;
        play.struck[k] = play.t;
        const nth: usize = if (great) 0 else 4;
        const way: f64 = if (play.wheel.phase == .homing) -1 else 1;
        play.run.bite(
            .{ .at = play.t, .foe = k, .nth = nth, .last = great, .lean = way },
            play.wheel,
            mob.*,
        );
        const far: f64 = if (play.run.scene.level == 0) 1.9 else 0.5;
        play.flights[k] = .{
            .up = if (saws) 0.6 else up,
            .go = if (saws) 0.2 else lean * far,
            .flies = true,
            .dies = foe.dies and play.wheel.phase != .loose,
        };
    }

    fn falls(play: *Play) void {
        const t = play.t;
        for (0..play.run.scene.foes.len) |k| {
            const mob = &play.mobs[k];
            const flight = &play.flights[k];
            mob.age += 1;
            if (mob.look == .dead) continue;
            const stamped = play.struck[k] != null and t < play.struck[k].? + 3;
            if (mob.hooked) {
                const off = hooks[play.hook[k]];
                const beat = float(t % 2) * 0.8;
                const want = [2]f64{
                    play.wheel.at[0] + off[0] + beat,
                    play.wheel.at[1] + off[1],
                };
                // it hangs back a little in every turn
                mob.at = kit.mix(mob.at, want, if (play.wheel.phase == .loose) 0.9 else 0.55);
                mob.lift = 1;
                mob.flip = true;
                const since = play.last_bite(k);
                mob.look = if (since < 4) .hurt else .walk;
                mob.age = if (since < 4) @min(1, since / 2) else t / 2;
                continue;
            }
            if (flight.flies) {
                flight.up -= fall;
                mob.lift += flight.up + fall * 0.5;
                mob.at[0] += flight.go;
                mob.look = .hurt;
                mob.age = if (stamped) 0 else 1;
                // it tumbles through its own two facings
                if (mob.lift > 7 and t % 4 == 0) mob.flip = !mob.flip;
                play.bumps(k);
                if (mob.lift > 0) continue;
                mob.lift = 0;
                flight.flies = false;
                mob.age = 0;
                if (flight.dies) mob.look = .dead;
                continue;
            }
            if (mob.look == .hurt and mob.age < 9) continue;
            mob.look = .idle;
            if (play.run.scene.foes[k].claws) |at| if (kit.since(t, at)) |age| if (age < 20) {
                mob.look = .jab;
                mob.age = if (age < 8) age / 4 else 1 + @min(2, (age - 4) / 4);
                if (age == 8) {
                    play.speed[0] = -5;
                    play.flinch = 7;
                }
            };
            mob.flip = mob.at[0] > play.him.at[0];
        }
    }

    fn last_bite(play: *const Play, k: usize) usize {
        var since: usize = 99;
        for (play.run.bites[0..play.run.bitten]) |one| {
            if (one.bite.foe == k) since = play.t - one.bite.at;
        }
        return since;
    }

    /// a thrown body knocks the one it falls on over and stops
    fn bumps(play: *Play, k: usize) void {
        const flight = &play.flights[k];
        if (@abs(flight.go) < 1.5) return;
        const mob = play.mobs[k];
        for (0..play.run.scene.foes.len) |other| {
            const hit = &play.mobs[other];
            if (other == k or hit.hooked or hit.look == .dead) continue;
            if (play.flights[other].flies) continue;
            const gap = (hit.at[0] - mob.at[0]) * flight.go;
            if (gap < 0 or @abs(hit.at[0] - mob.at[0]) > 13) continue;
            if (mob.lift > 12 or @abs(hit.at[1] - mob.at[1]) > 9) continue;
            play.flights[other] = .{ .up = 2.4, .go = flight.go * 0.7, .flies = true };
            play.struck[other] = play.t;
            flight.go *= -0.25;
            return;
        }
    }
};

fn ease_in(age: usize, from: usize, span: usize) f64 {
    if (age < from) return 0;
    return @min(1, float(age - from + 1) / float(span));
}

pub fn play_out(scene: Scene) Run {
    var run: Run = .{ .scene = scene, .moments = undefined };
    var mobs: [most_foes]Mob = @splat(.{ .at = .{ -60, 0 } });
    for (scene.foes, 0..) |foe, k| mobs[k].at = .{ foe.x, foe.y };
    var play: Play = .{ .run = &run, .him = .{ .at = scene.start }, .mobs = mobs };
    for (0..last) |t| {
        play.t = t;
        play.step();
    }
    return run;
}
