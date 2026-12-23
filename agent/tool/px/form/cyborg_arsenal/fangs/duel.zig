//! a fang strip's stage: the fangs in his hands, the smears, foes that are struck and cut in two

const std = @import("std");
const art = @import("art");
const Canvas = @import("../../Canvas.zig");
const Rig = @import("../../Rig.zig");
const form_fx = @import("../../fx.zig");
const twin_grip = @import("twin_grip.zig");

pub const Color = twin_grip.Color;
pub const Key = twin_grip.Key;
pub const Pose = twin_grip.Pose;
pub const Cast = twin_grip.Cast;
pub const float = twin_grip.float;
pub const since = twin_grip.since;
pub const ground = twin_grip.ground;

/// the weapon stays pink and violet; a level adds an accent in edge, trail and what flies off
pub const Look = struct {
    // a smear from its edge in and from its head to its tail
    bands: []const Color,
    dying: []const Color,
    lens: []const Color = &.{ .purple, .pink, .snow },
    embers: []const Color,
    shape: twin_grip.Shape,
    // the fang's outer edge and its barbs
    edge: ?Color = null,
    barbs: usize = 0,
};
pub const looks = [3]Look{
    .{
        .bands = &.{ .snow, .snow, .pink, .pink, .purple },
        .dying = &.{ .pink, .purple, .purple },
        .embers = &.{ .snow, .pink, .pink, .purple },
        .shape = .sliver,
    },
    .{
        .bands = &.{ .sky, .snow, .pink, .purple, .blue },
        .dying = &.{ .sky, .blue, .blue },
        .embers = &.{ .snow, .sky, .sky, .blue },
        .shape = .sickle,
        .edge = .sky,
        .barbs = 1,
    },
    .{
        .bands = &.{ .sand, .snow, .pink, .pink, .purple },
        .dying = &.{ .sand, .pink, .purple },
        .embers = &.{ .snow, .sand, .sand, .orange, .rust },
        .shape = .tooth,
        .edge = .sand,
        .barbs = 2,
    },
};
const shell = [_]Color{ .orange, .orange, .rust, .navy };

pub const Hit = struct {
    at: usize,
    push: f64 = 3,
    hop: f64 = 0,
    quarters: f64 = 0,
    time: f64 = 7,
    // the cut's angle, and how strong it is: 1 a touch, 2 a cut, 3 the last
    deg: f64 = -30,
    big: f64 = 1,
    // no white frame: one of many small ones
    quiet: bool = false,
};
pub const Held = struct {
    x: f64,
    y: f64 = ground,
    lift: f64 = 0,
    // quarter turns with the clock, any part of one
    quarters: f64 = 0,
    // still on its legs
    runs: bool = false,
};
pub const Foe = struct {
    x: f64,
    y: f64 = ground,
    heavy: bool = false,
    // looks away from the start, to the right
    right: bool = false,
    hits: []const Hit = &.{},
    // cut in two on this frame, along this angle
    dies: usize = twin_grip.never,
    split: f64 = -20,
    // dead of the fall, not cut: it bounces, lies on its back and crumbles in one piece
    whole: bool = false,
    held: ?*const fn (t: usize) ?Held = null,
    // marked from this frame on: a lit line along the cut it will fall apart on
    scar: usize = twin_grip.never,
    // cut lengthwise: how far each half is pushed into the field, up from him or down
    lanes: [2]f64 = .{ 0, 0 },
    // a big one looks the other way from this frame to that one
    turned: [2]usize = .{ 0, 0 },
    // how far the upper half is thrown, and how much over a plain fall; it never comes down on the
    // lower one
    fling: [2]f64 = .{ 0, 0 },
    // the lower half's own way, else it drops where it stood
    fling_low: ?[2]f64 = null,
    // how many frames its pieces lie
    lies: f64 = 14,
};
pub const Cut = struct {
    at: usize,
    dx: f64 = 8,
    dy: f64 = -10,
    rx: f64 = 25,
    ry: f64 = 11,
    tilt: f64 = -8,
    a0: f64 = 205,
    a1: f64 = -15,
    thick: f64 = 18,
    split: bool = false,
};
pub const Act = struct {
    level: usize,
    x: f64 = 24,
    keys: []const Key,
    lit: usize = 7,
    out: usize,
    foes: []const Foe,
    cuts: []const Cut = &.{},
    ghosts: bool = true,
    // drawn before everybody, before him, last
    behind: ?*const fn (View) void = null,
    under: ?*const fn (View) void = null,
    over: ?*const fn (View) void = null,
    paint: ?*const fn (*[132]Pose) void = null,
};
pub const View = struct {
    c: Canvas,
    cast: Cast,
    t: usize,
    pose: Pose,
    poses: *const [132]Pose,
    act: Act,

    pub fn look(v: View) Look {
        return looks[v.act.level - 1];
    }

    pub fn heart(v: View) [2]f64 {
        return .{ v.pose.x, v.pose.y - v.pose.lift - 9 };
    }
};

pub fn play(cast: Cast, out: []Canvas, act: Act) void {
    var poses = twin_grip.plan(.{ act.x, ground }, 0, act.keys);
    if (act.paint) |paint| paint(&poses);
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const view: View = .{
            .c = c,
            .cast = cast,
            .t = t,
            .pose = pose,
            .poses = &poses,
            .act = act,
        };
        const look = view.look();
        const lit = twin_grip.lit(t, act.lit, act.out);
        if (lit.grown > 0) twin_grip.glow(c, pose.x, pose.y, 14);
        if (act.behind) |behind| behind(view);
        for (act.foes) |foe| if (foe_y(foe, t) <= pose.y) draw_foe(view, foe);
        if (act.under) |under| under(view);
        for (act.cuts) |cut| smear(c, poses[cut.at], cut, t, .back, look);
        for (act.foes, 0..) |foe, k| if (foe_y(foe, t) < pose.y) struck(view, foe, k);
        if (act.ghosts) rush(c, cast, &poses, t);
        fangs(c, cast, pose, lit, .back, look);
        twin_grip.body(c, cast, pose, null);
        fangs(c, cast, pose, lit, .front, look);
        for (act.foes) |foe| if (foe_y(foe, t) > pose.y) draw_foe(view, foe);
        for (act.cuts) |cut| smear(c, poses[cut.at], cut, t, .front, look);
        for (act.foes, 0..) |foe, k| if (foe_y(foe, t) >= pose.y) struck(view, foe, k);
        if (act.over) |over| over(view);
    }
}

fn foe_y(foe: Foe, t: usize) f64 {
    if (since(t, foe.dies)) |age| if (age >= 2) return ground;
    if (foe.held) |held| if (held(t)) |at| return at.y;
    return foe.y;
}

// two dithered copies behind him where he is fast
fn rush(c: Canvas, cast: Cast, poses: *const [132]Pose, t: usize) void {
    for ([_]Color{ .purple, .navy }, 1..) |color, back| {
        const old = poses[t -| back * 2];
        const apart = std.math.hypot(poses[t].x - old.x, poses[t].lift - old.lift);
        if (apart < 5 * float(back)) continue;
        twin_grip.ghost(c, cast, old, color, 0.6 - 0.15 * float(back));
    }
}

// `behind`: the frames whose fangs lie behind him
const Angles = struct { move: []const u8, at: []const [2]f64, behind: []const u8 = &.{} };
const table = [_]Angles{
    .{ .move = "fg_set", .at = &.{
        .{ -38, 168 }, .{ -30, 174 }, .{ -150, 165 }, .{ -150, 10 }, .{ -5, 172 }, .{ -28, 158 },
        .{ 20, 160 },
    } },
    .{ .move = "fg_turn", .at = &.{
        .{ -160, 150 }, .{ -12, 192 }, .{ -12, 192 }, .{ -12, 192 }, .{ -12, 192 },
    } },
    .{ .move = "fg_hunt", .behind = &.{ 0, 1, 2, 3, 4, 5 }, .at = &.{
        .{ 118, 108 }, .{ 170, 158 }, .{ 184, 174 }, .{ 158, 112 }, .{ 184, 108 }, .{ 0, 172 },
    } },
    .{ .move = "fg_bite", .at = &.{
        .{ -62, 48 },  .{ 24, -26 }, .{ 0, 180 }, .{ -30, 184 }, .{ 14, -10 }, .{ 194, 14 },
        .{ 150, -10 },
    } },
    .{ .move = "fg_cord", .at = &.{
        .{ 150, 200 }, .{ -30, 30 }, .{ -64, 40 },   .{ 190, 160 }, .{ -90, 150 }, .{ -20, 172 },
        .{ 74, 190 },  .{ -47, 35 }, .{ -140, 110 },
    } },
    // the machine hand is on the fang that sticks
    .{ .move = "fg_reach", .at = &@as([8][2]f64, @splat(.{ 0, 160 })) },
    .{ .move = "fg_run", .at = &@as([8][2]f64, @splat(.{ 165, 192 })) },
    .{ .move = "fg_fly", .behind = &.{ 0, 1, 2, 3 }, .at = &.{
        .{ 196, 190 }, .{ 202, 188 }, .{ 190, 196 }, .{ 188, 202 },
    } },
};

fn fangs(
    c: Canvas,
    cast: Cast,
    pose: Pose,
    lit: twin_grip.Lit,
    side: twin_grip.Side,
    look: Look,
) void {
    if (lit.grown <= 0) return;
    if (twin_grip.view_of(pose.move)) |view| return held_out(c, cast, pose, lit, view, side, look);
    const row = for (table) |row| {
        if (twin_grip.is(row.move, pose.move)) break row;
    } else return;
    const behind = std.mem.findScalar(u8, row.behind, pose.frame) != null;
    if (behind != (side == .back)) return;
    const set = row.at[pose.frame];
    for ([2][]const u8{ "hand_l", "fist" }, [2]usize{ 1, 0 }) |name, arm| {
        if (pose.bare == .both) break;
        if (pose.bare == .left and arm == 1 or pose.bare == .right and arm == 0) continue;
        const deg = if (pose.flip) 180 - set[arm] else set[arm];
        var hook: f64 = if (arm == 1) -1 else 1;
        if (pose.flip) hook = -hook;
        fang(c, twin_grip.hand(cast, pose, name), deg, lit.grown, hook, lit.hot, look);
    }
}

// a turn: each fang points away from him, the far one behind his back
fn held_out(
    c: Canvas,
    cast: Cast,
    pose: Pose,
    lit: twin_grip.Lit,
    view: usize,
    side: twin_grip.Side,
    look: Look,
) void {
    for ([2][]const u8{ "hand_l", "fist" }, [2]f64{ -90, 90 }) |name, arm| {
        if (pose.bare == .both) break;
        const a = (arm - 45 * float(view)) * std.math.pi / 180.0;
        if ((@sin(a) > -0.1) != (side == .front)) continue;
        const flat = 0.5 * @sin(a);
        const deg = std.math.atan2(flat, @cos(a)) * 180 / std.math.pi;
        const seen = @max(0.72, std.math.hypot(@cos(a), flat));
        fang(c, twin_grip.hand(cast, pose, name), deg, lit.grown * seen, 1, lit.hot, look);
    }
}

/// a hooked tooth of light in a dark grip with a brass guard
pub fn fang(
    c: Canvas,
    from: [2]f64,
    deg: f64,
    grown: f64,
    hook: f64,
    hot: bool,
    look: Look,
) void {
    if (grown < 0.1) return;
    const root = twin_grip.tip(from, deg, 1);
    twin_grip.blade(c, root, deg, .{
        .len = 13 * grown,
        .half = &.{ 1.6, 2.5, 2.4, 1.7, 0.5 },
        .bow = 2.2 * hook,
        .ramp = if (hot) &.{ .pink, .snow } else look.lens,
    });
    if (look.edge) |edge| if (grown > 0.6) {
        for (0..look.barbs) |k| {
            const at = twin_grip.tip(root, deg, (8.5 - 3 * float(k)) * grown);
            const out = twin_grip.tip(at, deg + 90 * hook, 2.5);
            twin_grip.blade(c, out, deg + 140 * hook, .{
                .len = 4,
                .half = &.{ 1, 0.5 },
                .ramp = &.{edge},
            });
        }
        const near = twin_grip.tip(twin_grip.tip(root, deg, 8.5 * grown), deg + 90 * hook, 3.4);
        const end = twin_grip.tip(root, deg, 13 * grown);
        c.line(near[0], near[1], end[0], end[1], &.{edge});
    };
    const back = twin_grip.tip(from, deg, -2.6);
    c.line(back[0], back[1], root[0], root[1], &.{ .ink, .navy });
    for ([2]f64{ -90, 90 }) |way| {
        const guard = twin_grip.tip(root, deg + way, 1.6);
        c.put(guard[0], guard[1], .sand);
    }
}

pub const eaten = [_]f64{ 0, 0, 0, 0.22, 0.45, 0.66, 0.84 };
fn smear(c: Canvas, from: Pose, cut: Cut, t: usize, side: twin_grip.Side, look: Look) void {
    const age = since(t, cut.at) orelse return;
    if (age >= eaten.len) return;
    const way: f64 = if (from.flip) -1 else 1;
    const flat = cut.ry < cut.rx * 0.6;
    if (!flat and side == .back) return;
    twin_grip.sweep(c, .{
        .at = .{ from.x + cut.dx * way, from.y - from.lift + cut.dy },
        .rx = cut.rx,
        .ry = cut.ry,
        .tilt = cut.tilt * way,
        .a0 = if (way > 0) cut.a0 else 180 - cut.a0,
        .a1 = if (way > 0) cut.a1 else 180 - cut.a1,
        .thick = cut.thick * (1 - 0.09 * float(age)),
        .split = cut.split,
        .eat = eaten[age],
        .bands = if (age < 3) look.bands else look.dying,
        .side = if (flat) side else .all,
        .seed = cut.at,
    });
}

pub const Spin = struct {
    r: f64 = 22,
    // 1 a lone crescent, 2 a pair, 3 closed to a saw
    speed: usize = 2,
    tilt: f64 = 0,
    spin: f64,
    eat: f64 = 0,
    flat: f64 = 0.4,
    // half as thick and toothless: he and the foe are seen through it
    thin: bool = false,
};

pub fn whirl(c: Canvas, at: [2]f64, s: Spin, side: twin_grip.Side, look: Look) void {
    const arms: usize = if (s.speed == 1) 1 else 2;
    for (0..arms) |k| {
        // against the clock, as he turns
        const a = 180 * float(k) - s.spin;
        twin_grip.sweep(c, .{
            .at = at,
            .rx = s.r,
            .ry = s.r * s.flat,
            .tilt = s.tilt,
            .a0 = a + ([_]f64{ 150, 150, 165, 178 })[s.speed],
            .a1 = a,
            .thick = ([_]f64{ 11, 11, 12, 9 })[s.speed] * (if (s.thin) @as(f64, 0.55) else 1),
            .eat = s.eat,
            .bands = look.bands,
            .side = side,
            .seed = k,
        });
        if (s.speed < 3 or s.thin) continue;
        // teeth thrown back off the closed ring
        for (0..3) |n| {
            const turn = (a + 30 + 48 * float(n)) * std.math.pi / 180.0;
            if ((@sin(turn) >= 0) != (side == .front)) continue;
            const root: [2]f64 = .{ @cos(turn) * s.r, @sin(turn) * s.r * s.flat };
            const lean = std.math.atan2(root[1] * 1.6, root[0]) * 180 / std.math.pi + 38;
            twin_grip.blade(c, .{ at[0] + root[0], at[1] + root[1] }, lean, .{
                .len = 9 - float(n) * 1.6,
                .half = &.{ 2.6, 1.6, 0.5 },
                .ramp = &.{ look.bands[0], .snow },
            });
        }
    }
}

/// a straight cut left in the air on his way, eaten from where he came
pub fn streak(c: Canvas, from: [2]f64, to: [2]f64, age: usize, wide: f64, look: Look) void {
    if (age >= eaten.len) return;
    const long = std.math.hypot(to[0] - from[0], to[1] - from[1]);
    const deg = std.math.atan2(to[1] - from[1], to[0] - from[0]) * 180 / std.math.pi;
    const w = wide * (1 - 0.12 * float(age));
    // never longer than 62 px: a long way is a light that runs along it
    const head = if (long > 62) @min(long, long * 0.62 + long * 0.38 * float(age)) else long;
    const tail = @max(head - 62, long * eaten[age]);
    if (head - tail < 2) return;
    twin_grip.blade(c, twin_grip.tip(from, deg, tail), deg, .{
        .len = head - tail,
        .half = &.{ 0.5, w * 0.35, w * 0.7, w, 0.5 },
        .ramp = if (age < 3) look.lens else &.{ .purple, .pink },
    });
}

/// the wound: a lens across the foe with a dark rim, then its ends draw in
pub fn wound(c: Canvas, at: [2]f64, age: usize, deg: f64, size: f64, look: Look) void {
    if (age > 6) return;
    const half = size * ([_]f64{ 1, 1.15, 1.15, 0.95, 0.75, 0.5, 0.3 })[age];
    const w = size * ([_]f64{ 0.2, 0.18, 0.15, 0.12, 0.1, 0.07, 0.05 })[age];
    twin_grip.blade(c, twin_grip.tip(at, deg + 180, half), deg, .{
        .len = half * 2,
        .half = &.{ 0.5, w * 0.7, w, w * 0.6, 0.5 },
        .bow = size * 0.1,
        .ramp = if (age < 3) look.lens else &.{ .purple, .pink },
    });
}

/// where a foe is on a frame: x, lift, quarter, hurt
const State = struct {
    x: f64,
    y: f64,
    lift: f64,
    // quarter turns with the clock
    quarters: f64,
    flash: bool,
    hurt: ?usize,
    runs: bool = false,
};
pub fn state(foe: Foe, t: usize) State {
    var s: State = .{
        .x = foe.x,
        .y = foe.y,
        .lift = 0,
        .quarters = 0,
        .flash = false,
        .hurt = null,
    };
    for (foe.hits) |hit| if (since(t, hit.at)) |age| {
        const part = @min(1, float(age + 1) / hit.time);
        s.x += hit.push * (1 - std.math.pow(f64, 1 - part, 3));
        s.lift += 4 * hit.hop * part * (1 - part);
        if (hit.quarters != 0) s.quarters = hit.quarters * part;
        s.flash = s.flash or age < 1 and !hit.quiet;
        if (age == 1 and hit.hop == 0) s.x += 1;
        if (age < 9 or part < 1) s.hurt = @min(2, age / 3);
    };
    if (foe.held) |held| if (held(t)) |at| {
        s.x = at.x;
        s.y = at.y;
        s.lift = at.lift;
        s.quarters = at.quarters;
        s.runs = at.runs;
        s.hurt = if (at.runs) null else s.hurt orelse 1;
    };
    return s;
}

pub fn middle(foe: Foe, t: usize) [2]f64 {
    const s = state(foe, t);
    return .{ @round(s.x), s.y - s.lift - 8 };
}

const banger: Rig.Spec = .{ .frame_w = 64, .center = 32, .ground = 30, .mark_dx = 0, .mark_dy = 0 };

fn draw_foe(v: View, foe: Foe) void {
    const c = v.c;
    const cast = v.cast;
    const t = v.t;
    const s = state(foe, t);
    if (since(t, foe.dies)) |age| if (age >= 2) return halves(c, cast, foe, age - 2);
    form_fx.shade(c, s.x, s.y + 1, if (foe.heavy) 9 else @max(3, 7 - s.lift / 6));
    const turn = stepped(s.quarters * 90);
    const curled = foe.whole and turn != 0;
    const hurt = s.hurt != null or curled;
    const upright = if (s.runs) cast.crab_walk else cast.crab_idle;
    const small = if (hurt) cast.crab_hurt else upright;
    const rig = if (foe.heavy)
        cast.env.rig(if (hurt) "banger_hurt" else "banger_walk", banger) catch return
    else
        small;
    const steps = if (s.runs) t % rig.frames.len else (t / 6) % 2;
    const calm = if (foe.heavy) 0 else steps;
    const about = t >= foe.turned[0] and t < foe.turned[1];
    const struck_frame = @min(s.hurt orelse calm, rig.frames.len - 1);
    const frame = if (curled) shown(foe) else struck_frame;
    if (turn == 0) {
        twin_grip.put(c, rig, frame, s.x, s.y - s.lift, .{
            .flip = about == foe.right,
            .solid = if (s.flash) .snow else null,
        });
    } else for (0..2 * reach + 1) |row| for (0..2 * reach + 1) |col| {
        const dx = float(col) - reach;
        const dy = float(row) - reach;
        const index = tumbled(rig, frame, turn, dx, dy);
        const y = @round(s.y - s.lift) - hub + dy;
        if (index == 0 or y > s.y + 2) continue;
        const white = s.flash and index != @backingInt(Color.ink);
        c.put_raw(@round(s.x) + dx, y, if (white) @backingInt(Color.snow) else index);
    };
    const lit = since(t, foe.scar) orelse return;
    const at: [2]f64 = .{ s.x, s.y - s.lift - 8 };
    const long = 11 + float(lit % 6) * 0.4;
    twin_grip.blade(c, twin_grip.tip(at, foe.split + 180, long), foe.split, .{
        .len = 2 * long,
        .half = &.{ 0.5, 1.1, 0.5 },
        .ramp = if (lit % 6 < 3) &.{ .pink, .snow } else &.{.pink},
    });
}

const Flight = struct { go: [2]f64, down: f64, rest: f64 };

/// thrown `rise` px up from `high` px over the ground, one low bounce, then it lies
fn thrown(way: f64, rise: f64, high: f64, age: f64) Flight {
    const fall = 0.95;
    const up = @sqrt(2 * fall * @max(0.5, rise));
    const hits = @sqrt(up * up + 2 * fall * @max(-0.4 * rise, high));
    const land = (up + hits) / fall;
    const back = 0.36 * hits;
    const rest = land + 2 * back / fall;
    const part = @min(1, age / rest);
    const go = way * (1 - std.math.pow(f64, 1 - part, 1.5));
    if (age < land) return .{
        .go = .{ go, fall * age * age / 2 - up * age },
        .down = land,
        .rest = rest,
    };
    const since_land = @min(age - land, rest - land);
    return .{
        .go = .{ go, high - back * since_land + fall * since_land * since_land / 2 },
        .down = land,
        .rest = rest,
    };
}

// the middle of a crab's shell over its feet, and how far from there its px lie
const hub = 7;
const reach = 20;

// a sixteenth of a turn is the smallest step the drawn px carry
fn stepped(deg: f64) f64 {
    return @round(deg / 22.5) * 22.5;
}

fn rotated(at: [2]f64, deg: f64) [2]f64 {
    const cos = @cos(deg * std.math.pi / 180.0);
    const sin = @sin(deg * std.math.pi / 180.0);
    return .{ at[0] * cos - at[1] * sin, at[0] * sin + at[1] * cos };
}

/// the px `dx`, `dy` from the middle of a crab that looks left, turned by `deg`; 0 beside it
fn tumbled(rig: Rig, frame: usize, deg: f64, dx: f64, dy: f64) u8 {
    const at = rotated(.{ dx, dy }, -deg);
    const rows = rig.frames[frame];
    const x = rig.spec.center - at[0];
    const y = rig.spec.ground - hub + at[1];
    const col = @round(x);
    const row = @round(y);
    const here = drawn(rows, col, row);
    if (@abs(x - col) + @abs(y - row) < 0.5) return here;
    // a corner between two like neighbours takes their colour: slanted edges stay whole
    const side: f64 = if (x < col) -1 else 1;
    const over: f64 = if (y < row) -1 else 1;
    const beside = drawn(rows, col + side, row);
    const above = drawn(rows, col, row + over);
    const against = drawn(rows, col - side, row) == beside or drawn(rows, col, row - over) == above;
    return if (beside == above and !against) beside else here;
}

fn drawn(rows: []const []const u8, x: f64, y: f64) u8 {
    if (x < 0 or y < 0 or y >= float(rows.len) or x >= float(rows[0].len)) return 0;
    const index = rows[@intFromFloat(y)][@intFromFloat(x)];
    return if (index == art.Grid.hole) 0 else index;
}

/// in a pack one crab's halves fall a step further into the field than its neighbours'
pub fn lane(further: bool) [2]f64 {
    return @splat(if (further) -14 else 0);
}

const Piece = struct {
    // its middle from the crab's, half its width and how far down it reaches from its middle
    // once it lies
    at: [2]f64,
    wide: f64,
    deep: f64,
    // how far it turns until it lands
    spin: f64 = 0,
};

// the air between two halves on the ground
const beside_it = 5;

/// a dead crab that stays in one piece is curled up
fn shown(foe: Foe) usize {
    return if (foe.whole) 0 else 2;
}

/// the px of a half: 0 the upper one, 1 the lower one, both of a whole crab
fn is_part(foe: Foe, side: usize, dx: f64, dy: f64) bool {
    if (foe.whole) return true;
    return (rotated(.{ dx, dy }, -foe.split)[1] >= 0) == (side == 1);
}

const Box = struct {
    least: [2]f64 = .{ reach, reach },
    most: [2]f64 = .{ -reach, -reach },
    // the row its body lies on: a claw or a leg may hang a little lower, toward us
    rests: f64 = 0,
};

/// the box round a half's px from `mid`, turned round it by `deg`
fn boxed(rig: Rig, foe: Foe, side: usize, turn: f64, mid: [2]f64, deg: f64) Box {
    var out: Box = .{};
    var filled: [4 * reach]usize = @splat(0);
    var row: f64 = -reach;
    while (row <= reach) : (row += 1) {
        var col: f64 = -reach;
        while (col <= reach) : (col += 1) {
            if (!is_part(foe, side, col, row)) continue;
            if (tumbled(rig, shown(foe), turn, col, row) == 0) continue;
            const px = rotated(.{ col - mid[0], row - mid[1] }, deg);
            for (&out.least, &out.most, px) |*least, *most, v| {
                least.* = @min(least.*, v);
                most.* = @max(most.*, v);
            }
            filled[@intFromFloat(@round(px[1]) + 2 * reach)] += 1;
        }
    }
    out.rests = out.most[1] - 6;
    const widest = std.mem.max(usize, &filled);
    for (filled, 0..) |count, k| if (2 * count > widest + 4) {
        out.rests = @max(out.rests, float(k) - 2 * reach);
    };
    return out;
}

/// a half that lies as flat as it can near the turn `spin`, or as it was cut without one
fn piece(rig: Rig, foe: Foe, side: usize, turn: f64, spin: ?f64) Piece {
    const whole = boxed(rig, foe, side, turn, .{ 0, 0 }, 0);
    var mid: [2]f64 = undefined;
    for (&mid, whole.least, whole.most) |*v, least, most| v.* = @round((least + most) / 2);
    var out: Piece = .{ .at = mid, .wide = reach, .deep = reach };
    var flattest: f64 = 4 * reach;
    for ([7]f64{ 0, 22.5, -22.5, 45, -45, 67.5, -67.5 }) |more| {
        const deg = if (spin) |full| full + more else 0;
        const box = boxed(rig, foe, side, turn, mid, deg);
        const hangs = box.most[1] - box.rests;
        const tall = box.most[1] - box.least[1] + hangs + @abs(more) / 22.5;
        if (tall >= flattest) continue;
        flattest = tall;
        out.spin = deg;
        out.wide = (box.most[0] - box.least[0]) / 2;
        out.deep = box.rests;
    }
    return out;
}

/// the turn that brings a half's cut side up, the way it flies unless that is the long way round
fn cut_side_up(split: f64, way: f64) f64 {
    const with = 180 - split;
    const against = -180 - split;
    const first, const other = if (way >= 0) .{ with, against } else .{ against, with };
    return stepped(if (@abs(first) <= 225) first else other);
}

// both parts part along the cut: the lower one falls where it stood, the upper one turns over and
// comes down beside it, cut side up; one bounce, they lie a moment and crumble together
fn halves(c: Canvas, cast: Cast, foe: Foe, age: usize) void {
    const s = state(foe, foe.dies);
    const rig = cast.crab_hurt;
    const turn = stepped(s.quarters * 90);
    const under = foe.fling_low orelse [2]f64{ foe.fling[0] * 0.5 - 4, 0.3 * foe.fling[1] };
    const over = [2]f64{ foe.fling[0] + 9, @min(-10, 0.8 * foe.fling[1] - 4) };
    var ways = [2][2]f64{ over, under };
    const to_back = @mod(180 - turn + 180, 360) - 180;
    const spins = [2]?f64{ cut_side_up(foe.split, over[0]), if (foe.whole) to_back else null };
    var pieces: [2]Piece = undefined;
    for (&pieces, spins, 0..) |*part, spin, side| part.* = piece(rig, foe, side, turn, spin);
    const apart = pieces[0].at[0] + ways[0][0] - pieces[1].at[0] - ways[1][0];
    const clear = pieces[0].wide + pieces[1].wide + beside_it;
    if (@abs(apart) < clear) {
        ways[0][0] += (if (apart < 0 or apart == 0 and over[0] < 0) -clear else clear) - apart;
    }
    var flights: [2]Flight = undefined;
    var rest: f64 = 0;
    const first: usize = if (foe.whole) 1 else 0;
    for (&flights, pieces, ways, 0..) |*flight, part, way, side| {
        const high = s.lift + hub - part.at[1] - part.deep;
        flight.* = thrown(way[0], -way[1], high, float(age));
        if (side >= first) rest = @max(rest, flight.rest);
    }
    const lies = float(age) - rest;
    if (lies > foe.lies) return;
    const aside = 1 - std.math.pow(f64, 1 - @min(1, float(age + 1) / 9), 2);
    for (flights[first..], pieces[first..], ways[first..], first..) |flight, part, way, side| {
        const fallen = @min(1, float(age) / flight.down);
        // the line in the field it falls to: everything ends on the ground's own
        const y = s.y + @round((ground - s.y) * fallen + foe.lanes[side] * aside);
        const x = s.x + part.at[0] + flight.go[0];
        const high = s.lift + hub - part.at[1] - part.deep - flight.go[1];
        form_fx.shade(c, x, y + 1, @max(2, 6 - high / 8));
        if (since(age, @intFromFloat(@ceil(flight.down)))) |down| if (way[1] < -4) {
            twin_grip.dust(c, x, y, down, 2, if (way[0] > 0) 5 else -5, foe.dies + side);
        };
        const deg = stepped(part.spin * fallen);
        const mid_y = y - s.lift - hub + part.at[1] + flight.go[1];
        var row: f64 = -reach;
        while (row <= reach) : (row += 1) {
            var col: f64 = -reach;
            while (col <= reach) : (col += 1) {
                const back = rotated(.{ col, row }, -deg);
                const dx = part.at[0] + back[0];
                const dy = part.at[1] + back[1];
                if (!is_part(foe, side, dx, dy)) continue;
                const index = tumbled(rig, shown(foe), turn, dx, dy);
                if (index == 0) continue;
                const cell = [2]usize{ @intFromFloat(col + reach), @intFromFloat(row + reach) };
                const crumb = twin_grip.noise((cell[0] + cell[1]) / 2, cell[1] / 2 + 9);
                if (crumb < (lies - 0.36 * foe.lies) / (0.64 * foe.lies)) continue;
                const px = @round(x) + col;
                const py = @round(mid_y) + row;
                const rim = @abs(rotated(.{ dx, dy }, -foe.split)[1]) < 1.1;
                if (!foe.whole and rim and age < 12) {
                    c.put(px, py, ([3]Color{ .snow, .pink, .purple })[age / 4]);
                } else c.put_raw(px, py, index);
            }
        }
    }
    twin_grip.bits(c, age, .{
        .at = .{ s.x, s.y - s.lift - 9 },
        .n = 8,
        .seed = foe.dies,
        .spread = 80,
        .far = 20,
        .life = 16,
        .fall = 0.3,
        .ramp = &shell,
        .shape = .chip,
    });
}

fn struck(v: View, foe: Foe, seed: usize) void {
    const c = v.c;
    const t = v.t;
    const look = v.look();
    for (foe.hits) |hit| if (since(t, hit.at)) |age| {
        if (age > 16) continue;
        // a touch throws no white: the foe under it keeps its colours
        const thrown_off = if (hit.big > 1) look.embers else look.embers[1..];
        var at = middle(foe, hit.at);
        if (foe.heavy) at[1] -= 3;
        if (hit.big > 1) wound(c, at, age, hit.deg, if (hit.big > 2) 21 else 14, look);
        if (hit.big < 3) twin_grip.rays(c, at, age, 7, 4 + 2 * hit.big, thrown_off);
        twin_grip.bits(c, age, .{
            .at = at,
            .n = @intFromFloat(3 + 3 * hit.big),
            .seed = seed * 9 + hit.at,
            .dir = hit.deg,
            .spread = 42,
            .far = 12 + 6 * hit.big,
            .ramp = thrown_off,
            .shape = look.shape,
        });
    };
}

pub fn dust(v: View, x: f64, at: usize, go: f64) void {
    const age = since(v.t, at) orelse return;
    const y = v.poses[@min(131, at)].y;
    twin_grip.dust(v.c, x, y, age, 2.6 + @abs(go) * 0.08, go, at);
}

/// grass blades torn up under a spin
pub fn mown(v: View, at: usize, x: f64) void {
    if (since(v.t, at)) |age| twin_grip.bits(v.c, age, .{
        .at = .{ x, ground - 1 },
        .n = 5,
        .seed = at,
        .life = 13,
        .spread = 85,
        .far = 15,
        .ramp = &.{ .lime, .lime, .navy },
        .shape = .blade,
    });
}

/// two rows of teeth, open at the back, that shut on a foe from above and below and leave him
/// seen between them; `way` is where he looks
pub const Jaws = struct {
    size: f64 = 19,
    teeth: usize = 3,
    // how far each row stands off on the first frame, of its size
    open: f64 = 0.45,
    // on the outside: a second row of teeth, or a rim in the level's colour
    crest: enum { none, spines, rim } = .none,
};
pub fn jaws(c: Canvas, at: [2]f64, way: f64, age: usize, j: Jaws, look: Look) void {
    if (age >= eaten.len) return;
    const size = j.size;
    const apart = size * ([_]f64{ j.open, 0.22, 0.16, 0.18, 0.22, 0.28, 0.36 })[age];
    const back = at[0] - way * size * 0.2;
    const tooth: []const Color = if (look.edge) |edge| &.{ edge, .snow } else look.lens;
    for ([2]f64{ -1, 1 }) |row| {
        // the lower row is flatter, or it would close under the ground
        const high: f64 = if (row > 0) 0.42 else 0.66;
        const middle_y = at[1] + row * apart;
        const from = row * 142;
        const to = row * 14;
        twin_grip.sweep(c, .{
            .at = .{ back, middle_y },
            .rx = size,
            .ry = size * high,
            .a0 = if (way > 0) from else 180 - from,
            .a1 = if (way > 0) to else 180 - to,
            .thick = size * 0.3,
            .eat = eaten[age],
            .bands = if (age < 3) look.bands else look.dying,
        });
        if (age > 4) continue;
        if (j.crest == .rim) twin_grip.sweep(c, .{
            .at = .{ back, middle_y },
            .rx = size + 2,
            .ry = size * high + 2,
            .a0 = if (way > 0) from else 180 - from,
            .a1 = if (way > 0) to else 180 - to,
            .thick = 2.4,
            .blunt = true,
            .bands = &.{ tooth[0], tooth[0], .orange },
        });
        if (j.crest == .spines and row < 0) for (0..4) |k| {
            const a = (24 + 24 * float(k)) * std.math.pi / 180.0;
            const root: [2]f64 = .{ back + way * @cos(a) * size, middle_y - @sin(a) * size * high };
            twin_grip.blade(c, root, -90 + way * (66 - 24 * float(k)), .{
                .len = 7 - 1.2 * float(age),
                .half = &.{ 1.7, 1.1, 0.5 },
                .ramp = tooth,
            });
        };
        for (0..j.teeth) |k| {
            const a = (36 + 30 * float(k)) * std.math.pi / 180.0;
            const root: [2]f64 = .{
                back + way * @cos(a) * size * 0.82,
                middle_y + row * @sin(a) * size * high * 0.79,
            };
            if (root[1] > ground + 1) continue;
            twin_grip.blade(c, root, -90 * row + 16 * way * row, .{
                .len = size * (0.4 - 0.05 * float(k)) * (1 - 0.18 * float(age -| 1)),
                .half = &.{ 1.9, 1.3, 0.5 },
                .ramp = if (age < 3) tooth else look.dying[0..2],
            });
        }
    }
}

/// a fang on its way, turning, a short smear after it
pub fn flying(c: Canvas, from: [2]f64, to: [2]f64, age: usize, long: usize, look: Look) void {
    if (age >= long) return;
    const u = float(age + 1) / float(long);
    const at: [2]f64 = .{ from[0] + (to[0] - from[0]) * u, from[1] + (to[1] - from[1]) * u };
    const way: f64 = if (to[0] > from[0]) 1 else -1;
    twin_grip.sweep(c, .{
        .at = at,
        .rx = 9,
        .ry = 8,
        .a0 = float(age) * 110 * way - 190 * way,
        .a1 = float(age) * 110 * way,
        .thick = 6,
        .bands = &.{ .snow, .pink, .purple },
    });
    // from his hand on, never across him
    const behind = @min(24, @abs(at[0] - from[0]) + 2);
    streak(c, .{ at[0] - way * behind, at[1] }, .{ at[0] - way * 4, at[1] }, 1, 1.6, look);
}

/// a fang left in a foe: it hums, its hilt points back at him
pub fn lodged(v: View, foe: usize, from: usize, to: usize, deg: f64) void {
    if (v.t < from or v.t >= to) return;
    const s = state(v.act.foes[foe], v.t);
    const age = v.t - from;
    const swing: f64 = if (age % 4 < 2) 5 else -5;
    const shake = if (from == 0 or age >= 10) 0 else swing;
    const a = (deg + 180) * std.math.pi / 180.0;
    const hilt: [2]f64 = .{ s.x + @cos(a) * 5, s.y - s.lift - 8 + @sin(a) * 15 };
    fang(v.c, hilt, deg + shake, 1, 1, age % 12 < 3, v.look());
    if (age % 6 == 0 and age > 4) twin_grip.rays(v.c, hilt, 2, 4, 3, v.look().embers);
}
