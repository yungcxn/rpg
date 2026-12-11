//! Boulderhead's spikes and its rolling stone as drawn
const Game = @import("../../Game.zig");
const items = @import("../../items/info.zig");
const wellchain = @import("wellchain.zig");
const Sorted = @import("../Sorted.zig");
const cull = @import("engine").cull;

const tile_px = engine.frame.tile_px;
const spike_foot = 30;
const roll_turn_px = 3;
const roll_foot = 14;
const roll_eye_up = 6;
const rope_hand_px = 6;
const rope_hand_up = 8;
const boulderhead = @import("../../fight/combat.zig").boulderhead;
const art_props = @import("../../art/props.zig");
const engine = @import("engine");
const roll_over_spikes = 2 * boulderhead.spike_side;

// the drop's rock spikes, each 1x2 tiles standing on its foot (Game/weapons/Boulderhead.zig)
pub fn add_spikes(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    for (game.boulder.spikes.items) |s| {
        if (!s.up()) continue;
        const frame, const lift = s.frame();
        var cell: engine.frame.Cell = @bitCast(art_props.things.spike(s.level, s.size, frame));
        cell.flip = s.flip;
        const x = @round(s.at[0] - tile_px / 2);
        const y = @round(s.at[1] - spike_foot - lift);
        const sp = engine.cell.sprite(x, y, @bitCast(cell), 1, 2);
        if (cull.casts_in(sp, cam, view)) sorted.add_keyed(sp, s.at[1]);
    }
}

// Millstone roll: the stone rolling on the ground, its rope from the hands to its eye
pub fn add_roll(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    const r = game.boulder.roll orelse return;
    const at = r.at();
    const turn: usize = @intFromFloat(@abs(r.out) / roll_turn_px);
    const across = r.way[0] != 0;
    const frame = if (across)
        art_props.things.rolling[turn % art_props.things.rolling.len]
    else
        art_props.things.rolling_edge[turn % art_props.things.rolling_edge.len];
    var cell: engine.frame.Cell = @bitCast(frame);
    cell.flip = r.way[0] < 0;
    const top = [2]f32{ @round(at[0] - tile_px / 2), @round(at[1] - roll_foot) };
    const sp = engine.cell.sprite(top[0], top[1], @bitCast(cell), 1, 1);
    const key = r.from[1] + @max(0, r.way[1]) * boulderhead.crack_px + roll_over_spikes;
    if (cull.casts_in(sp, cam, view)) sorted.add_keyed(sp, key);
    const feet = game.player.feet_middle();
    const hands = [2]f32{ feet[0] + r.way[0] * rope_hand_px, feet[1] - rope_hand_up };
    const eye = [2]f32{ at[0], at[1] - roll_eye_up };
    const slack: f32 = if (r.back) 0 else 1;
    const rope: wellchain.Run = .{ .hand = hands, .head = eye, .sag = slack };
    wellchain.add(sorted, rope, wellchain.rope_look, @max(key - 1, feet[1]));
}
