//! what flies off the bone: a sliver, a tooth, a drop; at the third level cold light that lets go

/// px in the world, the last one over the ground, and px a tick
at: [3]f32 = .{ 0, 0, 0 },
way: [3]f32 = .{ 0, 0, 0 },
kind: Kind = .chip,
/// which of its pictures
shape: u2 = 0,
level: u2 = 1,
flip: bool = false,
down: bool = false,
age: u16 = std.math.maxInt(u16),

const std = @import("std");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");

const Bit = @This();
const Fx = wolf_pack.Of(.bonefx);
pub const Kind = enum { chip, wisp, mote };
const falls = 0.06;

pub fn step(self: *Bit) void {
    self.age +|= 1;
    if (self.down) return;
    for (&self.at, self.way) |*at, way| at.* += way;
    if (self.kind != .chip) return;
    self.way[2] -= falls;
    if (self.at[2] > 0 or self.way[2] > 0) return;
    self.at[2] = 0;
    self.down = true;
    self.age = 0;
}

/// null: it is over
pub fn frame(self: *const Bit) ?*const wolf_pack.Frame {
    const chips = [_]Fx.Move{ .bit0, .bit1, .bit2, .bit3 };
    const lying = [_]Fx.Move{ .lie0, .lie1, .lie2, .lie3 };
    const name = switch (self.kind) {
        .chip => if (self.down) lying[self.shape] else chips[self.shape],
        // light is of the third level alone: its names are too
        .wisp => ([_]Fx.Move{ .wisp0, .wisp1, .wisp2, .wisp0 })[self.shape],
        .mote => ([_]Fx.Move{ .mote0, .mote1, .mote2, .mote0 })[self.shape],
    };
    const strip = Fx.strip(name, self.level, .right);
    if (strip.count == 0) return null;
    // high up it turns on, its last picture is that of one about to lie
    if (self.kind != .chip or self.down) {
        if (self.age >= Fx.ticks(name, self.level, .right)) return null;
    } else if (self.age > longest) return null;
    return &wolf_pack.frames[strip.first + wolf_pack.frame_at(strip, self.age)];
}
const longest = 200;

test "a chip comes down, lies a moment and is gone; light goes up and out" {
    const t = std.testing;
    var chip: Bit = .{ .way = .{ 1, 0, 1 }, .age = 0 };
    var most: f32 = 0;
    for (0..60) |_| {
        chip.step();
        most = @max(most, chip.at[2]);
    }
    try t.expect(most > 4 and chip.down);
    try t.expectEqual(null, chip.frame());
    var wisp: Bit = .{ .kind = .wisp, .level = 3, .way = .{ 0, 0, 0.25 }, .age = 0 };
    try t.expect(wisp.frame() != null);
    for (0..40) |_| wisp.step();
    try t.expect(wisp.at[2] > 5);
    try t.expectEqual(null, wisp.frame());
}
