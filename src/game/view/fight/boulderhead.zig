//! Boulderhead's spikes and its rolling stone as drawn
const fixed = @import("engine:fixed.zig");
const fight_wellchain = @import("wellchain.zig");
const Sorted = @import("engine:Sorted.zig");
const prop = @import("../../art/prop.zig");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const fight_weapon_boulderhead = @import("../../fight/weapon/boulderhead.zig");
const Boulderhead = @import("../../system/weapon/Boulderhead.zig");
const FightSeen = @import("Seen.zig");
const Player = @import("../../Player.zig");

// px from a spike cell's top down to its foot (the drawn cells stand on it)
const spike_foot = 30;
// px the stone rolls a furrow turn, its cell's top over its foot, its eye over the ground, the
// hands ahead of and over the feet
const roll_turn_px = 3;
const roll_foot = 14;
const roll_eye_up = 6;
const rope_hand_px = 6;
const rope_hand_up = 8;
// the stone rolls along the spikes' line: it and its rope sort over every one of the run's,
// the tall ones nearest the viewer too, read in front
const roll_over_spikes = 2 * fixed.float_of(fight_weapon_boulderhead.spike_side);

pub fn add(sorted: *Sorted, seen: FightSeen) void {
    add_spikes(sorted, &seen.runs.boulderhead, seen.cam, seen.view);
    add_roll(sorted, &seen.runs.boulderhead, seen.player, seen.cam, seen.view);
}

// shortcut: the mast is not drawn while its millstone rolls on the rope (the look is mast and
// stone in one), a mast alone look when Boulderhead gets one
pub fn hand(_: *Sorted, seen: FightSeen, _: layout.Sprite, _: f32) bool {
    return seen.runs.boulderhead.rolling(seen.player);
}

// the drop's rock spikes, each 1x2 tiles standing on its foot (system/weapon/Boulderhead.zig)
fn add_spikes(
    sorted: *Sorted,
    boulder: *const Boulderhead,
    cam: [2]f32,
    view: [2]f32,
) void {
    for (&boulder.spikes.items) |*spike| {
        if (!spike.up()) continue;
        const frame, const lift = spike.frame();
        const look = prop.things.spike(spike.level, spike.size, frame);
        var sheet_cell: layout.Cell = @bitCast(look);
        sheet_cell.flip = spike.flip;
        // FIXME wpx: @round of a float is nearest_px while every body floors (here and the roll at
        //   the stone); fix: fixed.px for positions, the roll turn as an integer divide of roll.out
        const at = fixed.to_float(spike.at);
        const x = @round(at[0] - layout.tile_px / 2);
        const y = @round(at[1] - spike_foot - lift);
        const sprite = cell.sprite(x, y, @bitCast(sheet_cell), 1, 2);
        if (cull.casts_in(sprite, cam, view)) sorted.add_keyed(sprite, at[1]);
    }
}

// Millstone roll: the stone rolling on the ground, its rope from the hands to its eye
fn add_roll(
    sorted: *Sorted,
    boulder: *const Boulderhead,
    player: *const Player,
    cam: [2]f32,
    view: [2]f32,
) void {
    const roll = boulder.roll orelse return;
    const at = fixed.to_float(roll.at());
    const way = fixed.to_float(roll.way);
    const turn: usize = @intFromFloat(@abs(fixed.float_of(roll.out)) / roll_turn_px);
    const across = roll.way[0] != 0;
    const frame = if (across)
        prop.things.rolling[turn % prop.things.rolling.len]
    else
        prop.things.rolling_edge[turn % prop.things.rolling_edge.len];
    var sheet_cell: layout.Cell = @bitCast(frame);
    sheet_cell.flip = roll.way[0] < 0;
    const top =
        [2]f32{ @round(at[0] - layout.tile_px / 2), @round(at[1] - roll_foot) };
    const sprite = cell.sprite(top[0], top[1], @bitCast(sheet_cell), 1, 1);
    const run = fixed.float_of(fight_weapon_boulderhead.crack_run);
    const key = fixed.float_of(roll.from[1]) + @max(0, way[1]) * run + roll_over_spikes;
    if (cull.casts_in(sprite, cam, view)) sorted.add_keyed(sprite, key);

    const feet = fixed.to_float(fixed.middle(player.feet()));
    const hands = [2]f32{ feet[0] + way[0] * rope_hand_px, feet[1] - rope_hand_up };
    const eye = [2]f32{ at[0], at[1] - roll_eye_up };
    const slack: f32 = if (roll.back) 0 else 1;
    const rope: fight_wellchain.Run = .{ .hand = hands, .head = eye, .sag = slack };
    fight_wellchain.add_links(sorted, rope, fight_wellchain.rope_look, @max(key - 1, feet[1]));
}
