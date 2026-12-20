//! the player's lantern in hand or set down for a weapon held in both: where it hangs, its flame

const std = @import("std");
const Player = @import("../../Player.zig");
const Inventory = @import("../../player/Inventory.zig");
const Lamp = @import("../../player/Lamp.zig");
const combat = @import("../../fight/combat.zig");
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

// beside the feet, behind the body from a side
const ground = std.enums.EnumArray(SheetStrip.Dir, @Vector(2, f32)).init(.{
    .down = .{ 15, 20 },
    .up = .{ 14, 20 },
    .right = .{ -5, 20 },
    .left = .{ 13, 20 },
});

// the weapons held in both hands set the lantern down at any shot (the user 2026-12-20); a half
// second at rest it is back in the hand
const both_hands = std.EnumSet(combat.Weapon).initMany(&.{ .ebur, .kittygun });
const rest_ticks = 30;

/// the lantern set down or taken up this tick (each its own sound)
pub const Move = enum { none, set_down, taken_up };

pub fn step(set: *Lamp, player: *const Player, inventory: *const Inventory) Move {
    const carried = inventory.held() == .lantern and player.shape().lantern;
    if (!carried) {
        set.* = .{};
        return .none;
    }
    const shooting = player.mode == .attack and both_hands.contains(player.fighter());
    if (shooting) {
        set.rested = 0;
        if (set.spot != null) return .none;
        const figure = player_look.sprite(player);
        set.spot = @Vector(2, f32){ figure.x, figure.y } + ground.get(player.dir);
        return .set_down;
    }
    if (set.spot == null) return .none;
    set.rested += 1;
    if (set.rested < rest_ticks) return .none;
    set.* = .{};
    return .taken_up;
}

pub const flame_at = @Vector(2, f32){ 3, 4 };

const Flame = struct { at: @Vector(2, f32), foot: f32 };

pub fn flame(player: *const Player, inventory: *const Inventory, set: *const Lamp) ?Flame {
    const lamp = held(player, inventory, set, player_look.sprite(player)) orelse return null;
    const at = @Vector(2, f32){ lamp.x + flame_at[0], lamp.y + flame_at[1] };
    return .{ .at = at, .foot = cull.bottom(lamp) };
}

pub fn held(
    player: *const Player,
    inventory: *const Inventory,
    set: *const Lamp,
    sprite: layout.Sprite,
) ?layout.Sprite {
    if (inventory.held() != .lantern) return null;
    const lantern = prop.items.lantern_held;
    if (set.spot) |spot| return cell.sprite(spot[0], spot[1], lantern, 1, 1);
    const hands_free = player.mode != .roll and player.mode != .morph and player.shape().lantern;
    if (!hands_free) return null;
    const offset = hand.get(player.dir);
    return cell.sprite(sprite.x + offset[0], sprite.y + offset[1], lantern, 1, 1);
}

test "a weapon in both hands sets the lantern down at a shot; it stays put, then back in hand" {
    const fixed = @import("engine:fixed.zig");
    for ([_]combat.Weapon{ .ebur, .kittygun }) |weapon| {
        var player = Player.init(fixed.from_px(.{ 37, 52 }));
        player.weapon = weapon;
        var inventory: Inventory = .{};
        _ = inventory.add(.lantern, 1);
        var set: Lamp = .{};

        player.set_mode(.attack);
        try std.testing.expectEqual(Move.set_down, step(&set, &player, &inventory));
        try std.testing.expectEqual(Move.none, step(&set, &player, &inventory));
        const figure = player_look.sprite(&player);
        const spot = @Vector(2, f32){ figure.x, figure.y } + ground.get(player.dir);
        try std.testing.expectEqual(spot, set.spot.?);

        player.pos += fixed.from_px(.{ 20, 0 });
        player.set_mode(.idle);
        for (0..rest_ticks - 1) |_| {
            try std.testing.expectEqual(Move.none, step(&set, &player, &inventory));
        }
        const standing = held(&player, &inventory, &set, player_look.sprite(&player)).?;
        try std.testing.expectEqual(spot, @Vector(2, f32){ standing.x, standing.y });

        try std.testing.expectEqual(Move.taken_up, step(&set, &player, &inventory));
        try std.testing.expectEqual(null, set.spot);
        const moved = player_look.sprite(&player);
        const in_hand = held(&player, &inventory, &set, moved).?;
        try std.testing.expectEqual(moved.x + hand.get(player.dir)[0], in_hand.x);
    }
}

test "a one handed weapon keeps the lantern in hand; a ring in the hand clears a set one" {
    const fixed = @import("engine:fixed.zig");
    var player = Player.init(fixed.from_px(.{ 37, 52 }));
    var inventory: Inventory = .{};
    _ = inventory.add(.lantern, 1);
    var set: Lamp = .{};
    player.set_mode(.attack);
    try std.testing.expectEqual(Move.none, step(&set, &player, &inventory));
    try std.testing.expectEqual(null, set.spot);

    player.weapon = .ebur;
    _ = step(&set, &player, &inventory);
    try std.testing.expect(set.spot != null);
    _ = inventory.add(.moon_ring, 1);
    inventory.put_left(.moon_ring);
    try std.testing.expectEqual(Move.none, step(&set, &player, &inventory));
    try std.testing.expectEqual(Lamp{}, set);
}
