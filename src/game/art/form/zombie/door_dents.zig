//! the dents in the zombie's door: each blow it took leaves the next one of its level, by the pen

// the door is a picture by its angle (sheet doorslab), its dents are laid over it by the numbers of
// that picture's face line (door_places.zig); agent/workfiles/art/zombie/game/dent.py is the rule
const palette = @import("palette");
const number = @import("../../base/number.zig");
const zombie_pack = @import("pack.zig");
const ZombieShape = @import("Shape.zig");

/// the side of the door that is seen, px round his feet
pub const Face = struct {
    /// its middle
    at: [2]f64,
    /// a px along its length, a px across it
    along: [2]f64,
    across: [2]f64,
};

const Dent = struct { at: [2]f64, wide: f64 };

/// the blows a door of that level has room for
pub const most = [zombie_pack.levels]u8{ 2, 3, 5 };
const dents = [zombie_pack.levels][]const Dent{
    &.{
        .{ .at = .{ 4, 1 }, .wide = 3.6 },
        .{ .at = .{ -3, -3 }, .wide = 3.8 },
    },
    &.{
        .{ .at = .{ 6, -3 }, .wide = 3.2 },
        .{ .at = .{ -3, 4 }, .wide = 3.4 },
        .{ .at = .{ -10, -4 }, .wide = 3 },
    },
    &.{
        .{ .at = .{ 9, -5 }, .wide = 3.4 },
        .{ .at = .{ -9, 5 }, .wide = 3.6 },
        .{ .at = .{ 8, 6 }, .wide = 3.2 },
        .{ .at = .{ -10, -5 }, .wide = 3.2 },
        .{ .at = .{ 0, 0 }, .wide = 4 },
    },
};
const Tones = struct { deep: palette.Color, rim: palette.Color };
const tones = [zombie_pack.levels]Tones{
    .{ .deep = .ink, .rim = .orange },
    .{ .deep = .ink, .rim = .wine },
    .{ .deep = .sand, .rim = .orange },
};

/// px along the door and across it the `nth` dent is at
pub fn place(level: u2, nth: usize) [2]f64 {
    return dents[level - 1][nth].at;
}

/// the first `count` of its level, nothing of a door seen on its edge
pub fn draw(shape: *ZombieShape, level: u2, count: usize, face: Face) void {
    const turned = face.along[0] * face.across[1] - face.across[0] * face.along[1];
    const on_edge = 0.06;
    if (@abs(turned) < on_edge) return;
    // an earlier one lies over a later one
    var nth = @min(count, dents[level - 1].len);
    while (nth > 0) {
        nth -= 1;
        beat(shape, level, dents[level - 1][nth], face, turned);
    }
}

fn beat(shape: *ZombieShape, level: u2, dent: Dent, face: Face, turned: f64) void {
    const along = face.along;
    const across = face.across;
    const wide = dent.wide + 0.9;
    var from: [2]i32 = undefined;
    var to: [2]i32 = undefined;
    for (&from, &to, 0..) |*first, *last, axis| {
        const half = (@abs(along[axis]) + @abs(across[axis])) * wide + 1;
        const middle = face.at[axis] + along[axis] * dent.at[0] + across[axis] * dent.at[1];
        first.* = @intFromFloat(@floor(middle - half));
        last.* = @intFromFloat(@ceil(middle + half));
    }
    const tone = tones[level - 1];
    var x = from[0];
    while (x <= to[0]) : (x += 1) {
        var y = from[1];
        while (y <= to[1]) : (y += 1) {
            const right = @as(f64, @floatFromInt(x)) - face.at[0];
            const down = @as(f64, @floatFromInt(y)) - face.at[1];
            const u = (right * across[1] - across[0] * down) / turned;
            const v = (along[0] * down - right * along[1]) / turned;
            const ragged = (number.noise(cut(u * 1.3), cut(v * 1.3), 5) - 0.5) * 1.8;
            const off = .{ u - dent.at[0], (v - dent.at[1]) * 1.2 };
            if (!within(off, dent.wide - ragged) or is_hole(level, u, v)) continue;
            const deep = within(off, dent.wide * 0.5 - ragged);
            shape.put(x, y, if (deep) tone.deep else tone.rim);
        }
    }
}

// nearer than `far` px, no root taken
fn within(off: [2]f64, far: f64) bool {
    return far > 0 and off[0] * off[0] + off[1] * off[1] < far * far;
}

fn cut(value: f64) i32 {
    return @intFromFloat(@trunc(value));
}

// one sees him through it there: nothing to dent
fn is_hole(level: u2, u: f64, v: f64) bool {
    return switch (level) {
        1 => within(.{ (u - 5) * 0.8, v + 0.5 }, 2.3),
        2 => within(.{ (u + 9) * 0.7, v - 5 }, 2.6) or
            within(.{ u - 9, (v + 4.5) * 1.4 }, 1.9),
        3 => within(.{ u - 3, (v - 6) * 1.1 }, 3.1) or
            within(.{ (u + 10) * 0.9, v + 6.5 }, 2.6),
        0 => unreachable,
    };
}

test {
    _ = @import("test_door_dents.zig");
}
