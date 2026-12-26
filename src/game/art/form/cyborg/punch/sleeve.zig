//! the punch's machine arm: upper arm, sleeve, plates and fist, one outlined thing at any angle

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const Scratch = @import("../Scratch.zig");

const Color = palette.Color;

pub const Joints = struct { shoulder: [2]f64, elbow: [2]f64, fist: [2]f64 };

pub const Plate = struct {
    // its hinge on the sleeve: 0 the elbow, 1 the fist
    hinge: f64,
    // -1 above, 1 below
    side: f64,
    long: f64,
    // degrees it stands off the sleeve
    open: f64,
};

/// his own arm under the sleeve, by his body's level
pub const upper_arms = [3][2]Color{ .{ .sand, .rust }, .{ .purple, .navy }, .{ .purple, .navy } };

pub const How = struct {
    upper_arm: *const [2]Color = &upper_arms[0],
    // 0 home at the elbow, 1 slammed up to the knuckles
    slid: f64 = 0,
    size: f64 = 1,
    lit: ?[]const Color = null,
    plates: []const Plate = &.{},
    // nothing is drawn under it
    floor: f64,
};

pub fn draw(on: anytype, scratch: *Scratch, joint: Joints, how: How) void {
    const pen = cyborg_ink.in_light(on, how.lit orelse &.{});
    const shell: []const Color = how.lit orelse &.{ .peach, .pink, .purple };
    cyborg_ink.bar(scratch, joint.shoulder, joint.elbow, 3, 3, how.upper_arm);
    cyborg_ink.bar(scratch, joint.elbow, joint.fist, 3, 3, how.upper_arm);
    const dx = joint.fist[0] - joint.elbow[0];
    const dy = joint.fist[1] - joint.elbow[1];
    const long = @max(1, trig.hypot(dx, dy));
    const along = [2]f64{ dx / long, dy / long };
    const over = [2]f64{ along[1], -along[0] };
    const home = cyborg_ink.mix(joint.elbow, joint.fist, how.slid * 0.4);
    const front = cyborg_ink.mix(joint.elbow, joint.fist, 0.62 + how.slid * 0.2);
    const back = std.math.radiansToDegrees(trig.atan2(-dy, -dx));
    for (how.plates) |plate| {
        if (plate.open <= 0) continue;
        const hinge = cyborg_ink.mix(joint.elbow, joint.fist, plate.hinge);
        const root = off(hinge, over, -plate.side * 3);
        const tip = cyborg_ink.polar(root, back - plate.side * plate.open, plate.long);
        const tones = if (how.lit != null) shell[1..3] else shell[0..2];
        cyborg_ink.bar(scratch, root, tip, 2.4, 1.6, tones);
    }
    cyborg_ink.bar(scratch, home, front, 5 * how.size, 6 * how.size, shell);
    scratch.lay(pen, .ink, how.floor);
    const half = 3 * how.size;
    const knuckle: []const Color = how.lit orelse &.{ .snow, .sky, .purple };
    const face = off(joint.fist, along, half);
    const heel = off(joint.fist, along, -half * 0.8);
    cyborg_ink.bar(scratch, heel, face, half * 2, half * 2 - 0.6, knuckle);
    scratch.lay(pen, .ink, how.floor);
    for ([_]f64{ -0.4, 0.45 }) |lane| {
        const p = off(face, over, half * lane);
        pen.put(p[0], p[1], .ink);
        const q = off(p, along, -1);
        pen.put(q[0], q[1], if (how.lit) |lit| lit[lit.len - 1] else .purple);
    }
}

/// how the plates stand open, `wide` 0 to 1: another way every stage; `upper`: which goes first
pub fn kicked(out: *[6]Plate, stage: usize, wide: f64, upper: bool) []const Plate {
    if (wide == 0) return &.{};
    switch (stage) {
        0 => {},
        1 => out[0] = .{ .hinge = 0.7, .side = -1, .long = 6, .open = 75 * wide },
        2 => {
            const first: f64 = if (upper) -1 else 1;
            out[0] = .{ .hinge = 0.7, .side = first, .long = 7, .open = 70 * wide };
            out[1] = .{ .hinge = 0.2, .side = -first, .long = 5, .open = 50 * wide };
        },
        3 => for ([_]f64{ -1, 1 }, 0..) |side, k| {
            out[k] = .{ .hinge = 0.75, .side = side, .long = 4, .open = 95 * wide };
        },
        4 => for ([_]f64{ -1, 1 }, 0..) |side, k| {
            out[2 * k] = .{ .hinge = 0.8, .side = side, .long = 7, .open = 125 * wide };
            out[2 * k + 1] = .{ .hinge = 0.6, .side = side, .long = 6, .open = 60 * wide };
        },
        else => for ([_]f64{ -1, 1 }, 0..) |side, k| for (0..3) |n| {
            const down: f64 = cyborg_ink.float(n);
            out[3 * k + n] = .{
                .hinge = 0.75 - 0.35 * down,
                .side = side,
                .long = (if (side < 0) @as(f64, 8) else 5) - 1.5 * down,
                .open = (58 - 8 * down) * wide,
            };
        },
    }
    return out[0..([_]usize{ 0, 1, 2, 2, 4, 6 })[stage]];
}

fn off(at: [2]f64, way: [2]f64, by: f64) [2]f64 {
    return .{ at[0] + way[0] * by, at[1] + way[1] * by };
}
