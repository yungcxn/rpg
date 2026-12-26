//! whom an arm or a post goes for: a mob, or the dummy of the training ground

const Target = @This();

/// a mob's place in the list, past them all the dummy
index: u16,

const fixed = @import("engine:fixed.zig");
const Scene = @import("../../Scene.zig");
const Dummy = @import("../../../entity/Dummy.zig");
const entity_mob = @import("../../../entity/mob.zig");
const game_overworld = @import("../../../overworld.zig");

pub const dummy: Target = .{ .index = entity_mob.max };
const dummy_half = 7;
const dummy_high = 14;

pub fn of(i: usize) Target {
    return .{ .index = @intCast(i) };
}

pub fn slot(self: Target) usize {
    return self.index;
}

/// null: the dummy
pub fn mob(self: Target) ?usize {
    return if (self.index == entity_mob.max) null else self.index;
}

pub fn there(self: Target, scene: Scene) bool {
    const i = self.mob() orelse return true;
    return i < scene.mobs.n and scene.mobs.alive(i);
}

/// what a blow meets, px
pub fn body(self: Target, scene: Scene) [4]i32 {
    if (self.mob()) |i| return scene.mobs.body_of(i);
    return Dummy.body(game_overworld.built.dummy);
}

pub fn middle(self: Target, scene: Scene) @Vector(2, i32) {
    if (self.mob()) |i| return scene.mobs.middle(i);
    return Dummy.feet(game_overworld.built.dummy);
}

/// the ground he stands on and how far over it his middle is, px
pub fn foot(self: Target, scene: Scene) [2]f32 {
    const at = fixed.to_float(self.middle(scene));
    const i = self.mob() orelse return .{ at[1], dummy_high };
    const ground = fixed.float_of(scene.mobs.foot_y(i));
    return .{ ground, ground - at[1] };
}

pub fn half(self: Target, scene: Scene) f32 {
    const i = self.mob() orelse return dummy_half;
    return @floatFromInt(@divTrunc(scene.mobs.row(i).body[2], 2));
}
