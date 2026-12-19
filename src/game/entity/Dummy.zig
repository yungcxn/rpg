//! the training dummy: its hit box, wobble after a hit and the side it leans to
const engine_fixed = @import("engine:fixed.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");

const Dummy = @This();

const wobble_ticks = 18;
pub const hit_at = @Vector(2, f32){ 8, 14 };
pub const foot_dy = 2 * engine_shader_layout.tile_px - 1;
/// its solid foot tile's offset from where it stands (the head tile over it is free)
pub const foot_tile = @Vector(2, f32){ 0, engine_shader_layout.tile_px };
const inset = engine_fixed.Vec{ 3, 4 };
const size = engine_fixed.Vec{ 10, 26 };
// px over its body's bottom edge the middle of its foot sits
const foot_up = 4;

wobble: u8 = 0,
side: i8 = 1,
hits: u32 = 0,

/// its body in whole px standing at `at`, the baked px it stands on
pub fn body(at: @Vector(2, f32)) [4]i32 {
    const corner = engine_fixed.px(engine_fixed.from_floats(at)) + inset;
    return .{ corner[0], corner[1], size[0], size[1] };
}

/// the middle of its foot standing at `at`, in subpixels: where blasts, rings and bolts find it
pub fn feet(at: @Vector(2, f32)) engine_fixed.Vec {
    const box = body(at);
    return .{ engine_fixed.middle(box)[0], (box[1] + box[3] - foot_up) * engine_fixed.one };
}

pub fn step(self: *Dummy) void {
    self.wobble -|= 1;
}

pub fn hit(self: *Dummy, side: i8) void {
    self.hits += 1;
    self.wobble = wobble_ticks;
    self.side = side;
}
