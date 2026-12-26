//! one light thing in the air: a feather, a flake of ash, an ember; it sways as it goes

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const crumbs = @import("../gun/piece/crumbs.zig");

const Drifting = @This();

at: [2]f64,
up: f64,
/// px a frame along the field, up; how much slower up it gets, how much of its speed it keeps
drift: [2]f64,
rise: f64,
falls: f64 = 0,
keeps: f64 = 1,
sways: f64,
/// 0 to 6: where in its swing and its turn it begins
phase: f64,
/// strip frames in the air at most, then on the ground
life: u32,
rest: u32 = 0,
colors: []const palette.Color,
shape: Shape,
/// px it is drawn long back along its flight, 0: its shape
long: f64 = 0,

const Shape = enum { flake, chip, quill, dot };

const flake = [_][2]i8{ .{ 0, 0 }, .{ 1, 0 }, .{ 0, 1 } };
const chip = [_][2]i8{ .{ 0, 0 }, .{ 1, 0 }, .{ 0, 1 }, .{ 1, 1 } };
const quill = [_][2]i8{ .{ 0, 0 }, .{ 1, 0 }, .{ 2, -1 }, .{ 3, -1 }, .{ 1, 1 } };
const dot = [_][2]i8{ .{ 0, 0 }, .{ 1, 0 } };

/// `steps`: frames since it came off, 1 on the first; it lies where it comes down
pub fn draw(thrown: *const Drifting, pen: anytype, which: crumbs.Which, steps: u32) void {
    var mote = thrown.*;
    var lies = false;
    for (1..@min(steps, mote.life + mote.rest) + 1) |n| {
        const frame: u32 = @intCast(n);
        if (frame >= mote.life) return;
        mote.step(cyborg_ink.float(frame));
        if (mote.up > 0 or mote.falls <= 0) continue;
        mote.up = 0;
        mote.life = frame + mote.rest;
        lies = true;
        break;
    }
    if (steps >= mote.life) return;
    const shown = switch (which) {
        .lying => lies,
        .flying => !lies,
        .behind => |line| !lies and mote.at[1] + crumbs.nearer < line,
        .before => |line| !lies and mote.at[1] + crumbs.nearer >= line,
    };
    if (!shown) return;
    const last = mote.colors.len - 1;
    const share = cyborg_ink.float(steps) / cyborg_ink.float(mote.life);
    const cooled: usize = @intFromFloat(share * cyborg_ink.float(mote.colors.len));
    const color = mote.colors[if (lies) last else @min(last, cooled)];
    const place: [2]f64 = .{
        number.half_even(mote.at[0]),
        number.half_even(mote.at[1]) - number.half_even(mote.up),
    };
    if (mote.long > 0 and !lies) {
        const flight: [2]f64 = .{ mote.drift[0], mote.drift[1] - mote.rise };
        return crumbs.streak(pen, place, flight, mote.long, .{ color, mote.colors[last] });
    }
    const swing: u32 = @intFromFloat(mote.phase * @as(f64, if (lies) 1 else 2));
    const quarter = if (lies) swing % 2 else (steps / 3 + swing) % 4;
    const spot: scraps_shape.Spot(@TypeOf(pen)) = .{ .pen = pen, .at = place };
    const cells: []const [2]i8 = switch (mote.shape) {
        .flake => &flake,
        .chip => &chip,
        .quill => &quill,
        .dot => &dot,
    };
    for (cells) |cell| {
        const x: f64 = @floatFromInt(cell[0]);
        const y: f64 = @floatFromInt(cell[1]);
        switch (quarter) {
            0 => spot.put(x, y, color),
            1 => spot.put(-y, x, color),
            2 => spot.put(-x, -y, color),
            else => spot.put(y, -x, color),
        }
    }
}

fn step(mote: *Drifting, frame: f64) void {
    mote.at[0] += mote.drift[0] + trig.sin(frame * 0.35 + mote.phase) * mote.sways;
    mote.at[1] += mote.drift[1];
    mote.up += mote.rise;
    mote.rise -= mote.falls;
    for (&mote.drift) |*speed| speed.* *= mote.keeps;
    if (mote.falls <= 0) mote.rise *= mote.keeps;
}

test "mote: up it lives its life, down it lies its rest, then it is gone" {
    const t = std.testing;
    const Count = struct {
        px: *usize,
        pub fn put(count: @This(), _: f64, _: f64, _: palette.Color) void {
            count.px.* += 1;
        }
    };
    var mote: Drifting = .{
        .at = .{ 40, 60 },
        .up = 20,
        .drift = .{ 0.5, 0 },
        .rise = 0,
        .falls = 0.5,
        .sways = 0.3,
        .phase = 2.4,
        .life = 30,
        .rest = 6,
        .colors = &.{ .red, .wine },
        .shape = .quill,
    };
    var flies: u32 = 0;
    var lies: u32 = 0;
    const counts = [_]*u32{ &flies, &lies };
    for (1..60) |steps| for ([_]crumbs.Which{ .flying, .lying }, counts) |which, count| {
        var px: usize = 0;
        mote.draw(Count{ .px = &px }, which, @intCast(steps));
        if (px > 0) count.* += 1;
    };
    // 20 px down at half a px a frame faster each: on step 10
    try t.expectEqual([2]u32{ 9, 6 }, [2]u32{ flies, lies });
    mote.falls = 0;
    var last: usize = 0;
    for (1..60) |steps| {
        var px: usize = 0;
        mote.draw(Count{ .px = &px }, .flying, @intCast(steps));
        if (px > 0) last = steps;
    }
    try t.expectEqual(29, last);
}
