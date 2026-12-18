//! the human's pace: walk, run and roll speeds in subpixels a tick, the ticks an idle frame holds

const engine_fixed = @import("engine:fixed.zig");

pub const walk_speed = engine_fixed.sub(1.0);
pub const run_speed = engine_fixed.sub(1.75);
pub const roll_speed = engine_fixed.sub(2.5);
pub const idle_frame_ticks = 40;
