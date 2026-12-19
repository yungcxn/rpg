//! the lantern in the player's hand: where it hangs and where its flame burns

const std = @import("std");
const Player = @import("../../Player.zig");
const Inventory = @import("../../player/Inventory.zig");
const prop = @import("../../art/prop.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const player_look = @import("../../player/look.zig");

const hand = std.enums.EnumArray(SheetStrip.Dir, @Vector(2, f32)).init(.{
    .down = .{ 12, 17 },
    .up = .{ 1, 15 },
    .right = .{ 9, 17 },
    .left = .{ 1, 17 },
});

pub const flame_at = @Vector(2, f32){ 3, 4 };

const Flame = struct { at: @Vector(2, f32), foot: f32 };

pub fn flame(player: *const Player, inventory: *const Inventory) ?Flame {
    const lamp = held(player, inventory, player_look.sprite(player)) orelse return null;
    const at = @Vector(2, f32){ lamp.x + flame_at[0], lamp.y + flame_at[1] };
    return .{ .at = at, .foot = cull.bottom(lamp) };
}

pub fn held(
    player: *const Player,
    inventory: *const Inventory,
    sprite: layout.Sprite,
) ?layout.Sprite {
    const hands_free = player.mode != .roll and player.mode != .morph and player.shape().lantern;
    if (inventory.held() != .lantern or !hands_free) return null;
    const offset = hand.get(player.dir);
    const lantern = prop.items.lantern_held;
    return cell.sprite(sprite.x + offset[0], sprite.y + offset[1], lantern, 1, 1);
}
