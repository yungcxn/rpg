//! the ogre's poses by what he does; stuck he flails, felled the ground takes him, his club stays

const timing = @import("../timing.zig");
const posed = @import("posed.zig");
const MobSeen = @import("Seen.zig");
const entity_mob_ogre = @import("../../entity/mob/ogre.zig");

const Stance = posed.Stance(.ogre);

pub const eye = [3]f32{ 16, 30, 32 };
/// the poses his bars stand over
pub const on_feet = [_]posed.PoseOf(.ogre){ .walk1, .walk2 };

const step_ticks = 14;
const flail_ticks = 18;
// the club lies where it fell so long, then he lifts it
const lies_ticks = 26;
// the belt is a tile up
const belt = 1;
const buried = 3;
const falls_ticks = entity_mob_ogre.row.death;

pub fn stance(seen: MobSeen, i: usize) Stance {
    const mobs = seen.mobs;
    const timer = mobs.timer[i];
    const step = seen.tick / step_ticks % 2 == 1;
    const walks: Stance = .{ .pose = if (mobs.walked[i] and step) .walk2 else .walk1 };
    return switch (mobs.state[i]) {
        .patrol, .alert, .chase => walks,
        .windup => .{ .pose = .wind, .dx = @floatFromInt(seen.tick / timing.shiver_ticks % 2) },
        .lunge, .open, .stagger => .{ .pose = .hit },
        .recover => .{ .pose = if (timer + lies_ticks > mobs.strike(i).recover) .hit else .walk1 },
        .own => if (entity_mob_ogre.sunk(mobs, i))
            .{ .pose = if (timer / flail_ticks % 2 == 0) .wind else .walk1, .cut = belt }
        else
            walks,
        .down => .{ .pose = .wind, .cut = @intCast(buried - timer * buried / falls_ticks) },
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
}
