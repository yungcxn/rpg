//! the third level's blow behind him: the way the oldest shape takes, the scales that fly after it

const std = @import("std");
const form_pack = @import("form_pack");
const trig = @import("engine:trig.zig");
const number = @import("../../base/number.zig");
const AlienShape = @import("Shape.zig");
const scales = @import("scales.zig");

/// frames of two ticks: it closes over his shoulder, strikes, holds there, swims home
pub const frames = 20;
pub const strikes_at = 7;
const closed_by = 5;
pub const home_from = 12;

/// px from his feet where it closes, and where it strikes with nobody there to measure by
const Places = std.EnumArray(form_pack.Facing, [2]f64);
const shoulder: Places = .init(.{ .down = .{ 9, -32 }, .up = .{ 8, -10 }, .right = .{ -13, -20 } });
pub const strikes_far: Places = .init(.{
    .down = .{ 3, -58 },
    .up = .{ 4, 12 },
    .right = .{ -34, -16 },
});

/// where it is in a frame, px from his feet, and how far it has closed, 0 to 1
pub const Place = struct { at: [2]f64, there: f64 };

/// `from`: where its school swims, `to`: the near side of whom it strikes
pub fn place(frame: usize, facing: form_pack.Facing, from: [2]f64, to: [2]f64) Place {
    const over = shoulder.get(facing);
    const at: f64 = @floatFromInt(frame);
    if (frame < closed_by) {
        const share = scales.eased((at + 1) * (1.0 / 5.0));
        return .{ .at = between(from, over, share), .there = share * 0.55 };
    }
    if (frame < home_from) {
        const gone = @min(1, (at - 4) * (1.0 / 3.0));
        const share = gone * @sqrt(gone);
        return .{ .at = between(over, to, share), .there = 0.55 + 0.45 * share };
    }
    const left = 1 - scales.eased((at - 11) * (1.0 / 8.0));
    var out: Place = .{ .at = between(from, to, left), .there = left };
    out.at[1] -= 9 * trig.sin(std.math.pi * left);
    return out;
}

fn between(from: [2]f64, to: [2]f64, share: f64) [2]f64 {
    return .{ number.mix(from[0], to[0], share), number.mix(from[1], to[1], share) };
}

/// scales in the air between where it closed and where it is
pub fn streak(shape: *AlienShape, frame: usize, facing: form_pack.Facing, at: [2]f64) void {
    if (frame < closed_by or frame >= home_from) return;
    const over = shoulder.get(facing);
    const late: f64 = @floatFromInt(frame);
    for (0..9) |nth| {
        const back = @as(f64, @floatFromInt(nth % 5)) * (1.0 / 5.0);
        const aside = (@as(f64, @floatFromInt(nth % 3)) - 1) * 3 * (1 - back);
        const on = between(at, over, back);
        const own: [2]f64 = if (facing == .right)
            .{ on[0], on[1] + aside }
        else
            .{ on[0] + aside, on[1] };
        scales.scale(shape, .{
            .at = own,
            .angle = angle(facing),
            .long = 6 - 2 * back,
            .turn = @as(f64, @floatFromInt(nth)) + late * 0.5,
            .wide = 1.5,
        });
    }
    shape.outline(.ink);
}

/// the way it strikes, degrees
pub fn angle(facing: form_pack.Facing) f64 {
    return switch (facing) {
        .right => 180,
        .down => -90,
        .up => 90,
    };
}
