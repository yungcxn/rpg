//! the player's items: owned keys and classes, the three left and three right slots, the bag

const std = @import("std");
const fight_combat = @import("../fight/combat.zig");
const fight_classes = @import("../fight/classes.zig");
const items_catalog = @import("../items/catalog.zig");
const items = @import("../items.zig");

const Inventory = @This();

keys: std.EnumSet(items.Id) = .empty,
// the left hand: three quickslots of lantern and rings, the active one is in hand
left: [quickslots]?items.Id = @splat(null),
left_at: u8 = 0,
// the item grid place a left item outside the quickslots was set down at (the bag reads
// it; no_place: the first free place)
shelf: std.EnumArray(items.Id, u8) = .initFill(no_place),
// the classes owned: a player start the first six blades, a scroll once found
owned: fight_combat.Arms = start_arms,
// the right hand: three slots of owned classes, swap goes round the filled ones
right: fight_combat.Cycle = .{},
// the grid place an owned class outside the right hand was set down at (no_place: the first
// free place)
rack: std.EnumArray(fight_combat.Weapon, u8) = .initFill(no_place),
// consumables: slot s holds count[s] of item[s], slots 0..len are used
item: [bag_slots]items.Id = undefined,
count: [bag_slots]u8 = @splat(0),
len: u8 = 0,

/// what a bag place holds: an item or a class of the right hand
pub const Thing = union(enum) { item: items.Id, weapon: fight_combat.Weapon };

const start_arms: fight_combat.Arms = .initMany(&.{
    .hedgecutter, .bridgebreaker, .glowy, .moon, .fallow, .dreck,
});

// every thing the grid may keep: the items, then the right hand's classes
const things = blk: {
    var out: []const Thing = &.{};
    for (std.enums.values(items.Id)) |it| out = out ++ .{Thing{ .item = it }};
    for (std.enums.values(fight_combat.Weapon)[0..fight_classes.in_hand]) |w| {
        out = out ++ .{Thing{ .weapon = w }};
    }
    break :blk out;
};

/// kept in the bag grid: a left item owned outside the quickslots, an owned class outside the
/// right hand
fn kept(self: *const Inventory, thing: Thing) bool {
    return switch (thing) {
        .item => |it| items_catalog.table.get(it).hand == .left and self.keys.contains(it) and
            !self.slotted(it),
        .weapon => |w| self.owned.contains(w) and !self.right.holds(w),
    };
}

fn place_of(self: *const Inventory, thing: Thing) u8 {
    return switch (thing) {
        .item => |it| self.shelf.get(it),
        .weapon => |w| self.rack.get(w),
    };
}

fn shown(grid_things: []const ?Thing, thing: Thing) bool {
    for (grid_things) |g| if (g) |there| if (std.meta.eql(there, thing)) return true;
    return false;
}

/// the kept things at their grid places: where the bag set each down, the others in the first
/// free places, items first
pub fn grid(self: *const Inventory) [grid_n]?Thing {
    var out: [grid_n]?Thing = @splat(null);
    for (things) |thing| {
        const place = self.place_of(thing);
        if (self.kept(thing) and place < grid_n and out[place] == null) out[place] = thing;
    }
    var free: usize = 0;
    for (things) |thing| {
        if (!self.kept(thing) or shown(&out, thing)) continue;
        while (out[free] != null) free += 1;
        out[free] = thing;
    }
    return out;
}

/// the kept thing at grid place g
pub fn kept_at(self: *const Inventory, place: u8) ?Thing {
    return self.grid()[place];
}

/// the bag sets a kept thing down at grid place g (no_place: the first free place)
pub fn set_place(self: *Inventory, thing: Thing, place: u8) void {
    switch (thing) {
        .item => |item| self.shelf.set(item, place),
        .weapon => |weapon| self.rack.set(weapon, place),
    }
}

/// a class owned from now on, into the first free right slot
pub fn own(self: *Inventory, weapon: fight_combat.Weapon) void {
    if (self.owned.contains(weapon)) return;
    self.owned.insert(weapon);
    const free = std.mem.indexOfScalar(?fight_combat.Weapon, &self.right.slots, null) orelse return;
    self.right.slots[free] = weapon;
}

// all or nothing: false (and no change) when the bag has no room for all of amount
pub fn add(self: *Inventory, item: items.Id, amount: u8) bool {
    const about = items_catalog.table.get(item);
    if (about.kind == .key) {
        const new = !self.keys.contains(item);
        self.keys.insert(item);
        if (new and about.hand == .left) {
            const free = std.mem.indexOfScalar(?items.Id, &self.left, null);
            if (free) |slot| self.left[slot] = item;
        }
        if (new and about.scroll != null) self.own(about.scroll.?);
        return true;
    }

    var room: usize = (bag_slots - @as(usize, self.len)) * about.stack;
    for (self.item[0..self.len], self.count[0..self.len]) |slot_item, slot_count| {
        if (slot_item == item) room += about.stack - slot_count;
    }
    if (room < amount) return false;

    const first_of_left_item = about.hand == .left and amount > 0 and !self.has(item);
    if (first_of_left_item) {
        const free = std.mem.indexOfScalar(?items.Id, &self.left, null);
        if (free) |slot| self.left[slot] = item;
    }

    var left = amount;
    for (self.item[0..self.len], self.count[0..self.len]) |slot_item, *slot_count| {
        if (slot_item != item or slot_count.* == about.stack) continue;
        const put = @min(left, about.stack - slot_count.*);
        slot_count.* += put;
        left -= put;
    }
    while (left > 0) {
        if (self.len == bag_slots) return false;
        const put = @min(left, about.stack);
        self.item[self.len] = item;
        self.count[self.len] = put;
        self.len += 1;
        left -= put;
    }
    return true;
}

// takes one consumable from the last stack holding it, false when there is none; the
// last one gone leaves its quickslot empty
pub fn take(self: *Inventory, item: items.Id) bool {
    if (!self.take_one(item)) return false;
    if (!self.has(item)) {
        if (std.mem.indexOfScalar(?items.Id, &self.left, item)) |k| self.left[k] = null;
    }
    return true;
}

fn take_one(self: *Inventory, item: items.Id) bool {
    var slot: usize = self.len;
    while (slot > 0) {
        slot -= 1;
        if (self.item[slot] != item) continue;
        self.count[slot] -= 1;
        if (self.count[slot] == 0) {
            for (slot..self.len - 1) |next| {
                self.item[next] = self.item[next + 1];
                self.count[next] = self.count[next + 1];
            }
            self.len -= 1;
            self.count[self.len] = 0;
        }
        return true;
    }
    return false;
}

// how many of an item: a key item 1 when owned, a consumable over all its stacks
pub fn count_of(self: *const Inventory, item: items.Id) u8 {
    if (items_catalog.table.get(item).kind == .key) return @intFromBool(self.keys.contains(item));
    var total: u8 = 0;
    for (self.item[0..self.len], self.count[0..self.len]) |slot_item, slot_count| {
        total += if (slot_item == item) slot_count else 0;
    }
    return total;
}

/// the bag well formed: its used slots each a whole stack or less, none past; every quickslot
/// item owned, none twice
pub fn sound(self: *const Inventory) bool {
    if (self.len > bag_slots) return false;
    for (self.count, 0..) |count, i| {
        const used = i < self.len;
        if (!used) {
            if (count != 0) return false;
            continue;
        }
        const stack = items_catalog.table.get(self.item[i]).stack;
        if (count == 0 or count > stack) return false;
    }
    for (self.left, 0..) |slot, k| if (slot) |item| {
        if (!self.has(item)) return false;
        if (std.mem.indexOfScalar(?items.Id, self.left[k + 1 ..], item) != null) return false;
    };
    const right = &self.right.slots;
    if (self.right.filled() == 0) return false;
    for (right, 0..) |slot, k| if (slot) |weapon| {
        if (!self.owned.contains(weapon)) return false;
        if (std.mem.indexOfScalar(
            ?fight_combat.Weapon,
            right[k + 1 ..],
            weapon,
        ) != null) return false;
    };
    return true;
}

pub fn has(self: *const Inventory, item: items.Id) bool {
    if (items_catalog.table.get(item).kind == .key) return self.keys.contains(item);
    return std.mem.indexOfScalar(items.Id, self.item[0..self.len], item) != null;
}

// the item in the active left quickslot
pub fn held(self: *const Inventory) ?items.Id {
    return self.left[self.left_at];
}

// the next left quickslot becomes the active one (an empty one: empty hands)
pub fn cycle_held(self: *Inventory) void {
    self.left_at = (self.left_at + 1) % quickslots;
}

// an owned left item into quickslot k: out of the slot it was in, k's old item back to
// the bag
pub fn put_left_at(self: *Inventory, item: items.Id, k: u8) void {
    if (items_catalog.table.get(item).hand != .left or !self.has(item)) return;
    if (std.mem.indexOfScalar(?items.Id, &self.left, item)) |was| self.left[was] = null;
    self.left[k] = item;
}

pub fn put_left(self: *Inventory, item: items.Id) void {
    self.put_left_at(item, self.left_at);
}

// quickslot k's item back to the bag, the slot empty
pub fn unslot(self: *Inventory, k: u8) void {
    self.left[k] = null;
}

// an owned class into right slot k: from another right slot the two change places, else k's
// old class goes back to the bag
pub fn put_right_at(self: *Inventory, weapon: fight_combat.Weapon, k: u8) void {
    if (!self.owned.contains(weapon)) return;
    const slots = &self.right.slots;
    if (std.mem.indexOfScalar(?fight_combat.Weapon, slots, weapon)) |was| slots[was] = slots[k];
    slots[k] = weapon;
}

// right slot k's class back to the bag, the slot empty
pub fn unslot_right(self: *Inventory, k: u8) void {
    self.right.slots[k] = null;
}

pub fn slotted(self: *const Inventory, item: items.Id) bool {
    return std.mem.indexOfScalar(?items.Id, &self.left, item) != null;
}

// the light of the held item, if it gives one
pub fn light(self: *const Inventory) ?items_catalog.Light {
    const item = self.held() orelse return null;
    return items_catalog.table.get(item).light;
}

// the ring in the active quickslot
pub fn ring(self: *const Inventory) ?items_catalog.Ring {
    const item = self.held() orelse return null;
    return items_catalog.table.get(item).ring;
}

pub const quickslots = 3;

pub const bag_slots = 24;
// one grid place per left key item, per class the right hand can leave (it keeps one) and per
// food stack (a left hand consumable is a food stack too), so taking anything out of a hand
// always finds room; the kept things come first, the food stacks after them
pub const kept_n = blk: {
    var n: comptime_int = 0;
    for (std.enums.values(items.Id)) |it| {
        const about = items_catalog.table.get(it);
        n += @intFromBool(about.hand == .left and about.kind == .key);
    }
    break :blk n;
};
pub const grid_n = kept_n + fight_classes.in_hand - 1 + bag_slots;

pub const no_place = 255;

test "left items: owned once, into the first free quickslot; cycling walks the three" {
    const t = std.testing;
    var inv: Inventory = .{};
    try t.expect(!inv.has(.lantern));
    try t.expect(inv.add(.lantern, 1));
    try t.expect(inv.has(.lantern) and inv.held() == .lantern);
    try t.expect(inv.light() != null and inv.ring() == null);
    try t.expect(inv.add(.moon_ring, 1) and inv.add(.moon_ring, 1));
    try t.expectEqual([3]?items.Id{ .lantern, .moon_ring, null }, inv.left);
    inv.cycle_held();
    try t.expectEqual(@as(?items.Id, .moon_ring), inv.held());
    try t.expect(inv.light() == null and inv.ring().?.form == .wolf);
    inv.cycle_held();
    try t.expectEqual(@as(?items.Id, null), inv.held());
    inv.cycle_held();
    try t.expectEqual(@as(?items.Id, .lantern), inv.held());
}

test "a fourth left item waits in the bag; put_left_at sets a slot, its old item out" {
    const t = std.testing;
    var inv: Inventory = .{};
    for ([_]items.Id{ .moon_ring, .lantern, .plated_ring, .blood_ring }) |it| _ = inv.add(it, 1);
    try t.expect(!inv.slotted(.blood_ring) and inv.has(.blood_ring));
    inv.put_left_at(.blood_ring, 2);
    try t.expectEqual([3]?items.Id{ .moon_ring, .lantern, .blood_ring }, inv.left);
    try t.expect(!inv.slotted(.plated_ring));
    inv.put_left_at(.blood_ring, 0);
    try t.expectEqual([3]?items.Id{ .blood_ring, .lantern, null }, inv.left);
    inv.unslot(1);
    try t.expectEqual([3]?items.Id{ .blood_ring, null, null }, inv.left);
    inv.put_left_at(.apple, 1);
    inv.put_left_at(.thunder_scroll, 1);
    try t.expectEqual([3]?items.Id{ .blood_ring, null, null }, inv.left);
}

test "the right hand: a player start owns the first six blades, holds two; a scroll joins" {
    const t = std.testing;
    var inv: Inventory = .{};
    const W = fight_combat.Weapon;
    try t.expectEqual(@as(usize, 6), inv.owned.count());
    try t.expect(!inv.owned.contains(.reach) and !inv.owned.contains(.fire));
    try t.expectEqual([3]?W{ .hedgecutter, .moon, null }, inv.right.slots);
    _ = inv.add(.fire_scroll, 1);
    _ = inv.add(.thunder_scroll, 1);
    try t.expectEqual([3]?W{ .hedgecutter, .moon, .fire }, inv.right.slots);
    try t.expect(inv.owned.contains(.thunder) and !inv.right.holds(.thunder));
    try t.expect(!inv.slotted(.fire_scroll));
    inv.put_right_at(.thunder, 1);
    try t.expectEqual([3]?W{ .hedgecutter, .thunder, .fire }, inv.right.slots);
    inv.put_right_at(.fire, 0);
    try t.expectEqual([3]?W{ .fire, .thunder, .hedgecutter }, inv.right.slots);
    inv.put_right_at(.reach, 2);
    try t.expectEqual([3]?W{ .fire, .thunder, .hedgecutter }, inv.right.slots);
    inv.unslot_right(1);
    try t.expect(inv.sound());
    inv.unslot_right(0);
    inv.unslot_right(2);
    try t.expect(!inv.sound());
}

test "the grid keeps the left items and the classes out of the hands, each where set down" {
    const t = std.testing;
    var inv: Inventory = .{};
    _ = inv.add(.lantern, 1);
    inv.unslot(0);
    const g = inv.grid();
    try t.expectEqual(Thing{ .item = .lantern }, g[0].?);
    try t.expectEqual(Thing{ .weapon = .bridgebreaker }, g[1].?);
    try t.expectEqual(@as(?Thing, null), g[5]);
    inv.set_place(.{ .weapon = .dreck }, 9);
    try t.expectEqual(Thing{ .weapon = .dreck }, inv.kept_at(9).?);
    try t.expectEqual(@as(?Thing, null), inv.kept_at(4));
}

test "left hand consumables: a new kind takes a free quickslot, the last one taken leaves it" {
    const t = std.testing;
    var inv: Inventory = .{};
    for ([_]items.Id{ .lantern, .moon_ring }) |it| _ = inv.add(it, 1);
    try t.expect(inv.add(.ragebait, 0) and !inv.slotted(.ragebait));
    try t.expect(inv.add(.scare_em, 2) and inv.add(.apple, 1));
    try t.expectEqual([3]?items.Id{ .lantern, .moon_ring, .scare_em }, inv.left);
    try t.expect(inv.add(.slowheal, 1) and !inv.slotted(.slowheal));
    inv.put_left_at(.slowheal, 0);
    try t.expectEqual([3]?items.Id{ .slowheal, .moon_ring, .scare_em }, inv.left);
    inv.cycle_held();
    inv.cycle_held();
    try t.expectEqual(@as(?items.Id, .scare_em), inv.held());
    try t.expectEqual(@as(u8, 2), inv.count_of(.scare_em));
    try t.expect(inv.take(.scare_em) and inv.slotted(.scare_em));
    try t.expect(inv.take(.scare_em) and !inv.slotted(.scare_em));
    try t.expectEqual(@as(?items.Id, null), inv.held());
    try t.expect(!inv.take(.scare_em));
    inv.put_left_at(.scare_em, 2);
    try t.expect(!inv.slotted(.scare_em));
    try t.expect(inv.add(.scare_em, 1) and inv.slotted(.scare_em));
}

test "take: one at a time, empty stacks close up" {
    const t = std.testing;
    var inv: Inventory = .{};
    try t.expect(!inv.take(.apple));
    try t.expect(inv.add(.apple, 10));
    try t.expect(inv.take(.apple));
    try t.expectEqual([2]u8{ 9, 0 }, .{ inv.count[0], inv.count[1] });
    try t.expectEqual(@as(u8, 1), inv.len);
}

test "the bag stacks consumables and refuses when full" {
    const t = std.testing;
    var inv: Inventory = .{};
    try t.expect(inv.add(.apple, 5));
    try t.expect(inv.add(.apple, 6));
    try t.expectEqual(@as(u8, 2), inv.len);
    try t.expectEqual([2]u8{ 9, 2 }, inv.count[0..2].*);
    try t.expect(inv.has(.apple) and inv.held() == null);
    try t.expectEqual(@as(u8, 11), inv.count_of(.apple));
    try t.expectEqual(@as(u8, 0), inv.count_of(.lantern));
    try t.expect(inv.add(.apple, 9 * (bag_slots - 2) + 7));
    try t.expectEqual(@as(u8, bag_slots), inv.len);
    try t.expect(!inv.add(.apple, 1));
    // too much for the room left: nothing goes in
    var some: Inventory = .{};
    try t.expect(some.add(.apple, 9 * bag_slots - 2));
    try t.expect(!some.add(.apple, 3));
    try t.expectEqual(@as(u8, 7), some.count[bag_slots - 1]);
}

test "bag ops: add all or nothing, take one, stacks whole, a quickslot only while owned" {
    const consumables = [_]items.Id{ .apple, .soda, .scare_em, .slowheal, .ragebait };
    for (0..8) |seed| {
        var rng: std.Random.DefaultPrng = .init(seed);
        const random = rng.random();
        var inv: Inventory = .{};
        for (0..4000) |_| {
            const item = consumables[random.uintLessThan(usize, consumables.len)];
            const before = inv.count_of(item);
            const stack = items_catalog.table.get(item).stack;
            if (random.uintLessThan(u8, 4) == 0) {
                inv.put_left_at(item, random.uintLessThan(u8, Inventory.quickslots));
                try std.testing.expectEqual(before, inv.count_of(item));
            } else if (random.boolean()) {
                const amount = random.uintLessThan(u8, 2 * stack);
                var room: u16 = (Inventory.bag_slots - @as(u16, inv.len)) * stack;
                for (inv.item[0..inv.len], inv.count[0..inv.len]) |it, n| {
                    if (it == item) room += stack - n;
                }
                const took = inv.add(item, amount);
                try std.testing.expectEqual(room >= amount, took);
                try std.testing.expectEqual(before + if (took) amount else 0, inv.count_of(item));
            } else {
                const took = inv.take(item);
                try std.testing.expectEqual(before > 0, took);
                try std.testing.expectEqual(before - @intFromBool(took), inv.count_of(item));
            }
            try std.testing.expect(inv.sound());
        }
    }
}
