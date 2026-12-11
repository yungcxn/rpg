//! the lantern in the player's hand: where it hangs and where its flame burns

const std = @import("std");
const Vec2 = @import("engine").vec.Vec2;
const art = @import("../../art/art.zig");
const overworld = @import("../../world/overworld.zig");
const Game = @import("../../Game.zig");
const Dir = art.Dir;

const hand = std.enums.EnumArray(Dir, Vec2).init(.{
    .down = .{ 12, 17 },
    .up = .{ 1, 15 },
    .right = .{ 9, 17 },
    .left = .{ 1, 17 },
});

pub const flame = Vec2{ 3, 4 };

pub const Flame = struct { at: Vec2, foot: f32 };

// FIXME: Lantern.lantern_flame and Lantern.held_lantern stutter, and scene.zig re-exports
// lantern_flame and Flame for no gain: flame() and held(), callers import Lantern
pub fn lantern_flame(game: *const Game) ?Flame {
    const s = held_lantern(game, game.player.sprite()) orelse return null;
    return .{ .at = .{ s.x + flame[0], s.y + flame[1] }, .foot = overworld.bottom(s) };
}

pub fn held_lantern(game: *const Game, me: art.Sprite) ?art.Sprite {
    const p = &game.player;
    const hands_free = p.mode != .roll and p.mode != .morph and p.shape().lantern;
    if (game.inventory.held() != .lantern or !hands_free) return null;
    const o = hand.get(game.player.dir);
    return art.sprite(me.x + o[0], me.y + o[1], art.items.lantern_held, 1, 1);
}
