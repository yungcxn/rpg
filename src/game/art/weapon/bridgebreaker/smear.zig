//! the beam's way through the air, made of the beam: its riveted band, a wall of it as it falls

// ported from agent/workfiles/art/weapons/bridgebreaker.py Fan and Pole
const std = @import("std");
const cyborg_ink = @import("../../form/cyborg/ink.zig");
const quick = @import("engine:quick.zig");
const trig = @import("engine:trig.zig");
const Color = @import("palette").Color;
const Scratch = @import("../../form/cyborg/Scratch.zig");
const art_weapon_bridgebreaker = @import("../bridgebreaker.zig");
const grain = @import("../../base/grain.zig");

const inner = 7;
// what is seen through the band: laid, then left out
const window: Color = .lime;

pub const Seen = struct {
    level: u2,
    /// degrees on the screen it comes from and has got to
    from: f64,
    to: f64,
    thick: f64,
    /// frames since the blow ended
    age: u8,
    /// how high a circle round him is seen: 1 from the side, less on the ground
    round: f64 = 1,
};

const band_frames = 5;

pub fn band(scratch: *Scratch, at: [2]f64, seen: Seen) void {
    if (seen.age > band_frames) return;
    const span = seen.to - seen.from;
    if (@abs(span) < 3) return;
    const cut = num(seen.age) / (band_frames + 1);
    const long = art_weapon_bridgebreaker.long[seen.level];
    const strip: Strip = .{ .seen = seen, .long = long, .span = @abs(span), .cut = cut };
    const farthest: i32 = @round(long + 6);
    const down: i32 = @round(num(farthest) * seen.round);
    var y = -down;
    while (y <= down) : (y += 1) {
        var x = -farthest;
        while (x <= farthest) : (x += 1) {
            const flat = num(y) / seen.round;
            const far = @sqrt(num(x) * num(x) + flat * flat);
            if (far < inner or far > long + 5) continue;
            const degrees = std.math.radiansToDegrees(trig.atan2(flat, num(x)));
            const gone = if (span > 0) degrees - seen.from else seen.from - degrees;
            const share = cyborg_ink.wrap(gone, 360) / @abs(span);
            if (share > 1) continue;
            const color = strip.color(share, far, .{ num(x), num(y) }) orelse continue;
            scratch.put(@round(at[0]) + num(x), @round(at[1]) + num(y), color);
        }
    }
}

pub const seen_through = window;

// the beam bent on its way: a web down to the beam itself, a tail that tears into planks
const Strip = struct {
    seen: Seen,
    long: f64,
    span: f64,
    cut: f64,

    fn color(self: Strip, share: f64, far: f64, at: [2]f64) ?Color {
        const level = self.seen.level;
        const thick = ([3]f64{ 4.5, 6, 6.5 })[level] * self.seen.thick;
        const bend = (self.seen.thick - 0.4) * 5 * trig.sin((share * 1.25 - 0.1) * std.math.tau);
        const middle = self.long * 0.86 + bend;
        const swell = 0.2 + 0.8 * trig.sin(std.math.pi * @min(1, share * 0.62 + 0.06));
        const wide = thick * swell * (1 - 0.5 * self.cut);
        const off = far - middle;
        const arc = share * self.span / 57.3 * middle;
        const web = quick.pow_wide(@max(0, (share - 0.74) / 0.26), 2.6);
        const low = -wide - (middle - wide - 9) * web;
        const first = if (level == 2) @max(0, 1 - 150 / self.span) else 0;
        if (off > wide or off < low) return null;
        const torn = first + self.cut * 1.15 * (1 - first) + 0.08 * grain.soft(at[0], at[1], 4);
        if (share < torn) return null;
        const edge = @min(wide - off, off - low);
        return switch (level) {
            0 => self.riveted(share, off, edge, arc, wide),
            1 => latticed(share, off, edge, arc, wide),
            else => planks((share - first) / (1 - first), off, edge, arc, wide),
        };
    }

    fn riveted(self: Strip, share: f64, off: f64, edge: f64, arc: f64, wide: f64) Color {
        if (off > 0 and edge < 1.8) return if (share > 0.45) .snow else .sky;
        if (edge < 1.3 or share < 0.16) return .navy;
        const loaded: f64 = if (self.seen.thick > 0.8) 4 * self.seen.thick else 0;
        if (@abs(off) < 0.9 and cyborg_ink.wrap(arc, 9) < 2 + loaded) return .sand;
        return if (off > -wide * 0.3) .blue else .navy;
    }

    fn latticed(share: f64, off: f64, edge: f64, arc: f64, wide: f64) Color {
        if (edge < 2) return if (off > 0 or share > 0.7) .snow else .sky;
        const brace = (wide - 2) * (1 - @abs(cyborg_ink.wrap(arc, 13) / 13 * 2 - 1) * 2);
        if (@abs(off - brace) < 1.1) return if (share > 0.5) .snow else .sky;
        return if (share > 0.55 or off < -wide) .navy else window;
    }

    fn planks(tail: f64, off: f64, edge: f64, arc: f64, wide: f64) ?Color {
        const along = arc + 5 * trig.sin(arc * 0.33) + 3 * grain.soft(arc * 0.3, 1, 8);
        const plank: i32 = @trunc(along / 11);
        if (tail < 0.5) {
            if (cyborg_ink.wrap(along, 11) < 5 - tail * 9) return null;
            const ragged = off + 3 * grain.at(plank, 3, 0) - 1.5;
            if (@abs(ragged) > wide * (0.45 + tail)) return null;
        }
        if (off > wide - 1.5) return if (grain.at(plank, 5, 0) > 0.3) .sky else .blue;
        const lined = @mod(@as(i32, @trunc(arc / 13)), 3) == 1 and cyborg_ink.wrap(arc, 13) < 7;
        if (@abs(off) < 0.9 and lined) return .sand;
        const mottled = grain.soft(@trunc(arc * 0.5), @trunc(off), 9) > 0.72;
        return if (edge < 1.4 or mottled) .blue else .navy;
    }
};

const wall_frames = 2;

/// a wall on its way down: two dark plates, edges straight, the older one coming apart
pub fn wall(scratch: *Scratch, at: [2]f64, seen: Seen) void {
    if (seen.age > wall_frames) return;
    const age = num(seen.age);
    const most = 16 + 36 * @abs(trig.sin(std.math.degreesToRadians(seen.to)));
    const back = std.math.clamp(seen.from - seen.to, -most, most);
    const from = seen.to + back * (1 - age / (wall_frames + 1));
    const span = @abs(seen.to - from);
    if (span < 3) return;
    const long = art_weapon_bridgebreaker.long[seen.level];
    const plates: Plates = .{
        .level = seen.level,
        .long = long,
        .span = span,
        .cut = age / (wall_frames + 1),
    };
    const farthest: i32 = @round(long + 6);
    var y = -farthest;
    while (y <= farthest) : (y += 1) {
        var x = -farthest;
        while (x <= farthest) : (x += 1) {
            const far = @sqrt(num(x) * num(x) + num(y) * num(y));
            if (far < 4 or far > long + 5) continue;
            const degrees = std.math.radiansToDegrees(trig.atan2(num(y), num(x)));
            const gone = if (seen.to > from) degrees - from else from - degrees;
            const share = cyborg_ink.wrap(gone, 360) / span;
            if (share > 1) continue;
            const color = plates.color(share, far, .{ num(x), num(y) }) orelse continue;
            scratch.put(@round(at[0]) + num(x), @round(at[1]) + num(y), color);
        }
    }
}

const Plates = struct {
    level: u2,
    long: f64,
    span: f64,
    cut: f64,

    fn color(self: Plates, share: f64, far: f64, at: [2]f64) ?Color {
        const both = share * 2;
        const newer = both >= 1;
        const nth: f64 = if (newer) 1 else 0;
        const half = std.math.degreesToRadians(self.span / 4);
        const off = (both - nth - 0.5) * 2 * half;
        const straight = (self.long + 1) * trig.cos(half) / @max(0.5, trig.cos(off));
        const rim = straight - (1 - nth) * 2;
        if (far > rim or share < self.cut * 1.3) return null;
        const holes = 0.34 + 0.3 * (1 - both) + self.cut;
        if (!newer and grain.soft(at[0] * 0.8, at[1] * 0.8, 7) < holes) return null;
        const edge = (off + half) * far;
        const wide = 2 * half * far;
        const middle = @abs(edge - wide / 2);
        if (edge < 1.2 and far > 10) return .ink;
        return switch (self.level) {
            0 => {
                if (far > rim - 2.2) return .blue;
                const beside = if (wide < 9) middle < 1 else @abs(middle - wide * 0.26) < 0.9;
                if (@rem(@as(i32, @trunc(far)), 7) == 4 and beside) {
                    return if (newer) .sand else .rust;
                }
                return .navy;
            },
            1 => {
                const brace = wide * @abs(cyborg_ink.wrap(far, 13) / 13 * 2 - 1);
                const lattice = @abs(edge - brace) < 0.9 and wide > 5;
                if (edge >= 2.4 and far <= rim - 1.8 and !lattice) return .navy;
                return if (newer) .sky else .blue;
            },
            else => {
                if (far > rim - 1.6) return if (newer) .sky else .blue;
                const pair = @divFloor(@as(i32, @trunc(edge)), 2);
                if (far > rim - 5 and grain.at(pair, @intFromBool(newer), 5) > 0.6) return .blue;
                const worn = (far > 12 and far < 17) or (far > 31 and far < 36);
                if (middle < 1 and worn) return if (newer) .sand else .rust;
                return if (grain.soft(at[0], at[1], 12) > 0.8) .blue else .navy;
            },
        };
    }
};

fn num(whole: anytype) f64 {
    return @floatFromInt(whole);
}
