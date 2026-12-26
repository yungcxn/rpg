//! what a frame of the pirate's captain is drawn from: his state, the pole in his hands, the lists

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const cell = @import("engine:sheet/cell.zig");
const Game = @import("../../../../Game.zig");
const GameView = @import("../../../../View.zig");
const Wet = @import("../../../../overworld/Wet.zig");
const Layer = @import("../../../fight/Layer.zig");
const RowPen = @import("../RowPen.zig");
const hand = @import("../hand.zig");
const blink = @import("../../../blink.zig");
const player_form_pirate = @import("../../../../player/form/pirate.zig");
const Captain = @import("../../../../system/weapon/Captain.zig");
const PoleInHands = @import("../../../../system/weapon/Captain/PoleInHands.zig");
const InHands = @import("../../../../system/weapon/Gun/InHands.zig");

const her_room = @import("her_room.zig");
const nested_runs = @import("nested_runs.zig");

const Lookout = @This();

/// a step down the field for what lies on him, up it for what he hides
pub const nudge = 0.04;
/// he stands so far under the place the field knows him by
pub const soles_px = InHands.soles_px;

sorted: *Sorted,
layer: *Layer,
covered: *nested_runs.Covered,
game: *const Game,
captain: *const Captain,
/// where water is at this hour
wet: Wet,
level: u2,
/// null: another hat, or he blinks away: what he holds is not seen
held: ?PoleInHands,
/// the ground under him, and how far from there his body is drawn: between two ticks, off a ledge
feet: [2]f64,
off: [2]f32,
/// px he is over the ground
up: f32,
cam: [2]f32,
tick: u32,

/// set in place: what his hands hold is a few hundred bytes to copy
pub fn read(
    seen: *Lookout,
    sorted: *Sorted,
    game: *const Game,
    look: GameView,
    cam: [2]f32,
) void {
    const player = &game.player;
    const worn = player.form == .pirate and player.hats.set == .scarf and player.mode != .morph;
    const drawn = player.drawn_at(look.draw_t) - fixed.px_float(player.pos);
    her_room.covered.begin();
    seen.* = .{
        .sorted = sorted,
        .layer = &her_room.layer,
        .covered = &her_room.covered,
        .game = game,
        .captain = &game.runs.captain,
        .wet = .of(&game.counters),
        .level = @max(1, player.hats.levels.get(.scarf)),
        .held = if (worn and !blink.off(game))
            PoleInHands.of(player, player_form_pirate.shown(player), now(game))
        else
            null,
        .feet = wide(player_form_pirate.ground(player.pos)),
        .off = .{ @round(drawn[0]), @round(drawn[1]) },
        .up = @round(player.hop_lift()),
        .cam = cam,
        .tick = now(game),
    };
}

/// the tick the rules ran last: what they left in it is new in this picture, not a tick old
pub fn now(game: *const Game) u32 {
    return game.tick -| 1;
}

/// strip frames, any count
pub fn t(seen: *const Lookout) u32 {
    return seen.tick / 2;
}

/// his own line of the field
pub fn man(seen: *const Lookout) f64 {
    return seen.feet[1] + seen.off[1];
}

/// a place on the screen's ground
pub fn is_wet(seen: *const Lookout, at: [2]f64) bool {
    return seen.wet.is_over_water(.{
        @intFromFloat(@floor(at[0])),
        @intFromFloat(@floor(at[1])),
    });
}

pub fn begin(seen: *const Lookout) RowPen {
    seen.layer.begin(seen.cam);
    return .{ .layer = seen.layer };
}

/// a clean layer, shown where his body is drawn: between two ticks, up on a ledge
pub fn begin_on_him(seen: *const Lookout) RowPen {
    hand.begin_off(seen.layer, seen.cam, seen.off_ground());
    return .{ .layer = seen.layer };
}

fn off_ground(seen: *const Lookout) [2]f32 {
    return .{ seen.off[0], seen.off[1] - seen.up };
}

/// the layers come nearest first
pub fn put(seen: *const Lookout, key: f64) void {
    nested_runs.put(seen.layer, seen.covered, seen.sorted, @floatCast(key));
}

/// what is high up in the air: no shade that lies on the ground falls on it
pub fn put_aloft(seen: *const Lookout, key: f64) void {
    const from = seen.sorted.n;
    seen.put(key);
    for (seen.sorted.items[from..seen.sorted.n]) |*item|
        item.s = cell.feet_x(item.s, layout.shade_drawn);
}

/// what is drawn on him goes with him, is lit where he stands, not where each of its rows would
pub fn put_over(seen: *const Lookout, key: f64) void {
    const from = seen.sorted.n;
    seen.put(key);
    const drawn = seen.sorted.items[from..seen.sorted.n];
    // a sprite is lit from 32 px under it at most: what reaches higher is lit as one all the same
    var lit = seen.man();
    for (drawn) |*item| lit = @min(lit, @as(f64, item.s.y) + layout.tile_px + 32);
    for (drawn) |*item| {
        const over = @as(f64, item.s.y) + layout.tile_px - lit;
        item.s = cell.feet_up(item.s, @intFromFloat(std.math.clamp(over, -32, 31)));
    }
}

/// where on the screen's ground a place of the field is
pub fn ground(field: [2]f32) [2]f64 {
    return .{ field[0], field[1] + soles_px };
}

pub fn wide(way: [2]f32) [2]f64 {
    return .{ way[0], way[1] };
}
