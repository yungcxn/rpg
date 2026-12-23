//! up and down on a big foe: the cut rips its guard up, he goes back with it and falls on its foot

const std = @import("std");
const kit = @import("../kit.zig");
const Canvas = @import("../../Canvas.zig");
const great_blade = @import("great_blade.zig");
const falling_stab = @import("falling_stab.zig");
const wall_foe = @import("wall_foe.zig");
const ease = @import("engine:ease.zig");

const float = great_blade.float;
const ground = great_blade.ground;
const since = great_blade.since;
const Beat = great_blade.Beat;
const Bite = great_blade.Bite;
const Look = great_blade.Look;

const level = 1;
const start = 30;
const home = 66.0;
// he comes down before its foot, never on it
const beside = 22.0;
// the point stays this far off the foot until the blow
const clear = 9.0;
// its foot is free of the first splinter and it stands again
const shakes_off = 73;

// chop, back chop, lance: what comes before the heavy
const chain = [3][]const Bite{
    &.{ .{ .at = 5, .deg = 30 }, .{ .at = 8, .deg = 20, .last = true } },
    &.{ .{ .at = 14, .deg = -30 }, .{ .at = 17, .deg = -50, .last = true } },
    &.{
        .{ .at = 23, .deg = 4 },
        .{ .at = 25, .deg = -6 },
        .{ .at = 28, .deg = 0, .last = true },
    },
};

const Press = struct {
    // up through its guard; the last one rips it open
    rip: []const Bite,
    // down on its foot
    pin: []const Bite,
    // it tears the foot free
    free: usize,
    foe: f64,
    leaves: f64,
    grown: f64,
    high: f64,
    big: f64,
    // its own blow, that falls short
    blast: ?usize = null,

    fn touch(press: Press) usize {
        return press.rip[0].at;
    }

    fn leap(press: Press) usize {
        return press.rip[press.rip.len - 1].at;
    }

    fn land(press: Press) usize {
        return press.pin[0].at;
    }

    fn foot(press: Press) f64 {
        return press.foe - 9;
    }
};

const presses = [2]Press{
    .{
        .rip = &.{
            .{ .at = 36, .deg = 40 },
            .{ .at = 38, .deg = 10 },
            .{ .at = 41, .deg = -20 },
            .{ .at = 45, .deg = -62, .last = true },
        },
        .pin = &.{.{ .at = 53, .deg = 62, .last = true }},
        .free = 63,
        .foe = home + 6,
        .leaves = 50,
        .grown = 1.1,
        .high = 19,
        .big = 13,
    },
    .{
        .rip = &.{
            .{ .at = 78, .deg = 40 },
            .{ .at = 80, .deg = 15 },
            .{ .at = 83, .deg = -10 },
            .{ .at = 87, .deg = -30 },
            .{ .at = 92, .deg = -66, .last = true },
        },
        .pin = &.{
            .{ .at = 100, .deg = 70 },
            .{ .at = 102, .deg = 54 },
            .{ .at = 105, .deg = 62, .last = true },
        },
        .free = 121,
        .foe = home + 10,
        .leaves = 54,
        .grown = 1.5,
        .high = 21,
        .big = 17,
        .blast = 114,
    },
};

fn step(move: []const u8, frame: u8, hold: u8, go: f64, deg: f64, grown: f64) Beat {
    return .{
        .move = move,
        .frame = frame,
        .hold = hold,
        .go = go,
        .out = .cubic,
        .deg = deg,
        .grown = grown,
        .snap = true,
    };
}

fn wound(frame: u8, hold: u8, go: f64, deg: f64, grown: f64) Beat {
    var beat = step("sh_rise", frame, hold, go, deg, grown);
    beat.snap = false;
    return beat;
}

const beats = [_]Beat{
    .{ .move = "idle", .hold = 1 },
    step("sb_chop", 1, 4, 0, -128, 1),
    step("sb_chop", 4, 3, 4, 8, 1),
    step("sb_chop", 5, 4, 2, 10, 1),
    step("sb_back", 1, 2, 0, 30, 1),
    step("sb_back", 3, 3, 5, -8, 1),
    step("sb_back", 5, 3, 1, -58, 1),
    step("sb_lance", 1, 3, -9, -4, 1),
    step("sb_lance", 3, 2, 7, 0, 1),
    step("sb_lance", 4, 3, 2, 0, 1),
    step("sb_lance", 5, 3, 1, 0, 1),
    // the heavy comes out of the lance without a stop
    wound(0, 5, -5, -186, 1.1),
    step("sh_rise", 1, 2, 12, 30, 1.1),
    step("sh_rise", 1, 3, 1, 6, 1.1),
    step("sh_rise", 2, 4, 0, -14, 1.1),
    // in the air and on its foot he is drawn by himself
    step("sh_rise", 2, 8, 0, -60, 1.1),
    step("sh_cleave", 5, 4, 0, 40, 1.1),
    step("sh_rise", 7, 5, -14, -60, 1),
    wound(0, 5, -4, -186, 1.15),
    wound(0, 6, -1, -189, 1.3),
    wound(0, 5, -1, -190, 1.5),
    step("sh_rise", 1, 2, 15, 30, 1.5),
    step("sh_rise", 1, 3, 2, 8, 1.5),
    step("sh_rise", 2, 4, 1, -8, 1.5),
    step("sh_rise", 2, 5, 1, -22, 1.5),
    step("sh_rise", 2, 8, 0, -60, 1.5),
    step("sh_cleave", 5, 8, 0, 40, 1.5),
    step("sh_rise", 7, 6, -20, -60, 1.1),
    // out of its reach before it shoots
    step("sh_rise", 6, 7, -9, -70, 1),
    .{ .move = "idle", .hold = 12, .go = 2, .deg = -146 },
};

pub fn draw(cast: kit.Cast, out: []Canvas) !void {
    const look = great_blade.looks[level];
    const acts = great_blade.plan(start, &beats);
    const layer = try kit.fresh(cast);
    for (out, 0..) |c, t| {
        const press = presses[@intFromBool(t >= 62)];
        const act = acts[t];
        const charging = t >= 62 and t < press.touch();
        if (charging) kit.glow(c, act.x() - 10, float(t - 62) * 0.8, look.ramp[1]);
        under(c, look, press, acts[press.touch()].x(), t);
        const airborne = since(t, press.leap()) orelse 999;
        const flies = airborne < falling_stab.lands;
        const stays: usize = if (t < 62) 4 else 8;
        const planted = t >= press.land() and t < press.land() + stays;
        const at = if (flies) flight(press, acts[press.leap() - 1].x(), airborne) else [2]f64{
            if (planted) press.foot() - beside else act.x(), 0,
        };
        var pose = act.pose;
        pose.x = @round(at[0]);
        const goal = [2]f64{ press.foot(), ground };
        const hand = if (flies)
            falling_stab.fist(at[0], at[1])
        else
            great_blade.hand(cast, pose, .{});
        const down = std.math.radiansToDegrees(
            std.math.atan2(goal[1] - hand[1], goal[0] - hand[0]),
        );
        const free = if (flies) aim(airborne, down) else act.deg;
        const deg = if (planted) down else free;

        cuts(layer, look, press, acts[t], hand, deg, t);
        kit.lay(c, layer, look.edge, ground);
        // he winds up again while it still tears at the splinter
        const its = presses[@intFromBool(t >= shakes_off)];
        const stance, const x = stand(its, t);
        if (press.blast) |shot| if (since(t, shot)) |age| {
            const from = wall_foe.mouth(x, stance);
            try wall_foe.blast(c, cast, from, 150, 26, age);
        };
        try struck_foe(c, cast, look, its, x, stance, t);
        try pinned(c, cast, layer, look, its, t);
        if (flies and airborne > 1) {
            falling_stab.him(c, at[0], at[1], airborne, t);
            const far = std.math.hypot(goal[0] - hand[0], goal[1] - hand[1]);
            const long = @min(falling_stab.blade_long + 3, far - clear);
            falling_stab.blade(c, layer, look, hand, deg, long, ground);
        } else {
            great_blade.him(c, cast, pose, .{ .lift = if (flies) at[1] else 0 });
            const far = std.math.hypot(goal[0] - hand[0], goal[1] - hand[1]);
            const tremble: f64 = if (charging and t > 69 and t % 2 == 0) 3 else 0;
            if (planted) {
                falling_stab.blade(c, layer, look, hand, deg, far + 5, ground);
            } else try great_blade.beam(c, cast, level, hand, deg + tremble, act.grown);
        }
        falling_stab.wake(c, look, at[0], at[1], airborne);
        if (charging) {
            const notch: ?usize = for ([_]usize{ 75, 71, 67 }) |n| {
                if (since(t, n)) |age| break age;
            } else null;
            const tip = great_blade.point(level, hand, act.deg, act.grown);
            great_blade.charge(c, look, hand, tip, t, notch);
        }
        for (chain) |bites| great_blade.shake(c, t -% bites[bites.len - 1].at, 1);
        great_blade.shake(c, t -% press.leap(), 2);
        great_blade.shake(c, t -% press.pin[press.pin.len - 1].at, 3);
        great_blade.shake(c, t -% its.free, 1);
    }
}

// up and back with the cut, still for a moment, then slantwise down to its foot
fn flight(press: Press, from: f64, age: usize) [2]f64 {
    const back = from - 11;
    if (age < 5) {
        const u = ([5]f64{ 0.38, 0.68, 0.87, 0.96, 1 })[age];
        return .{ from + (back - from) * u, press.high * u };
    }
    const u = ([3]f64{ 0.1, 0.38, 0.8 })[@min(2, age - 5)];
    return .{ back + (press.foot() - beside - back) * u, press.high * (1 - u) };
}

fn aim(age: usize, down: f64) f64 {
    return switch (age) {
        0 => -68,
        1 => -96,
        2 => -48,
        3 => 6,
        else => down,
    };
}

// its feet stay where they are; only the horn is torn up and the knees give
fn stand(press: Press, t: usize) struct { wall_foe.Stance, f64 } {
    var stance: wall_foe.Stance = .{};
    var x: f64 = if (t < 30) home else press.foe;
    for (chain, 0..) |bites, k| if (great_blade.struck(t, bites)) |hit| {
        const falls = 1 - @min(1, float(hit.age) / 6);
        const pushed: f64 = 2 * float(k) + if (hit.last) @min(2, float(hit.age + 1)) else 0;
        x = home + pushed;
        const kick: f64 = if (hit.last) 1 else 0.5;
        stance.lean = 4 * falls * kick;
        stance.horn = 180 + ([3]f64{ -26, 26, 8 })[k] * falls * kick;
    };
    // it draws breath, he is there first
    if (t >= shakes_off and t < press.touch()) stance.horn += 3 * float(t - shakes_off);
    if (great_blade.struck(t, press.rip)) |hit| {
        const u = float(hit.index + 1) / float(press.rip.len);
        const age = float(hit.age);
        stance = .{ .lean = 3 * u, .horn = 180 + 40 * u, .near = -4 - 5 * u, .far = 6 };
        if (hit.last) {
            // the horn flies up past the sky and swings there
            const swing = 16 * @cos(age * 0.9) * @max(0, 1 - age / 12);
            stance.horn = 286 + swing;
            stance.lean = 5;
        }
    }
    if (since(t, press.land())) |age| {
        const now = float(age);
        const open = 1 - @min(1, @max(0, now - 4) / 9);
        stance = .{ .lean = -2 * open, .horn = 180 + 92 * open, .near = -9, .far = 6 };
        stance.sink = if (now < 3) 3 else 1;
        // it pulls at the foot: the body goes back, the foot does not
        const pulls = now > 5 and t < press.free;
        if (pulls) stance.lean = 3 + 3 * @sin(now * 1.1);
        if (press.blast) |shot| {
            if (t + 5 >= shot and t < shot) {
                stance.horn = 180 + 9 * float(t + 6 - shot);
                stance.lean = 5;
            } else if (since(t, shot)) |fired| {
                const kick = @max(0, 1 - float(fired) / 6);
                stance.horn = 146 + 40 * kick * @min(1, float(fired) / 2);
                stance.lean = -4 + 6 * kick;
            }
        }
    }
    if (since(t, press.free)) |age| {
        // free with a jerk, and off its balance
        const now = float(age);
        const u = 1 - @min(1, now / 9);
        x = press.foe + 4 * (1 - u);
        stance = .{
            .lean = 6 * u,
            .horn = 180 + 30 * u,
            .near = -4 + 2 * u,
            .far = 4 + 5 * u,
            .step = if (age < 5) 3 else 0,
        };
    }
    return .{ stance, x };
}

fn struck_foe(
    c: Canvas,
    cast: kit.Cast,
    look: Look,
    press: Press,
    x: f64,
    stance: wall_foe.Stance,
    t: usize,
) !void {
    var bites: []const Bite = chain[0];
    var peak: f64 = 17;
    var toward: f64 = -10;
    for (chain[1..]) |next| if (t >= next[0].at) {
        bites = next;
    };
    if (t >= 32) {
        bites = press.rip;
        peak = if (press.blast == null) 27 else 34;
        toward = -70;
    }
    const pins = t >= press.land();
    // over its foot the star stands low and the shell stays seen
    if (pins) {
        const last = press.pin[press.pin.len - 1];
        const burst = [2]f64{ press.foot() - 1, ground - 3 };
        // the foe is white first, then black before the star: never one white mass
        if (since(t, last.at + 1)) |age| try great_blade.star(c, cast, look, burst, age, .{
            .bites = press.pin,
            .peak = peak - 7,
            .aim = 250,
        });
        bites = press.pin;
        peak = 0;
    }
    try great_blade.foe(c, cast, look, t, x, .{
        .bites = bites,
        .heavy = true,
        .core = 13,
        .near = 1,
        .peak = peak,
        .aim = toward,
        .stance = stance,
    });
    if (!pins) great_blade.impacts(c, look, t, .{ x + 1, ground - 14 }, toward, bites);
}

// what is left in its foot: a splinter of the blade, that breaks as the foot comes free
fn pinned(
    c: Canvas,
    cast: kit.Cast,
    layer: Canvas,
    look: Look,
    press: Press,
    t: usize,
) !void {
    const at = [2]f64{ press.foot(), ground };
    for (press.pin) |bite| if (since(t, bite.at)) |age| {
        const n: usize = if (bite.last) 7 else 4;
        great_blade.rays(c, look, .{ at[0], at[1] - 3 }, 262, age, n, bite.at);
        kit.clods(c, at, age, bite.at, .{
            .n = if (bite.last) 8 else 3,
            .up = if (bite.last) 4.2 else 2.6,
            .out = 2.2,
            .grass = true,
            .rest = 8,
        });
    };
    if (since(t, press.free)) |age| {
        if (age > 6) return;
        if (age < 2) try great_blade.star(c, cast, look, .{ at[0], ground - 6 }, age, .{
            .bites = press.pin,
            .peak = if (press.blast == null) 11 else 16,
            .aim = 270,
        });
        const now = float(age);
        for ([_]f64{ 208, 246, 284, 325 }, 0..) |deg, k| {
            const tail = kit.polar(.{ at[0], ground - 5 }, deg, 3 + now * 4.5);
            const wide = 3 - float(k % 2);
            great_blade.splinter(layer, look, tail, deg + now * 14, 7 - now * 0.7, wide);
        }
        return kit.lay(c, layer, look.edge, ground);
    }
    const age = since(t, press.land() + 2) orelse return;
    // broken off short and upright, in the blade's dark tones: no second sword
    const strain: f64 = if (age > 5 and t % 3 == 0) 1 else 0;
    const tall: f64 = if (press.blast == null) 9 else 11;
    for ([4]f64{ 4, 0, 2, 5 }, [4]usize{ 1, 1, 2, 2 }, 0..) |gone, tone, k| {
        var high: f64 = 0;
        while (high < tall - gone) : (high += 1) {
            const lean = @round(strain * high / tall);
            layer.put(at[0] - 2 + float(k) + lean, ground - high, look.ramp[tone]);
        }
    }
    kit.lay(c, layer, look.edge, ground);
    if (age % 5 < 2) kit.glow(c, at[0], 9, look.ramp[1]);
}

// the ground he leaves and comes back to
fn under(c: Canvas, look: Look, press: Press, from: f64, t: usize) void {
    if (since(t, press.touch())) |age| {
        great_blade.furrow(c, look, from - 12, from + 12, age, 26);
        great_blade.dust(c, from - 4, age, 3, 0.9, true);
    }
    if (since(t, press.leap())) |age| great_blade.dust(c, from + 2, age, 6, 0.7, true);
    const age = since(t, press.land()) orelse return;
    const x = press.foot();
    great_blade.dust(c, x - 2, age, 8, press.big / 14, true);
    if (age < 8) kit.glow(c, x, 22 - float(age) * 2, look.ramp[1]);
}

const Way = struct {
    at: usize,
    from: f64,
    to: f64,
    wide: f64,
    life: usize,
    // it hangs on the blade that goes on, no new one a bite
    stays: bool = false,
};

// the light behind the blade: thin for the chain, broad for the rip
fn cuts(
    layer: Canvas,
    look: Look,
    press: Press,
    act: great_blade.Act,
    hand: [2]f64,
    deg: f64,
    t: usize,
) void {
    const far = great_blade.reach(level) * act.grown;
    const ways = [_]Way{
        .{ .at = 5, .from = -130, .to = 8, .wide = 6, .life = 3 },
        .{ .at = 17, .from = 26, .to = -58, .wide = 6, .life = 4 },
        .{
            .at = press.touch(),
            .from = 100,
            .to = deg,
            .wide = press.big * 0.7,
            .life = press.leap() - press.touch(),
            .stays = true,
        },
        .{ .at = press.leap(), .from = 30, .to = deg, .wide = press.big, .life = 2 },
        .{ .at = press.leap() + 2, .from = deg - 55, .to = deg, .wide = 4, .life = 2 },
    };
    for (ways) |way| {
        const age = since(t, way.at) orelse continue;
        if (age >= way.life) continue;
        const gone = float(age) / float(way.life);
        great_blade.crescent(layer, look, .{
            .at = hand,
            .rx = far,
            .ry = far,
            .from = way.from,
            .to = way.to,
            .thick = way.wide,
            .age = if (way.stays) @min(age, 2) else age,
            .eat = (if (way.stays) @as(f64, 0.4) else 0.95) * gone,
            .seed = way.at,
        });
    }
    // the rip hangs in the air where he left it
    const age = since(t, press.leap() + 1) orelse return;
    if (age > 2) return;
    const gone = float(age) / 3;
    great_blade.crescent(layer, look, .{
        .at = .{ press.leaves, ground - 9 },
        .rx = far,
        .ry = far * 1.05,
        .from = 34,
        .to = -86,
        .thick = press.big * (1.2 - gone * 0.5),
        .age = age,
        .eat = 0.12 + 0.8 * ease.out(.cubic, gone),
        .seed = press.leap(),
    });
}
