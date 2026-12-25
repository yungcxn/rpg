//! the air of the wide land's places as it is heard, a file a place, and what they share

const std = @import("std");
const Rng = @import("engine:Rng.zig");
const layout = @import("engine:shader/layout.zig");
const Heard = @import("Heard.zig");
const Where = @import("Where.zig");

const places = .{
    @import("place/sakura.zig"),
    @import("place/middle.zig"),
    @import("place/drowned.zig"),
    @import("place/pond.zig"),
    @import("place/heath.zig"),
    @import("place/coast.zig"),
    @import("place/harbour.zig"),
    @import("place/falls.zig"),
    @import("place/mast.zig"),
    @import("place/humming_line.zig"),
    @import("place/cablecar.zig"),
};

/// each place asks itself whether he is near enough to hear it
pub fn sounds(out: *Heard, where: Where, blow: f32) void {
    inline for (places) |place| place.sounds(out, where, blow);
}

/// tiles, right and bottom outside
pub const Box = struct {
    left: u16,
    top: u16,
    right: u16,
    bottom: u16,

    pub fn holds(box: Box, px: [2]f32) bool {
        const x = px[0] / layout.tile_px;
        const y = px[1] / layout.tile_px;
        return x >= @as(f32, @floatFromInt(box.left)) and
            x < @as(f32, @floatFromInt(box.right)) and
            y >= @as(f32, @floatFromInt(box.top)) and
            y < @as(f32, @floatFromInt(box.bottom));
    }
};

/// px, the middle of a giant's foot, from the first tile of its trunk on the painted map
pub fn foot_of(trunk: [2]u16) [2]f32 {
    return .{
        @floatFromInt((@as(u32, trunk[0]) + 2) * layout.tile_px + layout.tile_px / 2),
        @floatFromInt((@as(u32, trunk[1]) + 2) * layout.tile_px),
    };
}

/// something that happens at a thing of the place now and then: ticks since it began and its dice
pub const Event = struct { age: u32, bits: u32 };

pub fn event(tick: u32, salt: u32, thing: usize, slot: u32, percent: u32) ?Event {
    const own = Rng.hash(@intCast(thing), salt);
    const age = Rng.since_slotted(tick, own, slot, percent) orelse return null;
    return .{ .age = age, .bits = Rng.hash(tick -% age, own +% 1) };
}

/// 0 near .. 255 at `reach` px, and past it none
pub fn away(offset: [2]f32, reach: f32) ?u8 {
    const far = @sqrt(offset[0] * offset[0] + offset[1] * offset[1]);
    if (far >= reach) return null;
    return @intFromFloat(far / reach * 255);
}

/// did he come within `reach` px of a spot of the ground this tick
pub fn came_near(where: Where, spot: [2]f32, reach: f32) bool {
    const was = where.was orelse return false;
    const now = [2]f32{ spot[0] - where.at[0], spot[1] - where.at[1] };
    const then = [2]f32{ spot[0] - was[0], spot[1] - was[1] };
    return now[0] * now[0] + now[1] * now[1] < reach * reach and
        then[0] * then[0] + then[1] * then[1] >= reach * reach;
}

test "a box ends before its right tile, an event is the same from every tick of it" {
    const t = std.testing;
    const box: Box = .{ .left = 2, .top = 2, .right = 4, .bottom = 4 };
    try t.expect(box.holds(.{ 32, 32 }) and !box.holds(.{ 64, 32 }) and !box.holds(.{ 31, 40 }));
    var seen: u32 = 0;
    for (0..6000) |tick| {
        const now = event(@intCast(tick), 7, 3, 1000, 100) orelse continue;
        if (now.age != 0) continue;
        seen += 1;
        const later = event(@intCast(tick + 40), 7, 3, 1000, 100).?;
        if (later.age == 40) try t.expectEqual(now.bits, later.bits);
    }
    try t.expect(seen >= 4);
    const where: Where = .{ .tick = 0, .hour = 9, .at = .{ 51, 0 }, .was = .{ 50, 0 } };
    try t.expect(came_near(where, .{ 100, 0 }, 50) and !came_near(where, .{ 0, 0 }, 50));
    try t.expect(away(.{ 300, 0 }, 200) == null and away(.{ 0, 100 }, 200).? == 127);
}

test {
    inline for (places) |place| _ = place;
}
