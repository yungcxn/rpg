//! what the four rocket ideas share: the run up (dash, cut, hop back, fins open), the crabs

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const Rig = @import("../../Rig.zig");
const form_fx = @import("../../fx.zig");
const form_saber = @import("../../saber.zig");
const cannon = @import("../../cannon.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const burst = @import("burst.zig");
const art = @import("art");

const Color = palette.Color;
const Cast = cyborg_ideas.Cast;
const Key = cyborg_ideas.Key;
const Pose = cyborg_ideas.Pose;
const float = form_fx.float;
const ground = form_fx.ground;
const since = cyborg_ideas.since;
pub const frames = cyborg_ideas.frames;

pub const home = 30;
pub const near_x = 96;
pub const far_x = 150;

pub const opening = [_]Key{
    .{ .move = "idle", .hold = 5 },
    .{ .move = "dash", .frame = 1, .hold = 3, .go = 16 },
    .{ .move = "dash", .frame = 2, .hold = 5, .go = 19, .out = .cubic },
    .{ .move = "chop", .frame = 0, .hold = cyborg_ideas.strike },
    .{ .move = "chop", .frame = 1, .hold = 4 },
    .{ .move = "chop", .frame = 2, .hold = 2 },
    .{ .move = "rk_hop", .frame = 0, .hold = 3 },
    .{ .move = "rk_hop", .frame = 1, .hold = 5, .go = -20 },
    .{ .move = "rk_hop", .frame = 2, .hold = 4, .go = -12 },
    .{ .move = "rk_hop", .frame = 3, .hold = 4, .go = -3, .out = .cubic },
};
pub const cut_at = cyborg_ideas.start_of(&opening, 4);
const hop_at = cyborg_ideas.start_of(&opening, 7);
const land_at = cyborg_ideas.start_of(&opening, 9);
pub const ready = cyborg_ideas.start_of(&opening, opening.len);
const hop_long = land_at - hop_at;

/// how long a burn of frame `at` stays: gone before the strip begins again
pub fn cooled(at: usize) f64 {
    return @min(44, float(frames - 3 - at));
}

pub fn counts(comptime level: usize) usize {
    return level * 2 - 1;
}

/// one player on the stage: his poses, and how far each fin stands open
pub const Act = struct {
    cast: Cast,
    level: usize,
    poses: [frames]Pose,
    // the frame a fin of the back leaves or folds away, by rocket
    spent: []const usize,
    tilt: f64 = 0,
    turned: f64 = 0,
    last: usize = 0,

    pub fn lift(act: Act, t: usize) f64 {
        _ = act;
        const age = since(t, hop_at) orelse return 0;
        if (age >= hop_long) return 0;
        const u = (float(age) + 0.5) / hop_long;
        return @round(6 * 4 * u * (1 - u));
    }

    pub fn shoulder(act: Act, t: usize) [2]f64 {
        const at = act.cast.mark("paul", act.poses[t]);
        return .{ at[0] - 1, at[1] - act.lift(t) };
    }

    /// under him: dust of the hop, his afterimages; then him, his fins, his blade
    pub fn draw(act: *Act, c: Canvas, t: usize, flip: bool) !void {
        const pose = act.poses[t];
        const cast = act.cast;
        const tones = [3]Color{ .peach, .rust, .wine };
        if (since(t, hop_at)) |age| {
            burst.dust(c, act.poses[hop_at].x - 2, ground + 1, 0.6, age, tones);
        }
        if (since(t, land_at)) |age| {
            burst.dust(c, act.poses[land_at].x, ground + 1, 0.8, age, tones);
        }
        cyborg_ideas.trail(c, cast, &act.poses, t);
        const up = act.lift(t);
        form_fx.shade(c, pose.x, ground + 1, if (up > 2) 5 else 7);
        if (!flip) act.fins(c, t);
        him(c, cast.rig(pose.move), pose.frame, pose.x, ground - up, flip);
        if (!flip) act.hub(c, t);
        if (t < hop_at + 3) {
            const grown = if (since(t, hop_at - 2)) |age| 1 - float(age + 1) / 6 else 1;
            const swung = cyborg_ideas.is(pose.move, "chop");
            if (swung or grown > 0) try blade(c, cast, pose, up, grown);
        }
        // let out again for the next round
        if (since(t, frames - 5)) |age| try blade(c, cast, pose, 0, float(age + 1) / 6);
        if (since(t, cut_at)) |age| if (age < 8) {
            const at = cyborg_ideas.tip(cast, act.poses[cut_at], .{ .level = 0 });
            form_saber.spark(c, 0, age / 2, at[0], at[1] - 2);
        };
    }

    fn blade(c: Canvas, cast: Cast, pose: Pose, up: f64, grown: f64) !void {
        if (up == 0) return cyborg_ideas.saber(c, cast, pose, grown, .{ .level = 0 });
        const hand = cast.mark("hand", pose);
        const level = form_saber.levels[0];
        const long: usize = @intFromFloat(@round(float(level.len) * grown));
        const at = [2]f64{ hand[0], hand[1] - up };
        try form_saber.beam(cast.env, c, level, at, form_saber.idle_angle[0], long);
    }

    pub fn open_at(act: Act, fin: usize) usize {
        _ = act;
        return cut_at + 2 + fin * 3;
    }

    /// where a fin stands out of the back: its foot, its heading, its length
    pub fn fin_of(act: Act, t: usize, fin: usize) struct { foot: [2]f64, deg: f64, long: f64 } {
        const at = act.shoulder(t);
        const count = float(act.spent.len);
        const middle = (count - 1) / 2;
        const off = float(fin) - middle;
        const step: f64 = if (act.spent.len > 3) 2.4 else 3;
        // leaned forward the back lies down, and the row of fins with it
        const leaned = std.math.degreesToRadians(act.tilt * 1.4);
        const down = off * step - @as(f64, if (act.tilt > 0) 2 else 0);
        return .{
            .foot = .{ at[0] - 3 - @sin(leaned) * down, at[1] - 1 + @cos(leaned) * down },
            .deg = 196 - off * 7 + act.tilt,
            .long = 4 + float(act.level) - @abs(off) * 0.8,
        };
    }

    fn fins(act: *Act, c: Canvas, t: usize) void {
        const ramp = cannon.ramps[act.level - 1];
        for (act.spent, 0..) |gone, i| {
            const age = since(t, act.open_at(i)) orelse continue;
            if (t >= gone) continue;
            const fin = act.fin_of(t, i);
            // out with a snap past its length, then back
            const grown: f64 = switch (age) {
                0 => 0.4,
                1, 2 => 1.35,
                else => 1,
            };
            const a = std.math.degreesToRadians(fin.deg);
            const x = fin.foot[0] + @cos(a) * fin.long * grown;
            const y = fin.foot[1] + @sin(a) * fin.long * grown;
            const foot = fin.foot;
            c.line(x - 1, y - 1, foot[0], foot[1] - 1, &.{.ink});
            c.line(x, y, foot[0], foot[1], &.{.pink});
            c.put(x, y, .sand);
            c.line(x + 1, y + 1, foot[0], foot[1] + 1, &.{if (age < 3) .snow else ramp[2]});
            if (age < 3) c.put(x - 1, y, .snow);
        }
    }

    fn hub(act: *Act, c: Canvas, t: usize) void {
        if (t >= cut_at) act.turned += ([3]f64{ 0.25, 0.4, 0.6 })[act.level - 1] *
            if (since(t, act.last)) |age| @max(0, 1 - float(age) / 24) else 1;
        const at = act.shoulder(t);
        const x = at[0];
        const y = at[1];
        const ramp = cannon.ramps[act.level - 1];
        form_fx.stamp(c, hub_rows, x + 0.5, y + 0.5, 1);
        const step: usize = @intFromFloat(@mod(@floor(act.turned), 8));
        const awake = t >= cut_at and t < act.last + 20;
        if (awake) {
            for (notch_path) |ring| c.put(x + ring[0], y + ring[1], ramp[1]);
            c.put(x, y, ramp[2]);
            const tail = notch_path[(step + 7) % 8];
            c.put(x + tail[0], y + tail[1], ramp[2]);
        }
        const notch = notch_path[step];
        c.put(x + notch[0], y + notch[1], if (awake) .snow else .rust);
    }
};

/// the machine arm of `move` before his face, where the head would hide it
pub fn raised(c: Canvas, cast: Cast, comptime move: []const u8, frame: usize, at: [2]f64) void {
    form_fx.body(c, cast.rig("arm_" ++ move), frame, at[0], at[1], null);
}

const hub_rows = Canvas.rows(&.{ ".kkk.", "ksssk", "kswsk", "ksssk", ".kkk." });
const notch_path = [8][2]f64{
    .{ 0, -1 }, .{ 1, -1 }, .{ 1, 0 },  .{ 1, 1 },
    .{ 0, 1 },  .{ -1, 1 }, .{ -1, 0 }, .{ -1, -1 },
};

pub fn him(c: Canvas, rig: Rig, frame: usize, x: f64, y: f64, flip: bool) void {
    if (!flip) return form_fx.body(c, rig, frame, x, y, null);
    const left = @round(x - (float(rig.spec.frame_w) - 1 - rig.spec.center));
    const top = @round(y - rig.spec.ground);
    for (rig.frames[frame], 0..) |row, j| for (0..row.len) |i| {
        const index = row[row.len - 1 - i];
        if (index == 0 or index == art.Grid.hole) continue;
        c.put_raw(left + float(i), top + float(j), index);
    };
}

pub const Knock = struct { at: usize, to: [2]f64, spin: f64 = 0 };
pub const Tumble = struct {
    x: f64,
    up: f64 = 0,
    deg: f64 = 0,
    white: bool = false,
    hurt: ?usize = null,
    walks: bool = false,
};

const fall = 0.42;

/// a crab thrown by blows: flies, turns, lands on feet or back, rights itself, comes back
pub fn tumble(start: f64, knocks: []const Knock, back_at: usize) [frames]Tumble {
    var out: [frames]Tumble = undefined;
    var now: Tumble = .{ .x = start };
    var go = [2]f64{ 0, 0 };
    var spin: f64 = 0;
    var hurt: usize = 99;
    for (&out, 0..) |*slot, t| {
        now.white = false;
        now.walks = false;
        for (knocks) |knock| {
            if (t >= knock.at and t < knock.at + 2) now.white = true;
            if (t != knock.at) continue;
            go = knock.to;
            spin = knock.spin;
            hurt = 0;
        }
        const flying = now.up > 0 or go[1] > 0;
        if (flying) {
            now.up += go[1];
            go[1] -= fall;
            now.x += go[0];
            now.deg += spin;
            if (now.up <= 0) {
                now.up = 0;
                const on_back = @abs(@mod(now.deg + 90, 360)) >= 180;
                now.deg = if (on_back) 180 else 0;
                spin = 0;
                go = .{ go[0] * 0.45, if (go[1] < -2.2) -go[1] * 0.35 else 0 };
                // late: the bounce itself turns it back onto its feet
                if (on_back and t >= back_at) {
                    go = .{ -0.4, 2.3 };
                    spin = 180.0 / 14.0;
                }
            }
        } else {
            now.x += go[0];
            go[0] *= 0.72;
            if (t >= back_at) {
                if (now.deg != 0) {
                    go = .{ -0.4, 2.3 };
                    spin = 180.0 / 14.0;
                } else if (@abs(now.x - start) > 0.6) {
                    now.x += std.math.clamp(start - now.x, -1.5, 1.5);
                    now.walks = true;
                }
            }
        }
        hurt += 1;
        now.hurt = if (hurt < 9 or now.up > 0) @min(2, hurt / 3) else null;
        slot.* = now;
    }
    return out;
}

pub fn crab(c: Canvas, cast: Cast, t: usize, now: Tumble) void {
    if (now.x > 200) return;
    form_fx.shade(c, now.x, ground + 1, if (now.up > 6) 4 else 7);
    const on_back = now.deg == 180;
    const rig = if (now.hurt != null or on_back) cast.crab_hurt else cast.crab_idle;
    const frame = now.hurt orelse if (on_back) (t / 4) % 3 else (t / 6) % 2;
    if (now.walks and now.hurt == null) {
        const steps = cast.crab_walk.frames.len;
        return stand_in(c, cast.crab_walk, (t / 2) % steps, now.x);
    }
    const a = std.math.degreesToRadians(@round(now.deg / 22.5) * 22.5);
    const middle: f64 = if (on_back) 7 else 9;
    const rows = rig.frames[frame];
    var y: f64 = -20;
    while (y <= 20) : (y += 1) {
        var x: f64 = -20;
        while (x <= 20) : (x += 1) {
            const u = x * @cos(a) + y * @sin(a);
            const v = -x * @sin(a) + y * @cos(a);
            const i = @round(rig.spec.center - u);
            const j = @round(rig.spec.ground - 9 + v);
            if (i < 0 or j < 0 or j >= float(rows.len) or i >= float(rows[0].len)) continue;
            const index = rows[@intFromFloat(j)][@intFromFloat(i)];
            if (index == 0 or index == art.Grid.hole) continue;
            const color: u8 = if (now.white and index != 1) @backingInt(Color.snow) else index;
            c.put_raw(@round(now.x) + x, @round(ground - middle - now.up) + y, color);
        }
    }
}

fn stand_in(c: Canvas, rig: Rig, frame: usize, x: f64) void {
    const left = @round(x - (float(rig.spec.frame_w) - 1 - rig.spec.center)) + 1;
    for (rig.frames[frame], 0..) |row, j| for (0..row.len) |i| {
        const index = row[row.len - 1 - i];
        if (index == 0 or index == art.Grid.hole) continue;
        c.put_raw(left + float(i), ground - rig.spec.ground + float(j), index);
    };
}

/// the ramps of the bursts and flames, by level: a spark's fire, a full one, one with a violet rim
pub const fires = [3][]const Color{
    &.{ .snow, .sand, .orange, .rust, .wine },
    &.{ .snow, .sand, .orange, .red, .rust, .wine },
    &.{ .snow, .sand, .orange, .red, .purple, .wine },
};
