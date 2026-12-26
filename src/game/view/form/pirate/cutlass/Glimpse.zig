//! what a frame of the pirate's cutlass is drawn from: its state, his hands, the lists

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const Dir = @import("engine:sheet/Strip.zig").Dir;
const cell = @import("engine:sheet/cell.zig");
const Game = @import("../../../../Game.zig");
const GameView = @import("../../../../View.zig");
const Layer = @import("../../../fight/Layer.zig");
const RowPen = @import("../RowPen.zig");
const blink = @import("../../../blink.zig");
const hand = @import("../hand.zig");
const bare_ground = @import("../bare_ground.zig");
const Cutlass = @import("../../../../system/weapon/Cutlass.zig");
const BladeInHands = @import("../../../../system/weapon/Cutlass/BladeInHands.zig");
const player_form_pirate = @import("../../../../player/form/pirate.zig");

const Glimpse = @This();

/// a step down the field for what lies on him, up it for what he hides
pub const nudge = 0.04;

sorted: *Sorted,
layer: *Layer,
game: *const Game,
cutlass: *const Cutlass,
level: u2,
/// null: another hat, or he blinks away: what he holds is not seen
held: ?BladeInHands,
/// the ground under him, and how far from there he is drawn between two ticks
feet: [2]f64,
off: [2]f32,
cam: [2]f32,
tick: u32,

/// set in place: what his hands hold is a few hundred bytes to copy
pub fn read(
    seen: *Glimpse,
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    look: GameView,
    cam: [2]f32,
) void {
    const player = &game.player;
    const drawn = player.drawn_at(look.draw_t) - fixed.px_float(player.pos);
    const cutlass = &game.runs.cutlass;
    const is_seen = player.mode != .morph and !blink.off(game);
    seen.* = .{
        .sorted = sorted,
        .layer = layer,
        .game = game,
        .cutlass = cutlass,
        .level = @max(1, player.hats.levels.get(.feather)),
        .held = if (is_seen) BladeInHands.of(player, cutlass, now(game)) else null,
        .feet = wide(player_form_pirate.ground(player.pos)),
        .off = .{ @round(drawn[0]), @round(drawn[1]) },
        .cam = cam,
        .tick = now(game),
    };
}

/// strip frames, any count
pub fn t(seen: *const Glimpse) u32 {
    return seen.tick / 2;
}

/// the tick the rules ran last: what they left in it is new in this picture, not a tick old
pub fn now(game: *const Game) u32 {
    return game.tick -| 1;
}

/// strip frames since a tick that was
pub fn since(seen: *const Glimpse, tick: u32) u32 {
    return (seen.tick -| tick) / 2;
}

/// his own line of the field
pub fn man(seen: *const Glimpse) f64 {
    return seen.feet[1] + seen.off[1];
}

pub fn begin(seen: *const Glimpse) RowPen {
    seen.layer.begin(seen.cam);
    return .{ .layer = seen.layer };
}

/// a clean layer that goes with him between two ticks
pub fn begin_on_him(seen: *const Glimpse) RowPen {
    hand.begin_off(seen.layer, seen.cam, seen.off);
    return .{ .layer = seen.layer };
}

pub fn put(seen: *const Glimpse, key: f64) void {
    seen.layer.put(seen.sorted, @floatCast(key));
}

/// what he holds or what turns over him is lit where he stands, not where each of its rows would
pub fn put_over(seen: *const Glimpse, key: f64) void {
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

/// a pen in the colors of the ground at a place
pub fn on_ground(pen: RowPen, at: [2]f64) RowPen {
    return bare_ground.on(pen, at);
}

/// where on the screen's ground a place of the field is: he stands `soles_px` under it
pub fn ground(field: [2]f32) [2]f64 {
    return .{ field[0], field[1] + BladeInHands.soles_px };
}

pub fn wide(way: [2]f32) [2]f64 {
    return .{ way[0], way[1] };
}

pub fn way_of(look: Dir) [2]f64 {
    const way = look.way();
    return .{ @floatFromInt(way[0]), @floatFromInt(way[1]) };
}
