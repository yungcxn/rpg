//! what the beam does to the turf: its trench, the air pressed out, lips and wedges of earth

// ported from agent/workfiles/art/weapons/bridgebreaker.py trench, press, lips and rows; `frame`
// is two ticks
const std = @import("std");
const quick = @import("engine:quick.zig");
const trig = @import("engine:trig.zig");
const Color = @import("palette").Color;
const Scratch = @import("../../form/cyborg/Scratch.zig");
const grain = @import("../../base/grain.zig");
const Place = @import("Place.zig");

const across_most = 9;

const Trench = struct {
    level: u2,
    long: f64,
    /// how deep it went in
    deep: f64,
    /// frames until it has closed
    life: f64,
};

/// a straight dent with its lips; the lattice printed, grass left in its windows; broken road,
/// cracks running off it
pub fn trench(pen: anytype, place: Place, cut: Trench, frame: u32) void {
    const share = num(frame) / cut.life;
    if (share >= 1) return;
    const closing = (share - 0.55) / 0.45;
    const fading: Fading = .{ .place = place, .closing = closing };
    const wide = ([3]f64{ 3, 4.4, 5 })[cut.level] * cut.deep;
    const long: i32 = @round(cut.long);
    var along: i32 = -1;
    while (along <= long) : (along += 1) {
        const ends = @min(1, num(along + 2) / 4, num(long - along + 1) / 4);
        const half = wide * (0.75 + 0.5 * grain.soft(num(along), 3, 9)) * ends;
        var across: i32 = -across_most;
        while (across <= across_most) : (across += 1) {
            const color = dent(cut.level, along, across, wide, half) orelse continue;
            fading.put(pen, along, across, color);
        }
        const rivet = cut.level == 0 and @mod(along, 6) == 2 and ends == 1;
        if (rivet) fading.put(pen, along, 0, .ink);
    }
    if (cut.level == 2) cracks(pen, fading, cut, wide);
}

fn dent(level: u2, along: i32, across: i32, wide: f64, half: f64) ?Color {
    const off = @abs(num(across)) / @max(0.3, half);
    if (off > 1.5) return null;
    if (off > 1) {
        const torn = level == 2 and grain.soft(num(along), num(across), 2) > 0.5;
        return if (torn) .rust else .green;
    }
    if (level == 1 and off < 0.62) {
        const brace = wide * 0.62 * (1 - @abs(num(@mod(along, 13)) / 13 * 2 - 1) * 2);
        if (@abs(num(across) - brace) > 1.3) {
            return if (grain.at(along, across, 0) > 0.3) .lime else .green;
        }
    }
    if (level == 2) {
        const lump = grain.at(@divFloor(along, 5), @divFloor(across, 3), 4) > 0.82;
        if (lump or (off > 0.85 and across < 0)) return .ink;
        return if (grain.soft(num(along), num(across * 2), 5) > 0.62) .blue else .navy;
    }
    if (num(across) < -half * 0.45) return .ink;
    return if (num(across) < half * 0.5) .wine else .rust;
}

fn cracks(pen: anytype, fading: Fading, cut: Trench, wide: f64) void {
    const count: usize = @round(cut.long / 9);
    for (0..count) |n| {
        const i: i32 = @intCast(n);
        if (grain.at(i, 61, 0) > 0.55 and n > 0) continue;
        const side: f64 = if (grain.at(i, 63, 0) > 0.5) -1 else 1;
        var along = 3 + num(i) * 9 + 7 * grain.at(i, 62, 0);
        var across = wide * side;
        const square = grain.at(i, 2, 0) * grain.at(i, 2, 0);
        const long: usize = @round((4 + 12 * square) * cut.deep);
        for (0..long) |step| {
            const k: i32 = @intCast(step);
            fading.put(pen, @round(along), @round(across), .ink);
            const under: Color = if (step < 5) .navy else .green;
            fading.put(pen, @round(along), @as(i32, @round(across)) + 1, under);
            across += side * (0.2 + 0.7 * grain.at(i, k, 0));
            along += 1.4 - grain.at(k, i, 0) * 1.6;
        }
    }
}

// it closes from its rim, grain by grain
const Fading = struct {
    place: Place,
    closing: f64,

    fn put(self: Fading, pen: anytype, along: i32, across: i32, color: Color) void {
        if (self.closing > 0 and grain.at(along, across, 3) <= self.closing) return;
        const x, const y = self.place.point(num(along), num(across));
        pen.put(@round(x), @round(y), color);
    }
};

/// the end that is dragged leaves a furrow behind it
pub fn furrow(pen: anytype, place: Place, long: u32, frame: u32) void {
    const share = num(frame) / 40;
    if (share >= 1) return;
    const fading: Fading = .{ .place = place, .closing = (share - 0.4) / 0.6 };
    const middle = num(long) / 2;
    for (0..long) |i| {
        const along: i32 = @intCast(i);
        const off = @abs(num(i) - middle) / middle;
        const jag: i32 = @round(grain.soft(num(i), 5, 2) * 2);
        fading.put(pen, along, jag - 1, .green);
        if (off < 0.85) fading.put(pen, along, jag, .ink);
        if (off < 0.6) fading.put(pen, along, jag + 1, .wine);
        fading.put(pen, along, jag + 2, .rust);
    }
}

// a tongue of dust: how far along the beam it leaves, to which side, which way on, how far it
// goes, how high it is
const Tongue = struct { along: f64, side: f64, on: f64, far: f64, high: f64 };
const tongues = [_]Tongue{
    .{ .along = 0.98, .side = 0.35, .on = 1, .far = 21, .high = 9 },
    .{ .along = 0.9, .side = -1, .on = 0.8, .far = 15, .high = 8 },
    .{ .along = 0.8, .side = 1, .on = 0.75, .far = 17, .high = 7 },
    .{ .along = 0.45, .side = -1, .on = 0.25, .far = 10, .high = 5 },
    .{ .along = 0.3, .side = 1, .on = 0.1, .far = 9, .high = 4 },
};

/// frames the pressed out air is seen
pub fn dust_frames(strong: f64) u32 {
    return @round(9 + 3 * strong);
}

pub const Air = struct { long: f64, level: u2, strong: f64, seed: u8 };

/// the air the beam presses out: torn tongues of dust, thick at the tip, each its own way; those
/// behind the beam, or before it
pub fn dust(pen: anytype, place: Place, air: Air, frame: u32, before: bool) void {
    const long, const strong = .{ air.long, air.strong };
    const share = num(frame) / num(dust_frames(strong));
    if (share >= 1) return;
    const rest = 1 - share;
    const gone = 1 - quick.pow_wide(rest, 2.4);
    const count = 3 + @as(usize, @intFromBool(air.level > 0)) + @intFromBool(strong > 0.9);
    for (tongues[0..count], 0..) |tongue, nth| {
        if (before != (tongue.side > 0)) continue;
        const wide = tongue.on * tongue.far * strong * gone;
        const off = tongue.side * (4 + tongue.far * 0.55 * strong * gone);
        const from = place.point(long * tongue.along + wide, off);
        // up and down it goes out to both sides
        const sideways = place.upright();
        const on = if (sideways) tongue.side else tongue.on * place.leans(0);
        const slant = if (sideways) 0.2 else tongue.side * 0.34;
        const all: i32 = @round((tongue.far * 0.8 + 4) * (0.7 + 0.3 * strong));
        var i: i32 = -2;
        while (i < all) : (i += 1) {
            const at = num(i) / num(all);
            const bulge = trig.sin(std.math.pi * @min(1, (at + 0.16) * 0.87));
            const swell = quick.pow_wide(@max(0, bulge), 0.8);
            const ragged = 0.55 + 0.8 * grain.soft(num(i) * 1.3, num(nth * 9 + air.seed), 6);
            const settled = quick.pow_wide(rest, 0.6);
            const high = 1.25 * tongue.high * strong * settled * swell * ragged;
            const top: u32 = @round(high);
            for (0..top) |z| {
                const up = num(z);
                const drifts = num(i) * 0.9 + num(frame) * 0.5;
                const holes = grain.soft(drifts, up * 1.3 + num(nth) * 5, 3);
                const thin = 0.25 * @abs(up / @max(1, high) - 0.45) * at;
                if (holes < share * 1.25 - 0.35 + thin) continue;
                const low = up < high * 0.45 or (high - up < 1.2 and share > 0.5);
                pen.put(
                    @round(from[0]) + @round(num(i) * on * 0.98),
                    @round(from[1]) + @round(num(i) * slant) - up,
                    if (low) .wine else .rust,
                );
            }
        }
    }
}

/// what stands up out of the ground: px long, how strong the blow was, frames it stands
pub const Raised = struct { long: f64, strong: f64, life: f64 };

/// the turf torn open along the girder and rolled back: the lip behind it, or the one before
pub fn lip(scratch: *Scratch, place: Place, torn: Raised, frame: u32, before: bool) void {
    const long, const strong, const life = .{ torn.long, torn.strong, torn.life };
    const film = num(frame);
    if (film >= life) return;
    const up = risen(film, life, 7);
    const side: f64 = if (before) 1 else -1;
    const last: i32 = @as(i32, @round(long)) + 5;
    var along: i32 = -3;
    while (along < last) : (along += 1) {
        const ends = @min(1, num(along + 4) / 9, (long + 5 - num(along)) / 9);
        const uneven = 4 + 9 * grain.soft(num(along) * 0.55 + 20, side * 9, 3);
        const lower: f64 = if (before) 0.7 else 1;
        const high: i32 = @round(uneven * strong * up * ends * lower);
        const cut = grain.at(@divFloor(along, 7), @intFromFloat(side), 6) > 0.84;
        var z: i32 = -1;
        while (z < if (cut) 0 else high) : (z += 1) {
            const color = sod(along, z, high);
            const aside: f64 = if (before) 9 else -5;
            if (place.upright()) {
                const x, const y = place.point(num(along), side * (6 + num(z)));
                scratch.put(@round(x), @round(y), color);
            } else {
                const x, const y = place.point(num(along), aside);
                scratch.put(@round(x), @round(y) - num(z), color);
            }
        }
    }
}

fn sod(along: i32, z: i32, high: i32) Color {
    if (z == high - 1) return .lime;
    if (z >= high - 4) return .green;
    const pair = @divFloor(along, 2);
    if (z == high - 5 and grain.at(pair, 3, 0) > 0.5) return .ink;
    const dark = num(z) < num(high) * 0.35 or grain.at(pair, z, 4) > 0.6;
    return if (dark) .wine else .rust;
}

// up past its height, still, down again in its last frames
fn risen(film: f64, life: f64, falls: f64) f64 {
    if (film < 2) return @min(1.15, 0.5 + 0.35 * film);
    return if (film < life - falls) 1 else (life - film) / falls;
}

/// earth pressed up through the lattice, wedge by wedge, turf on the near side; `odd`: those
/// before the beam
pub fn wedges(scratch: *Scratch, place: Place, pressed: Raised, frame: u32, odd: bool) void {
    const long, const strong, const life = .{ pressed.long, pressed.strong, pressed.life };
    const count: usize = @round(long / 10);
    for (0..count) |n| {
        if ((n % 2 == 1) != odd) continue;
        const film = num(frame) - num(n) * 0.6;
        if (film < 0 or film >= life) continue;
        const i: i32 = @intCast(n);
        const up = if (film < 2) @min(1.12, 0.45 + film * 0.4) else risen(film, life, 6);
        const high = (13 + 5 * grain.at(i, 4, 0)) * strong * up;
        const face = place.leans(0);
        const lean: f64 = (if (odd) @as(f64, 1.5) else -2) * face;
        const sides: [2]f64 = if (place.upright()) .{ -7, 7 } else .{ -3, 5 };
        const foot = place.point(6 + num(n) * 10, sides[@intFromBool(odd)]);
        for (0..@intFromFloat(@round(high))) |level| {
            const z = num(level);
            const half = 5.6 * (1 - z / high) + 0.4;
            var a: i32 = -6;
            while (a <= 6) : (a += 1) {
                if (@abs(num(a)) > half) continue;
                scratch.put(
                    @round(foot[0]) + @round(num(a) + lean * z / high),
                    @round(foot[1]) - z,
                    wedge(a, @intCast(level), i, num(a) * face, half),
                );
            }
        }
    }
}

fn wedge(a: i32, z: i32, nth: i32, side: f64, half: f64) Color {
    if (side < -half + 2.4) return if (grain.at(a, z, nth) > 0.3) .lime else .green;
    if (side < -half + 3.4) return .green;
    const dark = grain.at(@divFloor(a, 2), @divFloor(z, 2), nth + 5) > 0.72;
    return if (side > half * 0.35 or dark) .wine else .rust;
}

fn num(whole: anytype) f64 {
    return @floatFromInt(whole);
}
