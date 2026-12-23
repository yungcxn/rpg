//! the plan of a strip: chop, back chop, lance on a crab, then the blade held in a heavy foe

const std = @import("std");
const ease = @import("engine:ease.zig");
const form_saber = @import("../../saber.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");

const Reel = @This();
const float = kit.float;

pub const frames = cyborg_ideas.frames;
pub const Cut = enum { chop, back, lance, saw };
pub const Foe = enum { crab, heavy };

/// frames of 33 ms by level: tooth to tooth (the last number goes on), the late last one, how long
/// the blade hangs on it
pub const Rhythm = struct {
    teeth: [3][]const usize,
    late: [3]usize,
    hang: usize,
    // the button held: how many bites, their beat, the breath before the last
    held: [3]usize = .{ 4, 5, 6 },
    held_teeth: ?[]const usize = null,
    held_late: ?usize = null,
    // at level 3 the last cut of the lance goes on and bites who stands behind
    flies_on: bool = false,

    fn gap(rhythm: Rhythm, level: usize, cut: Cut, nth: usize) usize {
        const count = rhythm.teeth_of(cut, level);
        const held = cut == .saw;
        if (nth + 1 == count) return rhythm.hang;
        const late = rhythm.late[level];
        if (nth + 2 == count) return if (held) rhythm.held_late orelse late else late;
        const taps = rhythm.teeth[level];
        const teeth = if (held) rhythm.held_teeth orelse taps else taps;
        return teeth[@min(nth, teeth.len - 1)];
    }

    pub fn teeth_of(rhythm: Rhythm, cut: Cut, level: usize) usize {
        return switch (cut) {
            .chop, .back => level + 2,
            .lance => level + 3,
            .saw => rhythm.held[level],
        };
    }
};

pub const Bite = struct {
    at: usize,
    cut: Cut,
    foe: Foe,
    nth: usize,
    last: bool,
    // the lance's last cut, come flying
    flown: bool = false,
    strength: u8,
    // the blade as it stood, and where on it the foe was
    angle: f64,
    // where it came from: a whole swing for the first and the last, a jerk for those between
    from: f64,
    point: [2]f64,

    pub fn strokes(bite: Bite) enum { first, between, last } {
        if (bite.last) return .last;
        return if (bite.nth == 0) .first else .between;
    }
};

pub const Ribbon = struct {
    cut: Cut,
    age: usize,
    from: f64,
    to: f64,
    center: [2]f64,
    // the lance's light goes no further before it bites
    stops: ?f64 = null,
};

pub const Step = struct {
    pose: kit.Pose = .{ .move = "idle", .frame = 0, .x = 0, .key = 0, .age = 0 },
    angle: f64 = form_saber.idle_angle[0],
    // share of the blade seen, less when it points at the eye
    seen: f64 = 1,
    hand: [2]f64 = .{ 0, 0 },
    ribbon: ?Ribbon = null,
    // frames since the dash broke out of a skid, for its dust
    skid: ?usize = null,
    // 0 to 1 while he draws the last bite
    load: ?f64 = null,
};

const Shove = struct { foe: Foe, at: usize, by: f64, over: f64 };

cast: kit.Cast,
level: usize,
rhythm: Rhythm,
steps: [frames]Step = @splat(.{}),
count: usize = 0,
x: f64 = 18,
angle: f64 = form_saber.idle_angle[0],
bites: [48]Bite = undefined,
bite_count: usize = 0,
shoves: [48]Shove = undefined,
shove_count: usize = 0,
thrown_at: usize = frames,
// frames the strip has over, spread over his wind ups and steps
spare: usize = 0,

const heavy_start = 148;
pub const crab_start = [3]f64{ 43, 45, 48 };
// his middle to the foe's as the blade first bites
const crab_reach = [3]f64{ 21, 23, 26 };
const heavy_reach = [3]f64{ 15, 17, 25 };
const heavy_half = 9;

pub fn film(cast: kit.Cast, level: usize, rhythm: Rhythm) Reel {
    const tight = shoot(cast, level, rhythm, 0);
    var reel = shoot(cast, level, rhythm, frames - 7 -| tight.count);
    reel.beat("idle", 0, frames, .{ .turn = form_saber.idle_angle[0], .direct = true });
    return reel;
}

fn shoot(cast: kit.Cast, level: usize, rhythm: Rhythm, spare: usize) Reel {
    var reel: Reel = .{ .cast = cast, .level = level, .rhythm = rhythm, .spare = spare };
    reel.beat("idle", 0, 2 + reel.more(1), .{});
    reel.beat("sb_chop", 0, 2 + reel.more(1), .{ .turn = -120 });
    reel.beat("sb_chop", 1, 3, .{ .turn = -140, .go = -1 });
    reel.strike(.chop, .crab);
    reel.beat("sb_back", 0, 2 + reel.more(1), .{ .turn = 100, .go = 2, .round = true });
    reel.beat("sb_back", 1, 3, .{ .turn = 166, .curve = .cubic, .round = true });
    reel.strike(.back, .crab);
    reel.beat("sb_lance", 0, 2 + reel.more(1), .{ .turn = -34 });
    reel.beat("sb_lance", 1, 3, .{ .turn = 0, .go = -4, .curve = .cubic, .skids = true });
    reel.strike(.lance, .crab);
    reel.beat("sb_lance", 6, 5, .{ .turn = -120, .go = skid, .curve = .cubic, .skids = true });
    if (reel.more(1) > 0) reel.beat("sb_lance", 7, 2 + reel.more(1), .{ .turn = -136 });
    const stride = (heavy_start - heavy_reach[level] - 6 - reel.x) / 2;
    for ([2]u8{ 1, 3 }) |foot| {
        reel.beat("walk", foot, 2 + reel.more(1), .{ .go = stride, .turn = -136 });
    }
    if (reel.more(1) > 0) reel.beat("sb_chop", 0, 1 + reel.more(1), .{ .turn = -130 });
    reel.beat("sb_chop", 1, 3, .{ .turn = -144, .go = -1 });
    reel.strike(.saw, .heavy);
    reel.beat("sb_chop", 6, 3 + reel.more(1), .{ .turn = -90, .go = -1 });
    // he backs off, his eyes on the big one
    if (reel.more(1) > 0) for ([2]u8{ 3, 1 }) |foot| {
        reel.beat("walk", foot, 2 + reel.more(1), .{ .go = -5, .turn = form_saber.idle_angle[0] });
    };
    return reel;
}

const skid = 4;
/// the share of a whole swing done in the frame before it bites
pub const half_way = 0.55;
/// how flat a circle in front of his legs is seen
pub const ribbon_flat = 0.2;
/// degrees of light behind the blade while it is only drawn back
pub const wind_up = 60;

fn more(reel: Reel, share: usize) usize {
    return reel.spare * share / 14;
}

const Beat = struct {
    go: f64 = 0,
    curve: ?ease.Curve = null,
    turn: ?f64 = null,
    // the blade is there at once
    direct: bool = false,
    // stuck in a body the blade is there at once and gives way before the next bite
    gives: f64 = 0,
    skids: bool = false,
    loads: bool = false,
    // the blade is drawn back flat past his legs
    round: bool = false,
    // the share of `go` done by each frame
    shares: ?[]const f64 = null,
};

fn beat(reel: *Reel, move: []const u8, frame: u8, hold: usize, how: Beat) void {
    const from = reel.angle;
    const to = how.turn orelse from;
    for (0..hold) |age| {
        if (reel.count >= frames) return;
        const part = float(age + 1) / float(hold);
        const eased = if (how.curve) |curve| ease.out(curve, part) else part;
        const go = how.go * if (how.shares) |shares| shares[@min(age, shares.len - 1)] else eased;
        const x = @round(reel.x + go);
        const blink = std.mem.eql(u8, move, "idle");
        const pose: kit.Pose = .{
            .move = move,
            .frame = if (blink) @intCast(age / 12 % 2) else frame,
            .x = x,
            .key = 0,
            .age = age,
        };
        const hand = reel.cast.mark("hand", pose);
        const yielded = how.gives * @max(0, float(age) - 1) / float(@max(1, hold -| 2));
        const there = how.direct or how.gives != 0;
        const angle = if (there) to + yielded else from + (to - from) * part;
        const lies = kit.polar(.{ 0, 0 }, angle, 1);
        const low = [2]f64{ lies[0], lies[1] * ribbon_flat };
        const passing = std.math.radiansToDegrees(std.math.atan2(low[1], low[0]));
        reel.steps[reel.count] = .{
            .pose = pose,
            .hand = hand,
            .angle = reel.floored(hand, if (how.round) passing else angle),
            .seen = if (how.round) @max(0.35, std.math.hypot(low[0], low[1])) else 1,
            .skid = if (how.skids) age else null,
            .load = if (how.loads) part else null,
        };
        if (how.round) reel.swish(reel.count, .back, 2, angle - wind_up, angle, null);
        reel.count += 1;
    }
    reel.x += how.go;
    reel.angle = to;
}

pub fn reach(reel: Reel) f64 {
    const level = form_saber.levels[reel.level];
    return form_saber.reach(level, level.len);
}

// the tip stays over the grass
fn floored(reel: Reel, hand: [2]f64, angle: f64) f64 {
    const room = kit.ground - 2 - hand[1];
    const down = @sin(std.math.degreesToRadians(angle)) * reel.reach();
    if (down <= room or angle < 0) return angle;
    const most = std.math.radiansToDegrees(std.math.asin(@max(0, room / reel.reach())));
    return if (angle > 90) 180 - most else most;
}

const At = struct { move: []const u8, frame: u8 };

const Way = struct {
    // in the body, one picture as long as it bites; before the last bite; the last one
    bites: At,
    loads: At,
    through: At,
    first: f64,
    deep: f64,
    out: f64,
};

fn way(cut: Cut) Way {
    return switch (cut) {
        .chop => .{
            .bites = .{ .move = "sb_chop", .frame = 3 },
            .loads = .{ .move = "sb_chop", .frame = 4 },
            .through = .{ .move = "sb_chop", .frame = 5 },
            .first = -27,
            .deep = -8,
            .out = 12,
        },
        .back => .{
            .bites = .{ .move = "sb_back", .frame = 3 },
            .loads = .{ .move = "sb_back", .frame = 2 },
            .through = .{ .move = "sb_back", .frame = 5 },
            .first = 8,
            .deep = -28,
            .out = -96,
        },
        .lance => .{
            .bites = .{ .move = "sb_lance", .frame = 3 },
            .loads = .{ .move = "sb_lance", .frame = 4 },
            .through = .{ .move = "sb_lance", .frame = 5 },
            .first = 0,
            .deep = 0,
            .out = 0,
        },
        .saw => .{
            .bites = .{ .move = "sb_saw", .frame = 1 },
            .loads = .{ .move = "sb_saw", .frame = 1 },
            .through = .{ .move = "sb_saw", .frame = 1 },
            .first = -36,
            .deep = -18,
            .out = 12,
        },
    };
}

// the dash starts fast and runs out; its second frame is the first bite
const dash = [4]f64{ 0.48, 0.76, 0.92, 1 };
// px the blade is in the small foe as the dash bites
const lance_deep = 5;

fn strike(reel: *Reel, cut: Cut, foe: Foe) void {
    const w = way(cut);
    const teeth = reel.rhythm.teeth_of(cut, reel.level);
    const from = reel.angle;
    const reach_now = if (foe == .crab) crab_reach[reel.level] else heavy_reach[reel.level];
    var run: f64 = 0;
    if (cut == .lance) {
        const hand = reel.cast.rig("sb_lance").mark("hand", 3, 0, kit.ground).x;
        const shell = reel.spot(foe, reel.count) - 10;
        run = (shell + lance_deep - hand - reel.reach() - reel.x) / dash[1];
        const at = reel.count;
        reel.beat("sb_lance", 2, 1, .{ .go = run * dash[0], .turn = 0, .direct = true });
        reel.swish(at, cut, 0, 0, 0, shell);
        run *= 1 - dash[0];
    } else reel.x = reel.spot(foe, reel.count) - reach_now;
    for (0..teeth) |nth| {
        const last = nth + 1 == teeth;
        const loads = nth + 2 == teeth;
        const whole = nth == 0 or last;
        const jerk: f64 = if (cut == .back) 34 else -34;
        const deep = if (teeth > 2) float(nth) / float(teeth - 2) else 0;
        const angle = if (last) w.out else w.first + (w.deep - w.first) * @min(1, deep);
        const came = if (whole) from else angle + jerk;
        const at = reel.count;
        const hold = reel.rhythm.gap(reel.level, cut, nth);
        const drawn = if (loads) @min(4, hold - 2) else 0;
        reel.angle = angle;
        // a small foe is carried on the blade, a heavy one stands
        if (!last and foe == .crab) reel.shove(foe, at, if (cut == .lance) 2 else 1, 1);
        const pose = if (last) w.through else w.bites;
        if (last) {
            // the shell throws him back from the frame after the blow
            reel.beat(pose.move, pose.frame, hold, .{
                .turn = angle,
                .go = switch (cut) {
                    .chop, .back => 3,
                    .lance => 4,
                    .saw => -5,
                },
                .curve = .quart,
                .skids = cut == .saw,
            });
        } else if (cut == .lance) {
            const first = nth == 0;
            reel.beat(pose.move, pose.frame, hold - drawn, .{
                .turn = angle,
                .go = if (first) run else 2,
                .curve = .cubic,
                .shares = if (first) &.{ 0.54, 0.85, 1 } else null,
            });
        } else {
            // his body stands as long as the blade is in it, only the blade works
            const jammed = @min(2, hold - drawn);
            reel.beat(pose.move, pose.frame, jammed, .{ .turn = angle });
            const rest = hold - drawn - jammed;
            const eases = angle + @as(f64, if (cut == .back) 5 else -5);
            if (rest > 0) reel.beat(pose.move, pose.frame, rest, .{ .turn = eases });
        }
        if (drawn > 0) reel.beat(w.loads.move, w.loads.frame, drawn, .{
            .turn = angle,
            .loads = true,
        });
        if (nth == 0) for (at..@min(at + 3, frames)) |t| {
            const age = if (cut == .lance) t - at else (t - at) * 2;
            reel.swish(t, cut, age, from, angle, null);
        };
        reel.add(.{
            .at = at,
            .cut = cut,
            .foe = foe,
            .nth = nth,
            .last = last,
            .strength = if (last) 3 else 1 + @as(u8, @intFromBool(nth * 2 >= teeth - 1)),
            .angle = reel.steps[@min(at, frames - 1)].angle,
            .from = came,
            .point = undefined,
        });
        // the frame before a whole swing shows the blade half way
        if (whole and cut != .lance and at > 0 and at < frames) {
            const hand = reel.steps[at - 1].hand;
            reel.steps[at - 1].angle = reel.floored(hand, came + (angle - came) * half_way);
        }
        if (last) reel.let_go(cut, foe, at, from);
    }
}

fn add(reel: *Reel, bite: Bite) void {
    const step = reel.steps[@min(bite.at, frames - 1)];
    const at = reel.spot(bite.foe, bite.at);
    const unit = kit.polar(.{ 0, 0 }, bite.angle, 1);
    const far = std.math.clamp((at - 3 - step.hand[0]) / @max(0.25, unit[0]), 7, reel.reach() - 3);
    var full = bite;
    full.point = .{ step.hand[0] + unit[0] * far, step.hand[1] + unit[1] * far };
    const middle: f64 = if (bite.foe == .crab) kit.ground - 9 else kit.ground - 14;
    full.point[1] = std.math.clamp(full.point[1], middle - 7, kit.ground - 4);
    if (bite.cut == .back and bite.last) full.point = .{ at - 2, middle - 4 };
    if (bite.cut == .lance) full.point = .{ at, step.hand[1] - 3 };
    // with the shorter blades he stands so near that the spark must sit in the body, off his face
    const inside: f64 = if (reel.level == 2) 6 else 2;
    const bitten_at = middle - 6 + 3 * float(bite.nth % 5);
    if (bite.foe == .heavy) full.point = .{ at - inside, bitten_at };
    if (bite.foe == .heavy and bite.last) full.point = .{ at - 5, middle };
    if (bite.last and bite.cut == .chop) full.point = .{ at + 2, middle + 1 };
    full.point[1] = @min(full.point[1], kit.ground - 6);
    reel.bites[reel.bite_count] = full;
    reel.bite_count += 1;
}

// the last tooth: the whole ribbon, the foe leaves the blade, he runs out of the blow
fn let_go(reel: *Reel, cut: Cut, foe: Foe, at: usize, from: f64) void {
    const hang = reel.rhythm.hang;
    const start = reel.count;
    const w = way(cut);
    const struck = reel.steps[@min(at, frames - 1)];
    const tip = struck.hand[0] + reel.reach();
    const out = if (cut == .saw) "sb_chop" else w.through.move;
    reel.beat(out, 5, if (cut == .chop) 3 else 4, .{
        .go = switch (cut) {
            // he runs through and stops short of the heavy one, the blade's tip free of it
            .lance => heavy_start - heavy_half - skid - (tip - struck.pose.x) - reel.x,
            .saw => -6,
            .chop, .back => 1,
        },
        .curve = .cubic,
        .turn = if (cut == .saw) -30 else w.out,
        .skids = cut == .saw,
    });
    for (at..@min(reel.count, at + hang + 5)) |t| {
        // the lance's light stays as long as the blow hangs
        const held = if (t < at + hang) @min(t - at, 1) else 1 + t - at - hang;
        reel.swish(t, cut, if (cut == .lance) held else t - at, from, w.out, null);
    }
    switch (cut) {
        // clear of the blade, not left on it
        .chop => reel.shove(foe, at + 2, tip + 12 - reel.spot(foe, at), 3),
        .back => reel.shove(foe, at + 2, 26 + 3 * float(reel.level), 7),
        .saw => reel.shove(foe, at + 1, 3, 7),
        .lance => {
            reel.thrown_at = start;
            reel.shove(foe, start, -14, 9);
            if (reel.rhythm.flies_on and reel.level == 2) reel.flown_bite(at);
        },
    }
}

/// px the flown cut is ahead of the foe it came out of: it hangs, then it shoots
pub fn flown_far(age: usize) f64 {
    const far = [_]f64{ 14, 16, 19, 33, 43, 51, 57, 61, 63 };
    return far[@min(age, far.len - 1)];
}

fn flown_bite(reel: *Reel, at: usize) void {
    const from = reel.spot(.crab, at);
    for (3..8) |age| {
        if (from + flown_far(age) + 8 < heavy_start - heavy_half) continue;
        return reel.add(.{
            .at = at + age,
            .cut = .lance,
            .foe = .heavy,
            .nth = 0,
            .last = false,
            .flown = true,
            .strength = 2,
            .angle = 0,
            .from = 0,
            .point = undefined,
        });
    }
}

fn shove(reel: *Reel, foe: Foe, at: usize, by: f64, over: f64) void {
    reel.shoves[reel.shove_count] = .{ .foe = foe, .at = at, .by = by, .over = over };
    reel.shove_count += 1;
}

/// where a foe stands
pub fn spot(reel: *const Reel, foe: Foe, t: usize) f64 {
    var x: f64 = if (foe == .crab) crab_start[reel.level] else heavy_start;
    for (reel.shoves[0..reel.shove_count]) |push| {
        if (push.foe != foe or t < push.at) continue;
        x += push.by * ease.out(.cubic, @min(1, float(t - push.at + 1) / push.over));
    }
    return x;
}

fn swish(reel: *Reel, t: usize, cut: Cut, age: usize, from: f64, to: f64, stops: ?f64) void {
    if (t >= frames or age > @as(usize, if (cut == .lance) 3 else 5)) return;
    reel.steps[t].ribbon = .{
        .cut = cut,
        .age = age,
        .from = from,
        .to = to,
        .center = reel.steps[t].hand,
        .stops = stops,
    };
}

/// the bites on a foe that have fallen by now, the newest last
pub fn fallen(reel: *const Reel, foe: Foe, t: usize, out: *[48]Bite) []const Bite {
    var n: usize = 0;
    for (reel.bites[0..reel.bite_count]) |bite| {
        if (bite.foe != foe or bite.at > t) continue;
        out[n] = bite;
        n += 1;
    }
    return out[0..n];
}
