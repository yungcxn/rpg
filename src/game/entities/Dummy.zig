//! the training dummy: its hit box, wobble after a hit and the side it leans to
const engine = @import("engine");

const Dummy = @This();

pub const wobble_ticks = 18;
pub const hit_at = @Vector(2, f32){ 8, 14 };
pub const foot_dy = 2 * engine.layout.tile_px - 1;
const inset = @Vector(2, f32){ 3, 4 };
const size = @Vector(2, f32){ 10, 26 };

wobble: u8 = 0,
side: i8 = 1,
hits: u32 = 0,

pub fn body(at: @Vector(2, f32)) [4]f32 {
    return .{ at[0] + inset[0], at[1] + inset[1], size[0], size[1] };
}

pub fn step(d: *Dummy) void {
    d.wobble -|= 1;
}

pub fn hit(d: *Dummy, side: i8) void {
    d.hits += 1;
    d.wobble = wobble_ticks;
    d.side = side;
}
