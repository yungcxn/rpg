//! the turf under the Hedgecutter's blows: a mown swath, the gash of a dull one, the split chop

// ported from agent/workfiles/art/weapons/hedgecutter.py mown, gash and split: all along x from
// `at`, a frame is two ticks
const std = @import("std");
const quick = @import("engine:quick.zig");
const Color = @import("palette").Color;
const grain = @import("../../base/grain.zig");

const Swath = struct {
    long: u32,
    /// px from its middle to its side
    wide: f64,
    seed: u8,
    /// it runs up or down the screen
    upright: bool,
};

const mown_frames = 90;
const mown_closes = 24;

/// stubble in rows, cut stalks across it, closing from its ends
pub fn shorn(pen: anytype, at: [2]f64, swath: Swath, frame: u32) void {
    const film: f64 = @floatFromInt(frame);
    const closed = @max(0, film - mown_frames + mown_closes) / mown_closes;
    const long: f64 = @floatFromInt(swath.long);
    for (0..swath.long) |i| {
        const along: i32 = @intCast(i);
        const share = @as(f64, @floatFromInt(i)) / long;
        if (frame <= 2 and share >= (film + 1) / 3) break;
        if (@abs(2 * share - 1) >= 1 - closed) continue;
        const half = half_at(swath, share, along);
        var across = -half;
        while (across <= half) : (across += 1) {
            const x, const y = if (swath.upright) .{ across, along } else .{ along, across };
            const spot = [2]f64{ @floatFromInt(x), @floatFromInt(y) };
            if (closed > 0 and !pen.kept(spot[0], spot[1], 1.2 - closed)) continue;
            const rim = if (swath.upright) @abs(across) == half else across == -half;
            const color: Color = if (rim) .green else stubble(x, y);
            const off = if (swath.upright) [2]f64{ spot[1], spot[0] } else spot;
            pen.put(at[0] + off[0], at[1] + off[1], color);
        }
    }
    if (closed < 0.5) for (0..swath.long / 6) |n| {
        if (frame > 5 + n % 7) stalk(pen, at, swath, @intCast(n));
    };
}

fn half_at(swath: Swath, share: f64, along: i32) i32 {
    const taper = @sqrt(@min(1, 5 * share, 5 * (1 - share)));
    const ragged = grain.at(along, 0, swath.seed) * 1.6 - 1;
    // the ground is seen at a slant
    const seen: f64 = if (swath.upright) 1 else 0.7;
    return @intFromFloat(@round(@max(0, (swath.wide * taper + ragged) * seen)));
}

fn stubble(x: i32, y: i32) Color {
    const row = @mod(y, 3);
    const place = @mod(x + @divFloor(y, 3), 3);
    if (row == 1 and place == 1) return .sand;
    const dark = if (row == 2) place != 0 else row == 1 and place == 0;
    return if (dark) .green else .lime;
}

fn stalk(pen: anytype, at: [2]f64, swath: Swath, n: i32) void {
    const share = 0.08 + 0.8 * grain.at(n, 1, swath.seed);
    const along = share * @as(f64, @floatFromInt(swath.long));
    const half: f64 = @floatFromInt(half_at(swath, share, 0));
    const across = (grain.at(n, 2, swath.seed) * 2 - 1) * half * 0.8;
    const slant: f64 = if (grain.at(n, 3, swath.seed) < 0.5) -1 else 1;
    for ([2]f64{ 1, 0 }) |under| for (0..5) |i| {
        const step: f64 = @floatFromInt(i);
        const down = @floor(slant * step / 3) + under;
        const dry: Color = if (i < 4) .sand else .orange;
        const color = if (under == 1) .green else dry;
        const off = if (swath.upright) [2]f64{ down, step } else [2]f64{ step, down };
        pen.put(at[0] + @round(along) + off[0], at[1] + @round(across) + off[1], color);
    };
}

const gash_frames = 48;
const gash_fades = 14;

/// a slit of dark earth, `at` its middle, a lip of torn sod on either side
pub fn gash(pen: anytype, at: [2]f64, level: u2, long: u32, seed: u8, frame: u32) void {
    const left: f64 = @floatFromInt(gash_frames -| frame);
    const share = left / gash_fades;
    const half: i32 = @intCast(long / 2);
    const deep: f64 = ([3]f64{ 1, 2, 3 })[level];
    var i = -half;
    while (i <= half) : (i += 1) {
        const off = @as(f64, @floatFromInt(@abs(i))) / @as(f64, @floatFromInt(half + 1));
        const wide = deep * (1 - off);
        const side: i32 = @intFromFloat(@round(wide / 2));
        if (grain.at(i, 5, seed) < 0.6) {
            faded(pen, at, .{ i, -side - 1 }, share, .green);
            faded(pen, at, .{ i + 1, side + 1 }, share, .rust);
        }
        var j = -side;
        while (j <= side) : (j += 1) {
            const lit = @as(f64, @floatFromInt(j)) >= wide / 2;
            faded(pen, at, .{ i, j }, share, if (lit) .rust else .wine);
        }
    }
    if (level == 2) for (0..5) |n| {
        const root: i32 = @intCast(n);
        const along: i32 = @intFromFloat(grain.at(root, 6, seed) * @as(f64, @floatFromInt(long)));
        const across = grain.at(root, 7, seed) * 7 - 3;
        faded(pen, at, .{ along - half, @intFromFloat(across) }, share, .sand);
    };
}

fn faded(pen: anytype, at: [2]f64, off: [2]i32, share: f64, color: Color) void {
    const x: f64 = @floatFromInt(off[0]);
    const y: f64 = @floatFromInt(off[1]);
    if (share < 1 and !pen.kept(x, y, share)) return;
    pen.put(at[0] + x, at[1] + y, color);
}

const split_frames = 64;
const split_closes = 18;
const jag_px = 5;

/// opened along the chop: dark earth, both lips folded up, it runs out from him
pub fn split(pen: anytype, at: [2]f64, level: u2, long: u32, seed: u8, frame: u32) void {
    const film: f64 = @floatFromInt(frame);
    const all: f64 = @floatFromInt(long);
    const closed = @max(0, film - split_frames + split_closes) / split_closes;
    const far: usize = @intFromFloat(@round(all * @min(1, (film + 1) / 4)));
    const deep: f64 = ([3]f64{ 1.8, 2.4, 3.2 })[level];
    for (0..far) |i| {
        const along: f64 = @floatFromInt(i);
        const wide = deep * quick.pow_wide(1 - along / all, 0.6) * (1 - closed) + 0.5;
        const bend: i32 = @intCast(i / jag_px);
        const share = @as(f64, @floatFromInt(i % jag_px)) / jag_px;
        const middle = std.math.lerp(jag(bend, seed), jag(bend + 1, seed), share);
        const side: i32 = @intFromFloat(@round(wide));
        var j = -side - 1;
        while (j <= side + 1) : (j += 1) {
            const across: f64 = @floatFromInt(j);
            const color: Color = color: {
                if (j == -side - 1) break :color .green;
                if (j >= side) break :color .rust;
                break :color if (@abs(across) < wide / 2) .ink else .wine;
            };
            pen.put(at[0] + along, at[1] + @round(middle + across * 0.7), color);
        }
    }
}

fn jag(bend: i32, seed: u8) f64 {
    return grain.at(bend, 9, seed) * 2.8 - 1.4;
}
