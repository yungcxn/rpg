//! the training dummy: its hit box, wobble after a hit and the side it leans to
const engine_shaders_layout = @import("engine:shaders/layout.zig");

const Dummy = @This();

pub const wobble_ticks = 18;
pub const hit_at = @Vector(2, f32){ 8, 14 };
pub const foot_dy = 2 * engine_shaders_layout.tile_px - 1;
/// its solid foot tile's offset from where it stands (the head tile over it is free)
pub const foot_tile = @Vector(2, f32){ 0, engine_shaders_layout.tile_px };
const inset = @Vector(2, f32){ 3, 4 };
const size = @Vector(2, f32){ 10, 26 };
// px over its body's bottom edge the middle of its foot sits
const foot_up = 4;

wobble: u8 = 0,
side: i8 = 1,
hits: u32 = 0,

pub fn body(at: @Vector(2, f32)) [4]f32 {
    return .{ at[0] + inset[0], at[1] + inset[1], size[0], size[1] };
}

/// the middle of its foot standing at `at`: where blasts, rings and bolts find it
pub fn feet(at: @Vector(2, f32)) @Vector(2, f32) {
    const box = body(at);
    return .{ box[0] + box[2] / 2, box[1] + box[3] - foot_up };
}

pub fn step(self: *Dummy) void {
    self.wobble -|= 1;
}

pub fn hit(self: *Dummy, side: i8) void {
    self.hits += 1;
    self.wobble = wobble_ticks;
    self.side = side;
}
