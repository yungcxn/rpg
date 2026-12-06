//! what is in the player's reach: things, pickups, the bag and the use of both

const std = @import("std");
const art = @import("../art.zig");
const world_mod = @import("../world.zig");
const dialogue = @import("../dialogue.zig");
const items = @import("../items.zig");
const ui_mod = @import("../ui.zig");
const Game = @import("../Game.zig");
const health_rules = @import("../health.zig");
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
            self.talk = .{ .speech = &dialogue.vending_empty };
            self.sounds.insert(.clunk);
        },
    }
}

pub fn bag_item(self: *const Game, s: u8) ?items.Item {
    const inv = &self.inventory;
    if (s < ui_mod.bag_cols) {
        var k: u8 = 0;
        for (std.enums.values(items.Item)) |it| {
            if (items.info.get(it).hand != .left or !inv.keys.contains(it)) continue;
            if (inv.slotted(it)) continue;
            if (k == s) return it;
            k += 1;
        }
        return null;
    }
    const i = s - ui_mod.bag_cols;
    return if (i < inv.len) inv.item[i] else null;
}

pub fn use_slot(self: *Game) void {
    const it = bag_item(self, self.ui.cursor.slot) orelse return;
    const info = items.info.get(it);
    if (info.kind == .key) {
        self.inventory.put_left(it);
        self.sounds.insert(.switch_item);
    } else if (info.heals > 0 and self.health < self.tree.max_health and self.inventory.take(it)) {
        self.health = health_rules.heal(self.health, info.heals, self.tree.max_health);
        self.sounds.insert(.eat);
    } else return;
    self.ui.cursor.used = 0;
}
