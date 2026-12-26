//! the hew's level light: round to the foe, through it, and once about him after the boot

const std = @import("std");
const trig = @import("engine:trig.zig");
const fixed = @import("engine:fixed.zig");
const Player = @import("../../../../Player.zig");
const Saber = @import("../../../../system/weapon/Saber.zig");
const fight_form_cyborg_saber = @import("../../../../fight/form/cyborg/saber.zig");
const bite_ticks = @import("../../../../art/form/cyborg/saber/bite_ticks.zig");
const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const blade_smear = @import("../../../../art/form/cyborg/saber/blade_smear.zig");
const impact = @import("../../../../art/form/cyborg/saber/impact.zig");
const splinters = @import("../../../../art/form/cyborg/saber/splinters.zig");
const Scratch = @import("../../../../art/form/cyborg/Scratch.zig");
const Layer = @import("../../../fight/Layer.zig");
const SaberFist = @import("Fist.zig");

const float = cyborg_ink.float;

const sweep_life = 5;
/// px round him, pressed and held to the full
const over_ground = 10;

/// an angle on the ground, 0 ahead of him, on the screen; `own`: the pen mirrors him to the left
fn level_turned(dir: SaberFist.Dir, deg: f64, own: bool) f64 {
    return deg + @as(f64, switch (dir) {
        .right => 0,
        .left => if (own) 0 else 180,
        .down => 90,
        .up => -90,
    });
}

// how flat a round about him is seen: beside him it lies low before his legs
fn flat_of(dir: SaberFist.Dir, low: f64) f64 {
    return if (dir == .right or dir == .left) low else 0.8;
}

/// the hew itself, from behind him round to the foe
pub fn sweep(fist: SaberFist, smear: *const Saber.Smear, scratch: *Scratch) bool {
    const age = (fist.game.tick - smear.born) / SaberFist.frame_ticks;
    if (age >= sweep_life) return false;
    const wide = bite_ticks.sweep(smear.notch);
    const side = smear.dir == .right or smear.dir == .left;
    const at = [2]f64{ smear.at[0] + @as(f64, if (side) 3 else 0), smear.at[1] - over_ground };
    const to: f64 = if (age == 0) 70 else -4;
    scratch.begin(.{ at[0] - 80, at[1] - 80 }, .{ 160, 160 });
    blade_smear.paint(scratch, smear.level, .{
        .hand = at,
        .from = level_turned(smear.dir, 196, true),
        .to = level_turned(smear.dir, to, true),
        .reach = wide,
        .thick = wide * 0.46,
        .flat = flat_of(smear.dir, 9 / wide),
        .rise = flat_of(smear.dir, 9 / wide),
        .root = wide * 0.5,
        .side = if (side) .front else .all,
        .age = 0,
        .life = 1,
        .tail = ([sweep_life]f64{ 0, 0.1, 0.42, 0.66, 0.84 })[age],
        .held = if (age == 0) null else age,
        .spare = !side,
        .seed = smear.born,
    }, at[1] + 60);
    const pen = fist.pen_of(smear.dir, smear.at[0]);
    scratch.lay(pen, impact.ramps[smear.level][3], at[1] + 60);
    return true;
}

pub fn turns(player: *const Player) bool {
    return player.mode == .attack and player.move == fight_form_cyborg_saber.turns;
}

// frames of the turn: behind him at 1, before him at 3
fn round_age(player: *const Player) usize {
    return player.mode_ticks / SaberFist.frame_ticks;
}

const comes_round = 3;
const round_life = comes_round + 5;

// where the blade is on its round: over his far side to his back, his near side, ahead again
fn round(age: usize) f64 {
    return ([4]f64{ -84, -180, -278, -360 })[@min(comes_round, age)];
}

fn ring_of(fist: SaberFist) struct { at: [2]f64, wide: f64, flat: f64 } {
    return .{
        .at = .{ fist.feet[0] + 1, fist.feet[1] - over_ground },
        .wide = bite_ticks.sweep(fist.saber.notch) * bite_ticks.turns_wider,
        .flat = flat_of(fist.dir, 0.38),
    };
}

/// where the blade's point is while it goes round, null: it is home again
pub fn tip(fist: SaberFist) ?[2]f64 {
    const player = &fist.game.player;
    if (!turns(player)) return null;
    const age = round_age(player);
    if (age > comes_round) return null;
    const own = ring_of(fist);
    const deg = std.math.degreesToRadians(level_turned(fist.dir, round(age), false));
    return .{
        own.at[0] + trig.cos(deg) * own.wide,
        own.at[1] + 1 + trig.sin(deg) * own.wide * own.flat,
    };
}

const half_most = 260;

/// its light, never more than the last half of the round
pub fn add(fist: SaberFist, scratch: *Scratch) void {
    const player = &fist.game.player;
    if (!turns(player)) return;
    const age = round_age(player);
    if (age >= round_life) return;
    const own = ring_of(fist);
    const loose = age -| comes_round;
    const head = round(age);
    const back = ([4]f64{ 70, 130, 160, 170 })[@min(comes_round, age)];
    const side = fist.dir == .right or fist.dir == .left;
    const flat = if (side) 9 / own.wide else own.flat;
    // what is lower on the screen than his middle lies over him
    for ([2]blade_smear.Side{ .back, .front }) |half| {
        scratch.begin(.{ own.at[0] - 80, own.at[1] - 80 }, .{ 160, 160 });
        blade_smear.paint(scratch, fist.level, .{
            .hand = own.at,
            .from = level_turned(fist.dir, head + back, false),
            .to = level_turned(fist.dir, head, false),
            .reach = own.wide,
            .thick = own.wide * 0.34,
            .flat = flat,
            .rise = flat,
            .root = own.wide * 0.6,
            .age = 0,
            .life = 1,
            .tail = ([5]f64{ 0, 0.25, 0.5, 0.7, 0.86 })[loose],
            // upright each streak is a sprite a row
            .held = if (side and loose == 0) null else loose,
            .spare = !side,
            .single = !side,
            .seed = age,
        }, own.at[1] + 60);
        const pen: SaberFist.Half(Layer.Pen) = .{
            .to = fist.purse.layer.pen(),
            .axis = 1,
            .at = own.at[1],
            .after = half == .front,
        };
        scratch.lay(pen, impact.ramps[fist.level][3], own.at[1] + 60);
        const key = if (half == .back) fist.feet_key - SaberFist.over else fist.feet_key +
            @as(f64, if (fist.dir == .down) SaberFist.before_him else SaberFist.mob_key + 2);
        fist.pay_light(key, half_most, impact.ramps[fist.level][3]);
    }
}

/// the blade is out: drops of light hang along the way it came, up from the shell and over him
pub fn torn(fist: SaberFist, scratch: *Scratch, hand: [2]f64) void {
    const player = &fist.game.player;
    const slot = bite_ticks.hew.slot;
    if (player.move != fight_form_cyborg_saber.hews or fist.saber.fed == 0) return;
    if (fist.saber.nth == 0 or player.mode_ticks < slot) return;
    const age = (player.mode_ticks - slot) / SaberFist.frame_ticks;
    if (age > 2) return;
    const now = float(age);
    const far = SaberFist.reaches[fist.level] * 1.35;
    scratch.begin(.{ hand[0] - 80, hand[1] - 80 }, .{ 160, 160 });
    for ([_]f64{ -50, -72, -94 }, 0..) |deg, k| {
        if (k < age) continue;
        const at = cyborg_ink.polar(hand, deg, far * (0.94 + 0.05 * cyborg_ink.noise(k, 3)) + now);
        const long = 4 + float(k) * 1.3 - now * 1.5;
        const ramp = splinters.ramps[fist.level];
        splinters.splinter(scratch, ramp, at, deg - 90, long, 2.4, fist.feet[1]);
    }
    scratch.lay(fist.pen(), splinters.edges[fist.level], fist.feet[1]);
    fist.pay(fist.feet_key + SaberFist.mob_key, 60);
}

/// his leg is out, the blade torn back over his shoulder
pub fn kicks(fist: SaberFist) bool {
    const player = &fist.game.player;
    if (player.move != fight_form_cyborg_saber.hews or fist.saber.fed == 0) return false;
    return player.mode_ticks >= bite_ticks.hew.slot;
}

const boot_ticks = 8;

/// his boot is on a foe nearer than he: he lies over it as long as the leg is out
pub fn boots_down(fist: SaberFist) bool {
    const player = &fist.game.player;
    if (fist.dir != .down or player.move != fight_form_cyborg_saber.hews) return false;
    const ticks = player.mode_ticks;
    const slot = bite_ticks.hew.slot;
    return fist.saber.fed > 0 and ticks + knee_ticks >= slot and ticks < slot + boot_ticks and
        fist.purse.left > 0;
}

/// the foe the hewing blade is stuck in, as the pen draws it: its feet
pub fn stuck_in(fist: SaberFist) ?[2]f64 {
    const player = &fist.game.player;
    if (player.mode != .attack or player.move != fight_form_cyborg_saber.hews) return null;
    if (fist.saber.nth == 0 or player.mode_ticks >= bite_ticks.hew.slot) return null;
    for (&fist.saber.marks) |*mark| {
        if (!mark.live or mark.kind != .bite or mark.move != player.move) continue;
        if (fist.game.tick - mark.tick > bite_ticks.hew.slot) continue;
        const mob = mark.mob orelse continue;
        if (mob >= fist.game.mobs.n or !fist.game.mobs.alive(mob)) continue;
        const feet = fixed.px_float(fist.game.mobs.feet(mob));
        return SaberFist.own(fist.dir, fist.feet[0], .{ feet[0], feet[1] });
    }
    return null;
}

const shell = 9;
const knee_ticks = 4;

/// his boot is on the shell and the hilt higher: the blade still runs through the same place
pub fn knee_up(fist: SaberFist, hand: [2]f64, foe: [2]f64) ?f64 {
    if (fist.game.player.mode_ticks + knee_ticks < bite_ticks.hew.slot) return null;
    const off = [2]f64{ foe[0] - hand[0], foe[1] - shell + 1 - hand[1] };
    return std.math.radiansToDegrees(trig.atan2(off[1], off[0]));
}

/// where the blade goes in the shell glows
pub fn seam(fist: SaberFist, hand: [2]f64, deg: f64, foe: [2]f64) void {
    const off = trig.hypot(foe[0] - hand[0], foe[1] - shell - hand[1]);
    const pen = fist.pen();
    const ramp = impact.ramps[fist.level];
    const in = cyborg_ink.polar(hand, deg, @max(4, off - shell));
    cyborg_ink.bar(pen, cyborg_ink.polar(hand, deg, 3), in, 2, 2, &.{ramp[0]});
    const glows = ramp[if (fist.game.tick / SaberFist.frame_ticks % 2 == 0) 0 else 1];
    cyborg_ink.bar(pen, in, cyborg_ink.polar(hand, deg, off + shell - 2), 1, 1, &.{glows});
    fist.pay(@max(fist.feet_key, foe[1] + SaberFist.mob_key) + 2 * SaberFist.over, 60);
}
