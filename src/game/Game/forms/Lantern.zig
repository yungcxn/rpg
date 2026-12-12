//! the lantern in the player's hand: where it hangs and where its flame burns

const std = @import("std");
const overworld = @import("../../world/overworld.zig");
const Game = @import("../../Game.zig");
const art_props = @import("../../art/props.zig");
const engine = @import("engine");
const terrain = @import("../../world/overworld/terrain.zig");
const player_look = @import("../../player/look.zig");

const hand = std.enums.EnumArray(engine.Strip.Dir, @Vector(2, f32)).init(.{
    .down = .{ 12, 17 },
    .up = .{ 1, 15 },
    .right = .{ 9, 17 },
    .left = .{ 1, 17 },
});

pub const flame_at = @Vector(2, f32){ 3, 4 };

pub const Flame = struct { at: @Vector(2, f32), foot: f32 };

pub fn flame(game: *const Game) ?Flame {
    const s = held(game, player_look.sprite(&game.player)) orelse return null;
    return .{ .at = .{ s.x + flame_at[0], s.y + flame_at[1] }, .foot = engine.cull.bottom(s) };
}

pub fn held(game: *const Game, me: engine.layout.Sprite) ?engine.layout.Sprite {
    const p = &game.player;
    const hands_free = p.mode != .roll and p.mode != .morph and p.shape().lantern;
    if (game.inventory.held() != .lantern or !hands_free) return null;
    const o = hand.get(game.player.dir);
    return engine.cell.sprite(me.x + o[0], me.y + o[1], art_props.items.lantern_held, 1, 1);
}
