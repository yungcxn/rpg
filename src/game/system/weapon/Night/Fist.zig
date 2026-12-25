//! the claws that stand up round the edge of his night, lean in and close over who stands in it

const Fist = @This();

/// px, the middle of the night it stands round and half its width and height
at: [2]f32 = .{ 0, 0 },
half: [2]f32 = .{ 0, 0 },
level: u2 = 1,
age: u16 = fight_form_wolf_night.fangs_stand + last_wait,

const std = @import("std");
const trig = @import("engine:trig.zig");
const fight_form_wolf_night = @import("../../../fight/form/wolf/night.zig");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");

const Fx = wolf_pack.Of(.nightfx);

pub const most = 9;
const counts = [wolf_pack.levels]u8{ 5, 7, 9 };
// one after the other, ticks
const waits = 2;
const last_wait = 2 * waits;
// as they were baked: px from a claw's foot to the middle (workfiles/art/wolf/nightfx.py LEAN)
const leans = [_]f32{ 10, 24, 38, 52 };
const tall = [leans.len]Fx.Move{ .fang0, .fang1, .fang2, .fang3 };
const low = [leans.len]Fx.Move{ .fang0_low, .fang1_low, .fang2_low, .fang3_low };

pub fn live(self: *const Fist) bool {
    return self.age < fight_form_wolf_night.fangs_stand + last_wait;
}

pub fn count(self: *const Fist) usize {
    return counts[self.level - 1];
}

/// a claw as it stands now: its foot, its picture, leaning to the left
const Fang = struct { at: [2]f32, frame: *const wolf_pack.Frame, flip: bool };

/// claw `nth`, null: not out yet, gone again
pub fn fang(self: *const Fist, nth: usize) ?Fang {
    const wait: u16 = @intCast(waits * (nth % 3));
    if (self.age < wait) return null;
    const x, const y = self.foot(nth);
    const across = self.at[0] - x;
    // those before the night stand lower: they would hide who is in it
    const before = y > self.at[1] + self.half[1] * 0.3;
    const strips = if (before) &low else &tall;
    const strip = Fx.strip(strips[leaning(@abs(across))], self.level, .right);
    const tick = self.age - wait;
    if (tick >= wolf_pack.ticks_of(strip)) return null;
    const frame = &wolf_pack.frames[strip.first + wolf_pack.frame_at(strip, tick)];
    return .{ .at = .{ x, y }, .frame = frame, .flip = across < 0 };
}

pub fn foot(self: *const Fist, nth: usize) [2]f32 {
    const share = (@as(f32, @floatFromInt(nth)) + 0.5) / @as(f32, @floatFromInt(self.count()));
    const angle: f64 = share * std.math.tau;
    return .{
        self.at[0] + @as(f32, @floatCast(trig.cos(angle))) * self.half[0] * 0.92,
        self.at[1] + @as(f32, @floatCast(trig.sin(angle))) * self.half[1] * 0.95,
    };
}

fn leaning(across: f32) usize {
    var best: usize = 0;
    for (leans, 0..) |lean, i| {
        if (@abs(lean - across) < @abs(leans[best] - across)) best = i;
    }
    return best;
}

test "the claws stand on the edge of the night, each side leans to the other, all go again" {
    const t = std.testing;
    var fist: Fist = .{ .at = .{ 100, 80 }, .half = .{ 40, 18 }, .level = 3, .age = 12 };
    try t.expectEqual(most, fist.count());
    for (0..fist.count()) |nth| {
        const one = fist.fang(nth).?;
        try t.expect(@abs(one.at[0] - 100) <= 40 and @abs(one.at[1] - 80) <= 18);
        try t.expectEqual(one.at[0] > 100, one.flip);
    }
    fist.age = fight_form_wolf_night.fangs_stand + last_wait;
    try t.expect(!fist.live());
    for (0..fist.count()) |nth| try t.expectEqual(null, fist.fang(nth));
}
