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
    // consumables: slot i holds count[i] of item[i], slots 0..len are used
    item: [bag_slots]Item = undefined,
    count: [bag_slots]u8 = @splat(0),
    len: u8 = 0,

    // all or nothing: false (and no change) when the bag has no room for all n
    pub fn add(self: *Inventory, it: Item, n: u8) bool {
        const i = info.get(it);
        if (i.kind == .key) {
            self.keys.insert(it);
            if (self.held == null) self.held = it;
            return true;
        }
        var room: usize = (bag_slots - @as(usize, self.len)) * i.stack;
        for (self.item[0..self.len], self.count[0..self.len]) |s, c| {
            if (s == it) room += i.stack - c;
        }
        if (room < n) return false;
        var left = n;
        for (self.item[0..self.len], self.count[0..self.len]) |s, *c| {
            if (s != it or c.* == i.stack) continue;
            const put = @min(left, i.stack - c.*);
            c.* += put;
            left -= put;
        }
        while (left > 0) {
            if (self.len == bag_slots) return false;
            const put = @min(left, i.stack);
            self.item[self.len] = it;
            self.count[self.len] = put;
            self.len += 1;
            left -= put;
        }
        return true;
    }

    // takes one consumable from the last stack holding it, false when there is none
    pub fn take(self: *Inventory, it: Item) bool {
        var i: usize = self.len;
        while (i > 0) {
            i -= 1;
            if (self.item[i] != it) continue;
            self.count[i] -= 1;
            if (self.count[i] == 0) {
                for (i..self.len - 1) |j| {
                    self.item[j] = self.item[j + 1];
                    self.count[j] = self.count[j + 1];
                }
                self.len -= 1;
            }
            return true;
        }
        return false;
    }

    // how many of an item: a key item 1 when owned, a consumable over all its stacks
    pub fn count_of(self: *const Inventory, it: Item) u8 {
        if (info.get(it).kind == .key) return @intFromBool(self.keys.contains(it));
        var n: u8 = 0;
        for (self.item[0..self.len], self.count[0..self.len]) |s, c| n += if (s == it) c else 0;
        return n;
    }

    pub fn has(self: *const Inventory, it: Item) bool {
        if (info.get(it).kind == .key) return self.keys.contains(it);
        return std.mem.indexOfScalar(Item, self.item[0..self.len], it) != null;
    }

    // the next owned key item in hand, after the last one empty hands
    pub fn cycle_held(self: *Inventory) void {
        const start: usize = if (self.held) |h| @backingInt(h) + 1 else 0;
        for (start..std.enums.values(Item).len) |i| {
            const it: Item = @fromBackingInt(@intCast(i));
            if (self.keys.contains(it)) {
                self.held = it;
                return;
            }
        }
        self.held = null;
    }

    // the light of the held item, if it gives one
    pub fn light(self: *const Inventory) ?Light {
        const h = self.held orelse return null;
        return info.get(h).light;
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
