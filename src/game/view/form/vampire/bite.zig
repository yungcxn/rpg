//! the vampire's bite as the mockup drew it: coil, leap, grip, crunch, drink, kick off, dust

const std = @import("std");
const palette = @import("palette");
const Game = @import("../../../Game.zig");
const Player = @import("../../../Player.zig");
const Talons = @import("../../../system/weapon/Talons.zig");
const combat = @import("../../../fight/combat.zig");
const fight_form_vampire = @import("../../../fight/form/vampire.zig");
const fixed = @import("engine:fixed.zig");
const cull = @import("engine:cull.zig");
const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");
const vampire_ink = @import("../../../art/form/vampire/ink.zig");
const trig = @import("../../../art/form/vampire/trig.zig");
const DotPen = @import("../../fight/DotPen.zig");
const view_mob = @import("../../mob.zig");

const tick_frames = 2;
const over: f32 = 0.5;
// the coil's motes: seven round the body drawn in from 16 px, red every third
const motes = 7;
const mote_reach = 16.0;
// the ghosts behind the leap, newest first: purple then navy, this many ticks back
const ghost_ticks = [2]usize{ 4, 8 };
const ghost_colors = [2]palette.Color{ .purple, .navy };
// the drops flying home while it drinks, each a quarter of the way behind the last
const homing_drops = 4;
// frames the kicked mob flies before its dust (the mockup's six)
const thrown_frames = 6;

// the most dots a frame: the coil, ghosts are sprites; the crunch's spray and gout, four drops
// home, the grip's and the landings' dust
pub const max_sprites = 400;

pub fn add(sorted: *Sorted, game: *const Game, body: layout.Sprite, feet_key: f32) void {
    const player = &game.player;
    if (player.mode != .attack or player.fighter() != .talons) return;
    const move_spec = player.spec();
    if (move_spec.motion != .bite) return;
    const talons = &game.runs.talons;
    const ticks = player.mode_ticks;
    const frame = game.tick / tick_frames;
    const pen: DotPen = .{ .sorted = sorted, .key = feet_key + over };
    const feet = fixed.to_float(player.feet_middle());
    const side = facing_x(player);

    if (ticks < move_spec.windup) {
        const u = @as(f64, @floatFromInt(ticks)) / @as(f64, @floatFromInt(move_spec.windup));
        const reach = mote_reach * (1 - u) + 3;
        for (0..motes) |k| {
            const around = vampire_ink.float(k) / motes * std.math.tau;
            const turn = around + vampire_ink.float(frame) * 0.5;
            const x = feet[0] + trig.cos(turn) * reach;
            const y = feet[1] - 10 + trig.sin(turn) * reach * 0.6;
            if (k % 3 == 0) pen.put(x, y, .red) else pen.put(x, y, .navy);
        }
        return;
    }
    const into = ticks - move_spec.windup;
    const from = talons.leap_from;
    vampire_ink.dust(pen, from[0] + 2 * side, from[1], into / tick_frames, 9);

    const kick_off = move_spec.windup + move_spec.active + combat.hop_wait;
    if (!player.niche.clings and into < fight_form_vampire.leap_ticks) {
        leap_ghosts(sorted, talons, body, feet_key);
        const behind = talons.leap_trail[@min(6, into)];
        const seed = vampire_ink.float(frame);
        vampire_ink.murk(pen, behind[0] - 3 * side, behind[1] - 10, 3, 2, 0.4, seed);
    }
    if (ticks >= kick_off + combat.back_hop_ticks) {
        const landed = (ticks - kick_off - combat.back_hop_ticks) / tick_frames;
        vampire_ink.dust(pen, feet[0], feet[1], landed, 8);
    }
    if (!player.niche.clings) return;
    clinging(sorted, game, talons, player, ticks, kick_off, side, feet[1]);
}

// the grip's star and dust on the mob, the crunch, the drink and the kick off
fn clinging(
    sorted: *Sorted,
    game: *const Game,
    talons: *const Talons,
    player: *const Player,
    ticks: u32,
    kick_off: u32,
    side: f64,
    own_ground: f32,
) void {
    const mobs = &game.mobs;
    const i = talons.bitten;
    const alive = i < mobs.n and mobs.alive(i);
    const mob_x: f64 = fixed.float_of(mobs.middle(i)[0]);
    const ground: f32 = if (alive) cull.feet(view_mob.sprite(game, i)) else own_ground;
    const front: DotPen = .{ .sorted = sorted, .key = ground + over + 1 };
    const blood = DotPen.bleeding(sorted, ground + over + 1, mobs.row(i).bleeds);
    const age = ticks - talons.clung_at;
    const gripped = age / tick_frames;
    if (alive and gripped < 3) {
        vampire_ink.hit(front, mob_x - 8 * side, ground - 16, gripped, true);
        vampire_ink.dust(front, mob_x, ground, gripped, 12);
    }
    const mouth_spot = Talons.mouth_spot(player);
    const at = fixed.to_float(mouth_spot.at);
    const mouth = [2]f64{ at[0], at[1] - mouth_spot.z };
    const bite_x = mouth[0] + 3 * side;
    const bite_y = mouth[1] + 1;
    if (age >= Talons.crunch_at) {
        const bitten = (age - Talons.crunch_at) / tick_frames;
        if (bitten < 3) vampire_ink.crunch(front, bite_x, bite_y, bitten);
        const up_back: f64 = if (side < 0) -std.math.pi + 2.3 else -2.3;
        if (bitten < 12) {
            vampire_ink.spray(blood, bite_x, bite_y, ground, bitten, 41, 10, up_back, 1.8);
            vampire_ink.gout(blood, bite_x + side, bite_y, ground, bitten, 9, 1.0);
        }
        if (ticks < kick_off) for (0..homing_drops) |d| {
            const u = @mod(vampire_ink.float(bitten) * 0.22 + vampire_ink.float(d) * 0.25, 1.0);
            const from = [2]f64{ bite_x + 3 * side, bite_y + 4 };
            vampire_ink.drop_home(blood, from, mouth, u, 3 + vampire_ink.float(d));
        };
        if (bitten > 4 and bitten < 30) vampire_ink.chin_drip(blood, mouth, bitten);
    }
    if (ticks >= kick_off and alive) {
        const thrown = (ticks - kick_off) / tick_frames;
        if (thrown < 2) vampire_ink.hit(front, mob_x - 4 * side, ground - 12, thrown, false);
        const landed = thrown -| thrown_frames;
        if (thrown >= thrown_frames) vampire_ink.dust(front, mob_x, ground, landed, 10);
    }
}

// the body's silhouette where it was 4 and 8 ticks ago, purple then navy, none where it barely
// moved
fn leap_ghosts(sorted: *Sorted, talons: *const Talons, body: layout.Sprite, feet_key: f32) void {
    const now = talons.leap_trail[0];
    for (ghost_ticks, ghost_colors) |back, color| {
        const was = talons.leap_trail[back];
        if (@abs(was[0] - now[0]) + @abs(was[1] - now[1]) < 5) continue;
        var ghost = body;
        ghost.x += was[0] - now[0];
        ghost.y += was[1] - now[1];
        var size: layout.Size = @bitCast(ghost.size);
        size.tint = @backingInt(color);
        ghost.size = @bitCast(size);
        sorted.add_keyed(ghost, feet_key - 0.01);
    }
}

// the facing's x: 1 right, -1 left, 0 up and down
fn facing_x(player: *const Player) f64 {
    return switch (player.dir) {
        .right => 1,
        .left => -1,
        .up, .down => 0,
    };
}
