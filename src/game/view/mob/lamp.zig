//! a mob's lamp blinking: lost its wire's signal, or called by its herd

const EntityMobs = @import("../../entity/Mobs.zig");
const EntityMobHerd = @import("../../entity/mob/Herd.zig");
const timing = @import("../timing.zig");

// lost its wire's signal, the lamp only catches a short flicker of every blink
pub const lost_blink_ticks = 10;
pub const lost_lit_ticks = 3;

pub fn lost_dark(tick: u32) bool {
    return tick % lost_blink_ticks >= lost_lit_ticks;
}

pub fn called_lit(mobs: *const EntityMobs, i: usize) bool {
    const left = mobs.herd.call_of(i);
    if (left <= 1) return false;
    const since = EntityMobHerd.call_ticks + 1 - left;
    return since / timing.call_blink_ticks % 2 == 0;
}
