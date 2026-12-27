//! slabs of the old road, tipped up out of the ground by the third Bridgebreaker

// ported from agent/workfiles/art/weapons/bridgebreaker.py block, plate_up, slabs and stub;
// `frame` is two ticks
const std = @import("std");
const cyborg_ink = @import("../../form/cyborg/ink.zig");
const trig = @import("engine:trig.zig");
const Color = @import("palette").Color;
const Scratch = @import("../../form/cyborg/Scratch.zig");
const Cutout = @import("../Cutout.zig");
const grain = @import("../../base/grain.zig");
const Place = @import("Place.zig");
const Raised = @import("ground.zig").Raised;

const Slab = struct {
    long: f64,
    thick: f64,
    /// px of its top that are seen
    deep: f64,
    degrees: f64,
    /// a worn line runs along it
    lined: bool,
    seed: i32,
};

/// hinged at `at` and tipped up
fn block(scratch: *Scratch, at: [2]f64, face: f64, slab: Slab) void {
    const angle = std.math.degreesToRadians(slab.degrees);
    const flat = trig.cos(angle);
    const up = trig.sin(angle);
    const steps: usize = @round(slab.long * 2);
    var j: i32 = @round(slab.deep);
    while (j >= 0) : (j -= 1) for (0..steps + 1) |i| {
        const u = num(i) / 2;
        if (u > slab.long - 2 * grain.at(@divFloor(j, 2), slab.seed, 0)) continue;
        const x = @round(u * flat) * face;
        const y = @round(-u * up) - num(j);
        scratch.put(at[0] + x, at[1] + y, top(slab, u, j));
    };
    for (0..@intFromFloat(@round(slab.thick * 2))) |m| for (0..steps + 1) |i| {
        const u = num(i) / 2;
        const q = num(m) / 2;
        const whole: i32 = @trunc(u);
        const layer: i32 = @trunc(q);
        if (q > slab.thick * (0.6 + 0.55 * grain.soft(num(whole), num(slab.seed), 3))) continue;
        if (u > slab.long - 2.5 * grain.at(layer, slab.seed + 1, 0)) continue;
        const color: Color = color: {
            if (q < 1.2) break :color .sky;
            if (grain.at(@divFloor(whole, 3), @divFloor(layer, 2), slab.seed + 2) > 0.86) {
                break :color .sky;
            }
            const dark = grain.at(@divFloor(whole, 2), @divFloor(layer, 2), slab.seed) > 0.55;
            break :color if (dark or q > slab.thick * 0.7) .wine else .rust;
        };
        const x = @round(u * flat + q * up) * face;
        scratch.put(at[0] + x, at[1] + @round(-u * up + q * flat), color);
    };
}

fn top(slab: Slab, u: f64, j: i32) Color {
    const line = slab.lined and @abs(num(j) - slab.deep / 2) < 1.1 and cyborg_ink.wrap(u, 13) < 8;
    if (line) return .sand;
    if (num(j) >= slab.deep - 0.5) return .snow;
    const whole: i32 = @trunc(u);
    const chipped = grain.at(@divFloor(whole, 2), @divFloor(j, 2), slab.seed) > 0.84;
    return if (chipped) .blue else .navy;
}

pub const plate_frames = 24;

/// one slab where the nose went in; it falls back on its face
pub fn plate(scratch: *Scratch, place: Place, long: f64, degrees: f64, seed: u8, frame: u32) void {
    const film = num(frame);
    const life = plate_frames;
    if (frame >= life) return;
    const sinks = if (frame < life - 4) 1 else 1 - square((film - life + 4) / 4);
    const share = if (film < 3) @min(1.12, 0.45 + 0.35 * film) else sinks;
    block(scratch, .{ @round(place.at[0]), @round(place.at[1]) + 1 }, place.leans(seed), .{
        .long = long,
        .thick = 5,
        .deep = 8,
        .degrees = degrees * @max(0, share),
        .lined = true,
        .seed = 3,
    });
}

/// plates tip up on both sides of the break: great ones behind it, stumps before it
pub fn slabs(scratch: *Scratch, place: Place, broken: Raised, frame: u32, before: bool) void {
    const long, const strong, const life = .{ broken.long, broken.strong, broken.life };
    const count: usize = @max(2, @as(usize, @round(long / 21)));
    // the furthest from the viewer first
    for (0..count) |k| {
        const n = if (place.dir == .down) k else count - 1 - k;
        const i: i32 = @intCast(n);
        const along = if (before)
            13 + num(n) * 21 + 6 * grain.at(i, 13, 0)
        else
            4 + num(n) * 21 + 5 * grain.at(i, 3, 0);
        const film = num(frame) - along / 22;
        if (film < 0 or film >= life) continue;
        const stands = 1 + 0.06 * trig.sin(film * 1.4) * @max(0, 1 - film / 9);
        const later = if (film < life - 5) stands else (life - film) / 5;
        const share = if (film < 2) @min(1.15, 0.4 + 0.4 * film) else later;
        const sides: [2]f64 = if (place.upright()) .{ -6, 6 } else .{ -4, 10 };
        const aside = sides[@intFromBool(before)];
        const foot = place.point(along, aside);
        const own_side: f64 = if (before) 1 else -1;
        const face: f64 = if (place.upright()) own_side else place.leans(0);
        const tipped = if (before) 24 + 30 * grain.at(i, 16, 0) else 38 + 34 * grain.at(i, 6, 0);
        block(scratch, .{ @round(foot[0]), @round(foot[1]) + 1 }, face, .{
            .long = strong * if (before)
                8 + 6 * grain.at(i, 15, 0)
            else
                17 + 9 * grain.at(i, 5, 0),
            .thick = 5,
            .deep = if (before) 5 else 9,
            .degrees = tipped * share,
            .lined = !before and n % 2 == 0,
            .seed = if (before) i + 50 else i,
        });
    }
}

const stub_frames = 30;

/// a post off the rail: it comes down on its point and stays stuck
pub fn stub(scratch: *Scratch, place: Place, nth: u8, frame: u32) void {
    if (frame > stub_frames) return;
    const film = num(frame);
    const face = place.leans(nth);
    const flies = 7 + 2 * num(nth);
    const share = @min(1, film / flies);
    const high = 30 * (1 - share) * (0.4 + share) + 14 * trig.sin(std.math.pi * share);
    const degrees = if (frame <= stub_frames - 4)
        260 * (1 - share) + 62 + 14 * num(nth)
    else
        20;
    const turn: Cutout.Turn = .of(if (face > 0) -degrees else degrees - 180);
    const at = [2]f64{ @round(place.at[0] - (1 - share) * 22 * face), @round(place.at[1] - high) };
    for (0..18) |i| for (0..5) |j| {
        const along = num(i) / 2;
        const across = num(j) / 2 - 1;
        const off = turn.at(along, across);
        if (share == 1 and off[1] > 0) continue;
        const side: Color = if (across < 0) .sky else .blue;
        const color = if (along > 6) .snow else side;
        scratch.put(at[0] + num(off[0]), at[1] + num(off[1]), color);
    };
}

fn square(x: f64) f64 {
    return x * x;
}

fn num(whole: anytype) f64 {
    return @floatFromInt(whole);
}
