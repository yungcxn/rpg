//! Slow Soul: the roll's afterimage stays behind and takes the next hit aimed at the player

const std = @import("std");
const palette = @import("palette");
const overworld = @import("../world/overworld.zig");
const engine = @import("engine");
const terrain = @import("../world/overworld/terrain.zig");

const SlowSoul = @This();

pub const stays_ticks = 40;
// the card art's afterimage color (tools/derive/cards/arts.zig slow_soul)
pub const color: palette.Color = .pink;
// the soaked hit's later ticks (a blast, a beam) land on nothing, as a hurt body is spared
pub const spared_ticks = 60;
pub const fade_ticks = 12;
const fade_blink_ticks = 2;

// the body as it stood when the roll began
image: ?engine.layout.Sprite = null,
left: u16 = 0,
spared: u8 = 0,

pub const Soak = enum { none, spared, took };

pub fn leave(self: *SlowSoul, image: engine.layout.Sprite, roll_ticks: u16) void {
    self.image = image;
    self.left = roll_ticks + stays_ticks;
}

pub fn step(self: *SlowSoul) void {
    self.spared -|= 1;
    self.left -|= 1;
    if (self.left == 0) self.image = null;
}

pub fn soak(self: *SlowSoul) Soak {
    if (self.spared > 0) return .spared;
    if (self.image == null) return .none;
    self.* = .{ .spared = spared_ticks };
    return .took;
}

pub fn middle(self: *const SlowSoul) ?@Vector(2, f32) {
    const s = self.image orelse return null;
    const size: engine.layout.Size = @bitCast(s.size);
    const w: f32 = @floatFromInt(@as(u32, size.w) * engine.layout.tile_px);
    return .{ s.x + w / 2, engine.cull.bottom(s) - engine.layout.tile_px / 2 };
}

// the image in the card's color, blinking out over its last ticks
pub fn shown(self: *const SlowSoul) ?engine.layout.Sprite {
    var s = self.image orelse return null;
    if (self.left < fade_ticks and self.left / fade_blink_ticks % 2 == 1) return null;
    var size: engine.layout.Size = @bitCast(s.size);
    size.tint = @backingInt(color);
    s.size = @bitCast(size);
    return s;
}

test "shown in the card color, blinking out over the last ticks, gone when spent" {
    const t = std.testing;
    var s: SlowSoul = .{};
    try t.expect(s.shown() == null);
    s.leave(engine.cell.sprite(10, 20, 0, 1, 2), 18);
    const size: engine.layout.Size = @bitCast(s.shown().?.size);
    try t.expectEqual(@backingInt(color), size.tint);
    var gaps: usize = 0;
    while (s.image != null) {
        if (s.shown() == null) {
            gaps += 1;
            try t.expect(s.left < fade_ticks);
        }
        s.step();
    }
    try t.expect(gaps > 0);
    s.leave(engine.cell.sprite(10, 20, 0, 1, 2), 18);
    try t.expectEqual(Soak.took, s.soak());
    try t.expect(s.shown() == null);
}
