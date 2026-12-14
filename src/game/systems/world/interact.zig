//! what is in the player's reach: interactables, pickups and their use
const overworld = @import("../../world/overworld.zig");
const Game = @import("../../Game.zig");
const engine = @import("engine");
const interactables = @import("../../entities/interactables.zig");
const reactions = @import("../../ui/dialogue/reactions.zig");
pub const talk_reach_px = 12;

pub fn feet_and_reach(game: *const Game) [2]@Vector(2, f32) {
    const dir = game.player.dir.ahead();
    const mid = game.player.feet_middle();
    return .{ mid, .{ mid[0] + dir[0] * talk_reach_px, mid[1] + dir[1] * talk_reach_px } };
}

pub fn in_tile(point: @Vector(2, f32), top_left: @Vector(2, f32)) bool {
    return point[0] >= top_left[0] and point[0] < top_left[0] + engine.layout.tile_px and
        point[1] >= top_left[1] and point[1] < top_left[1] + engine.layout.tile_px;
}

pub fn can_talk(game: *const Game) bool {
    const princess = overworld.baked.princess;
    return in_tile(feet_and_reach(game)[1], .{ princess[0], princess[1] + engine.layout.tile_px });
}

// one path for every speaker: the words for the player's form, a gift handed over once
pub fn talk_to(game: *Game, who: reactions.Person) void {
    const reaction = reactions.reaction(who, game.player.form);
    game.talk = .{ .said = .{ .reply = .{ .who = who, .form = game.player.form } } };
    const gift = reaction.gift orelse return;
    if (game.progress.gifts.contains(who) or !game.inventory.add(gift, 1)) return;
    game.progress.gifts.insert(who);
    game.sounds.insert(.pickup);
}

pub fn pickup_in_reach(game: *const Game) ?usize {
    const at = feet_and_reach(game);
    for (overworld.baked.pickup_pos, 0..) |spot, i| {
        if (game.progress.taken.isSet(i)) continue;
        if (in_tile(at[0], spot) or in_tile(at[1], spot)) return i;
    }
    return null;
}

pub fn interactable_in_reach(game: *const Game) ?usize {
    const ahead = feet_and_reach(game)[1];
    for (overworld.baked.interactable_pos, overworld.baked.interactable_kind, 0..) |spot, kind, i| {
        const foot = interactables.foot(kind, spot);
        const inside = ahead[0] >= foot[0] and ahead[0] < foot[0] + foot[2] and
            ahead[1] >= foot[1] and ahead[1] < foot[1] + foot[3];
        if (inside) return i;
    }
    return null;
}

pub fn use_interactable(game: *Game, i: usize) void {
    const map = &overworld.baked;
    const placed: interactables.Placed = .of(map.interactable_kind[i], map.interactable_arg[i]);
    switch (placed) {
        .sign => |text| {
            game.talk = .{ .said = .{ .sign = text } };
            game.sounds.insert(.page);
        },
        .chest => |apples| if (!game.progress.used.isSet(i) and
            game.inventory.add(.apple, apples))
        {
            game.progress.used.set(i);
            game.sounds.insert(.pickup);
        },
        .well => |text| {
            game.vitals.health = game.skilltree.max_health;
            game.talk = .{ .said = .{ .sign = text } };
            game.sounds.insert(.bucket);
        },
        .dish, .door => |text| {
            game.talk = .{ .said = .{ .sign = text } };
            game.sounds.insert(.page);
        },
        .vending => if (!game.progress.used.isSet(i) and game.inventory.add(.soda, 1)) {
            game.progress.used.set(i);
            game.sounds.insert(.clunk);
        } else {
            talk_to(game, .vending);
            game.sounds.insert(.clunk);
        },
    }
}
