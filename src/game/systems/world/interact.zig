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

pub fn in_tile(p: @Vector(2, f32), top_left: @Vector(2, f32)) bool {
    return p[0] >= top_left[0] and p[0] < top_left[0] + engine.layout.tile_px and
        p[1] >= top_left[1] and p[1] < top_left[1] + engine.layout.tile_px;
}

pub fn can_talk(game: *const Game) bool {
    const pr = overworld.baked.princess;
    return in_tile(feet_and_reach(game)[1], .{ pr[0], pr[1] + engine.layout.tile_px });
}

// one path for every speaker: the words for the player's form, a gift handed over once
pub fn talk_to(game: *Game, who: reactions.Person) void {
    const r = reactions.reaction(who, game.player.form);
    game.talk = .{ .said = .{ .reply = .{ .who = who, .form = game.player.form } } };
    const gift = r.gift orelse return;
    if (game.progress.gifts.contains(who) or !game.inventory.add(gift, 1)) return;
    game.progress.gifts.insert(who);
    game.sounds.insert(.pickup);
}

pub fn pickup_in_reach(game: *const Game) ?usize {
    const at = feet_and_reach(game);
    for (overworld.baked.pickup_pos, 0..) |p, i| {
        if (game.progress.taken.isSet(i)) continue;
        if (in_tile(at[0], p) or in_tile(at[1], p)) return i;
    }
    return null;
}

pub fn interactable_in_reach(game: *const Game) ?usize {
    const ahead = feet_and_reach(game)[1];
    for (overworld.baked.interactable_pos, overworld.baked.interactable_kind, 0..) |p, k, i| {
        const r = interactables.foot(k, p);
        const inside = ahead[0] >= r[0] and ahead[0] < r[0] + r[2] and
            ahead[1] >= r[1] and ahead[1] < r[1] + r[3];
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
