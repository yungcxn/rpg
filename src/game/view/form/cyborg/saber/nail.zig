//! the blade as he falls on a foe with it: turned over in the air, then straight down into it

const std = @import("std");
const trig = @import("engine:trig.zig");
const fixed = @import("engine:fixed.zig");
const Player = @import("../../../../Player.zig");
const Dummy = @import("../../../../entity/Dummy.zig");
const game_overworld = @import("../../../../overworld.zig");
const fight_form_cyborg_saber = @import("../../../../fight/form/cyborg/saber.zig");
const bite_ticks = @import("../../../../art/form/cyborg/saber/bite_ticks.zig");
const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const needle = @import("../../../../art/form/cyborg/saber/needle.zig");
const splinters = @import("../../../../art/form/cyborg/saber/splinters.zig");
const Scratch = @import("../../../../art/form/cyborg/Scratch.zig");
const SaberFist = @import("Fist.zig");

const Fall = bite_ticks.Fall;
const most = 260;
/// px over the ground the shell of a small one on its back closes over the blade
const shell = 7;
/// ticks each quarter of the turn stands
const turns = 3;
const begins: f64 = -14;
const over_grass = 8;
/// px it goes down at least on its way there
const slants = 5;

pub fn shown(player: *const Player) bool {
    return player.move == fight_form_cyborg_saber.falls and player.mode_ticks < Fall.torn;
}

pub fn add(fist: SaberFist, scratch: *Scratch, fists: [2]f64) void {
    const ticks = fist.game.player.mode_ticks;
    const lands = ticks >= Fall.lands;
    const ground = fist.feet[1] - 1;
    const foot = foot_of(fist);
    const side = fist.dir == .right or fist.dir == .left;
    const hand = held_at(fists, ground, lands);
    var goal = foot orelse [2]f64{ hand[0], ground };
    if (foot != null and side) goal[1] = @max(goal[1], hand[1] + slants);
    const down = std.math.radiansToDegrees(trig.atan2(goal[1] - hand[1], goal[0] - hand[0]));
    // before and behind him it only points down
    const turned = if (side) @as(f64, @floatFromInt(@min(3, ticks / turns))) / 3 else 1;
    const deg = if (lands) down else begins + (down - begins) * turned;
    const far = trig.hypot(goal[0] - hand[0], goal[1] - hand[1]);
    const small = foot == null and fist.saber.leap.carried != null;
    const pen = fist.pen();
    scratch.begin(.{ hand[0] - 80, hand[1] - 80 }, .{ 160, 160 });
    const into = far + @as(f64, if (small) 2 else 5);
    needle.paint(scratch, fist.level, hand, deg, if (lands) into else needle.long);
    const shut = if (small and lands) ground - shell else @max(ground, goal[1]);
    scratch.lay(pen, splinters.edges[fist.level], shut);
    if (small and lands) {
        // in the shell only its way shows
        cyborg_ink.bar(pen, .{ goal[0], shut }, goal, 1, 1, &.{.snow});
    }
    needle.guard(pen, hand, deg);
    fist.pay(fist.feet_key + SaberFist.mob_key + 2, most);
}

// crouched his fists are down in the grass: the blade goes from over them into what is there
fn held_at(fists: [2]f64, ground: f64, lands: bool) [2]f64 {
    return .{ fists[0], if (lands) @min(fists[1], ground - over_grass) else fists[1] };
}

// the big one's foot nearer to him, null: he comes down on what lies under him
fn foot_of(fist: SaberFist) ?[2]f64 {
    const leap = &fist.saber.leap;
    const wall = leap.wall orelse return null;
    if (!leap.back) return null;
    const mobs = &fist.game.mobs;
    const feet = fixed.px_float(switch (wall) {
        .mob => |i| if (mobs.alive(i)) mobs.feet(i) else return null,
        .dummy => Dummy.feet(game_overworld.built.dummy),
        .object => unreachable,
    });
    const own = SaberFist.own(fist.dir, fist.feet[0], .{ feet[0], feet[1] });
    return SaberFist.along(fist.dir, own, -7, 0);
}

test "saber: down in the grass the blade stands under his fists, however low he crouches" {
    const t = std.testing;
    for ([_]f64{ -20, -4, 0, 3 }) |fist| {
        const hand = held_at(.{ 0, fist }, 0, true);
        try t.expect(hand[1] <= -over_grass);
        try t.expectEqual(fist, held_at(.{ 0, fist }, 0, false)[1]);
    }
}
