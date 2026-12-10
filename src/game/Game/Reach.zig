//! what is in the player's reach: things, pickups, the bag and the use of both
// FIXME: Reach is "what is in reach", the spear's level class is Shepherd's Reach (Spear.zig,
// Tree.Class.reach): two things, one name. It also holds the world things' effects (use_thing:
// signs, chest, well, vending) and eating from the bag: name it Interact.zig, and eat goes
// beside step_bag, its only caller in play

const std = @import("std");
const art = @import("../art/art.zig");
const world_mod = @import("../land/world.zig");
const dialogue = @import("../ui/dialogue.zig");
const items = @import("../player/items.zig");
const Game = @import("../Game.zig");
const health_rules = @import("../player/health.zig");
const facing_vec = Game.facing_vec;
const talk_reach_px = Game.talk_reach_px;

pub fn feet_and_reach(self: *const Game) [2][2]f32 {
    const dir = facing_vec(self.player.dir);
    const mid = self.player.feet_middle();
    return .{ mid, .{ mid[0] + dir[0] * talk_reach_px, mid[1] + dir[1] * talk_reach_px } };
}

pub fn in_tile(p: [2]f32, top_left: [2]f32) bool {
    return p[0] >= top_left[0] and p[0] < top_left[0] + art.tile_px and
        p[1] >= top_left[1] and p[1] < top_left[1] + art.tile_px;
}

pub fn can_talk(self: *const Game) bool {
    const pr = self.world.princess;
    return in_tile(feet_and_reach(self)[1], .{ pr[0], pr[1] + art.tile_px });
}

// the princess's body tile, the middle of her lower half
fn princess_middle(self: *const Game) [2]f32 {
    const pr = self.world.princess;
    return .{ pr[0] + art.tile_px / 2, pr[1] + art.tile_px * 3 / 2 };
}

pub fn near_princess(self: *const Game) bool {
    const mid = princess_middle(self);
    const feet = self.player.feet_middle();
    const d = [2]f32{ feet[0] - mid[0], feet[1] - mid[1] };
    return d[0] * d[0] + d[1] * d[1] < Game.Onlooker.near_px * Game.Onlooker.near_px;
}

// one path for every speaker: the words for the player's form, a gift handed over once
pub fn talk_to(self: *Game, who: dialogue.reactions.Person) void {
    const r = dialogue.reactions.reaction(who, self.player.form);
    self.talk = .{ .speech = &r.says };
    const gift = r.gift orelse return;
    if (self.gifts.contains(who) or !self.inventory.add(gift, 1)) return;
    self.gifts.insert(who);
    self.sounds.insert(.pickup);
}

pub fn pickup_in_reach(self: *const Game) ?usize {
    const at = feet_and_reach(self);
    for (self.world.pickup_pos, 0..) |p, i| {
        if (self.taken.isSet(i)) continue;
        if (in_tile(at[0], p) or in_tile(at[1], p)) return i;
    }
    return null;
}

pub fn thing_in_reach(self: *const Game) ?usize {
    const ahead = feet_and_reach(self)[1];
    for (self.world.thing_pos, self.world.thing_kind, 0..) |p, k, i| {
        const r = world_mod.thing_foot(k, p);
        const inside = ahead[0] >= r[0] and ahead[0] < r[0] + r[2] and
            ahead[1] >= r[1] and ahead[1] < r[1] + r[3];
        if (inside) return i;
    }
    return null;
}

pub fn use_thing(self: *Game, i: usize) void {
    const arg = self.world.thing_arg[i];
    switch (self.world.thing_kind[i]) {
        .sign => {
            self.talk = .{ .speech = &dialogue.signs[arg] };
            self.sounds.insert(.page);
        },
        .chest => if (!self.used.isSet(i) and self.inventory.add(.apple, arg)) {
            self.used.set(i);
            self.sounds.insert(.pickup);
        },
        .well => {
            self.health = self.tree.max_health;
            self.talk = .{ .speech = &dialogue.signs[arg] };
            self.sounds.insert(.bucket);
        },
        .dish, .door => {
            self.talk = .{ .speech = &dialogue.signs[arg] };
            self.sounds.insert(.page);
        },
        .vending => if (!self.used.isSet(i) and self.inventory.add(.soda, 1)) {
            self.used.set(i);
            self.sounds.insert(.clunk);
        } else {
            talk_to(self, .vending);
            self.sounds.insert(.clunk);
        },
    }
}

// E on a food slot of the bag: eat one when it heals and health is not full
pub fn eat(self: *Game, slot: u8) void {
    if (slot >= self.inventory.len) return;
    const it = self.inventory.item[slot];
    const info = items.info.get(it);
    if (info.heals == 0 or self.health >= self.tree.max_health or !self.inventory.take(it)) return;
    self.health = health_rules.heal(self.health, info.heals, self.tree.max_health);
    self.sounds.insert(.eat);
    self.ui.cursor.used = 0;
}
