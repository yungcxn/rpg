//! a small foe on its way through the air: thrown by him, or out of a wolf's teeth

/// ticks it flies yet, 0: it does not
left: u8 = 0,
ticks: u8 = 0,
/// subpixels a tick
speed: @Vector(2, i32) = .{ 0, 0 },
/// px off the ground: where it was let go, and how far its arc rises over that
from: f32 = 0,
high: f32 = 0,
/// what it meets slams it (Knocks.zig)
slams: bool = false,

const fixed = @import("engine:fixed.zig");
const Knocks = @import("../Knocks.zig");
const Scene = @import("../../Scene.zig");

const Flight = @This();

/// px off the ground now
pub fn height(self: *const Flight) f32 {
    if (self.left == 0) return 0;
    const share = 1 - @as(f32, @floatFromInt(self.left)) / @as(f32, @floatFromInt(self.ticks));
    return self.from * (1 - share) + 4 * self.high * share * (1 - share);
}

/// mob i goes `by` subpixels in `ticks`, `high` px at its most
pub fn throw(
    self: *Flight,
    scene: Scene,
    i: usize,
    by: @Vector(2, i32),
    ticks: u8,
    high: f32,
) void {
    const each = 1 / @as(f32, @floatFromInt(ticks));
    const speed = fixed.from_floats(fixed.to_float(by) * @as(@Vector(2, f32), @splat(each)));
    const from = self.height();
    if (!scene.mobs.hurl(i, speed)) return;
    self.* = .{ .left = ticks, .ticks = ticks, .speed = speed, .from = from, .high = high };
}

/// before the mobs move: it keeps its speed till it is down
pub fn step(self: *Flight, scene: Scene, knocks: *const Knocks, i: usize) void {
    if (self.left == 0) return;
    self.left -= 1;
    if (self.ticks == 1) return;
    const mobs = scene.mobs;
    const slammed = self.slams and !knocks.flying.isSet(i);
    if (!mobs.alive(i) or !mobs.reeling(i) or slammed) {
        self.left = 0;
        return;
    }
    mobs.timer[i] = @max(mobs.timer[i], 2);
    mobs.aim[i] = self.speed;
}

/// a wolf has it `px` off the ground
pub fn carried(self: *Flight, px: f32) void {
    self.* = .{ .left = 1, .ticks = 1, .from = px };
}
