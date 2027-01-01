//! how his crows bear a big weapon: its way through the air, where each of them has hold of it

// as picked: class Borne of agent/workfiles/art/zombie/arrive.py, a frame of it is two ticks
const std = @import("std");
const form_pack = @import("form_pack");
const layout = @import("engine:shader/layout.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const fight_form_zombie = @import("../../../fight/form/zombie.zig");

const Set = fight_form_zombie.Set;

/// ticks till it stands there, and the one of them on which they let go of it
pub const comes_ticks = 32;
pub const lets_go_at = 22;
/// ticks till what they fetch is as high as it came from, and till nobody sees it any more
const leaves_ticks = 28;
pub const fetched_ticks = 46;
/// ticks they are seen once they let go
pub const parts_ticks = 90;

const high = 92;
const drops = 18;

/// px it is off its place: against the way it came from, and up
pub const Off = struct { back: f32 = 0, up: f32 = 0 };

/// `tick` of its way to him
pub fn coming(tick: u8) Off {
    if (tick >= comes_ticks) return .{};
    const gone = @as(f32, @floatFromInt(tick));
    if (tick < lets_go_at) {
        const left = 1 - gone / lets_go_at;
        const far = left * left * left;
        return .{ .back = 34 * far, .up = drops + (high - drops) * far };
    }
    const fell = (gone - lets_go_at) / (comes_ticks - lets_go_at);
    return .{ .up = drops * (1 - fell * fell) };
}

/// `tick` of its way off: they pull it away slowly, then it goes ever faster
pub fn leaving(tick: u8) Off {
    const share = @as(f32, @floatFromInt(tick)) / leaves_ticks;
    const root = @sqrt(share);
    return .{ .back = 26 * share * @sqrt(root), .up = high * share * root };
}

/// the tick of its way off on which it is `up` px high
pub fn leaves_from(up: f32) u8 {
    for (0..leaves_ticks) |tick| {
        const own: u8 = @intCast(tick);
        if (leaving(own).up >= up) return own;
    }
    return leaves_ticks;
}

/// what shines on it while it is up there: less and less of it reaches the ground
pub fn lit(light: layout.Light, off: Off, left: bool) layout.Light {
    var out = light;
    out.x += if (left) off.back else -off.back;
    out.height += off.up;
    out.radius *= @max(0, 1 - off.up / high);
    return out;
}

pub const birds = 5;
// along its top, and px they hang under it
const along = [birds]f32{ 0, 0.32, 0.66, 1, 0.82 };
const under = [birds]f32{ 6, 0, -2, 2, 7 };
// px a frame each flies off once it let go
const flies = [birds][2]f32{
    .{ 2.6, 2.2 }, .{ -2.4, 2.7 }, .{ 3.4, 1.6 }, .{ 2.1, 3.1 }, .{ -3.2, 1.9 },
};
// less room than this they do not have side by side
const wide_least = 26;

/// where they have hold of it: px of its top from his feet, ahead of him and up
pub const Grip = struct { i8, i8, u8 };
/// what lies in the grass somewhere, as wide as they are
pub const small: Grip = .{ -13, 13, 10 };

/// px ahead of his feet and up the `nth` has hold of it
pub fn spot(grip: Grip, nth: usize) [2]f32 {
    const from: f32 = @floatFromInt(grip[0]);
    const to: f32 = @floatFromInt(grip[1]);
    const wide = @max(wide_least, to - from);
    const middle = (from + to) / 2;
    const up: f32 = @floatFromInt(grip[2]);
    return .{ middle + (along[nth] - 0.5) * wide, up - under[nth] };
}

/// px the `nth` has flown off, across and up, `ticks` after it let go
pub fn parted(nth: usize, ticks: u8) [2]f32 {
    const frames = @as(f32, @floatFromInt(ticks)) / 2;
    return .{ flies[nth][0] * frames, flies[nth][1] * frames };
}

/// of a facing, by level
const Grips = [zombie_pack.levels]Grip;
const Sides = std.EnumArray(form_pack.Facing, Grips);

pub fn grip_of(set: Set, facing: form_pack.Facing, level: u2) Grip {
    return grips.getPtrConst(set).get(facing)[level - 1];
}

// measured on what is drawn as he stands (view/form/zombie/bearers_drawn.zig holds them to it)
const grips = std.EnumArray(Set, Sides).init(.{
    // it is in him
    .sword = .initFill(@splat(.{ 0, 0, 0 })),
    .door = .init(.{
        .right = .{ .{ -20, 10, 32 }, .{ -36, -3, 28 }, .{ -44, -7, 27 } },
        .down = .{ .{ -9, 8, 31 }, .{ -12, 10, 37 }, .{ -12, 11, 39 } },
        .up = .{ .{ 3, 22, 33 }, .{ -13, 8, 11 }, .{ -15, 9, 11 } },
    }),
    .shovel = .init(.{
        .right = .{ .{ -5, 36, 15 }, .{ -11, 41, 15 }, .{ -14, 43, 17 } },
        .down = .{ .{ -12, 15, 10 }, .{ -16, 13, 13 }, .{ -18, 16, 13 } },
        .up = .{ .{ -13, 1, 34 }, .{ -13, 5, 34 }, .{ -20, 4, 38 } },
    }),
    .telly = .init(.{
        .right = .{ .{ 7, 22, 27 }, .{ -34, -7, 39 }, .{ -40, -8, 51 } },
        .down = .{ .{ -20, -5, 26 }, .{ -5, 23, 52 }, .{ -6, 28, 68 } },
        .up = .{ .{ 5, 22, 28 }, .{ -26, 4, 11 }, .{ -32, 4, 20 } },
    }),
    .arm = .init(.{
        .right = .{ .{ 1, 18, 16 }, .{ 1, 25, 15 }, .{ 6, 30, 22 } },
        .down = .{ .{ -17, -2, 11 }, .{ -17, -4, 11 }, .{ -22, -4, 13 } },
        .up = .{ .{ 3, 17, 16 }, .{ 5, 28, 15 }, .{ 11, 26, 29 } },
    }),
    .irons = .init(.{
        .right = .{ .{ -38, -2, 14 }, .{ -39, -18, 19 }, .{ -45, -16, 22 } },
        .down = .{ .{ -21, -8, 32 }, .{ -26, -5, 37 }, .{ -38, -9, 40 } },
        .up = .{ .{ 5, 18, 4 }, .{ 5, 26, 6 }, .{ -8, 37, 6 } },
    }),
    .gallows = .init(.{
        .right = .{ .{ 13, 38, 44 }, .{ 13, 42, 51 }, .{ 14, 51, 57 } },
        .down = .{ .{ -27, -13, 36 }, .{ -28, -13, 42 }, .{ -30, -14, 48 } },
        .up = .{ .{ 11, 28, 51 }, .{ 12, 31, 60 }, .{ 12, 39, 67 } },
    }),
    .candelabra = .init(.{
        .right = .{ .{ 1, 27, 43 }, .{ 6, 27, 50 }, .{ -5, 34, 52 } },
        .down = .{ .{ -24, 2, 43 }, .{ -21, 0, 50 }, .{ -31, 8, 52 } },
        .up = .{ .{ -8, 18, 50 }, .{ -5, 16, 58 }, .{ -15, 24, 60 } },
    }),
    .plough = .init(.{
        .right = .{ .{ -59, -3, 21 }, .{ -66, -18, 22 }, .{ -66, -44, 35 } },
        .down = .{ .{ -6, 6, 55 }, .{ -13, 7, 59 }, .{ -15, 16, 61 } },
        .up = .{ .{ -2, 5, 10 }, .{ -2, 5, 10 }, .{ -3, 16, 10 } },
    }),
    .casket = .init(.{
        .right = .{ .{ -30, -13, 32 }, .{ -33, -14, 39 }, .{ -38, -14, 46 } },
        .down = .{ .{ -13, 3, 36 }, .{ -15, 5, 42 }, .{ -17, 7, 48 } },
        .up = .{ .{ -23, -7, 31 }, .{ -26, -8, 35 }, .{ -32, -7, 44 } },
    }),
});

test "it comes down to him, they let go of it just over its place, and off it only rises" {
    const t = std.testing;
    var before = coming(0);
    try t.expectEqual(high, before.up);
    for (1..comes_ticks + 1) |tick| {
        const now = coming(@intCast(tick));
        try t.expect(now.up < before.up or tick == lets_go_at);
        try t.expect(now.back <= before.back);
        before = now;
    }
    try t.expectEqual(Off{}, before);
    try t.expectEqual(drops, coming(lets_go_at).up);
    for (1..fetched_ticks) |tick| {
        const now = leaving(@intCast(tick));
        try t.expect(now.up > leaving(@intCast(tick - 1)).up);
    }
    // cut short on its way down it is taken up again from where it is
    for (0..comes_ticks + 1) |tick| {
        const up = coming(@intCast(tick)).up;
        const from = leaving(leaves_from(up)).up;
        try t.expect(@abs(from - up) < 6);
    }
}
