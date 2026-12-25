//! a wolf of the ring as it comes and goes with the weapon: eyes in the grass, there, off low

state: enum { none, hides, watches, goes } = .none,
level: u2 = 1,
/// which of the level's sizes
size: u2 = 0,
facing: wolf_pack.Facing = .right,
flip: bool = false,
at: [2]f32 = .{ 0, 0 },
/// the way it runs off
way: [2]f32 = .{ 0, 0 },
age: u16 = 0,

const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const Player = @import("../../../Player.zig");
const WeaponRing = @import("../Ring.zig");

const Hound = @This();
const Strips = wolf_pack.Of(.hound);

pub const count_of = WeaponRing.Hound.count_of;
pub const most = WeaponRing.Hound.most;

/// out of the picture by then
const gone_after = 84;

fn of(player: *const Player, level: u2, nth: usize, at: [2]f32) Hound {
    return .{
        .level = level,
        .size = switch (level) {
            0, 1 => 0,
            2 => @intCast(nth % 2),
            3 => @intCast(nth % 3),
        },
        .facing = switch (player.dir) {
            .down => .down,
            .up => .up,
            .left, .right => .right,
        },
        .flip = player.dir == .left,
        .at = at,
    };
}

/// only its eyes show yet
pub fn hidden(player: *const Player, level: u2, nth: usize) Hound {
    var out: Hound = .of(player, level, nth, WeaponRing.place(player, level, nth));
    out.state = .hides;
    return out;
}

pub fn rises(self: *Hound) void {
    self.state = .watches;
    self.age = 0;
}

/// from `at` away behind him
pub fn leaving(player: *const Player, level: u2, nth: usize, at: [2]f32) Hound {
    var out: Hound = .of(player, level, nth, at);
    const way: @Vector(2, f32) = @floatFromInt(player.dir.way());
    out.state = .goes;
    out.way = .{ -way[0], -way[1] * 0.75 };
    out.flip = !out.flip and out.facing == .right;
    out.facing = switch (out.facing) {
        .down => .up,
        .up => .down,
        .right => .right,
    };
    // not all in step
    out.age = @intCast(nth * 2 % 5);
    return out;
}

pub fn step(self: *Hound) void {
    if (self.state == .none) return;
    self.age += 1;
    if (self.state != .goes) return;
    const pace = @min(3, 0.5 + 0.18 * @as(f32, @floatFromInt(self.age)));
    for (&self.at, self.way) |*at, way| at.* += way * pace;
    if (self.age >= gone_after) self.state = .none;
}

pub fn frame(self: *const Hound) *const wolf_pack.Frame {
    const move = (if (self.state == .goes)
        [_]Strips.Move{ .run0, .run1, .run2 }
    else
        [_]Strips.Move{ .watch0, .watch1, .watch2 })[self.size];
    const strip = Strips.strip(move, self.level, self.facing);
    if (self.state != .goes) {
        const tick: u32 = if (self.state == .hides) 0 else self.age;
        return &wolf_pack.frames[strip.first + wolf_pack.frame_at(strip, tick)];
    }
    var tick: u32 = self.age;
    const round = wolf_pack.ticks_of(strip);
    // a few strides at most: cheaper than a divide
    while (tick >= round) tick -= round;
    return &wolf_pack.frames[strip.first + wolf_pack.frame_at(strip, tick)];
}

/// its eyes are open: each shuts them at its own time
pub fn looks(self: *const Hound) bool {
    const shut = 7 + 3 * @as(u16, self.size);
    return self.age < shut or self.age > shut + 3;
}
