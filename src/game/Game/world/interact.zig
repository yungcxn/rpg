//! what is in the player's reach: interactables, pickups and their use
const overworld = @import("../../world/overworld.zig");
const dialogue = @import("../../ui/dialogue.zig");
const Game = @import("../../Game.zig");
const engine = @import("engine");
const interactables = @import("../../entities/interactables.zig");
const Onlooker = @import("../../entities/Onlooker.zig");
const reactions = @import("../../ui/dialogue/reactions.zig");
pub const talk_reach_px = 12;

pub fn feet_and_reach(self: *const Game) [2]@Vector(2, f32) {
    const dir = self.player.dir.ahead();
    const mid = self.player.feet_middle();
    return .{ mid, .{ mid[0] + dir[0] * talk_reach_px, mid[1] + dir[1] * talk_reach_px } };
}

pub fn in_tile(p: @Vector(2, f32), top_left: @Vector(2, f32)) bool {
    return p[0] >= top_left[0] and p[0] < top_left[0] + engine.layout.tile_px and
        p[1] >= top_left[1] and p[1] < top_left[1] + engine.layout.tile_px;
}

pub fn can_talk(self: *const Game) bool {
    const pr = self.overworld.princess;
    return in_tile(feet_and_reach(self)[1], .{ pr[0], pr[1] + engine.layout.tile_px });
}

// the princess's body tile, the middle of her lower half
fn princess_middle(self: *const Game) @Vector(2, f32) {
    const pr = self.overworld.princess;
    return .{ pr[0] + engine.layout.tile_px / 2, pr[1] + engine.layout.tile_px * 3 / 2 };
}

pub fn near_princess(self: *const Game) bool {
    const mid = princess_middle(self);
    const feet = self.player.feet_middle();
    const d = feet - mid;
    return @reduce(.Add, d * d) < Onlooker.near_px * Onlooker.near_px;
}

// one path for every speaker: the words for the player's form, a gift handed over once
pub fn talk_to(self: *Game, who: reactions.Person) void {
    const r = reactions.reaction(who, self.player.form);
    self.talk = .{ .speech = &r.says };
    const gift = r.gift orelse return;
    if (self.progress.gifts.contains(who) or !self.inventory.add(gift, 1)) return;
    self.progress.gifts.insert(who);
    self.sounds.insert(.pickup);
}

pub fn pickup_in_reach(self: *const Game) ?usize {
    const at = feet_and_reach(self);
    for (self.overworld.pickup_pos, 0..) |p, i| {
        if (self.progress.taken.isSet(i)) continue;
        if (in_tile(at[0], p) or in_tile(at[1], p)) return i;
    }
    return null;
}

pub fn interactable_in_reach(self: *const Game) ?usize {
    const ahead = feet_and_reach(self)[1];
    for (self.overworld.interactable_pos, self.overworld.interactable_kind, 0..) |p, k, i| {
        const r = interactables.foot(k, p);
        const inside = ahead[0] >= r[0] and ahead[0] < r[0] + r[2] and
            ahead[1] >= r[1] and ahead[1] < r[1] + r[3];
        if (inside) return i;
    }
    return null;
}

pub fn use_interactable(self: *Game, i: usize) void {
    const map = self.overworld;
    const placed: interactables.Placed = .of(map.interactable_kind[i], map.interactable_arg[i]);
    switch (placed) {
        .sign => |text| {
            self.talk = .{ .speech = dialogue.signs.getPtrConst(text) };
            self.sounds.insert(.page);
        },
        .chest => |apples| if (!self.progress.used.isSet(i) and
            self.inventory.add(.apple, apples))
        {
            self.progress.used.set(i);
            self.sounds.insert(.pickup);
        },
        .well => |text| {
            self.vitals.health = self.skilltree.max_health;
            self.talk = .{ .speech = dialogue.signs.getPtrConst(text) };
            self.sounds.insert(.bucket);
        },
        .dish, .door => |text| {
            self.talk = .{ .speech = dialogue.signs.getPtrConst(text) };
            self.sounds.insert(.page);
        },
        .vending => if (!self.progress.used.isSet(i) and self.inventory.add(.soda, 1)) {
            self.progress.used.set(i);
            self.sounds.insert(.clunk);
        } else {
            talk_to(self, .vending);
            self.sounds.insert(.clunk);
        },
    }
}
