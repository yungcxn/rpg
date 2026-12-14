//! a mob's lamp blinking: lost its wire's signal, or called by its herd

const EntitiesMobs = @import("../../entities/Mobs.zig");
const EntitiesMobsHerd = @import("../../entities/mobs/Herd.zig");
const timings = @import("../timings.zig");

// lost its wire's signal, the lamp only catches a short flicker of every blink
pub const lost_blink_ticks = 10;
pub const lost_lit_ticks = 3;

pub fn lost_dark(tick: u32) bool {
    return tick % lost_blink_ticks >= lost_lit_ticks;
}

pub fn called_lit(mobs: *const EntitiesMobs, i: usize) bool {
    const left = mobs.herd.call_of(i);
    if (left <= 1) return false;
    const since = EntitiesMobsHerd.call_ticks + 1 - left;
    return since / timings.call_blink_ticks % 2 == 0;
}
