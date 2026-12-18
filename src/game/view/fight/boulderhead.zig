//! Boulderhead's spikes and its rolling stone as drawn
const engine_vecmath = @import("engine:vecmath.zig");
const engine_fixed = @import("engine:fixed.zig");
const wellchain = @import("wellchain.zig");
const EngineSorted = @import("engine:Sorted.zig");
const art_prop = @import("../../art/prop.zig");
const engine_cull = @import("engine:cull.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const fight_weapon_boulderhead = @import("../../fight/weapon/boulderhead.zig");
const SystemWeaponBoulderhead = @import("../../system/weapon/Boulderhead.zig");
const Seen = @import("Seen.zig");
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
const roll_over_spikes = 2 * engine_fixed.float_of(fight_weapon_boulderhead.spike_side);

pub fn add(sorted: *EngineSorted, seen: Seen) void {
    add_spikes(sorted, &seen.runs.boulderhead, seen.cam, seen.view);
    add_roll(sorted, &seen.runs.boulderhead, seen.player, seen.cam, seen.view);
}

// shortcut: the mast is not drawn while its millstone rolls on the rope (the look is mast and
// stone in one), a mast alone look when Boulderhead gets one
pub fn hand(_: *EngineSorted, seen: Seen, _: engine_shader_layout.Sprite, _: f32) bool {
    return seen.runs.boulderhead.rolling(seen.player);
}

// the drop's rock spikes, each 1x2 tiles standing on its foot (system/weapon/Boulderhead.zig)
fn add_spikes(
    sorted: *EngineSorted,
    boulder: *const SystemWeaponBoulderhead,
    cam: [2]f32,
    view: [2]f32,
) void {
    for (&boulder.spikes.items) |*spike| {
        if (!spike.up()) continue;
        const frame, const lift = spike.frame();
        const look = art_prop.things.spike(spike.level, spike.size, frame);
        var cell: engine_shader_layout.Cell = @bitCast(look);
        cell.flip = spike.flip;
        const at = engine_fixed.to_float(spike.at);
        const x = @round(at[0] - engine_shader_layout.tile_px / 2);
        const y = @round(at[1] - spike_foot - lift);
        const sprite = engine_sheet_cell.sprite(x, y, @bitCast(cell), 1, 2);
        if (engine_cull.casts_in(sprite, cam, view)) sorted.add_keyed(sprite, at[1]);
    }
}

// Millstone roll: the stone rolling on the ground, its rope from the hands to its eye
fn add_roll(
    sorted: *EngineSorted,
    boulder: *const SystemWeaponBoulderhead,
    player: *const Player,
    cam: [2]f32,
    view: [2]f32,
) void {
    const roll = boulder.roll orelse return;
    const at = engine_fixed.to_float(roll.at());
    const way = engine_fixed.to_float(roll.way);
    const turn: usize = @intFromFloat(@abs(engine_fixed.float_of(roll.out)) / roll_turn_px);
    const across = roll.way[0] != 0;
    const frame = if (across)
        art_prop.things.rolling[turn % art_prop.things.rolling.len]
    else
        art_prop.things.rolling_edge[turn % art_prop.things.rolling_edge.len];
    var cell: engine_shader_layout.Cell = @bitCast(frame);
    cell.flip = roll.way[0] < 0;
    const top =
        [2]f32{ @round(at[0] - engine_shader_layout.tile_px / 2), @round(at[1] - roll_foot) };
    const sprite = engine_sheet_cell.sprite(top[0], top[1], @bitCast(cell), 1, 1);
    const run = engine_fixed.float_of(fight_weapon_boulderhead.crack_run);
    const key = engine_fixed.float_of(roll.from[1]) + @max(0, way[1]) * run + roll_over_spikes;
    if (engine_cull.casts_in(sprite, cam, view)) sorted.add_keyed(sprite, key);

    const feet = engine_vecmath.middle(player.feet());
    const hands = [2]f32{ feet[0] + way[0] * rope_hand_px, feet[1] - rope_hand_up };
    const eye = [2]f32{ at[0], at[1] - roll_eye_up };
    const slack: f32 = if (roll.back) 0 else 1;
    const rope: wellchain.Run = .{ .hand = hands, .head = eye, .sag = slack };
    wellchain.add_links(sorted, rope, wellchain.rope_look, @max(key - 1, feet[1]));
}
