//! the juggler's machine: sprung plates on hand, knee and boot, his body through each deed

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const palm_parts = @import("palm_parts.zig");

const float = palm_parts.float;
const ground = palm_parts.ground;
const Cast = palm_parts.Cast;
const Color = palm_parts.Color;
const strikes = "bare_hn_juggle";
const between = "bare_hn_spring";
const walks = "bare_hn_under";

/// from the ground up, back on the heel, over the head, flat ahead, down out of a leap
pub const Kind = enum { scoop, toe, knee, boot, heel, palm, lob, volley, smash };

/// one touch: he is at `x` when his plate meets body `who` on frame `t`
pub const Act = struct {
    t: usize,
    kind: Kind,
    x: f64,
    who: usize,
    count: usize = 1,
    /// how high the body flies after it
    apex: f64 = 37,
    /// where the last touch sends it, else it comes back to its next act
    end: ?End = null,
};

pub const End = struct { after: usize, x: f64, lift: f64 = 4, falls: []const Fall };
/// who the end strikes, where it lands and how high it goes; `up` 0 only jolts it
pub const Fall = struct { who: usize, x: f64 = 0, up: f64 = 0 };

pub const leap_high = 24;
const leap_up = 9;

pub fn by_leg(kind: Kind) bool {
    return switch (kind) {
        .toe, .knee, .boot, .heel => true,
        .scoop, .palm, .lob, .volley, .smash => false,
    };
}

/// where the body is met, from his feet: ahead, and how high its feet are
pub fn meets(kind: Kind) [2]f64 {
    return switch (kind) {
        .scoop => .{ 18, 3 },
        .toe => .{ 20, 1 },
        .knee => .{ 17, 13 },
        .boot => .{ 21, 17 },
        .heel => .{ -21, 9 },
        .palm => .{ 1, 27 },
        .lob => .{ 6, 27 },
        .volley => .{ 20, 7 },
        .smash => .{ 17, 27 },
    };
}

pub fn met_at(act: Act) [2]f64 {
    const own = meets(act.kind);
    return .{ act.x + own[0], own[1] };
}

const plate = Canvas.rows(&.{
    "...kkk.",
    "...kisk",
    "..kpiWk",
    "..kpiWk",
    "kkkpiWk",
    "kyykiWk",
    "kbykiWk",
    "knykiWk",
    "kkkpiWk",
    "..kpiWk",
    "..kpiWk",
    "...kisk",
    "...kkk.",
});
const sole = Canvas.rows(&.{
    "..kkkk.",
    "..kpisk",
    "kkkpiWk",
    "kyykiWk",
    "kbykiWk",
    "kkkpiWk",
    "..kpiWk",
    "..kpisk",
    "..kkkk.",
});

const joints = [3][]const [2]Color{
    &.{},
    &.{ .{ .sky, .pink }, .{ .blue, .purple } },
    &.{ .{ .sky, .orange }, .{ .blue, .red }, .{ .snow, .sand } },
};

const Ram = struct {
    rows: []const []const u8 = plate,
    level: usize,
    /// where the plate looks, along the rod if null
    face: ?f64 = null,
};

/// a rod with its spring wound round it and the plate at its end
fn ram(c: Canvas, from: [2]f64, to: [2]f64, how: Ram) void {
    const long = std.math.hypot(to[0] - from[0], to[1] - from[1]);
    const aim = std.math.atan2(to[1] - from[1], to[0] - from[0]);
    const nx = -@sin(aim);
    const ny = @cos(aim);
    if (long > 4) {
        c.line(from[0], from[1], to[0], to[1], &.{ .ink, .ink, .navy, .navy, .ink, .ink });
        const step = std.math.clamp(long / 5, 2, 4);
        const light: Color = ([3]Color{ .sky, .pink, .orange })[how.level - 1];
        var d: f64 = 2.5;
        while (d < long - 2) : (d += step) {
            const at = palm_parts.polar(from, aim, d);
            const on = palm_parts.polar(at, aim, 1);
            c.line(at[0] - nx * 1.6, at[1] - ny * 1.6, on[0] + nx * 1.6, on[1] + ny * 1.6, &.{
                light,
            });
            c.put(at[0] - nx * 1.6, at[1] - ny * 1.6, .snow);
        }
    }
    const step = std.math.pi / 12.0;
    const snapped = @round((how.face orelse aim) / step) * step;
    const flip = @cos(snapped) < -0.1;
    palm_parts.turned_about(c, how.rows, to, .{ 4, float(how.rows.len - 1) / 2 }, .{
        .angle = if (flip) snapped - std.math.pi else snapped,
        .flip = flip,
        .swap = joints[how.level - 1],
    });
}

/// the air the plate went through
fn smear(c: Canvas, was: [2]f64, at: [2]f64, ramp: *const [4]Color) void {
    const far = std.math.hypot(at[0] - was[0], at[1] - was[1]);
    if (far < 5) return;
    const aim = std.math.atan2(was[1] - at[1], was[0] - at[0]);
    palm_parts.blade(c, at, aim, far * 1.35, 11, ramp[2]);
    palm_parts.blade(c, at, aim, far * 1.15, 8, ramp[1]);
    palm_parts.blade(c, at, aim, far * 0.8, 4.4, ramp[0]);
}

/// his deeds on the frame, over all acts
pub const Show = struct {
    acts: []const Act,
    level: usize,
    ramp: *const [4]Color,
    end: usize,
};

pub const Stance = struct {
    move: []const u8,
    frame: u8,
    x: f64,
    lift: f64 = 0,
    idle: bool = false,
};

const Frame = struct { []const u8, u8 };

/// his body through one deed: drawn back, on its way from frame `near` on, on the body until
/// `till`, after it
const Track = struct {
    drawn: Frame,
    way: Frame,
    met: Frame,
    out: ?Frame = null,
    after: Frame,
    near: i64 = -1,
    till: i64 = 2,

    fn at(own: Track, dt: i64) Frame {
        if (dt < own.near) return own.drawn;
        if (dt < 0) return own.way;
        if (dt > own.till) return own.after;
        return if (dt > 0) own.out orelse own.met else own.met;
    }
};

fn track(kind: Kind) Track {
    return switch (kind) {
        .scoop => .{
            .drawn = .{ strikes, 0 },
            .way = .{ between, 0 },
            .met = .{ between, 1 },
            .after = .{ between, 13 },
        },
        .toe, .boot => .{
            .drawn = .{ between, 2 },
            .way = .{ between, 3 },
            .met = .{ strikes, 3 },
            .after = .{ between, 4 },
            .near = -2,
        },
        .knee => .{
            .drawn = .{ between, 14 },
            .way = .{ between, 2 },
            .met = .{ strikes, 2 },
            .after = .{ between, 4 },
            .near = -2,
        },
        .heel => .{
            .drawn = .{ between, 14 },
            .way = .{ between, 5 },
            .met = .{ between, 6 },
            .out = .{ between, 7 },
            .after = .{ between, 8 },
            .near = -2,
        },
        .palm => .{
            .drawn = .{ between, 9 },
            .way = .{ between, 9 },
            .met = .{ between, 10 },
            .after = .{ between, 14 },
        },
        .lob => .{
            .drawn = .{ between, 11 },
            .way = .{ between, 10 },
            .met = .{ between, 12 },
            .after = .{ between, 13 },
            .till = 3,
        },
        .volley => .{
            .drawn = .{ strikes, 8 },
            .way = .{ between, 13 },
            .met = .{ strikes, 9 },
            .after = .{ between, 12 },
            .till = 3,
        },
        .smash => .{
            .drawn = .{ strikes, 6 },
            .way = .{ strikes, 6 },
            .met = .{ strikes, 6 },
            .after = .{ strikes, 6 },
        },
    };
}

fn gap(t: usize, at: usize) i64 {
    return @as(i64, @intCast(t)) - @as(i64, @intCast(at));
}

pub fn stance(show: Show, t: usize) Stance {
    const acts = show.acts;
    var next: ?Act = null;
    var last: ?Act = null;
    for (acts) |act| {
        if (act.t <= t) last = act else if (next == null) next = act;
    }
    const goes: Act = next orelse last.?;
    const from: Act = last orelse .{ .t = 2, .kind = .palm, .x = acts[0].x - 6, .who = 0 };
    const span = @max(1, goes.t -| from.t -| 4);
    const u = palm_parts.part(t, from.t + 2, span);
    const x = @round(palm_parts.mix(from.x, goes.x, u * u * (3 - 2 * u)));
    var own: Stance = .{ .move = walks, .frame = @intCast(t / 4 % 4), .x = x };
    if (t < 4 or t > show.end) {
        own = .{ .move = "idle", .frame = if (t % 24 < 12) 0 else 1, .x = x, .idle = true };
        return own;
    }
    if (leap(acts, t, x)) |air| return air;
    const wait: f64 = if (goes.x == from.x) 0 else @abs(goes.x - from.x) / float(span);
    if (wait < 0.25 or t > goes.t) {
        own.move, own.frame = .{ between, if (t % 16 < 8) 14 else 15 };
    }
    if (next) |act| {
        const early: i64 = switch (act.kind) {
            .volley => -9,
            .scoop, .lob => -6,
            .toe, .knee, .boot, .heel, .palm, .smash => -5,
        };
        const dt = gap(t, act.t);
        const free = if (last) |was| gap(t, was.t) > 5 else true;
        if (dt >= -3 or dt >= early and free) {
            own.move, own.frame = track(act.kind).at(dt);
            return own;
        }
    }
    if (last) |act| {
        const dt = gap(t, act.t);
        if (dt <= 6) own.move, own.frame = track(act.kind).at(dt);
    }
    return own;
}

/// springs pressed, up after the body, the blows down, on his feet; null when none is near
fn leap(acts: []const Act, t: usize, x: f64) ?Stance {
    var first: ?Act = null;
    var last: Act = undefined;
    for (acts) |act| if (act.kind == .smash) {
        if (first == null) first = act;
        last = act;
    };
    const start = first orelse return null;
    const off = start.t - leap_up;
    var own: Stance = .{ .move = strikes, .frame = 4, .x = x };
    const busy = for (acts) |act| {
        if (act.kind != .smash and t < act.t + 6 and t + 9 > act.t) break true;
    } else false;
    if (t + 13 < off or t > last.t + 16 or t < off and busy) return null;
    if (t < off) {
        // the springs shiver under the load
        if (t + 7 > off) own.x += float(t % 2);
        return own;
    }
    if (t < start.t) {
        own.lift = @round(leap_high * palm_parts.eased(.cubic, t, off, leap_up));
        if (t < off + 2) own.move, own.frame = .{ between, 10 } else own.frame = 5;
        return own;
    }
    const down = palm_parts.part(t, last.t + 3, 7);
    own.lift = @round(leap_high * (1 - down * down));
    if (down >= 1) {
        own.frame = if (t < last.t + 14) 7 else 0;
        return own;
    }
    // drawn back again between two blows
    for (acts) |act| if (act.kind == .smash and t < act.t and t + 3 >= act.t) {
        own.frame = 5;
        return own;
    };
    own.frame = 6;
    return own;
}

const Hand = struct { at: [2]f64, face: ?f64 = null, folded: bool = false };

/// the hand from the shoulder: at ease with its plate folded, drawn back, out on the body
fn arm_at(show: Show, t: usize, root: [2]f64, x: f64) Hand {
    // out of the way of a kick
    const kicks = for (show.acts) |own| {
        const dt = gap(t, own.t);
        if (own.kind != .heel and by_leg(own.kind) and dt >= -4 and dt <= 6) break true;
    } else false;
    const rest: [2]f64 = if (kicks)
        .{ root[0] - 7, root[1] + 4 }
    else
        .{ root[0] + 7, root[1] + 2 };
    var act: ?Act = null;
    for (show.acts) |own| {
        if (by_leg(own.kind)) continue;
        const dt = gap(t, own.t);
        const early: i64 = if (own.kind == .smash or own.kind == .volley) -14 else -7;
        if (dt >= early and dt <= 8 and (act == null or dt >= -4)) act = own;
    }
    const own = act orelse return .{ .at = rest, .folded = true };
    const dt = gap(t, own.t);
    const body = met_at(own);
    const middle: [2]f64 = .{
        body[0] - own.x + x,
        ground - palm_parts.mob_middle - body[1],
    };
    const aim = std.math.atan2(middle[1] - root[1], middle[0] - root[0]);
    const far = std.math.hypot(middle[1] - root[1], middle[0] - root[0]) - 10;
    const drawn: [2]f64 = switch (own.kind) {
        .scoop => .{ -5, 8 },
        .palm => .{ 7, -2 },
        .lob => .{ -11, -9 },
        .volley => .{ -12, 0 },
        .smash, .toe, .knee, .boot, .heel => .{ -9, -10 },
    };
    const back: [2]f64 = .{ root[0] + drawn[0], @min(ground - 6, root[1] + drawn[1]) };
    const pushed: f64 = if (own.kind == .volley or own.kind == .smash) 7 else 5;
    if (dt < -1) {
        const u = palm_parts.eased(.cubic, @intCast(dt + 14), if (own.kind == .volley) 5 else 7, 5);
        const at = kit.mix(rest, back, u);
        return .{ .at = at, .folded = u < 0.6, .face = if (own.kind == .scoop) -0.5 else null };
    }
    if (own.kind == .scoop and dt <= 4) {
        // under its belly, then up with it
        const up = ([6]f64{ -3, 2, 6, 11, 15, 17 })[@intCast(dt + 1)];
        const under: [2]f64 = .{ body[0] - own.x + x - 5 + float(@intFromBool(dt >= 0)) * 2, 0 };
        const at: [2]f64 = .{ if (dt < 0) root[0] + 4 else under[0], ground - up };
        return .{ .at = at, .face = if (dt < 0) -0.3 else -1.2 };
    }
    if (dt == -1) {
        const near = palm_parts.polar(root, aim, far * 0.45);
        return .{ .at = kit.mix(back, near, 0.5) };
    }
    if (dt <= 3) {
        const more = ([4]f64{ 0, 1, 0.8, 0.5 })[@intCast(dt)];
        return .{ .at = palm_parts.polar(root, aim, far + pushed * more) };
    }
    const out: [2]f64 = if (own.kind == .scoop)
        .{ body[0] - own.x + x - 3, ground - 17 }
    else
        palm_parts.polar(root, aim, far);
    const u = float(@as(usize, @intCast(dt - 3))) / 6;
    return .{ .at = kit.mix(out, rest, u), .folded = u > 0.6 };
}

/// the plate of knee or boot springs out of the leg and back
fn leg(c: Canvas, show: Show, t: usize, x: f64) void {
    for (show.acts) |own| {
        if (!by_leg(own.kind)) continue;
        const dt = gap(t, own.t);
        if (dt < -2 or dt > 5) continue;
        const heel = own.kind == .heel;
        const hip: [2]f64 = if (heel) .{ x - 3, ground - 7 } else .{ x + 3, ground - 7 };
        const body = met_at(own);
        const middle: [2]f64 = .{
            body[0] - own.x + x,
            ground - palm_parts.mob_middle - body[1] + if (own.kind == .toe) @as(f64, 3) else 0,
        };
        const under: f64 = switch (own.kind) {
            .knee => 0.55,
            .toe => 0.1,
            .scoop, .boot, .heel, .palm, .lob, .volley, .smash => 0.2,
        };
        const straight = std.math.atan2(middle[1] - hip[1], middle[0] - hip[0]);
        // from below, so that it goes up
        const aim = straight + (if (heel) -under else under) * 0.4;
        const far = std.math.hypot(middle[1] - hip[1], middle[0] - hip[0]) - 9;
        const out = ([8]f64{ 0.35, 0.65, 1, 1.25, 1.2, 1, 0.7, 0.4 })[@intCast(dt + 2)];
        const swung = aim + (if (heel) -1 else @as(f64, 1)) *
            ([8]f64{ 0.7, 0.35, 0, 0, 0, 0.1, 0.3, 0.6 })[@intCast(dt + 2)];
        const at = palm_parts.polar(hip, swung, @max(6, far * out));
        if (dt == 0) {
            const was = palm_parts.polar(hip, aim + if (heel) -0.5 else @as(f64, 0.5), far * 0.4);
            smear(c, was, at, show.ramp);
        }
        ram(c, hip, at, .{ .rows = sole, .level = show.level });
    }
}

/// he and his machine: the arm behind his head when it is over it, so that the face stays free
pub fn draw(c: Canvas, cast: Cast, show: Show, t: usize) void {
    const own = stance(show, t);
    const pose: palm_parts.Pose = .{
        .move = own.move,
        .frame = own.frame,
        .x = own.x,
        .key = 0,
        .age = 0,
    };
    if (own.idle) return cyborg_ideas.body(c, cast, pose, null);
    const mark = cast.rig(own.move).mark("paul", own.frame, 0, ground - own.lift);
    const root: [2]f64 = .{ @round(own.x + mark.x), @round(mark.y) };
    const hand = arm_at(show, t, root, own.x);
    const beats = for (show.acts) |act| {
        const flat = act.kind == .volley or act.kind == .smash;
        if (flat and t + 1 >= act.t and t <= act.t + 6) break true;
    } else false;
    const behind = beats or hand.at[1] < root[1] - 7 or hand.at[0] < root[0];
    if (own.lift > 0) springs(c, own);
    if (behind) arm(c, show, t, root, hand);
    _ = palm_parts.man(c, cast, pose, .{ .lift = own.lift });
    leg(c, show, t, own.x);
    if (!behind) arm(c, show, t, root, hand);
}

fn arm(c: Canvas, show: Show, t: usize, root: [2]f64, hand: Hand) void {
    for (show.acts) |own| if (!by_leg(own.kind) and (t == own.t or t == own.t + 1)) {
        const was = if (own.kind == .volley or own.kind == .smash)
            kit.mix(root, hand.at, 0.4)
        else
            arm_at(show, t - 1, root, own.x).at;
        smear(c, was, hand.at, show.ramp);
    };
    ram(c, root, hand.at, .{
        .rows = if (hand.folded) sole else plate,
        .level = show.level,
        .face = hand.face orelse if (hand.folded) 0 else null,
    });
}

/// what throws him up: the two boots' plates stay on the ground as long as they reach
fn springs(c: Canvas, own: Stance) void {
    if (own.frame == 6 or own.frame == 7 or own.lift > 18) return;
    const long = @min(own.lift, 11);
    for ([2]f64{ -4, 3 }) |side| {
        const from: [2]f64 = .{ own.x + side, ground - own.lift - 4 };
        ram(c, from, .{ from[0], from[1] + long + 3 }, .{ .rows = sole, .level = 1 });
    }
}
