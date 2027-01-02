//! the rams of the flock: black in the face, eyes lit, their coats hang in dirty ropes

// herd.txt is the picked drawing, a letter a px, six gallop frames a view (written by
// agent/workfiles/art/weapons/reach_held.py beast, going, coming)
const std = @import("std");
const Color = @import("palette").Color;
const grain = @import("../../base/grain.zig");

pub const View = enum { ram, ewe, going, coming };
pub const frames = 6;
const wide = 36;
const high = 30;
// the px between its feet in a frame
const foot = [2]i32{ 17, 26 };

const Frame = [high][wide]Color;
const drawn: [std.enums.values(View).len * frames]Frame = blk: {
    @setEvalBranchQuota(200_000);
    const text = @embedFile("herd.txt");
    var out: [std.enums.values(View).len * frames]Frame = undefined;
    for (&out, 0..) |*frame, i| for (frame, 0..) |*row, y| for (row, 0..) |*px, x| {
        px.* = color_of(text[(i * high + y) * (wide + 1) + x]);
    };
    break :blk out;
};

// how late each px comes out of the dust
const grits: [high][wide]f32 = blk: {
    @setEvalBranchQuota(1_000_000);
    var out: [high][wide]f32 = undefined;
    for (&out, 0..) |*row, y| for (row, 0..) |*grit, x| {
        const across = @as(i32, @intCast(x)) - foot[0];
        const up = @as(i32, @intCast(y)) - foot[1];
        grit.* = @floatCast(grain.soft(@floatFromInt(across), @floatFromInt(up), 7));
    };
    break :blk out;
};

fn color_of(letter: u8) Color {
    return switch (letter) {
        '.' => .clear,
        'W' => .snow,
        'b' => .blue,
        'k' => .ink,
        'n' => .navy,
        'o' => .orange,
        's' => .sand,
        'u' => .rust,
        'w' => .wine,
        'y' => .sky,
        else => unreachable,
    };
}

/// the ram with its feet at `at`; `there` 0 to 1 is how much of it has come out of the dust,
/// horns and face first, `gone` how much has torn back to it
pub fn draw(
    pen: anytype,
    eyes: @TypeOf(pen),
    at: [2]f64,
    view: View,
    frame: usize,
    left: bool,
    there: f64,
    gone: f64,
) void {
    const px = &drawn[@as(usize, @backingInt(view)) * frames + frame % frames];
    const whole = there >= 1 and gone <= 0;
    for (px, 0..) |*row, y| for (row, 0..) |color, x| {
        if (color == .clear) continue;
        const across = @as(i32, @intCast(x)) - foot[0];
        const up = @as(i32, @intCast(y)) - foot[1];
        if (!whole) {
            const grit = grits[y][x];
            const face = is_face(view, across, up, there);
            if (there < 1 and !face and grit > there * 1.3 - 0.3) continue;
            if (grit < gone * 1.1 - 0.1) continue;
        }
        const side = if (left) -across else across;
        const by = if (is_eye(view, x, y, color)) eyes else pen;
        by.put(at[0] + @as(f64, @floatFromInt(side)), at[1] + @as(f64, @floatFromInt(up)), color);
    };
}

// what comes out first: the face, from behind only the horns are seen
fn is_face(view: View, across: i32, up: i32, there: f64) bool {
    const aside: f64 = @floatFromInt(across);
    return switch (view) {
        .ram, .ewe => aside > 15 - there * 34,
        .coming => @abs(aside) < there * 32,
        .going => @as(f64, @floatFromInt(up)) < there * 34 - 26,
    };
}

// the lit px of a face, they shine by night
fn is_eye(view: View, x: usize, y: usize, color: Color) bool {
    if (color != .sand and color != .orange) return false;
    return switch (view) {
        .ram => x >= 30 and y >= 16,
        .ewe => x >= 27 and y >= 16,
        .coming => x >= 14 and x <= 20,
        .going => false,
    };
}
