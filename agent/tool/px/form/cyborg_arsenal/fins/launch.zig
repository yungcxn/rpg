//! the fight the rockets fly over: his cuts, the fins on his back, the crabs and what hurts them

const std = @import("std");
const palette = @import("palette");
const art = @import("art");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const form_saber = @import("../../saber.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const burst = @import("burst.zig");
const flight = @import("flight.zig");

const Color = palette.Color;
const Cast = cyborg_ideas.Cast;
const Key = cyborg_ideas.Key;
const Pose = cyborg_ideas.Pose;
const float = form_fx.float;
const noise = form_fx.noise;
const ground = form_fx.ground;
const since = cyborg_ideas.since;
const is = cyborg_ideas.is;
pub const frames = cyborg_ideas.frames;

pub const home = 28;
pub const near = 0;
pub const middle = 1;
pub const far = 2;
pub const spots = [3]f64{ 82, 120, 155 };

/// what happens when, by level: his keys, the cuts that land, the fins they give
pub const Fight = struct {
    keys: []const Key,
    // the key a cut begins with; it strikes with the key after it
    cuts: []const usize,
    // how far a cut shoves the crab
    push: f64,
    // how many fins make it full
    full: usize,
    // the rockets: who is hit, by the count of salvos and their order
    targets: []const usize,
    // the frames after the last fin at which each rocket of a row leaves his back, and hits
    kicks: []const usize,
    hits: []const usize,
    // the last cut lands when the row is gone: the first fin of the next one
    starts_next: bool = false,
};

fn swing(comptime move: []const u8, a: u8, b: u8, c: u8, go: f64) [3]Key {
    return .{
        .{ .move = move, .frame = 0, .hold = a },
        .{ .move = move, .frame = 1, .hold = b, .go = go, .out = .cubic },
        .{ .move = move, .frame = 2, .hold = c },
    };
}

fn rush(go: f64) [2]Key {
    return .{
        .{ .move = "dash", .frame = 1, .hold = 3, .go = go * 0.45 },
        .{ .move = "dash", .frame = 2, .hold = 5, .go = go * 0.55, .out = .cubic },
    };
}

fn hop(go: f64) [4]Key {
    return .{
        .{ .move = "rk_hop", .frame = 0, .hold = 3 },
        .{ .move = "rk_hop", .frame = 1, .hold = 5, .go = go * 0.55 },
        .{ .move = "rk_hop", .frame = 2, .hold = 4, .go = go * 0.35 },
        .{ .move = "rk_hop", .frame = 3, .hold = 5, .go = go * 0.1, .out = .cubic },
    };
}

/// on under his own rockets, the blade low, the cape thrown back by the blasts
fn stride(comptime steps: usize, go: f64) [steps]Key {
    var out: [steps]Key = undefined;
    for (&out, 0..) |*key, i| key.* = .{
        .move = "rk_stride",
        .frame = (i + 1) % 6,
        .hold = 4,
        .go = go,
    };
    return out;
}

/// bowed under the full row, sunk a little more by each start
fn load(comptime beats: usize) [beats]Key {
    var out: [beats]Key = undefined;
    for (&out, 0..) |*key, i| key.* = .{ .move = "rk_load", .frame = i % 2, .hold = 3 };
    return out;
}

const rest = cyborg_ideas.stand("idle", 6);

pub const fights = [3]Fight{
    .{
        .keys = &([_]Key{.{ .move = "idle", .hold = 5 }} ++ rush(24) ++
            swing("chop", 4, 4, 3, 0) ++ load(4) ++ swing("thrust", 5, 4, 4, 3) ++ hop(-28) ++
            stride(6, 3.5) ++ rush(20) ++ swing("chop", 6, 5, 4, 0) ++ stride(2, 3) ++ rest),
        .cuts = &.{ 3, 10, 25 },
        .push = 0.55,
        .full = 1,
        .targets = &.{ far, near },
        .kicks = &.{8},
        .hits = &.{36},
        .starts_next = true,
    },
    .{
        .keys = &([_]Key{.{ .move = "idle", .hold = 5 }} ++ rush(24) ++
            swing("chop", 3, 3, 3, 0) ++ swing("thrust", 3, 3, 3, 2) ++
            swing("chop", 3, 3, 3, 0) ++ swing("thrust", 4, 4, 3, 2) ++ hop(-34) ++
            stride(6, 3.5) ++ rush(23) ++ swing("chop", 4, 5, 4, 0) ++ stride(2, 3) ++ rest),
        .cuts = &.{ 3, 6, 9, 12, 27 },
        .push = 0.45,
        .full = 3,
        .targets = &.{ far, near, middle },
        .kicks = &.{ 9, 13, 17 },
        .hits = &.{ 40, 46, 52 },
        .starts_next = true,
    },
    .{
        .keys = &([_]Key{.{ .move = "idle", .hold = 3 }} ++ rush(24) ++
            swing("chop", 3, 3, 1, 0) ++ swing("thrust", 3, 3, 1, 1) ++
            swing("chop", 3, 3, 1, 0) ++ swing("thrust", 3, 3, 1, 1) ++
            swing("chop", 3, 3, 1, 0) ++ load(2) ++ swing("thrust", 3, 3, 2, 1) ++
            swing("chop", 2, 3, 2, 0) ++ hop(-30) ++ stride(9, 4) ++ rest),
        .cuts = &.{ 3, 6, 9, 12, 15, 20, 23 },
        .push = 0.25,
        .full = 5,
        .targets = &.{ far, near, middle, far, near },
        .kicks = &.{ 8, 11, 14, 18, 21 },
        // three to the three, then the two weakest again; a string of bangs fits between two
        .hits = &.{ 36, 45, 54, 63, 69 },
    },
};

pub const Him = struct {
    cast: Cast,
    // the rocket as it flies: the same one stands on his back
    look: flight.Look,
    poses: [frames]Pose,
    // a fin a rocket: the frame it clacks up, the frame it leaves; `whole` when its row is full
    up: []const usize,
    gone: []const usize,
    whole: []const usize,
    seat: []const usize,
    count: usize,

    fn hop_age(him: *const Him, t: usize) ?usize {
        const pose = him.poses[t];
        if (!is(pose.move, "rk_hop")) return null;
        return switch (pose.frame) {
            1 => pose.age,
            2 => pose.age + 5,
            else => null,
        };
    }

    pub fn lift(him: *const Him, t: usize) f64 {
        const age = him.hop_age(t) orelse return 0;
        const u = (float(age) + 0.5) / 9;
        return @round(3 * 4 * u * (1 - u));
    }

    /// thrown forward by each rocket that leaves, jarred by each fin that clacks up
    fn shove(him: *const Him, t: usize) f64 {
        for (him.gone) |at| if (since(t, at)) |age| if (age < 2) return 1;
        for (him.up) |at| if (since(t, at)) |age| if (age < 1) return -1;
        return 0;
    }

    /// a rack of them, all along one axis: bowed they stand up, upright they lie back
    pub fn fin_of(him: *const Him, t: usize, fin: usize) struct { foot: [2]f64, deg: f64 } {
        const pose = him.poses[t];
        const at = him.cast.mark("paul", pose);
        const off = float(him.seat[fin]) - float(him.count - 1) / 2;
        const bowed = is(pose.move, "rk_load");
        const row = if (bowed) [2]f64{ -2.8, 1.7 } else [2]f64{ -0.6, 3 };
        const mid = if (bowed) [2]f64{ -5, 0 } else [2]f64{ -5, 0 };
        return .{
            .foot = .{
                at[0] + mid[0] + off * row[0] + him.shove(t),
                at[1] + mid[1] + off * row[1] - him.lift(t),
            },
            .deg = if (bowed) 242 else 208,
        };
    }

    pub fn draw(him: *const Him, c: Canvas, t: usize) !void {
        const pose = him.poses[t];
        const cast = him.cast;
        const tones = [3]Color{ .peach, .rust, .wine };
        for (0..@min(t + 1, 14)) |back| {
            const then = him.poses[t - back];
            if (!is(then.move, "rk_hop") or then.age != 0) continue;
            if (then.frame == 1) burst.dust(c, then.x - 1, ground + 1, 0.55, back, tones);
            if (then.frame == 3) burst.dust(c, then.x, ground + 1, 0.75, back, tones);
        }
        cyborg_ideas.trail(c, cast, &him.poses, t);
        const up = him.lift(t);
        const x = pose.x + him.shove(t);
        form_fx.shade(c, x, ground + 1, if (up > 2) 5 else 7);
        try him.fins(c, t);
        form_fx.body(c, cast.rig(pose.move), pose.frame, x, ground - up, null);
        const angle = grip(pose, up) orelse
            return cyborg_ideas.saber(c, cast, pose, 1, .{ .level = 0 });
        const hand = cast.mark("hand", pose);
        const level = form_saber.levels[0];
        try form_saber.beam(cast.env, c, level, .{ hand[0], hand[1] - up }, angle, level.len);
    }

    /// the blade's angle in a pose of this fight, none where the settled sets hold it
    fn grip(pose: Pose, up: f64) ?f64 {
        if (is(pose.move, "rk_stride")) return 186;
        if (is(pose.move, "rk_load")) return -4;
        // low behind him, clear of his face
        if (is(pose.move, "rk_hop") and pose.frame == 2) return 196;
        return if (up > 0) form_saber.idle_angle[0] else null;
    }

    fn fins(him: *const Him, c: Canvas, t: usize) !void {
        for (0..him.up.len) |fin| {
            const age = since(t, him.up[fin]) orelse continue;
            if (t >= him.gone[fin]) continue;
            const spot = him.fin_of(t, fin);
            const full = t >= him.whole[fin];
            // out with a snap past its length, back, then still
            const grown: f64 = switch (age) {
                0 => 0.45,
                1, 2 => 1.3,
                3 => 0.85,
                else => 1,
            };
            // full: every one shivers in its rail, each at its own beat
            const shiver: f64 = if ((t + fin) % 2 == 0) 0.6 else -0.6;
            // its tail sits in the back
            const long = (him.look.long + 2) * grown;
            const a = std.math.degreesToRadians(spot.deg);
            const at = [2]f64{
                spot.foot[0] + @cos(a) * long / 2 + if (full) shiver else 0,
                spot.foot[1] + @sin(a) * long / 2,
            };
            const awake = full and (t / 2 + fin) % 2 == 0;
            var look = him.look;
            look.long = long;
            look.fin = 0;
            look.nose = 2.6;
            // five side by side are thin, or they are one lump
            if (him.count > 3) {
                look.half = 0.9;
                look.band = null;
            }
            if (age < 2) {
                look.hull = .{ .snow, .snow };
                look.band = null;
            }
            const calm: Color = if (full and him.count < 4) .orange else .sand;
            look.tip = if (age < 2 or awake) .snow else calm;
            flight.shape(c, look, at, a);
            const end = [2]f64{
                spot.foot[0] + @cos(a) * (long + 1),
                spot.foot[1] + @sin(a) * (long + 1),
            };
            if (age < 4) clack(c, end, a, float(age));
        }
    }
};

/// three short lines off the end of a fin that snapped home
fn clack(c: Canvas, at: [2]f64, a: f64, k: f64) void {
    for ([3]f64{ -0.9, 0, 0.9 }, [3]f64{ 2.2, 3.4, 2.2 }) |turn, long| {
        const from = 1.2 + k * 1.3;
        const to = from + long - k * 0.6;
        if (to <= from) continue;
        c.line(
            at[0] + @cos(a + turn) * from,
            at[1] + @sin(a + turn) * from,
            at[0] + @cos(a + turn) * to,
            at[1] + @sin(a + turn) * to,
            &.{if (k < 2) .snow else .sand},
        );
    }
}

pub const Knock = struct { at: usize, to: [2]f64, spin: f64 = 0, white: usize = 1 };
pub const Mob = struct {
    x: f64,
    up: f64 = 0,
    deg: f64 = 0,
    white: bool = false,
    hurt: ?usize = null,
};

const fall = 0.42;

/// a crab thrown by blows: flies, turns, lands on its feet
pub fn tumble(start: f64, knocks: []const Knock) [frames]Mob {
    var out: [frames]Mob = undefined;
    var now: Mob = .{ .x = start };
    var go = [2]f64{ 0, 0 };
    var spin: f64 = 0;
    var hurt: usize = 99;
    for (&out, 0..) |*slot, t| {
        now.white = false;
        for (knocks) |knock| {
            if (t >= knock.at and t < knock.at + knock.white) now.white = true;
            if (t != knock.at) continue;
            go = knock.to;
            spin = knock.spin;
            hurt = 0;
        }
        if (now.up > 0 or go[1] > 0) {
            now.up += go[1];
            go[1] -= fall;
            now.x += go[0];
            now.deg += spin;
            if (now.up <= 0) {
                now.up = 0;
                now.deg = 0;
                spin = 0;
                go = .{ go[0] * 0.45, if (go[1] < -2.2) -go[1] * 0.35 else 0 };
            }
        } else {
            now.x += go[0];
            go[0] *= 0.72;
        }
        hurt += 1;
        now.hurt = if (hurt < 9 or now.up > 0) @min(2, hurt / 3) else null;
        slot.* = now;
    }
    return out;
}

/// how near to its end a crab is, seen on its shell
pub const Wear = enum { whole, plate_off, broken };

const hole = Canvas.rows(&.{ ".kkkk.", "kwuwwk", "kwkkwk", ".kkuk." });
const hole_at = [2]usize{ 26, 15 };

// a piece bitten out of the shell's back, by column from `bite_at`: how deep, in rows
const bite_at = 24;
const shell_top = 12;
const bites = [2][]const usize{
    &.{ 2, 4, 5, 4, 5, 3, 2 },
    &.{ 3, 5, 6, 5, 7, 6, 4 },
};

fn worn(index: u8, i: usize, j: usize, wear: Wear, hurt: bool) u8 {
    const deep = switch (wear) {
        .whole => return index,
        .plate_off => bites[0],
        .broken => bites[1],
    };
    const clear = @backingInt(Color.clear);
    if (index == clear) return index;
    if (hurt) {
        if (i < hole_at[0] or j < hole_at[1] or j - hole_at[1] >= hole.len) return index;
        if (i - hole_at[0] >= hole[0].len) return index;
        const mark = hole[j - hole_at[1]][i - hole_at[0]];
        return if (mark != clear) mark else index;
    }
    // the claw it held up hangs
    if (i >= 37 and i <= 41) {
        if (j < 12) return clear;
        if (j == 12) return @backingInt(Color.ink);
    }
    if (i < bite_at or i >= bite_at + deep.len) return index;
    const floor = shell_top + deep[i - bite_at];
    if (j < floor) return clear;
    if (j == floor) return @backingInt(Color.ink);
    if (j == floor + 1) return @backingInt(@as(Color, if (i % 4 == 3) .snow else .peach));
    if (j == floor + 2) return @backingInt(Color.wine);
    return index;
}

/// a crab as it stands or turns in the air; `part` keeps one of its pieces only
fn crab_px(
    c: Canvas,
    cast: Cast,
    t: usize,
    now: Mob,
    wear: Wear,
    part: ?usize,
) void {
    const rig = if (now.hurt != null) cast.crab_hurt else cast.crab_idle;
    const frame = now.hurt orelse (t / 6) % 2;
    const a = std.math.degreesToRadians(@round(now.deg / 22.5) * 22.5);
    const rows = rig.frames[frame];
    const half: f64 = 9;
    // one that can take no more lies on its belly
    const down = wear == .broken and now.up == 0 and now.hurt == null;
    const sunk: f64 = if (down) 1 else 0;
    var y: f64 = -20;
    while (y <= 20) : (y += 1) {
        var x: f64 = -20;
        while (x <= 20) : (x += 1) {
            const u = x * @cos(a) + y * @sin(a);
            const v = -x * @sin(a) + y * @cos(a);
            const i = @round(rig.spec.center - u);
            const j = @round(rig.spec.ground - half + v);
            if (i < 0 or j < 0 or j >= float(rows.len) or i >= float(rows[0].len)) continue;
            const column: usize = @intFromFloat(i);
            const row: usize = @intFromFloat(j);
            const raw = rows[row][column];
            if (raw == art.Grid.hole) continue;
            const index = worn(raw, column, row, wear, now.hurt != null);
            if (index == 0) continue;
            if (part) |one| if (piece_of(u, v) != one) continue;
            if (sunk > 0 and y > half) continue;
            const color: u8 = if (now.white and index != 1) @backingInt(Color.snow) else index;
            c.put_raw(@round(now.x) + x, @round(ground - half - now.up) + y + sunk, color);
        }
    }
}

pub fn crab(c: Canvas, cast: Cast, t: usize, now: Mob, wear: Wear) void {
    if (now.x > 200) return;
    form_fx.shade(c, now.x, ground + 1, if (now.up > 6) 4 else 7);
    crab_px(c, cast, t, now, wear, null);
    if (wear == .broken and now.hurt == null) smoulder(c, .{ now.x + 5, ground - 12 }, t);
}

/// the smoke of a crab that can take no more: dark rags off the hole in its shell
fn smoulder(c: Canvas, at: [2]f64, t: usize) void {
    for (0..3) |i| {
        const life = 24;
        const age = float((t + i * life / 3) % life);
        const x = at[0] + age * 0.18 + @sin(age * 0.35 + float(i) * 2) * (0.4 + age * 0.07);
        const y = at[1] - age * 0.62;
        const r = if (age < 15) 0.7 + age * 0.085 else 2 - (age - 15) * 0.2;
        if (r < 0.5) continue;
        c.disc(x, y, r + 0.7, .ink, 1);
        c.disc(x - 0.3, y - 0.3, r, if (age < 5) .rust else .wine, 1);
        if (r > 1.2 and age < 15) c.put(@round(x) - 1, @round(y) - 1, .rust);
    }
}

const pieces = 5;
const seeds = [pieces][2]f64{ .{ -9, -4 }, .{ -3, -7 }, .{ 4, -5 }, .{ 8, 3 }, .{ -3, 5 } };

fn piece_of(u: f64, v: f64) usize {
    var best: usize = 0;
    for (seeds, 0..) |seed, i| {
        const was = std.math.hypot(u - seeds[best][0], v - seeds[best][1]);
        if (std.math.hypot(u - seed[0], v - seed[1]) < was) best = i;
    }
    return best;
}

/// the last blow: the shell comes apart in the pieces it is made of
pub fn shatter(c: Canvas, cast: Cast, arena: std.mem.Allocator, died: Mob, age: usize) !void {
    const k = float(age);
    for (0..pieces) |i| {
        const seed = seeds[i];
        // away from him, none back over a crab that still stands
        const vx = 1.4 + seed[0] * 0.05 + (noise(i, 5) - 0.5) * 0.6;
        const vy = 2.6 + 1.7 * noise(i, 9) - seed[1] * 0.05;
        const land = (vy + @sqrt(vy * vy + 2 * 0.3 * (died.up + 3))) / 0.3;
        const live = @min(k, land);
        const lain = k - land;
        if (lain > 12) continue;
        const own = try flight.blank(arena, c);
        const deg = @round((died.deg + live * (noise(i, 3) - 0.5) * 60) / 22.5) * 22.5;
        const a = std.math.degreesToRadians(deg);
        // it turns round its own middle, not round the crab's
        const mid = [2]f64{
            seed[0] * @cos(a) - seed[1] * @sin(a),
            seed[0] * @sin(a) + seed[1] * @cos(a),
        };
        const at = Mob{
            .x = died.x + seed[0] - mid[0] + vx * live,
            .up = died.up - seed[1] + mid[1] + vy * live - 0.15 * live * live,
            .deg = deg,
            .hurt = 1,
        };
        crab_px(own, cast, 0, at, .broken, i);
        if (lain > 0) kit.tear(own, lain / 12, i);
        flight.lay(c, own);
    }
}
