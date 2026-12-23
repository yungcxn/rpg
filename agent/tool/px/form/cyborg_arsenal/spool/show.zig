//! one strip of the loose wheel as a list: what he does, where the wheel goes, what it does to whom

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const wheel_parts = @import("wheel_parts.zig");
const sawn_foe = @import("sawn_foe.zig");
const press_bite = @import("press_bite.zig");
const wheel_flecks = @import("wheel_flecks.zig");

const float = wheel_parts.float;
const ground = wheel_parts.ground;
const last = cyborg_ideas.frames;

/// what he does from frame `at` until the next act
pub const Act = struct {
    at: usize,
    move: []const u8 = "idle",
    frame: u8 = 0,
    go: f64 = 0,
    out: ?ease.Curve = null,
    hop: f64 = 0,
    // height won over the act, kept by the next one
    rise: f64 = 0,
    // his fist's place off the wheel's middle: the wheel carries him
    hang: ?[2]f64 = null,
    flip: bool = false,
    // px he goes up the screen
    up: f64 = 0,
    ghosts: bool = false,
    shiver: bool = false,
};

pub const Spot = union(enum) {
    // from his fist, x ahead of him
    hand: [2]f64,
    field: [2]f64,
    // on the ground, so far ahead of his fist
    roll: f64,
    // from the middle of a foe, at its feet
    foe: struct { usize, [2]f64 },
    // on the taut cable, so big a share of the way home from where the leg began
    home: f64,
};

pub const View = enum { away, held, ride, side, flat };

/// where the wheel goes from frame `at` until the next leg
pub const Leg = struct {
    at: usize,
    to: Spot = .{ .hand = .{ 5, 1 } },
    arc: [2]f64 = .{ 0, 0 },
    pull: enum { even, out, in } = .even,
    view: View = .side,
    heat: f64 = 0,
    fast: bool = true,
    sag: f64 = 0,
    cable: bool = true,
    print: bool = false,
    // white it leaves fire behind it
    burns: bool = false,
    // it takes the fire of its own track in again
    drinks: bool = false,
    // it runs before him: the way from the last leg's place is measured from him too
    tow: bool = false,
    // stands behind the foes
    far: bool = false,
    slope: f64 = 0,
};

pub const Hit = struct {
    at: usize,
    x: f64,
    y: f64 = 9,
    size: f64 = 12,
    lean: f64 = 1,
    // the rim's tangent, level is 0
    deg: f64 = -62,
    // px up the screen the struck foe stands
    deep: f64 = 0,
};
pub const Grind = struct {
    at: usize,
    end: usize,
    power: f64,
    aim: f64 = -150,
    off: [2]f64 = .{ 5, 3 },
};

pub const Scene = struct {
    level: usize,
    start: f64,
    acts: []const Act,
    legs: []const Leg,
    // the other half of the wheel
    twin: []const Leg = &.{.{ .at = 0, .view = .away }},
    foes: []const sawn_foe.Foe,
    hits: []const Hit = &.{},
    // the blows of the driven wheel, a stamp each
    bites: []const press_bite.Bite = &.{},
    grinds: []const Grind = &.{},
    // what a wheel on the ground throws back
    burns: []const Grind = &.{},
    under: ?*const fn (Frame) anyerror!void = null,
    over: ?*const fn (Frame) anyerror!void = null,
};

pub const Body = struct {
    pose: kit.Pose,
    stand: wheel_parts.Stand,
    ghosts: bool,
};

const grab_time = 5;

const most_foes = 3;
const unsawn: [most_foes][last]?sawn_foe.Saw = @splat(@splat(null));
// a foe stays bent this long after the rim has left it
const smarts = 5;

pub const Frame = struct {
    c: Canvas,
    layer: Canvas,
    cast: kit.Cast,
    show: Scene,
    bodies: *const [last]Body,
    saws: *const [most_foes][last]?sawn_foe.Saw = &unsawn,
    t: usize,

    pub fn hand(frame: Frame, t: usize) [2]f64 {
        const body = frame.bodies[t];
        return wheel_parts.hand_of(frame.cast, body.pose, body.stand);
    }

    fn leg_at(frame: Frame, time: f64) usize {
        var index: usize = 0;
        for (frame.show.legs, 0..) |leg, i| if (float(leg.at) <= time) {
            index = i;
        };
        return index;
    }

    fn target(frame: Frame, leg: Leg, time: f64) [2]f64 {
        const t: usize = @intFromFloat(std.math.clamp(time, 0, last - 1));
        switch (leg.to) {
            .hand => |off| {
                const fist = frame.hand(t);
                const side: f64 = if (frame.bodies[t].stand.flip) -1 else 1;
                return .{ fist[0] + off[0] * side, fist[1] + off[1] };
            },
            .roll => |ahead| {
                const stand = frame.bodies[t].stand;
                const side: f64 = if (stand.flip) -1 else 1;
                const teeth: f64 = if (frame.show.level == 2) 1 else 0;
                const y = wheel_parts.low + stand.depth - teeth;
                return .{ frame.hand(t)[0] + ahead * side, y };
            },
            .field => |at| return .{ at[0], ground - at[1] },
            .foe => |foe| {
                const at = sawn_foe.place(frame.show.foes[foe[0]], t);
                return .{ at[0] + foe[1][0], ground - at[1] - foe[1][1] };
            },
            .home => |share| {
                const from = frame.course(float(leg.at) - 0.01);
                return kit.mix(from, frame.hand(t), share);
            },
        }
    }

    pub fn end_of(frame: Frame, leg: Leg) usize {
        for (frame.show.legs) |other| if (other.at > leg.at) return other.at;
        return last;
    }

    /// the wheel's middle, between two frames too; its teeth stay in the picture
    pub fn wheel(frame: Frame, time: f64) [2]f64 {
        const at = frame.course(time);
        const level = frame.show.level;
        const floor: f64 = switch (frame.show.legs[frame.leg_at(time)].view) {
            .flat => 53,
            .away, .held, .ride, .side => ([3]f64{ 54, 52, 51 })[level],
        };
        return .{ at[0], @min(at[1], floor) };
    }

    fn course(frame: Frame, time: f64) [2]f64 {
        const index = frame.leg_at(time);
        const leg = frame.show.legs[index];
        const to = frame.target(leg, time);
        if (index == 0) return to;
        const whole = float(frame.end_of(leg) - leg.at);
        const span = if (leg.view == .held) @min(4, whole) else whole;
        const even = std.math.clamp((time - float(leg.at) + 1) / span, 0, 1);
        const u = switch (leg.pull) {
            .even => even,
            .out => ease.out(.cubic, even),
            .in => even * even,
        };
        if (leg.view == .held and even >= 1) return to;
        if (leg.tow) return kit.mix(frame.target(frame.show.legs[index - 1], time), to, u);
        const from = frame.course(float(leg.at) - 0.01);
        const via = [2]f64{
            (from[0] + to[0]) / 2 + leg.arc[0] * 2,
            (from[1] + to[1]) / 2 - leg.arc[1] * 2,
        };
        return kit.bend(from, via, to, u);
    }

    /// the rim lies on a foe that lives, and not behind it
    fn touches(frame: Frame, foe: sawn_foe.Foe) bool {
        const leg = frame.show.legs[frame.leg_at(float(frame.t))];
        if (leg.view == .away or leg.far) return false;
        if (foe.dies) |death| if (frame.t >= death.at) return false;
        // cold steel only knocks
        if (frame.heat(frame.t) < 0.2) return false;
        const hub = frame.wheel(float(frame.t));
        const low = leg.view == .flat;
        const teeth = 1.5 * float(frame.show.level);
        const reach: [2]f64 = if (low) .{ 8 + teeth, 5 } else .{ 7 + teeth, 7 + teeth };
        const at = sawn_foe.place(foe, frame.t);
        const size = foe.size();
        const x = std.math.clamp(hub[0], at[0] - size[0], at[0] + size[0]) - hub[0];
        const feet = ground - at[1];
        const y = std.math.clamp(hub[1], feet - size[1], feet) - hub[1];
        return std.math.hypot(x / reach[0], y / reach[1]) < 1;
    }

    fn deep_of(frame: Frame, leg: Leg, t: usize) f64 {
        return switch (leg.to) {
            .hand, .roll => -frame.bodies[t].stand.depth,
            .field => |at| if (at[1] > 14) at[1] - 6 else 0,
            .foe => |foe| frame.show.foes[foe[0]].deep,
            .home => ground - 9 - frame.wheel(float(t))[1],
        };
    }

    /// how far up the screen the grass under the wheel is
    fn deep(frame: Frame, time: f64) f64 {
        const index = frame.leg_at(time);
        const leg = frame.show.legs[index];
        const to = frame.deep_of(leg, frame.t);
        if (index == 0) return to;
        const u = (time - float(leg.at) + 1) / float(frame.end_of(leg) - leg.at);
        const from = frame.deep_of(frame.show.legs[index - 1], frame.t);
        return from + (to - from) * @min(1, u);
    }

    /// where the rim is in the foe as it bites
    pub fn meets(frame: Frame, bite: press_bite.Bite) [2]f64 {
        const hub = frame.wheel(float(bite.at));
        const at = sawn_foe.place(frame.show.foes[bite.foe], bite.at);
        const tall = frame.show.foes[bite.foe].size()[1];
        const between = (hub[0] + at[0]) / 2 + 2 * bite.lean;
        return .{ between, ground - at[1] - tall * 0.5 - 3 - bite.high };
    }

    pub fn heat(frame: Frame, t: usize) f64 {
        const index = frame.leg_at(float(t));
        const leg = frame.show.legs[index];
        if (index == 0) return leg.heat;
        const u = float(t - leg.at) / float(frame.end_of(leg) - leg.at);
        const before = frame.show.legs[index - 1].heat;
        return before + (leg.heat - before) * @min(1, u * 1.3);
    }
};

pub fn play(show: Scene, cast: kit.Cast, out: []Canvas) !void {
    const layer = try kit.fresh(cast);
    var bodies: [last]Body = undefined;
    plan(show, cast, layer, &bodies);
    var frame: Frame = .{
        .c = layer,
        .layer = layer,
        .cast = cast,
        .show = show,
        .bodies = &bodies,
        .t = 0,
    };
    var saws = unsawn;
    find_saws(frame, &saws);
    frame.saws = &saws;
    for (out, 0..) |c, t| {
        frame.c = c;
        frame.t = t;
        try draw(frame);
    }
}

/// a foe is in pain from the first frame a rim lies on it until the rim has left it
fn find_saws(start: Frame, saws: *[most_foes][last]?sawn_foe.Saw) void {
    for (start.show.foes, saws[0..start.show.foes.len]) |foe, *row| {
        var began: usize = 0;
        var felt: ?usize = null;
        for (row, 0..) |*saw, t| {
            var one = start;
            one.t = t;
            var other = one;
            other.show.legs = start.show.twin;
            const rubbed = one.touches(foe) or other.touches(foe);
            const smarting = if (felt) |then| t <= then + smarts else false;
            if (rubbed) {
                if (!smarting) began = t;
                felt = t;
            }
            if (rubbed or smarting) saw.* = .{ .age = t - began, .bites = rubbed };
        }
    }
}

fn plan(show: Scene, cast: kit.Cast, layer: Canvas, bodies: *[last]Body) void {
    var x = show.start;
    var lift: f64 = 0;
    var depth: f64 = 0;
    var up: f64 = 0;
    var slip: [2]f64 = undefined;
    for (show.acts, 0..) |act, index| {
        const end = if (index + 1 < show.acts.len) show.acts[index + 1].at else last;
        const span = float(end - act.at);
        for (act.at..end) |t| {
            const part = float(t - act.at + 1) / span;
            const eased = if (act.out) |curve| ease.out(curve, part) else part;
            var at = x + act.go * eased;
            // a fall gathers speed
            const climbed = if (act.rise < 0) part * part else eased;
            const hopped = act.hop * 4 * part * (1 - part);
            const settled = @min(1, float(t - act.at + 1) / 5);
            var stand: wheel_parts.Stand = .{
                .depth = @round(depth * (1 - settled)),
                .flip = act.flip,
                .lift = @round(@max(0, lift + act.rise * climbed) + hopped),
            };
            if (act.shiver) at += float(t % 2);
            const idle = std.mem.eql(u8, act.move, "idle");
            const breath: u8 = if (idle) @intCast(t / 12 % 2) else act.frame;
            const climbs = up + act.up * eased;
            stand.depth -= @round(climbs);
            stand.far = stand.far or climbs > 5;
            bodies[t] = .{ .stand = stand, .ghosts = act.ghosts, .pose = .{
                .move = act.move,
                .frame = breath,
                .x = @round(at),
                .key = index,
                .age = t - act.at,
            } };
            if (act.hang) |off| {
                const body = &bodies[t];
                body.pose.x = 0;
                body.stand.lift = 0;
                const fist = wheel_parts.hand_of(cast, body.pose, body.stand);
                const hub = (Frame{
                    .c = layer,
                    .layer = layer,
                    .cast = cast,
                    .show = show,
                    .bodies = bodies,
                    .t = t,
                }).wheel(float(t));
                at = hub[0] + off[0] - fist[0];
                var high = @max(0, fist[1] - hub[1] - off[1]);
                // he swings into the new hold, his arm is long for a moment
                if (t == act.at) slip = .{ x - at, lift - high };
                const left = 1 - ease.out(.cubic, @min(1, float(t - act.at + 1) / grab_time));
                at += slip[0] * left;
                high = @max(0, high + slip[1] * left);
                body.pose.x = @round(at);
                body.stand.lift = @round(high);
            }
            if (t + 1 == end) {
                x = at;
                lift = bodies[t].stand.lift;
                depth = bodies[t].stand.depth + @round(climbs);
                up = climbs;
            }
        }
    }
}

fn draw(frame: Frame) !void {
    const c = frame.c;
    const t = frame.t;
    const show = frame.show;
    const body = frame.bodies[t];
    const leg = show.legs[frame.leg_at(float(t))];
    const at = frame.wheel(float(t));
    const heat = frame.heat(t);
    prints(frame);
    if (show.under) |under| try under(frame);
    if (leg.view != .away and heat > 1.5) {
        wheel_parts.glow(c, at[0], ground - frame.deep(float(t)), 6 + heat * 5);
    }
    const wheel_behind = leg.far;
    const he_behind = body.stand.far;
    for (show.burns) |burn| plume(frame, burn);
    afterimages(frame);
    if (he_behind) him(frame);
    var other = frame;
    other.show.legs = show.twin;
    const twin = show.twin[other.leg_at(float(t))];
    if (wheel_behind) roll(frame, leg, at, heat);
    if (twin.view != .away and twin.far) roll(other, twin, other.wheel(float(t)), other.heat(t));
    for (show.foes, 0..) |foe, k| {
        var stamped = press_bite.on(show.bites, k, t, show.level);
        if (stamped) |*blow| blow.heavy = foe.heavy;
        if (stamped) |blow| press_bite.behind(c, blow, frame.meets(blow.bite));
        try sawn_foe.show(c, frame.layer, frame.cast, foe, t, frame.saws[k][t], stamped);
    }
    // a long cut would hide him
    strikes(frame, .wide);
    if (!he_behind) him(frame);
    strikes(frame, .narrow);
    if (twin.view != .away and !twin.far) roll(other, twin, other.wheel(float(t)), other.heat(t));
    if (!wheel_behind) roll(frame, leg, at, heat);
    for (show.grinds, 0..) |saw, k| {
        for (0..12) |back| {
            const born = t -| back;
            if (born < saw.at or born >= saw.end or back > t or (born + k) % 2 == 1) continue;
            const hub = frame.wheel(float(born));
            const spot = [2]f64{ hub[0] + saw.off[0], hub[1] + saw.off[1] };
            wheel_flecks.throw(c, spot, back, born, .{
                .level = show.level,
                .n = if (show.level == 1) 1 else 2,
                .aim = saw.aim,
                .fan = 26,
                .speed = 3.4 + saw.power,
            });
        }
        if (t >= saw.at and t < saw.end) {
            const spot = [2]f64{ at[0] + saw.off[0], at[1] + saw.off[1] };
            wheel_parts.grind(c, spot, t, saw.power, saw.aim, show.level);
        }
    }
    first_sparks(frame);
    for (show.bites) |bite| {
        const age = kit.since(t, bite.at) orelse continue;
        if (age < 40) press_bite.front(c, bite, frame.meets(bite), age, show.level);
    }
    if (show.over) |over| try over(frame);
}

/// where the rim meets a foe and no longer bite is told yet
fn first_sparks(frame: Frame) void {
    const t = frame.t;
    for (frame.show.grinds) |saw| if (t >= saw.at and t < saw.end) return;
    var other = frame;
    other.show.legs = frame.show.twin;
    for (frame.show.foes) |foe| for ([2]Frame{ frame, other }) |half| {
        if (!half.touches(foe)) continue;
        const hub = half.wheel(float(t));
        const side: f64 = if (sawn_foe.place(foe, t)[0] > hub[0]) 1 else -1;
        const spot = [2]f64{ hub[0] + 5 * side, hub[1] - 6 };
        wheel_parts.grind(frame.c, spot, t, 1, -90 - 40 * side, frame.show.level);
    };
}

/// the rooster tail: turf, sparks and dust, higher with the power
fn plume(frame: Frame, burn: Grind) void {
    const t = frame.t;
    for (0..20) |back| {
        const born = t -| back;
        if (born < burn.at or born >= burn.end or back > t) continue;
        const stand = frame.bodies[born].stand;
        const side: f64 = if (stand.flip) -1 else 1;
        const hub = frame.wheel(float(born));
        const foot = [2]f64{ hub[0] - side * 6, ground - 1 + stand.depth };
        const power = burn.power * @min(1, float(born + 3 - burn.at) / 10);
        if (born % 3 == 0) kit.clods(frame.c, foot, back, born, .{
            .n = 1,
            .up = 1.6 + 1.5 * power,
            .out = 0.5,
            .lean = -side * (0.8 + 0.8 * power),
            .colors = &.{ .rust, .wine },
            .rest = 3,
            .grass = true,
        });
        wheel_flecks.throw(frame.c, foot, back, born, .{
            .level = frame.show.level,
            .n = 1 + @as(usize, @intFromFloat(power)),
            .aim = if (side > 0) -160 else -20,
            .fan = 13,
            .speed = 2.5 + 2.5 * power,
        });
        const drift = foot[0] - side * (4 + float(back) * 1.3);
        if (born % 6 == 0) kit.puff(frame.c, drift, foot[1] - 1, 2 + power, back, 12, born);
    }
}

fn strikes(frame: Frame, kind: enum { narrow, wide }) void {
    for (frame.show.hits, 0..) |hit, k| {
        if ((hit.size >= 14) == (kind == .wide)) strike(frame, hit, k);
    }
}

fn strike(frame: Frame, hit: Hit, k: usize) void {
    const age = kit.since(frame.t, hit.at) orelse return;
    if (age > 40) return;
    const c = frame.c;
    const spot = [2]f64{ hit.x, ground - hit.y };
    if (hit.size >= 14) {
        const floor = ground - hit.deep;
        wheel_parts.dust(c, hit.x - 4 * hit.lean, floor, age, k * 5, 3, -hit.lean);
    }
    const deg = if (hit.lean < 0) -hit.deg else hit.deg;
    wheel_parts.sawcut(c, frame.layer, spot, age, .{
        .size = hit.size,
        .deg = deg,
        .level = frame.show.level,
        .seed = k * 3 + 1,
    });
    // off both ends of the cut, the way the rim turns
    const aim = if (deg > 0 or (deg == 0 and hit.lean < 0)) deg + 180 else deg;
    const ends = kit.polar(spot, aim, hit.size * 0.7);
    wheel_flecks.throw(c, ends, age, k * 17, .{
        .level = frame.show.level,
        .n = @intFromFloat(hit.size / 3),
        .aim = aim,
        .fan = 13,
        .speed = hit.size / 2.6,
    });
    kit.clods(c, spot, age, k * 13 + 2, .{
        .n = @intFromFloat(1 + hit.size / 7),
        .up = 1.6 + hit.size / 14,
        .lean = hit.lean * 0.8,
        .colors = &.{ .orange, .rust, .navy },
    });
    if (frame.show.level > 0) return;
    const count: usize = @intFromFloat(hit.size / 6);
    wheel_parts.shavings(c, spot, age, k * 11, count, hit.lean * 1.5);
}

fn afterimages(frame: Frame) void {
    const t = frame.t;
    const body = frame.bodies[t];
    if (!body.ghosts) return;
    for ([2]wheel_parts.Color{ .navy, .blue }, 0..) |tone, k| {
        const old = frame.bodies[t -| (2 - k) * 3];
        const across = @abs(old.pose.x - body.pose.x);
        const off = across + @abs(old.stand.depth - body.stand.depth) +
            @abs(old.stand.lift - body.stand.lift);
        if (off < 4 or !old.ghosts) continue;
        wheel_parts.ghost(frame.c, frame.cast, old.pose, old.stand, tone);
    }
}

fn him(frame: Frame) void {
    const body = frame.bodies[frame.t];
    wheel_parts.figure(frame.c, frame.cast, body.pose, body.stand);
}

fn roll(frame: Frame, leg: Leg, at: [2]f64, heat: f64) void {
    const c = frame.c;
    const layer = frame.layer;
    const t = frame.t;
    const hand = frame.hand(t);
    if (leg.view == .away) return;
    const before = frame.wheel(float(t) - 1);
    const moved = std.math.hypot(before[0] - at[0], before[1] - at[1]);
    if (leg.view != .held or moved > 6) {
        var path: [36][2]f64 = undefined;
        var count: usize = 0;
        for (&path, 0..) |*spot, i| {
            const time = float(t) - float(i) * 0.16;
            if (time < float(frame.show.legs[1].at)) break;
            spot.* = frame.wheel(time);
            // he is right behind it
            if (leg.tow and spot[0] < hand[0] + 3) break;
            const gap = path[i -| 1];
            if (std.math.hypot(spot[0] - gap[0], spot[1] - gap[1]) > 7) break;
            count = i + 1;
        }
        if (moved > 3.4) {
            const thick: f64 = switch (leg.view) {
                .side, .held, .ride, .away => 7,
                .flat => 5,
            };
            const tones = wheel_parts.ribbon_of(heat, frame.show.level);
            const accent = wheel_parts.accents[frame.show.level];
            wheel_parts.ribbon(layer, path[0..count], thick, tones);
            kit.lay(c, layer, if (heat < 1) .navy else accent[3], ground + 2);
        }
        const loose = leg.view != .held and leg.view != .ride;
        if (leg.cable and loose) wheel_parts.cable(c, hand, at, leg.sag, t);
    }
    if (leg.cable) wheel_parts.fork(layer, hand, at, false);
    const grip = leg.view == .held or leg.view == .ride;
    if (grip) kit.lay(c, layer, .ink, 63);
    var look: wheel_parts.Look = switch (leg.view) {
        .flat => wheel_parts.flat,
        .away, .held, .ride, .side => .{},
    };
    look.level = frame.show.level;
    look.heat = heat;
    look.fast = leg.fast;
    look.slope = leg.slope;
    const flip = frame.bodies[t].stand.flip;
    look.back = if (grip) flip else at[0] < before[0] - 0.5;
    if (leg.view == .side and at[0] < hand[0]) look.wall = .{ 2, 0 };
    if (flip and grip) look.wall = .{ 2, 0 };
    wheel_parts.wheel(layer, at, t, look);
    if (grip) wheel_parts.fork(layer, hand, at, true);
    wheel_parts.edge(c, layer);
}

/// the rut of every leg that ran on the ground
fn prints(frame: Frame) void {
    for (frame.show.legs) |leg| {
        if (!leg.print or leg.at > frame.t) continue;
        const end = @min(frame.t, frame.end_of(leg) - 1);
        var t = end;
        while (t > leg.at) : (t -= 1) {
            const a = print_at(frame, t);
            const b = print_at(frame, t - 1);
            const steps = @max(1, @max(@abs(a[0] - b[0]), @abs(a[1] - b[1])));
            var step: f64 = 0;
            while (step < steps) : (step += 1) {
                const at = kit.mix(a, b, step / steps);
                wheel_parts.print(frame.c, @round(at[0]), @round(at[1]), float(frame.t - t), 46);
            }
        }
    }
}

fn print_at(frame: Frame, t: usize) [2]f64 {
    const at = frame.wheel(float(t));
    const leg = frame.show.legs[frame.leg_at(float(t))];
    const rolls = ground + 1 + at[1] - wheel_parts.low;
    return .{ at[0], if (leg.to == .roll) rolls else @max(ground + 1, @min(rolls, 61)) };
}
