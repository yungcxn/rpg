//! the player's items: owned keys, the three left quickslots, the right hand's order, the bag

const std = @import("std");
const combat = @import("../fight/combat.zig");
const catalog = @import("../items/catalog.zig");
const items = @import("../items.zig");

const Inventory = @This();

keys: std.EnumSet(items.Id) = .empty,
// the left hand: three quickslots of lantern and rings, the active one is in hand
left: [quickslots]?items.Id = @splat(null),
left_at: u8 = 0,
// the item grid place a left item outside the quickslots was set down at (the bag reads
// it; no_place: the first free place)
shelf: std.EnumArray(items.Id, u8) = .initFill(no_place),
// the right hand: the blades and every owned scroll in the order the bag set
right: combat.Cycle = .{},
// consumables: slot s holds count[s] of item[s], slots 0..len are used
item: [bag_slots]items.Id = undefined,
count: [bag_slots]u8 = @splat(0),
len: u8 = 0,

/// a left item kept in the bag grid (owned, outside the quickslots)
fn kept(self: *const Inventory, it: items.Id) bool {
    return catalog.table.get(it).hand == .left and self.keys.contains(it) and !self.slotted(it);
}

/// the kept left items at their grid places: where the bag set each down, the others in the
/// first free places in item order
pub fn grid(self: *const Inventory) [grid_n]?items.Id {
    var out: [grid_n]?items.Id = @splat(null);
    for (std.enums.values(items.Id)) |it| {
        const g = self.shelf.get(it);
        if (self.kept(it) and g < grid_n and out[g] == null) out[g] = it;
    }
    for (std.enums.values(items.Id)) |it| {
        if (!self.kept(it) or std.mem.indexOfScalar(?items.Id, &out, it) != null) continue;
        out[std.mem.indexOfScalar(?items.Id, &out, null).?] = it;
    }
    return out;
}

/// the kept left item at grid place g
pub fn kept_at(self: *const Inventory, g: u8) ?items.Id {
    return self.grid()[g];
}

/// the bag sets a left item down at grid place g (no_place: the first free place)
pub fn set_place(self: *Inventory, it: items.Id, g: u8) void {
    self.shelf.set(it, g);
}

// all or nothing: false (and no change) when the bag has no room for all of amount
pub fn add(self: *Inventory, item: items.Id, amount: u8) bool {
    const about = catalog.table.get(item);
    if (about.kind == .key) {
        const new = !self.keys.contains(item);
        self.keys.insert(item);
        if (new and about.hand == .left) {
            const free = std.mem.indexOfScalar(?items.Id, &self.left, null);
            if (free) |slot| self.left[slot] = item;
        }
        if (new and about.scroll != null) {
            self.right.order[self.right.len] = about.scroll.?;
            self.right.len += 1;
        }
        return true;
    }

    var room: usize = (bag_slots - @as(usize, self.len)) * about.stack;
    for (self.item[0..self.len], self.count[0..self.len]) |slot_item, slot_count| {
        if (slot_item == item) room += about.stack - slot_count;
    }
    if (room < amount) return false;
    if (about.hand == .left and amount > 0 and !self.has(item)) {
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
    if (catalog.table.get(item).kind == .key) return @intFromBool(self.keys.contains(item));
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
    for (self.count, 0..) |c, i| {
        const used = i < self.len;
        if (used and (c == 0 or c > catalog.table.get(self.item[i]).stack)) return false;
        if (!used and c != 0) return false;
    }
    for (self.left, 0..) |slot, k| if (slot) |it| {
        if (!self.has(it)) return false;
        if (std.mem.indexOfScalar(?items.Id, self.left[k + 1 ..], it) != null) return false;
    };
    return true;
}

pub fn has(self: *const Inventory, item: items.Id) bool {
    if (catalog.table.get(item).kind == .key) return self.keys.contains(item);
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
    if (catalog.table.get(item).hand != .left or !self.has(item)) return;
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

// the right hand's class at place `from` moves to place `to`, the ones between close up
pub fn move_right(self: *Inventory, from: u8, to: u8) void {
    const order = self.right.order[0..self.right.len];
    const w = order[from];
    if (from < to) {
        std.mem.copyForwards(combat.Weapon, order[from..to], order[from + 1 .. to + 1]);
    } else {
        std.mem.copyBackwards(combat.Weapon, order[to + 1 .. from + 1], order[to..from]);
    }
    order[to] = w;
}

pub fn slotted(self: *const Inventory, item: items.Id) bool {
    return std.mem.indexOfScalar(?items.Id, &self.left, item) != null;
}

// the light of the held item, if it gives one
pub fn light(self: *const Inventory) ?catalog.Light {
    const it = self.held() orelse return null;
    return catalog.table.get(it).light;
}

// the ring in the active quickslot
pub fn ring(self: *const Inventory) ?catalog.Ring {
    const it = self.held() orelse return null;
    return catalog.table.get(it).ring;
}

// what the right hand cycles: the blades and every owned scroll
pub fn arms(self: *const Inventory) combat.Arms {
    return self.right.arms();
}

pub const quickslots = 3;

pub const bag_slots = 19;
// one grid place per left key item and per food stack (a left hand consumable is a food stack
// too), so taking any left item out of the hand always finds room; the kept left items come
// first, the food stacks after them
pub const kept_n = blk: {
    var n: comptime_int = 0;
    for (std.enums.values(items.Id)) |it| {
        const about = catalog.table.get(it);
        n += @intFromBool(about.hand == .left and about.kind == .key);
    }
    break :blk n;
};
pub const grid_n = kept_n + bag_slots;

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

test "the right order: scrolls join at the end once; a move closes the gap it leaves" {
    const t = std.testing;
    var inv: Inventory = .{};
    _ = inv.add(.fire_scroll, 1);
    _ = inv.add(.thunder_scroll, 1);
    _ = inv.add(.fire_scroll, 1);
    const W = combat.Weapon;
    const found = [_]W{
        .hedgecutter, .bridgebreaker, .wren, .moon, .fallow, .dreck, .fire, .thunder,
    };
    try t.expectEqualSlices(W, &found, inv.right.owned());
    inv.move_right(7, 1);
    const moved = [_]W{
        .hedgecutter, .thunder, .bridgebreaker, .wren, .moon, .fallow, .dreck, .fire,
    };
    try t.expectEqualSlices(W, &moved, inv.right.owned());
    inv.move_right(0, 7);
    const hedgecutter_last = [_]W{
        .thunder, .bridgebreaker, .wren, .moon, .fallow, .dreck, .fire, .hedgecutter,
    };
    try t.expectEqualSlices(W, &hedgecutter_last, inv.right.owned());
    inv.move_right(2, 2);
    try t.expectEqualSlices(W, &hedgecutter_last, inv.right.owned());
    try t.expectEqual(W.bridgebreaker, inv.right.next(.thunder));
}

test "the right hand: blades always, scrolls once found" {
    const t = std.testing;
    var inv: Inventory = .{};
    try t.expect(inv.arms().eql(combat.blade_arms));
    _ = inv.add(.fire_scroll, 1);
    try t.expect(inv.arms().contains(.fire) and !inv.arms().contains(.thunder));
    try t.expect(!inv.slotted(.fire_scroll));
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
            const stack = catalog.table.get(item).stack;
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
