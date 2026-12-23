//! up with the foe on the blade, biting all the way, then the stab from above that nails it

const std = @import("std");
const kit = @import("../kit.zig");
const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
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

const start = 42;
const home = 72.0;
const lever = 3;
const long = 1.45;

// one press: when the blade first touches, leaves upward, is turned over, lands and is torn out
const Press = struct {
    touch: usize,
    top: usize,
    high: f64,
    grown: f64,
    big: f64,
    // the frame he turns the blade point down, and how high his feet get over the foe
    dive: ?usize = null,
    over: f64 = 0,
    land: usize,
    pull: ?usize = null,
    // level 3: heaved over his head on the blade, then down on the next one
    slam: ?usize = null,
    bites: []const Bite,
};

fn presses(level: usize) [2]Press {
    const thrown = [_]Bite{
        .{ .at = 19, .deg = 40 },
        .{ .at = 21, .deg = 70 },
        .{ .at = 24, .deg = 100 },
        .{ .at = 28, .deg = -60, .last = true },
    };
    const stabbed = [_]Bite{
        .{ .at = 19, .deg = 40 },
        .{ .at = 21, .deg = 70 },
        .{ .at = 24, .deg = 100 },
        .{ .at = 28, .deg = 130 },
        .{ .at = 37, .deg = 82 },
        .{ .at = 39, .deg = 98 },
        .{ .at = 41, .deg = 90, .last = true },
    };
    const carried = [_]Bite{
        .{ .at = 78, .deg = 40 },
        .{ .at = 80, .deg = 65 },
        .{ .at = 83, .deg = 90 },
        .{ .at = 87, .deg = 115 },
        .{ .at = 92, .deg = -58, .last = true },
    };
    const pinned = [_]Bite{
        .{ .at = 78, .deg = 40 },
        .{ .at = 80, .deg = 65 },
        .{ .at = 83, .deg = 90 },
        .{ .at = 87, .deg = 115 },
        .{ .at = 92, .deg = 140 },
        .{ .at = 101, .deg = 82 },
        .{ .at = 103, .deg = 98 },
        .{ .at = 105, .deg = 90, .last = true },
    };
    const hammered = pinned ++ [_]Bite{
        .{ .at = 111, .deg = 30 },
        .{ .at = 119, .deg = -20, .last = true },
    };
    const S = struct {
        const a = thrown;
        const b = stabbed;
        const c = carried;
        const d = pinned;
        const e = hammered;
    };
    const small: f64 = 1.1;
    return if (level == 0) .{
        .{
            .touch = 19,
            .top = 28,
            .high = 5,
            .grown = small,
            .big = 8,
            .land = 36,
            .bites = &S.a,
        },
        .{
            .touch = 78,
            .top = 92,
            .high = 11,
            .grown = long,
            .big = 11,
            .land = 104,
            .bites = &S.c,
        },
    } else .{
        .{
            .touch = 19,
            .top = 28,
            .high = 11,
            .grown = small,
            .big = 8,
            .dive = 29,
            .over = 35,
            .land = 29 + falling_stab.lands,
            .pull = 46,
            .bites = &S.b,
        },
        .{
            .touch = 78,
            .top = 92,
            .high = 19,
            .grown = long,
            .big = 11,
            .dive = 93,
            .over = 35,
            .land = 93 + falling_stab.lands,
            .pull = if (level == 1) 111 else 110,
            .slam = if (level == 2) 119 else null,
            .bites = if (level == 1) &S.d else &S.e,
        },
    };
}

fn rise(frame: u8, hold: u8, go: f64, deg: f64, grown: f64, snap: bool) Beat {
    return .{
        .move = "sh_rise",
        .frame = frame,
        .hold = hold,
        .go = go,
        .out = .cubic,
        .deg = deg,
        .grown = grown,
        .snap = snap,
    };
}

// over the foe, then still above it, then back off it with the blade still in
fn over(go: f64, stay: u8, back: f64) [4]Beat {
    var beats_of = [4]Beat{
        rise(8, 2, go * 0.3, 90, 1, true),
        rise(8, 3, go * 0.7, 90, 1, true),
        rise(8, stay, 0, 90, 1, true),
        rise(11, lever, back, 4, 1, true),
    };
    for (&beats_of) |*beat| beat.out = null;
    return beats_of;
}

fn carve(frame: u8, hold: u8, go: f64, deg: f64, grown: f64) Beat {
    var beat = rise(frame, hold, go, deg, grown, frame > 3);
    beat.move = "sh_cleave";
    return beat;
}

fn beats(comptime level: usize) []const Beat {
    const small: f64 = 1.1;
    const up = [_]Beat{
        .{ .move = "idle", .hold = 5 },
        rise(0, 4, 0, -186, 1, false),
        rise(0, 10, -3, -189, small, false),
        rise(1, 2, 9, 28, small, true),
        rise(1, 3, 1, 4, small, true),
        rise(2, 4, 1, if (level == 0) -12 else -24, small, true),
    };
    const tap = if (level == 0) [_]Beat{
        rise(2, 7, 1, -66, small, true),
        rise(5, 3, 0, 2, small, false),
        rise(7, 6, -5, -60, 1, false),
        .{ .move = "idle", .hold = 14 },
    } else [_]Beat{rise(2, 1, 1, -52, small, true)} ++ over(17, 9, -10) ++ [_]Beat{
        rise(7, 6, -10, -60, 1, false),
        .{ .move = "idle", .hold = 6 },
    };
    const held = [_]Beat{
        rise(0, 5, 0, -186, 1, false),
        rise(0, 7, -2, -187, 1.15, false),
        rise(0, 6, -1, -189, 1.3, false),
        rise(0, 2, -1, -190, long, false),
        rise(1, 2, 10, 28, long, true),
        rise(1, 3, 2, 8, long, true),
        rise(2, 4, 2, if (level == 0) -6 else -12, long, true),
        rise(2, 5, 2, if (level == 0) -17 else -28, long, true),
    };
    const fall = switch (level) {
        2 => [_]Beat{rise(2, 1, 1, -44, long, true)} ++ over(19, 9, -15) ++ [_]Beat{
            carve(2, 2, -3, -10, long),
            carve(3, 7, -2, -96, long),
            carve(4, 1, 10, 0, long),
            carve(5, 6, 3, 10, long),
            carve(6, 7, 0, 12, 1.3),
        },
        0 => [_]Beat{
            rise(2, 9, 1, -64, long, true),
            rise(3, 3, 1, -80, 1.2, false),
            rise(5, 7, 0, 2, 1.1, false),
            rise(7, 6, -6, -60, 1, false),
        },
        else => [_]Beat{rise(2, 1, 1, -44, long, true)} ++ over(19, 10, -12) ++ [_]Beat{
            rise(6, 6, -9, -52, long, true),
            rise(7, 5, -2, -70, 1, false),
        },
    };
    return &(up ++ tap ++ held ++ fall);
}

// frames since he began to turn the blade over, while he is drawn over the foe
fn stabbing(press: Press, t: usize) ?usize {
    const age = since(t, press.dive orelse return null) orelse return null;
    return if (t + lever < press.pull.?) age else null;
}

// the blade is still in, he has stepped off
fn levers(press: Press, t: usize) bool {
    const pull = press.pull orelse return false;
    return t < pull and t + lever >= pull;
}

// off the ground with the blade, still for a moment, then a drop that gets faster
fn lift_at(press: Press, t: usize) f64 {
    const off = press.touch + 2;
    if (t < off) return 0;
    if (stabbing(press, t)) |age| {
        const pushed = for (press.bites) |bite| {
            if (t > press.land and (t == bite.at or t == bite.at + 1)) break true;
        } else false;
        return falling_stab.lift(age, press.high, press.over) - @as(f64, if (pushed) 2 else 0);
    }
    if (levers(press, t)) return ([lever]f64{ 11, 8, 4 })[t + lever - press.pull.?];
    if (t >= press.land) return 0;
    if (t <= press.top) return press.high *
        ease.out(.cubic, float(t - off + 1) / float(press.top - off + 1));
    const from = press.top + 5;
    if (t < from) return press.high + 2 * @min(1, float(t - press.top) / 3);
    const u = float(t - from + 1) / float(press.land - from + 1);
    return (press.high + 2) * (1 - u * u);
}

pub fn draw(comptime level: usize) fn (kit.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: kit.Cast, out: []Canvas) anyerror!void {
            return scene(cast, out, level);
        }
    }.draw;
}

fn scene(cast: kit.Cast, out: []Canvas, comptime level: usize) !void {
    const look = great_blade.looks[level];
    const acts = great_blade.plan(start, comptime beats(level));
    const layer = try kit.fresh(cast);
    const both = presses(level);
    var seen = [2]f64{ home, ground };
    for (out, 0..) |c, t| {
        const press = both[if (t < 58) 0 else 1];
        const lift = @round(lift_at(press, t));
        const how = great_blade.Hold{ .lift = lift };
        const over_it = stabbing(press, t);
        var act = acts[t];
        if (over_it) |age| act.deg = falling_stab.aim(age);
        const hand = if (over_it != null)
            falling_stab.fist(act.x(), lift)
        else
            great_blade.hand(cast, act.pose, how);
        const charging = t >= 62 and t < 78;
        if (charging) kit.glow(c, act.x() - 10, float(t - 62) * 0.8, look.ramp[1]);
        under(c, look, press, acts[press.touch].x(), acts[@min(press.land, 131)].x(), t);
        const tip = great_blade.point(level, hand, act.deg, act.grown);

        if (level > 0) try others(c, cast, look, t, both[1], level);
        // behind the foe, so that it stays the front shape
        for (press.bites) |bite| if (t >= bite.at and t < bite.at + 14) {
            if (falls(press, bite) and bite.at < 110) continue;
            const at = if (press.slam == bite.at)
                [2]f64{ next_foe - 5, ground - 8 }
            else
                [2]f64{ seen[0], seen[1] - 8 };
            great_blade.impacts(c, look, t, at, -62, &.{bite});
        };
        const foe_at = try victim(c, cast, look, t, &both, &acts, level);
        for (press.bites) |bite| {
            const inside = falls(press, bite) and bite.at < 110;
            if (!inside or t < bite.at or t >= bite.at + 14) continue;
            pressed(c, layer, look, .{ foe_at[0], foe_at[1] - 4 }, t - bite.at, bite);
        }
        seen = foe_at;
        ribbon(layer, look, press, act, hand, tip, t);
        kit.lay(c, layer, look.edge, ground);
        if (over_it) |age| {
            falling_stab.wake(c, look, act.x(), lift, age);
            falling_stab.him(c, act.x(), lift, age, t);
        } else great_blade.him(c, cast, act.pose, how);
        const tremble: f64 = if (charging and t > 69 and t % 2 == 0) 3 else 0;
        if (over_it != null or levers(press, t)) {
            const wound = [2]f64{ foe_at[0], ground - @as(f64, if (over_it != null) 7 else 4) };
            nailed(c, layer, look, hand, act.deg, wound, t >= press.land);
        } else try great_blade.beam(c, cast, level, hand, act.deg + tremble, act.grown);
        if (charging) {
            const notch: ?usize = for ([_]usize{ 75, 71, 67 }) |n| {
                if (since(t, n)) |age| break age;
            } else null;
            great_blade.charge(c, look, hand, tip, t, notch);
        }
        great_blade.shake(c, t -% press.bites[press.bites.len - 1].at, if (t > 58) 3 else 2);
        if (press.slam) |at| great_blade.shake(c, t -% at, 3);
        if (press.pull) |at| great_blade.shake(c, t -% at, if (press.slam != null) 1 else 2);
    }
}

// each bite lights the smear again
fn bitten(bites: []const Bite, t: usize) usize {
    if (t <= bites[0].at) return 0;
    var age: usize = 3;
    for (bites) |bite| if (since(t, bite.at)) |now| {
        age = std.math.clamp(now, 1, 3);
    };
    return age;
}

// the ground he leaves and comes back to
fn under(c: Canvas, look: Look, press: Press, from: f64, back: f64, t: usize) void {
    if (since(t, press.touch)) |age| {
        great_blade.furrow(c, look, from - 10, from + 14, age, 30);
        if (age < 7) kit.glow(c, from + 6, 18 - float(age) * 2, look.ramp[1]);
        great_blade.dust(c, from - 4, age, 3, 0.9, true);
    }
    const age = since(t, press.land) orelse return;
    great_blade.dust(c, back + 2, age, 8, if (press.dive != null) press.big / 9 else 0.7, true);
    if (press.dive == null) return;
    if (age < 8) kit.glow(c, back + 2, 20 - float(age) * 2, look.ramp[1]);
    kit.clods(c, .{ back + 2, ground }, age, 17, .{
        .n = 6,
        .up = 3.8,
        .out = 2.4,
        .grass = true,
    });
}

// the thin blade: whole in the air, in the shell only its way shows as a line of light
fn nailed(
    c: Canvas,
    layer: Canvas,
    look: Look,
    hand: [2]f64,
    deg: f64,
    wound: [2]f64,
    inside: bool,
) void {
    if (!inside) return falling_stab.blade(c, layer, look, hand, deg, falling_stab.blade_long, 63);
    const way = std.math.radiansToDegrees(std.math.atan2(wound[1] - hand[1], wound[0] - hand[0]));
    kit.bar(c, wound, .{ wound[0], ground }, 1, 1, &.{look.ramp[0]});
    falling_stab.blade(c, layer, look, hand, way, falling_stab.blade_long + 9, wound[1]);
}

fn falls(press: Press, bite: Bite) bool {
    return if (press.dive) |from| bite.at >= from else false;
}

// the point goes in from above: what gives way leaves flat to both sides, never up over him
fn pressed(c: Canvas, layer: Canvas, look: Look, at: [2]f64, age: usize, bite: Bite) void {
    for ([_]f64{ -1, 1 }) |side| {
        const from = [2]f64{ at[0] + side * 7, at[1] };
        const aim: f64 = if (side < 0) 188 else -8;
        great_blade.rays(c, look, from, aim, age, if (bite.last) 5 else 3, bite.at + age);
        if (!bite.last or age > 3) continue;
        const run = float(age);
        const deg: f64 = if (side < 0) 180 else -3;
        const tail = kit.polar(from, deg, 1 + run * 3);
        const reach = (if (side < 0) @as(f64, 12) else 15) - run * 2;
        great_blade.splinter(layer, look, tail, deg, reach, @max(1.5, 6 - run * 0.8));
        kit.lay(c, layer, look.edge, ground);
    }
    kit.clods(c, at, age, bite.at, .{
        .n = if (bite.last) 6 else 2,
        .up = 3.4,
        .out = 2.6,
        .colors = &great_blade.shell,
        .rest = 9,
    });
}

const Seat = struct { x: f64, lift: f64 };

// a foe on the blade hangs where the blade is, a body's width off him
fn seat(cast: kit.Cast, act: great_blade.Act, press: Press, t: usize, level: usize) Seat {
    const lift = @round(lift_at(press, t));
    const hand = great_blade.hand(cast, act.pose, .{ .lift = lift });
    const tip = great_blade.point(level, hand, act.deg, act.grown);
    const p = kit.mix(hand, tip, 0.85);
    return .{ .x = @max(act.x() + 16, p[0]), .lift = std.math.clamp(ground - 7 - p[1], 0, 35) };
}

fn victim(
    c: Canvas,
    cast: kit.Cast,
    look: Look,
    t: usize,
    both: *const [2]Press,
    acts: []const great_blade.Act,
    level: usize,
) ![2]f64 {
    const index: usize = if (t < 50) 0 else 1;
    const press = both[index];
    const bites = press.bites;
    const last = bites[bites.len - 1].at;
    if (t < press.touch) {
        const thrown_in = index == 1 and level == 0;
        const from: f64 = if (thrown_in) 94 else 190;
        const come: f64 = if (index == 0) 0 else 1 - @min(1, float(t - 50) / 28);
        const x = home + (from - home) * come;
        try great_blade.foe(c, cast, look, t, x, .{
            .bites = bites,
            .walk = if (come > 0) t else null,
        });
        return .{ x, ground };
    }
    var at = seat(cast, acts[t], press, t, level);
    const peak: f64 = if (index == 0 or level == 0) 27 else 38;
    if (press.dive) |from| {
        const stabs = if (press.slam == null) bites else bites[0 .. bites.len - 2];
        if (since(t, from)) |age| {
            // it slides off the blade and is on its back before he falls
            const a = seat(cast, acts[press.top], press, press.top, level);
            const u = @min(1, float(age + 2) / 5);
            const hop: f64 = if (age == 4 or age == 5) 2 else 0;
            at = .{
                .x = a.x + (acts[press.land].x() - a.x) * u,
                .lift = a.lift * (1 - u * u) + hop,
            };
            if (since(t, from + 3)) |landed| great_blade.dust(c, at.x, landed, 12, 0.6, true);
            const again = t -% stabs[stabs.len - 1].at;
            if (t >= press.pull.? and again < 7) try great_blade.star(
                c,
                cast,
                look,
                .{ at.x, ground - 8 },
                again,
                .{ .bites = stabs, .peak = peak, .aim = -90 },
            );
        }
        const gone = since(t, press.pull.?) orelse {
            const age = since(t, from);
            try great_blade.foe(c, cast, look, t, at.x, .{
                .bites = stabs,
                .lift = at.lift,
                .sink = if (t >= press.land) 1 else 0,
                .turn = if (age) |now| ([5]f64{ 35, 80, 125, 160, 180 })[@min(4, now)] else 0,
                .peak = peak,
                .aim = -90,
            });
            return .{ at.x, ground - at.lift };
        };
        if (press.slam) |slam| return hammer(c, cast, look, t, acts, press, slam, level);
        // out with the blade, the shell opens along the cut
        const open = [2]f64{ at.x, ground - 6 };
        if (gone < 6) kit.glow(c, at.x, 20 - float(gone) * 3, look.ramp[1]);
        great_blade.wreck(c, .{ at.x, ground }, gone, 5);
        for ([_]f64{ -118, -62 }) |aim| great_blade.rays(c, look, open, aim, gone, 7, 9);
        return .{ at.x, ground };
    }
    if (since(t, last + 1)) |age| {
        // struck where it hung, before the blade flies up out of it
        const a = seat(cast, acts[last - 1], press, last - 1, level);
        const air: f64 = if (index == 0) 13 else 14;
        const now = @min(float(age + 1), air);
        // up and over, and down at the end of `air`
        const fall = 0.42;
        const up = (fall * air * air / 2 - a.lift) / air;
        const lift = @max(0, a.lift + up * now - fall * now * now / 2);
        const far: f64 = if (index == 0) 94 else 134;
        const x = a.x + (far - a.x) * now / air;
        if (float(age + 1) > air and index == 1) {
            great_blade.wreck(c, .{ x, ground }, age - 14, 6);
            return .{ x, ground };
        }
        if (float(age + 1) >= air) great_blade.dust(c, x, age - 12, 6, 0.8, true);
        try great_blade.foe(c, cast, look, t, x, .{
            .bites = bites,
            .lift = lift,
            .turn = if (now < air) now * 360 / air else 0,
            .peak = peak,
            .aim = -50,
        });
        return .{ a.x, ground - a.lift };
    }
    if (press.dive == null and t == last) at = seat(cast, acts[t - 1], press, t - 1, level);
    try great_blade.foe(c, cast, look, t, at.x, .{
        .bites = bites,
        .lift = at.lift,
        .peak = if (press.dive == null) peak else 0,
        .aim = -50,
    });
    return .{ at.x, ground - at.lift };
}

const next_foe = 128.0;
const heavy_foe = 155.0;

// the foe still on the blade: up over his head with it, kicking, and down on the next one
fn hammer(
    c: Canvas,
    cast: kit.Cast,
    look: Look,
    t: usize,
    acts: []const great_blade.Act,
    press: Press,
    slam: usize,
    level: usize,
) ![2]f64 {
    const act = acts[@min(t, slam)];
    const hand = great_blade.hand(cast, act.pose, .{ .lift = @round(lift_at(press, t)) });
    const at = kit.polar(hand, act.deg, great_blade.reach(level) * long * 0.8);
    if (since(t, slam + 2)) |age| {
        great_blade.wreck(c, .{ next_foe - 7, ground }, age, 5);
        return .{ at[0], ground };
    }
    const down = t >= slam;
    const x = if (down) next_foe - 8 else at[0];
    const y = if (down) ground - 13 else @min(at[1], ground - 7);
    const kicks: f64 = if (!down and t % 4 < 2) 1 else 0;
    try great_blade.foe(c, cast, look, t, x + kicks, .{
        .bites = press.bites,
        .lift = ground - 7 - y,
        .turn = if (down) 180 else 197,
    });
    return .{ x, y };
}

// the next in line: hammered with the first, and the heavy one behind it: the ring comes up through
// both its feet, tears its horn up and holds it there
fn others(
    c: Canvas,
    cast: kit.Cast,
    look: Look,
    t: usize,
    press: Press,
    level: usize,
) !void {
    if (level < 2 or t < 50) return;
    const walk = 70 * (1 - @min(1, float(t - 50) / 34));
    const slam = press.slam.?;
    const run_through = [_]Bite{.{ .at = slam + 2, .deg = 70, .last = true }};
    const flat = [_]Bite{.{ .at = slam, .deg = -20, .last = true }};
    const pins = since(t, run_through[0].at);
    try great_blade.foe(c, cast, look, t, heavy_foe + walk, .{
        .bites = &run_through,
        .heavy = true,
        .walk = if (walk > 0) t else null,
        .core = 11,
        .stance = if (pins) |now| .{
            .lean = 5 + @sin(float(now) * 1.1),
            .horn = 284 + 14 * @cos(float(now) * 0.9),
            .near = -7,
            .far = 7,
        } else null,
    });
    if (pins) |now| for ([_]f64{ -8, 7 }) |foot| {
        const tall = 15 * ([3]f64{ 0.7, 1.15, 1 })[@min(2, now)];
        great_blade.splinter(c, look, .{ heavy_foe + foot + 2, ground }, -104, tall, 5);
    };
    const age = since(t, slam);
    if (age) |now| for (0..5) |k| {
        // the blow runs on through the ground: teeth of light stand up one after another
        const born = now -% (k / 2 + 1);
        if (born > 6) continue;
        const x = next_foe + 9 + float(k) * 5;
        const tall = (9 + 5 * float(k % 2)) * ([7]f64{ 0.6, 1, 1, 0.9, 0.7, 0.45, 0.2 })[born];
        great_blade.splinter(c, look, .{ x, ground }, -74, tall, 4);
    };
    if ((age orelse 0) > 2) return great_blade.wreck(c, .{ next_foe + 3, ground }, age.? - 3, 9);
    try great_blade.foe(c, cast, look, t, next_foe + walk, .{
        .bites = &flat,
        .walk = if (walk > 0) t else null,
        .peak = 34,
        .aim = -60,
    });
}

// one shape with the blade: the way it has just come, its fat end on the blade itself
fn ribbon(
    layer: Canvas,
    look: Look,
    press: Press,
    act: great_blade.Act,
    hand: [2]f64,
    tip: [2]f64,
    t: usize,
) void {
    const far = std.math.hypot(tip[0] - hand[0], tip[1] - hand[1]);
    // up through the foe, over his head and round, up with the foe on it, down with it
    const Way = struct {
        at: usize,
        back: f64 = 0,
        // where it came from, while the blade goes on: the light stays in the air behind it
        from: ?f64 = null,
        thick: f64,
        life: usize = 4,
        old: usize = 0,
    };
    const ways = [_]Way{
        .{ .at = press.touch, .from = 100, .thick = press.big, .life = press.top - press.touch },
        .{
            .at = if (press.dive == null) press.top else 200,
            .back = 80,
            .thick = press.big,
            .old = 2,
        },
        .{ .at = press.dive orelse 200, .back = -55, .thick = 4, .life = 4, .old = 1 },
        .{ .at = press.pull orelse 200, .back = 62, .thick = 4, .life = 2 },
        .{ .at = press.slam orelse 200, .back = -130, .thick = press.big * 1.5, .life = 5 },
    };
    for (ways) |way| {
        const age = since(t, way.at) orelse continue;
        if (age >= way.life) continue;
        great_blade.crescent(layer, look, .{
            .at = hand,
            .rx = far,
            .ry = far,
            .from = way.from orelse act.deg + way.back,
            .to = act.deg,
            .thick = way.thick,
            .age = if (way.from == null) age + way.old else bitten(press.bites, t),
            .eat = (if (way.from == null) @as(f64, 0.95) else 0.4) * float(age) / float(way.life),
            .seed = way.at,
        });
    }
}
