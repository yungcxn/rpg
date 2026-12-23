//! a level hew that sticks in the foe: he leans the blade through, then boots the foe off it

const std = @import("std");
const kit = @import("../kit.zig");
const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const great_blade = @import("great_blade.zig");
const side_kick = @import("side_kick.zig");
const wall_foe = @import("wall_foe.zig");
const turned_head = @import("../fangs/turned_head.zig");

const float = great_blade.float;
const ground = great_blade.ground;
const noise = great_blade.noise;
const since = great_blade.since;
const Beat = great_blade.Beat;
const Bite = great_blade.Bite;
const Look = great_blade.Look;

const start = 40.0;
const bowls = 1;
const full_turn = 2;
// level 2 against a big foe: he steps in, stands off it with a small turn, a small one behind it
const big_foe = 3;
// level 3: the tap stands further in, there is a foe at his back
const aside = 14;
// what the straight leg needs between him and the shell
const room = 5;

// one press: the blade lands, he leans three or four times, the boot frees it, at level 3 a turn
const Press = struct {
    bites: []const Bite,
    foe: f64,
    grown: f64,
    big: f64,
    whirl: ?usize = null,

    fn hew(press: Press) usize {
        return press.bites[0].at;
    }

    fn boot(press: Press) usize {
        // the first of the great ones, a big foe has the turn after it
        for (press.bites) |bite| if (bite.last) return bite.at;
        unreachable;
    }

    // knee up two frames, the straight leg held two, two to come down while he skids
    fn kick(press: Press, t: usize) ?side_kick.Part {
        const age = since(t + 2, press.boot()) orelse return null;
        return if (age < 6) @fromBackingInt(@intCast(age / 2)) else null;
    }
};

const tapped = [_]Bite{
    .{ .at = 21, .deg = 6 },
    .{ .at = 24, .deg = -8 },
    .{ .at = 28, .deg = 4 },
    .{ .at = 35, .deg = -24, .last = true },
};
const leaned = [_]Bite{
    .{ .at = 84, .deg = 6 },
    .{ .at = 87, .deg = -8 },
    .{ .at = 91, .deg = 4 },
    .{ .at = 95, .deg = -5 },
    .{ .at = 102, .deg = -24, .last = true },
};
// a heavy one stands the boot: its last bite is the turn
const braced = [_]Bite{
    .{ .at = 84, .deg = 6 },
    .{ .at = 87, .deg = -8 },
    .{ .at = 91, .deg = 4 },
    .{ .at = 95, .deg = -5 },
    .{ .at = 102, .deg = -14, .last = true },
    .{ .at = 110, .deg = -8, .last = true },
};

// a tap on a big foe: the boot and then the turn
const shoved = [_]Bite{
    .{ .at = 21, .deg = 6 },
    .{ .at = 24, .deg = -8 },
    .{ .at = 28, .deg = 4 },
    .{ .at = 35, .deg = -14, .last = true },
    .{ .at = 43, .deg = -8, .last = true },
};

fn presses(level: usize) [2]Press {
    const turns = level == full_turn;
    if (level == big_foe) return .{
        .{ .bites = &shoved, .foe = 72, .grown = 1.35, .big = 18, .whirl = 43 },
        .{ .bites = &braced, .foe = 86, .grown = 1.7, .big = 23, .whirl = 110 },
    };
    return .{
        .{
            .bites = &tapped,
            .foe = if (turns) 72 + aside else 72,
            .grown = 1.35,
            .big = 26,
            .whirl = if (turns) 43 else null,
        },
        .{
            .bites = if (turns) &braced else &leaned,
            .foe = ([3]f64{ 88, 72, 102 })[level],
            .grown = 1.7,
            .big = 33,
            .whirl = if (turns) 110 else null,
        },
    };
}

fn hew(frame: u8, hold: u8, go: f64, deg: f64, grown: f64) Beat {
    return .{
        .move = "sh_hew",
        .frame = frame,
        .hold = hold,
        .go = go,
        .out = .cubic,
        .deg = deg,
        .grown = grown,
        .snap = frame == 2,
    };
}

// the leg goes out, the blade is torn back over his shoulder
fn kick(hold: u8, grown: f64) Beat {
    var beat = hew(6, hold, 0, -140, grown);
    beat.snap = true;
    return beat;
}

fn turn(move: []const u8, frame: u8, hold: u8) Beat {
    return .{ .move = move, .frame = frame, .hold = hold, .deg = 0, .grown = 1.6, .snap = true };
}

// out of the turn and into the foe
fn lunge(go: f64, hold: u8) Beat {
    var beat = turn("sh_turn", 0, hold);
    beat.go = go;
    beat.out = .cubic;
    return beat;
}

fn stride(frame: u8, hold: u8, go: f64) Beat {
    return .{ .move = "walk", .frame = frame, .hold = hold, .go = go, .deg = -150 };
}

fn beats(comptime level: usize) []const Beat {
    const turns = level >= full_turn;
    const steps = level == big_foe;
    const off: []const Beat = if (turns) &.{
        kick(2, 1.3),
        hew(9, 3, if (steps) -11 else -5, -112, 1.35),
        turn("arm_sh_turn_up", 0, 1),
        turn("sh_turn", 1, 1),
        turn("arm_sh_turn_down", 0, 1),
        lunge(if (steps) 6 else 0, 4),
        hew(3, 4, 0, 12, 1.2),
        hew(8, 6, -4, -60, 1),
    } else &.{
        kick(2, 1.3),
        hew(9, 7, -8, -112, 1.3),
        hew(8, 3, -1, -60, 1.1),
        hew(8, 5, -2, -110, 1),
        .{ .move = "idle", .hold = 5 },
    };
    const end: []const Beat = if (turns) &.{
        // the boot meets a wall: the push goes into his turn
        kick(2, 1.6),
        hew(9, 3, -12 + room, -112, 1.7),
        turn("arm_sh_turn_up", 0, 1),
        turn("sh_turn", 1, 1),
        turn("arm_sh_turn_down", 0, 1),
        lunge(if (steps) 5 else 0, 4),
        hew(3, 5, 1, 12, 1.5),
        hew(8, 6, -2, -60, 1),
    } else &.{
        kick(2, 1.6),
        hew(9, 9, -16, -112, 1.6),
        hew(8, 5, -1, -60, 1.2),
        hew(8, 7, -2, -110, 1),
    };
    const near = if (steps)
        4
    else
        presses(level)[1].foe - 88 + room - @as(f64, if (turns) aside else 0);
    const calm = [_]Beat{
        .{ .move = "idle", .hold = 5 },
        hew(0, 5, -1, -186, 1),
        hew(1, 10, -3, -190, 1.1),
    };
    // the stick pushed forward: two steps and the blade is already behind him
    const forward = [_]Beat{
        .{ .move = "idle", .hold = 2 },
        stride(0, 3, 6),
        stride(1, 3, 6),
        stride(3, 3, 6),
        hew(0, 3, 3, -186, 1),
        hew(1, 6, 1, -190, 1.1),
    };
    const again = [_]Beat{
        .{ .move = "idle", .hold = 2 },
        stride(0, 3, near / 2),
        stride(3, 3, near / 2),
        hew(0, 3, 0, -186, 1),
    };
    const pause = [_]Beat{
        hew(0, 5, near / 2, -186, 1),
        hew(1, 6, near / 2, -188, 1.15),
    };
    const first: []const Beat = if (steps) &forward else &calm;
    const second: []const Beat = if (steps) &again else &pause;
    return &(first[0..first.len].* ++ [_]Beat{
        hew(2, 1, 4, 24, 1.35),
        hew(2, 2, 1, 3, 1.35),
        hew(3, 4, 5, 2, 1.35),
        hew(4, 4, 5, 0, 1.35),
        hew(3, 2, -room, -4, 1.35),
        hew(5, 2, 0, -4, 1.35),
    } ++ off[0..off.len].* ++ second[0..second.len].* ++ [_]Beat{
        hew(1, 6, -2, -190, 1.3),
        hew(1, 84 - 75, -2, -192, 1.5),
        hew(2, 1, 5, 24, 1.7),
        hew(2, 2, 1, 3, 1.7),
        hew(3, 4, 5, 2, 1.7),
        hew(4, 4, 5, 0, 1.7),
        hew(4, 4, 3, -1, 1.7),
        hew(3, 2, 12 - room, -4, 1.7),
        hew(5, 2, 0, -4, 1.7),
    } ++ end[0..end.len].*);
}

pub fn draw(comptime level: usize) fn (kit.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: kit.Cast, out: []Canvas) anyerror!void {
            return scene(cast, out, level);
        }
    }.draw;
}

fn scene(cast: kit.Cast, out: []Canvas, comptime case: usize) !void {
    const level = if (case == big_foe) bowls else case;
    const look = great_blade.looks[level];
    const acts = great_blade.plan(
        start + ([4]f64{ 0, 0, aside, -19 })[case],
        comptime beats(case),
    );
    const layer = try kit.fresh(cast);
    const both = presses(case);
    for (out, 0..) |c, t| {
        var act = acts[t];
        const held = t >= 56;
        const press = both[@intFromBool(held)];
        const charging = held and t > 62 and t < press.hew();
        const how = great_blade.Hold{ .flip = cyborg_ideas.is(act.pose.move, "sh_turn") and
            act.pose.frame == 1 };
        const part = press.kick(t);
        const hand = if (part) |own|
            side_kick.hand(own, act.x())
        else
            great_blade.hand(cast, act.pose, how);
        const stuck = t >= press.hew() and t < press.boot();
        // with his knee up he holds the hilt higher, the blade still runs through the same shell
        if (stuck and part != null) act.deg = std.math.radiansToDegrees(
            std.math.atan2(ground - 8 - hand[1], press.foe - hand[0]),
        );
        const swung = swing(press, act, hand, level, t);
        const tip = great_blade.point(level, hand, swung.deg, swung.grown);
        if (charging) kit.glow(c, act.x() - 14, float(t - 62) * 0.8, look.ramp[1]);
        heels(c, look, press, &acts, t);
        if (level == full_turn) try at_his_back(c, cast, look, t, press);
        whirl(c, layer, look, act, press, t, .back);
        const away = cyborg_ideas.is(act.pose.move, "arm_sh_turn_up");
        if (away) try great_blade.beam(c, cast, level, hand, swung.deg, swung.grown);

        // the foe is drawn over the blade: what is in the shell is not seen, the point comes out
        const tremble: f64 = if (charging and t > 75 and t % 2 == 0) 3 else 0;
        if (stuck) try great_blade.beam(c, cast, level, hand, act.deg, act.grown);
        if (case == big_foe) {
            try wall(c, cast, look, t, &both);
        } else try victim(c, cast, look, t, press, level);
        const kicks = part != null and !stuck;
        if (kicks) try great_blade.beam(c, cast, level, hand, act.deg, act.grown);
        if (part) |own| {
            side_kick.him(c, own, act.x());
        } else great_blade.him(c, cast, act.pose, how);
        if (away or cyborg_ideas.is(act.pose.move, "arm_sh_turn_down"))
            turned_head.put(c, if (away) 2 else 6, neck(cast, act.pose), null, 1);
        if (stuck) {
            seam(c, look, hand, act.deg, press, t);
        } else if (!away and !kicks)
            try great_blade.beam(c, cast, level, hand, swung.deg + tremble, swung.grown);
        tear_out(layer, look, hand, tip, press, t);
        sweep(layer, look, act, press, t);
        kit.lay(c, layer, look.edge, 63);
        whirl(c, layer, look, act, press, t, .front);
        if (charging) {
            const notch: ?usize = for ([_]usize{ 80, 74, 68 }) |n| {
                if (since(t, n)) |age| break age;
            } else null;
            great_blade.charge(c, look, hand, tip, t, notch);
        }
        great_blade.shake(c, t -% press.boot(), if (held) 3 else 2);
        if (press.whirl) |at| {
            great_blade.shake(c, t -% at, if (held) 3 else 2);
            great_blade.shake(c, t -% (at - 2), 1);
        }
    }
}

fn neck(cast: kit.Cast, pose: kit.Pose) [2]f64 {
    const at = cast.mark("neck", pose);
    return .{ at[0], at[1] + great_blade.drop(cast, pose.move, pose.frame) };
}

// the blade is out: drops of light hang along the way it came, up from the shell and over him
fn tear_out(layer: Canvas, look: Look, hand: [2]f64, tip: [2]f64, press: Press, t: usize) void {
    const age = since(t, press.boot()) orelse return;
    if (age > 2) return;
    const now = float(age);
    const far = std.math.hypot(tip[0] - hand[0], tip[1] - hand[1]);
    for ([_]f64{ -50, -72, -94 }, 0..) |deg, k| {
        if (k < age) continue;
        const at = kit.polar(hand, deg, far * (0.94 + 0.05 * noise(k, 3)) + now);
        const long = 4 + float(k) * 1.3 - now * 1.5;
        great_blade.splinter(layer, look, at, deg - 90, long, 2.4);
    }
}

const turn_lead = 3;

// where the blade stands on its level round, by frames from behind him on
fn round(age: usize) f64 {
    return ([4]f64{ -84, -180, -278, -360 })[@min(3, age)];
}

fn ring(act: great_blade.Act, press: Press, deg: f64) [2]f64 {
    const at = std.math.degreesToRadians(deg);
    const wide = press.big * 1.3;
    return .{ act.x() + 1 + @cos(at) * wide, ground - 9 + @sin(at) * wide * 0.38 };
}

const Swung = struct { deg: f64, grown: f64 };

fn swing(press: Press, act: great_blade.Act, hand: [2]f64, level: usize, t: usize) Swung {
    const still = Swung{ .deg = act.deg, .grown = act.grown };
    const age = since(t + turn_lead, press.whirl orelse return still) orelse return still;
    if (age > turn_lead + 3) return still;
    const tip = ring(act, press, round(age));
    const long = std.math.hypot(tip[0] - hand[0], tip[1] - hand[1]);
    return .{
        .deg = std.math.radiansToDegrees(std.math.atan2(tip[1] - hand[1], tip[0] - hand[0])),
        .grown = @max(0.4, long / great_blade.reach(level)),
    };
}

// the hew itself: flat over the grass from behind him round to the foe, the blade its head
fn sweep(layer: Canvas, look: Look, act: great_blade.Act, press: Press, t: usize) void {
    const age = since(t + 1, press.hew()) orelse return;
    if (age > 4) return;
    const wide = press.big;
    great_blade.crescent(layer, look, .{
        .at = .{ act.x() + 3, ground - 8 },
        .rx = wide,
        .ry = wide * 0.4,
        .from = 196,
        .to = if (age == 0) 70 else -4,
        .thick = wide * 0.46,
        .age = age,
        .eat = ([5]f64{ 0, 0.1, 0.42, 0.66, 0.84 })[age],
        .torn = ([5]f64{ 0, 0, 0.25, 0.4, 0.55 })[age],
        .side = .front,
        .floor = 62,
    });
}

// level 3: the freed blade goes round with him, its ribbon never more than the last half
fn whirl(
    c: Canvas,
    layer: Canvas,
    look: Look,
    act: great_blade.Act,
    press: Press,
    t: usize,
    side: @FieldType(great_blade.Arc, "side"),
) void {
    const age = since(t + turn_lead, press.whirl orelse return) orelse return;
    if (age > turn_lead + 4) return;
    const wide = press.big * 1.3;
    const loose = age -| turn_lead;
    const head = round(age);
    great_blade.crescent(layer, look, .{
        .at = .{ act.x() + 1, ground - 9 },
        .rx = wide,
        .ry = wide * 0.38,
        .from = head + ([4]f64{ 70, 130, 160, 170 })[@min(3, age)],
        .to = head,
        .thick = wide * 0.34,
        .age = loose,
        .eat = ([5]f64{ 0, 0.25, 0.5, 0.7, 0.86 })[loose],
        .torn = ([5]f64{ 0, 0.1, 0.3, 0.45, 0.6 })[loose],
        .side = side,
        .floor = 62,
    });
    kit.lay(c, layer, look.edge, 63);
}

// where the blade goes in the shell glows, sparks come back at him
fn seam(c: Canvas, look: Look, hand: [2]f64, deg: f64, press: Press, t: usize) void {
    const slope = if (press.kick(t) != null) @tan(std.math.degreesToRadians(deg)) else 0;
    const from = [2]f64{ press.foe - 9, hand[1] + slope * (press.foe - 9 - hand[0]) };
    const out = [2]f64{ press.foe + 7, hand[1] + slope * (press.foe + 7 - hand[0]) };
    kit.bar(c, .{ hand[0] + 3, hand[1] + slope * 3 }, from, 2, 2, &.{look.ramp[0]});
    const glow = look.ramp[if (t % 2 == 0) 0 else 1];
    kit.bar(c, from, out, 1, 1, &.{glow});
}

// both feet plough the grass while he leans
fn heels(c: Canvas, look: Look, press: Press, acts: []const great_blade.Act, t: usize) void {
    if (since(t, press.hew())) |age| {
        const x = acts[press.hew()].x();
        great_blade.furrow(c, look, x - 12, @min(acts[t].x() - 8, x + 4), age, 34);
        great_blade.dust(c, x - 10, age, 7, 0.8, false);
    }
    for (press.bites[1..]) |bite| if (since(t, bite.at)) |age| {
        const x = acts[bite.at].x() - 11;
        kit.clods(c, .{ x, ground }, age, bite.at, .{
            .n = 3,
            .up = 2.8,
            .out = 0.8,
            .lean = -1.8,
            .grass = true,
            .rest = 6,
        });
    };
    if (since(t, press.boot())) |age| {
        great_blade.dust(c, acts[press.boot()].x() - 4, age, 3, 0.8, true);
        // pushed back: his heels draw the way
        const from = acts[press.boot()].x();
        great_blade.furrow(c, look, acts[t].x() - 3, from, age, 26);
    }
}

fn walk_in(t: usize, far: f64) f64 {
    return far * (1 - @min(1, float(t -| 50) / 30));
}

// it leans with the blade, gives the boot nothing but a shiver, and the turn rips its horn up: at
// level 3 past the sky, where it swings and stays
fn opened(hit: great_blade.Struck, level: usize) wall_foe.Stance {
    const jolt: f64 = ([4]f64{ 1, 0.8, 0.4, 0.15 })[@min(3, hit.age)];
    const deep = float(@min(hit.index + 1, hit.until - 2));
    if (!hit.last) return .{
        .lean = deep + 2 * jolt,
        .horn = 180 + 6 * jolt,
        .far = 4 + deep,
        .sink = 1,
    };
    if (hit.index + 1 < hit.until) return .{
        .lean = deep + 3 * jolt,
        .horn = 180 + 16 * jolt,
        .far = 7 + deep,
        .sink = 1 + jolt,
    };
    const age = float(hit.age);
    const torn = level == full_turn;
    const home = if (torn) 1 else 1 - @min(1, float(hit.age -| 4) / 8);
    const swings: f64 = if (torn) 14 * @cos(age * 0.9) * @max(0, 1 - age / 14) else 0;
    return .{
        .lean = 6 * home,
        .horn = 180 + (if (torn) @as(f64, 104) else 62) * home + swings,
        .near = -4 + 2 * home,
        .far = 4 + 5 * home,
        .sink = 2 * home,
    };
}

// the big foe: it leans with the blade, stands the boot, and the turn finds its guard open
fn wall(c: Canvas, cast: kit.Cast, look: Look, t: usize, both: *const [2]Press) !void {
    const press = both[@intFromBool(t >= 56)];
    try cradled(c, cast, look, t, both[1]);
    var stance: wall_foe.Stance = .{};
    var x = press.foe;
    // the blow of its own that he comes before
    const goal = 1 - @min(1, float(press.hew() -| t) / 14);
    if (t < press.hew()) {
        stance.horn += 20 * goal + @as(f64, if (goal > 0.4 and t % 2 == 0) 3 else 0);
        stance.lean = 2 * goal;
    }
    if (great_blade.struck(t, press.bites)) |hit| {
        const deep = float(@min(hit.index + 1, press.bites.len - 2));
        stance = opened(hit, bowls);
        x += deep;
        if (hit.last) x += 2;
        if (hit.index + 1 == press.bites.len) x += (12 - deep) * @min(1, float(hit.age + 1) / 7);
    }
    try great_blade.foe(c, cast, look, t, x, .{
        .bites = press.bites,
        .heavy = true,
        .core = 11,
        .peak = if (t > 56) 32 else 26,
        .aim = -14,
        .near = 3,
        .stance = stance,
    });
    great_blade.impacts(c, look, t, .{ x + 9, ground - 9 }, -6, press.bites);
}

// close behind the big one: the boot goes through it as through a row of balls
fn cradled(c: Canvas, cast: kit.Cast, look: Look, t: usize, press: Press) !void {
    if (t < 48) return;
    const at = press.boot() + 1;
    const own = [_]Bite{.{ .at = at, .deg = -10, .last = true }};
    const home = press.foe + 34;
    const come = 80 * (1 - @min(1, float(t - 48) / 32));
    var x = home + come;
    var how = great_blade.Foe{
        .bites = &own,
        .walk = if (come > 0) t else null,
        .peak = 15,
        .aim = -10,
    };
    if (since(t, at + 1)) |age| {
        const air = 13;
        if (age >= air) return great_blade.wreck(c, .{ home + 2.8 * air, ground }, age - air, 7);
        const now = float(age + 1);
        x += 2.8 * now;
        how.lift = kit.toss(now, 3.6, 7.2 / @as(f64, air));
        how.turn = now * 28;
    }
    try great_blade.foe(c, cast, look, t, x, how);
    great_blade.impacts(c, look, t, .{ home + 4, ground - 8 }, -10, &own);
}

fn victim(
    c: Canvas,
    cast: kit.Cast,
    look: Look,
    t: usize,
    press: Press,
    level: usize,
) !void {
    const held = t >= 56;
    const heavy = held and level == full_turn;
    const boot = press.boot();
    var x = press.foe + if (held) walk_in(t, 100) else 0;
    var how = great_blade.Foe{
        .bites = press.bites,
        .heavy = heavy,
        .walk = if (held and t < 80) t else null,
        .core = if (heavy) 11 else 8,
        .peak = if (held) 32 else 27,
        .aim = -14,
        .near = -3,
    };
    if (heavy) if (great_blade.struck(t, press.bites)) |hit| {
        how.stance = opened(hit, level);
    };
    if (level == bowls) {
        // the last of the tap still comes down while the next row walks in
        if (held and t < 68) try pool(c, cast, look, t, presses(level)[0], false);
        return pool(c, cast, look, t, press, held);
    }
    if (!held and t >= 54) return;
    for (press.bites) |bite| if (t >= bite.at and !bite.last) {
        x += 1;
    };
    const age = since(t, press.bites[press.bites.len - 1].at + 2) orelse {
        if (heavy and t >= boot) x += 3;
        try great_blade.foe(c, cast, look, t, x, how);
        const back = [2]f64{ x + 8, ground - 8 };
        return great_blade.impacts(c, look, t, back, 0, press.bites);
    };
    const now = float(age + 1);
    const from = x;
    if (heavy) {
        x += 3 + @min(5, now * 1.5);
    } else {
        const air = 13;
        if (age >= air) return great_blade.wreck(c, .{ from + 4.2 * air, ground }, age - air, 5);
        x += 4.2 * now;
        how.lift = kit.toss(now, 3.4, 6.8 / @as(f64, air));
        how.turn = now * 24;
    }
    try great_blade.foe(c, cast, look, t, x, how);
    great_blade.impacts(c, look, t, .{ from + 5, ground - 8 }, -10, press.bites);
}

const spots = [3]f64{ 75, 111, 147 };
const roll = 4.5;
const touch = 19.0;

// the frame the k th of the row is struck: the first by the boot, the next by the one before it
fn struck(press: Press, k: usize) usize {
    var at = press.boot();
    for (0..k) |j| {
        const way = spots[j + 1] - touch - spots[j];
        at += 1 + @as(usize, @intFromFloat(@round(way / roll)));
    }
    return at;
}

// level 2: as balls on a table, each stops dead in the next, which goes on; the last one flies
fn pool(c: Canvas, cast: kit.Cast, look: Look, t: usize, press: Press, held: bool) !void {
    // they step in from past the edge, a moment after the last of the tap is down
    const walk = if (held) 110 * (1 - @min(1, float(t -| 56) / 25)) else 0;
    var k: usize = spots.len;
    while (k > 0) {
        k -= 1;
        const at = struck(press, k);
        const blow = [_]Bite{.{ .at = at, .deg = -14, .last = true }};
        var x = spots[k] + walk;
        var how = great_blade.Foe{
            .bites = if (k == 0) press.bites else &blow,
            .walk = if (held and t < 80) t else null,
            .peak = if (k == 0) press.big + 6 else press.big + 1,
            .aim = -14,
            .near = -3,
        };
        if (k == 0 and t < at) x += -3 + float(@min(3, bitten(press, t)));
        if (since(t, at + 1)) |age| {
            const now = float(age + 1);
            if (k + 1 < spots.len) {
                const stops = struck(press, k + 1);
                const life = 7;
                if (t >= stops + life) {
                    const lies = [2]f64{ spots[k + 1] - touch - 2, ground };
                    great_blade.wreck(c, lies, t - stops - life, 5 + k);
                    continue;
                }
                x = @min(spots[k + 1] - touch, spots[k] + roll * now);
                const spun = float(@min(t, stops) - at) * 30;
                how.turn = spun;
                how.lift = 2;
                if (since(t, stops)) |rest| {
                    x -= @min(3, float(rest));
                    how.lift = @max(0, 2 - float(rest));
                    how.turn = spun + (180 - @mod(spun, 360)) * @min(1, float(rest) / 4);
                }
            } else {
                const air = 10;
                if (age >= air) {
                    great_blade.wreck(c, .{ spots[k] + 1.6 * air, ground - 3 }, age - air, 9);
                    continue;
                }
                x += 1.6 * now;
                how.lift = kit.toss(now, 5.4, 9.0 / @as(f64, air));
                how.turn = now * 30;
            }
        }
        try great_blade.foe(c, cast, look, t, x, how);
        great_blade.impacts(c, look, t, .{ spots[k] + 5, ground - 8 }, -14, how.bites);
    }
}

fn bitten(press: Press, t: usize) usize {
    var count: usize = 0;
    for (press.bites) |bite| count += @intFromBool(t >= bite.at);
    return count;
}

// level 3: one at his back, struck on the way round, two frames before the one in front
fn at_his_back(c: Canvas, cast: kit.Cast, look: Look, t: usize, press: Press) !void {
    const held = t >= 56;
    const at = (press.whirl orelse return) - 2;
    if (!held and t >= 54) return;
    const home = press.foe - @as(f64, if (held) 80 else 62);
    const own = [_]Bite{.{ .at = at, .deg = -12, .last = true }};
    var x = home - if (held) walk_in(t, 90) else 0;
    var how = great_blade.Foe{
        .bites = &own,
        .flip = false,
        .walk = if (held and t < 80) t else null,
        .peak = 24,
        .aim = 190,
    };
    if (since(t, at + 2)) |age| {
        const now = float(age + 1);
        const air = 10;
        if (age >= air) return great_blade.wreck(c, .{ x - 2 * air, ground }, age - air, 8);
        x -= 2 * now;
        how.lift = kit.toss(now, 3.4, 6.8 / @as(f64, air));
        how.turn = -now * 30;
    }
    try great_blade.foe(c, cast, look, t, x, how);
    great_blade.impacts(c, look, t, .{ x, ground - 8 }, 190, &own);
}
