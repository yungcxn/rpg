//! the fires Red Arms leaves in the world: flames that stand or run, and pictures that play once

const Fires = @This();

flames: [most_flames]Flame = @splat(.{}),
next_flame: u8 = 0,
pictures: [most_pictures]Picture = @splat(.{}),
next_picture: u8 = 0,
burns: [most_burns]Burn = @splat(.{}),
next_burn: u8 = 0,

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const form_pack = @import("form_pack");
const Scene = @import("../../Scene.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");

pub const Fx = alien_pack.Tables.Of(.armsfx);
pub const most_flames = 72;
pub const most_pictures = 24;
pub const most_burns = 32;

/// where a fire was the turf is black, it cools and is gone
pub const Burn = struct {
    at: [2]f32 = .{ 0, 0 },
    size: Size = .small,
    age: u16 = std.math.maxInt(u16),

    pub const Size = enum { small, middling, big };
    const lasts = 300;
    // of its time: from when each frame shows
    const shows = [_]f32{ 0, 0.3, 0.5, 0.7 };

    pub fn move(self: *const Burn) Fx.Move {
        return switch (self.size) {
            .small => .burn3,
            .middling => .burn6,
            .big => .burn11,
        };
    }

    /// null: it is gone
    pub fn frame(self: *const Burn) ?usize {
        if (self.age >= lasts) return null;
        const share = @as(f32, @floatFromInt(self.age)) / lasts;
        var out: usize = 0;
        for (shows, 0..) |from, i| if (share >= from) {
            out = i;
        };
        return out;
    }
};

/// a fire on the ground: up quickly, then lower until it is out; one not born yet waits
pub const Flame = struct {
    at: [2]f32 = .{ 0, 0 },
    /// px a tick, slower each tick
    way: [2]f32 = .{ 0, 0 },
    tall: f32 = 0,
    life: i16 = 0,
    // out: past its life
    age: i16 = 1,

    const slows = 0.95;
    const grown = 0.2;
    const fades = 0.6;

    /// px it is high, 0: it does not burn
    pub fn height(self: *const Flame) f32 {
        if (self.age < 0 or self.age >= self.life) return 0;
        const share = @as(f32, @floatFromInt(self.age)) / @as(f32, @floatFromInt(self.life));
        return self.tall * @min(1, (share + 0.1) / grown, (1 - share) / fades);
    }
};

/// a strip of his sheet played once where a blow met or a fire burst
pub const Picture = struct {
    strip: Fx.Move = .blast1,
    level: u2 = 1,
    facing: form_pack.Facing = .right,
    flip: bool = false,
    at: [2]f32 = .{ 0, 0 },
    /// px over the ground
    up: f32 = 0,
    age: u16 = std.math.maxInt(u16),

    const light_land: std.EnumSet(Fx.Move) = .initMany(&.{
        .blast1, .blast2, .blast3, .splash1, .splash2,
    });

    /// a fire that lights the land round it for a moment
    pub fn bursts(self: *const Picture) bool {
        return light_land.contains(self.strip);
    }

    /// null: it is over
    pub fn frame(self: *const Picture) ?*const alien_pack.Tables.Frame {
        if (self.age >= Fx.ticks(self.strip, self.level, self.facing)) return null;
        const strip = Fx.strip(self.strip, self.level, self.facing);
        return &alien_pack.Tables.frames[
            strip.first + alien_pack.Tables.frame_at(strip, self.age)
        ];
    }
};

pub fn step(self: *Fires) void {
    for (&self.flames) |*flame| {
        if (flame.age >= flame.life) continue;
        flame.age += 1;
        if (flame.age <= 0) continue;
        for (&flame.at, &flame.way) |*at, *way| {
            at.* += way.*;
            way.* *= Flame.slows;
        }
    }
    for (&self.pictures) |*picture| picture.age +|= 1;
    for (&self.burns) |*burn| burn.age +|= 1;
}

pub fn scorch(self: *Fires, at: [2]f32, size: Burn.Size) void {
    self.burns[self.next_burn] = .{ .at = at, .size = size, .age = 0 };
    self.next_burn = (self.next_burn + 1) % most_burns;
}

/// `after` ticks from now
pub fn light(self: *Fires, flame: Flame, after: i16) void {
    const slot = &self.flames[self.next_flame];
    slot.* = flame;
    slot.age = -after;
    self.next_flame = (self.next_flame + 1) % most_flames;
}

pub fn show(self: *Fires, picture: Picture) void {
    const slot = &self.pictures[self.next_picture];
    slot.* = picture;
    slot.age = 0;
    self.next_picture = (self.next_picture + 1) % most_pictures;
}

/// fire flies off the side of a foe the blow came from
pub fn splash(self: *Fires, scene: Scene, i: usize, from: @Vector(2, i32), big: bool) void {
    const middle = scene.mobs.middle(i);
    const way = fixed.to_float(middle - from);
    const across = @abs(way[0]) >= @abs(way[1]);
    const foot = fixed.float_of(scene.mobs.foot_y(i));
    const at = fixed.to_float(middle);
    const side: f32 = if (way[0] < 0) -1 else 1;
    const up_or_down: form_pack.Facing = if (way[1] > 0) .down else .up;
    self.show(.{
        .strip = if (big) .splash2 else .splash1,
        .level = scene.player.gain + 1,
        .facing = if (across) .right else up_or_down,
        .flip = across and way[0] < 0,
        .at = .{ at[0] - if (across) 4 * side else 0, foot },
        .up = foot - at[1],
    });
}

/// the fire strip nearest to `height` px
pub fn strip_of(height: f32) ?Fx.Move {
    const sizes = [_]struct { f32, Fx.Move }{
        .{ 4, .fire4 },   .{ 6, .fire6 },   .{ 8, .fire8 },   .{ 10, .fire10 }, .{ 12, .fire12 },
        .{ 14, .fire14 }, .{ 16, .fire16 }, .{ 18, .fire18 }, .{ 21, .fire21 }, .{ 24, .fire24 },
    };
    if (height < sizes[0][0] / 2) return null;
    var best = sizes[0];
    for (sizes[1..]) |size| {
        if (@abs(size[0] - height) < @abs(best[0] - height)) best = size;
    }
    return best[1];
}

test "a flame waits, stands up, runs slower and is out at its end" {
    const t = std.testing;
    var fires: Fires = .{};
    fires.light(.{ .way = .{ 2, 0 }, .tall = 10, .life = 30 }, 5);
    const flame = &fires.flames[0];
    for (0..4) |_| fires.step();
    try t.expectEqual(0, flame.height());
    try t.expectEqual(0, flame.at[0]);
    for (0..10) |_| fires.step();
    try t.expect(flame.height() > 9 and flame.at[0] > 10 and flame.way[0] < 2);
    for (0..40) |_| fires.step();
    try t.expectEqual(0, flame.height());
    fires.scorch(.{ 5, 5 }, .big);
    try t.expectEqual(0, fires.burns[0].frame());
    for (0..Burn.lasts - 1) |_| fires.step();
    try t.expectEqual(3, fires.burns[0].frame());
    fires.step();
    try t.expectEqual(null, fires.burns[0].frame());
    try t.expectEqual(null, strip_of(1));
    try t.expectEqual(.fire4, strip_of(3));
    try t.expectEqual(.fire24, strip_of(90));
}
