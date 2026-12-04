// items: one enum, a comptime table of what each item is, and the inventory. key items
// (unique, held in hand) live in a bitset, consumables in a small fixed bag of stacks.
const std = @import("std");
const art = @import("art.zig");

pub const Item = enum(u8) {
    lantern,
    apple,
    soda,
};

pub const Kind = enum { key, consumable };

pub const Light = struct { radius: f32, color: u32 };

pub const Info = struct {
    name: []const u8,
    // the bag's item line after the name
    about: []const u8,
    icon: u32,
    kind: Kind,
    // most of one consumable a bag slot holds
    stack: u8 = 1,
    // light it gives while held
    light: ?Light = null,
    // half hearts it gives back when eaten (consumables)
    heals: u8 = 0,
};

pub const info = std.enums.EnumArray(Item, Info).init(.{
    .lantern = .{
        .name = "Lantern",
        .about = "Lights the dark.",
        .icon = art.items.lantern,
        .kind = .key,
        .light = .{ .radius = 72, .color = 0xffb060 },
    },
    .apple = .{
        .name = "Apple",
        .about = "Heals a heart.",
        .icon = art.items.apple,
        .kind = .consumable,
        .stack = 9,
        .heals = 2,
    },
    // from the old vending machine, still fizzy
    .soda = .{
        .name = "Soda",
        .about = "Heals half a heart.",
        .icon = art.items.soda,
        .kind = .consumable,
        .stack = 9,
        .heals = 1,
    },
});

pub const bag_slots = 8;

pub const Inventory = struct {
    keys: std.EnumSet(Item) = .empty,
    held: ?Item = null,
    // consumables: slot s holds count[s] of item[s], slots 0..len are used
    item: [bag_slots]Item = undefined,
    count: [bag_slots]u8 = @splat(0),
    len: u8 = 0,

    // all or nothing: false (and no change) when the bag has no room for all of amount
    pub fn add(self: *Inventory, item: Item, amount: u8) bool {
        const about = info.get(item);
        if (about.kind == .key) {
            self.keys.insert(item);
            if (self.held == null) self.held = item;
            return true;
        }

        var room: usize = (bag_slots - @as(usize, self.len)) * about.stack;
        for (self.item[0..self.len], self.count[0..self.len]) |slot_item, slot_count| {
            if (slot_item == item) room += about.stack - slot_count;
        }
        if (room < amount) return false;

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

    // takes one consumable from the last stack holding it, false when there is none
    pub fn take(self: *Inventory, item: Item) bool {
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
            }
            return true;
        }
        return false;
    }

    // how many of an item: a key item 1 when owned, a consumable over all its stacks
    pub fn count_of(self: *const Inventory, item: Item) u8 {
        if (info.get(item).kind == .key) return @intFromBool(self.keys.contains(item));
        var total: u8 = 0;
        for (self.item[0..self.len], self.count[0..self.len]) |slot_item, slot_count| {
            total += if (slot_item == item) slot_count else 0;
        }
        return total;
    }

    pub fn has(self: *const Inventory, item: Item) bool {
        if (info.get(item).kind == .key) return self.keys.contains(item);
        return std.mem.indexOfScalar(Item, self.item[0..self.len], item) != null;
    }

    // the next owned key item in hand, after the last one empty hands
    pub fn cycle_held(self: *Inventory) void {
        const start: usize = if (self.held) |held| @backingInt(held) + 1 else 0;
        for (start..std.enums.values(Item).len) |index| {
            const item: Item = @fromBackingInt(@intCast(index));
            if (self.keys.contains(item)) {
                self.held = item;
                return;
            }
        }
        self.held = null;
    }

    // the light of the held item, if it gives one
    pub fn light(self: *const Inventory) ?Light {
        const held = self.held orelse return null;
        return info.get(held).light;
    }
};

test "key items: owned once, the first one goes in hand, Q cycles to empty hands" {
    const t = std.testing;
    var inv: Inventory = .{};
    try t.expect(!inv.has(.lantern));
    try t.expect(inv.add(.lantern, 1));
    try t.expect(inv.has(.lantern) and inv.held == .lantern);
    try t.expect(inv.light() != null);
    inv.cycle_held();
    try t.expectEqual(@as(?Item, null), inv.held);
    try t.expect(inv.light() == null);
    inv.cycle_held();
    try t.expectEqual(@as(?Item, .lantern), inv.held);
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
    try t.expect(inv.has(.apple) and inv.held == null);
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
