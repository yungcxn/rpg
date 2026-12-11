//! items: one enum, a comptime table of what each is, the inventory and the left quickslots

const std = @import("std");
const art = @import("../art/art.zig");
const combat = @import("../fight/combat.zig");
const nodes = @import("tree/nodes.zig");
const FormId = @import("Player/Form.zig").FormId;

pub const Item = @import("item_kind.zig").Item;

pub const Kind = enum { key, consumable };

// where a key item is used: the left hand's quickslots (lantern, rings), the right hand's
// cycle (scrolls beside the blades), or neither
pub const Hand = enum { none, left, right };

// a ring worn in the active left quickslot: the tree branch it opens and the form it allows
// (none: the form does not exist in play yet, the morph key says so)
pub const Ring = struct { strain: nodes.Form, form: ?FormId };

pub const Light = struct { radius: f32, color: u32 };

// what a consumable held in a left quickslot does when used (Game/world/Uses.zig)
pub const Effect = enum { none, flare, mend, bait };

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
    hand: Hand = .none,
    ring: ?Ring = null,
    // the weapon class a scroll is in the right hand
    scroll: ?combat.Weapon = null,
    effect: Effect = .none,
};

pub const info = std.enums.EnumArray(Item, Info).init(.{
    .lantern = .{
        .name = "Lantern",
        .about = "Lights the dark.",
        .icon = art.items.lantern,
        .kind = .key,
        .light = .{ .radius = 72, .color = 0xffb060 },
        .hand = .left,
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
    .moon_ring = ring("Moon-ring", "Worn: change into the wolf.", art.items.moon_ring, .{
        .strain = .wolf,
        .form = .wolf,
    }),
    .plated_ring = ring("Plated-ring", "Worn: change into the cyborg.", art.items.plated_ring, .{
        .strain = .cyborg,
        .form = .cyborg,
    }),
    .blood_ring = ring("Blood-ring", "Worn: change into the vampire.", art.items.blood_ring, .{
        .strain = .vampire,
        .form = .vampire,
    }),
    .animal_ring = ring("Animal-ring", "Worn: change into the leopard.", art.items.animal_ring, .{
        .strain = .leopard,
        .form = .leopard,
    }),
    .thunder_scroll = scroll(
        "A Billion Volt",
        "In hand: forked bolts; hold heavy, a strike.",
        .thunder,
    ),
    .fire_scroll = scroll("Back To Ashes", "In hand: fire bursts; hold heavy, a bomb.", .fire),
    .scare_em = held("Scare 'em", "A flare: lights a spot, scares the night off.", .flare),
    .slowheal = held("Slowheal", "Heals three hearts, slowly.", .mend),
    .ragebait = held("Ragebait", "Machines nearby swing at it.", .bait),
});

// a consumable used from the left hand: it sits in a quickslot, E uses one
fn held(name: []const u8, about: []const u8, e: Effect) Info {
    const icon = switch (e) {
        .flare => art.items.scare_em,
        .mend => art.items.slowheal,
        .bait => art.items.ragebait,
        .none => unreachable,
    };
    return .{
        .name = name,
        .about = about,
        .icon = icon,
        .kind = .consumable,
        .stack = 9,
        .hand = .left,
        .effect = e,
    };
}

fn ring(name: []const u8, about: []const u8, icon: u32, r: Ring) Info {
    return .{ .name = name, .about = about, .icon = icon, .kind = .key, .hand = .left, .ring = r };
}

fn scroll(name: []const u8, about: []const u8, w: combat.Weapon) Info {
    const icon = if (w == .thunder) art.items.thunder_scroll else art.items.fire_scroll;
    return .{
        .name = name,
        .about = about,
        .icon = icon,
        .kind = .key,
        .hand = .right,
        .scroll = w,
    };
}

pub const quickslots = 3;

// the ring item of a tree strain
/// the ring of each strain, from the items' table (every strain has one: the build fails
/// otherwise)
pub fn ring_of(strain: nodes.Form) Item {
    return rings.get(strain);
}

const rings = blk: {
    var t: std.EnumArray(nodes.Form, Item) = .initUndefined();
    var seen: std.EnumSet(nodes.Form) = .empty;
    for (std.enums.values(Item)) |it| if (info.get(it).ring) |r| {
        t.set(r.strain, it);
        seen.insert(r.strain);
    };
    if (seen.count() != std.enums.values(nodes.Form).len) @compileError("a strain without a ring");
    break :blk t;
};

/// the scroll item of a scroll weapon, null for every other weapon
pub fn scroll_of(w: combat.Weapon) ?Item {
    return scrolls.get(w);
}

const scrolls = blk: {
    var t: std.EnumArray(combat.Weapon, ?Item) = .initFill(null);
    for (std.enums.values(Item)) |it| if (info.get(it).scroll) |w| t.set(w, it);
    break :blk t;
};

comptime {
    for (std.enums.values(Item)) |it| {
        const i = info.get(it);
        if ((i.ring != null or i.scroll != null) and i.kind != .key)
            @compileError(@tagName(it) ++ ": a ring or scroll is a key item");
        if (i.ring != null and i.hand != .left) @compileError(@tagName(it) ++ ": a ring not left");
        if (i.scroll) |w| if (!combat.is_scroll(w) or i.hand != .right)
            @compileError(@tagName(it) ++ ": a scroll that is no scroll class");
        if ((i.effect != .none) != (i.kind == .consumable and i.hand == .left))
            @compileError(@tagName(it) ++ ": a left hand consumable needs its effect");
    }
}

pub const bag_slots = 19;
// one grid place per left key item and per food stack (a left hand consumable is a food stack
// too), so taking any left item out of the hand always finds room; the kept left items come
// first, the food stacks after them
pub const kept_n = blk: {
    var n: comptime_int = 0;
    for (std.enums.values(Item)) |it| {
        const about = info.get(it);
        n += @intFromBool(about.hand == .left and about.kind == .key);
    }
    break :blk n;
};
pub const grid_n = kept_n + bag_slots;

pub const no_place = 255;

pub const Inventory = struct {
    keys: std.EnumSet(Item) = .empty,
    // the left hand: three quickslots of lantern and rings, the active one is in hand
    left: [quickslots]?Item = @splat(null),
    left_at: u8 = 0,
    // the item grid place a left item outside the quickslots was set down at (the bag reads
    // it; no_place: the first free place)
    shelf: std.EnumArray(Item, u8) = .initFill(no_place),
    // the right hand: the blades and every owned scroll in the order the bag set
    right: combat.Cycle = .{},
    // consumables: slot s holds count[s] of item[s], slots 0..len are used
    item: [bag_slots]Item = undefined,
    count: [bag_slots]u8 = @splat(0),
    len: u8 = 0,

    /// a left item kept in the bag grid (owned, outside the quickslots)
    fn kept(self: *const Inventory, it: Item) bool {
        return info.get(it).hand == .left and self.keys.contains(it) and !self.slotted(it);
    }

    /// the kept left items at their grid places: where the bag set each down, the others in the
    /// first free places in item order
    pub fn grid(self: *const Inventory) [grid_n]?Item {
        var out: [grid_n]?Item = @splat(null);
        for (std.enums.values(Item)) |it| {
            const g = self.shelf.get(it);
            if (self.kept(it) and g < grid_n and out[g] == null) out[g] = it;
        }
        for (std.enums.values(Item)) |it| {
            if (!self.kept(it) or std.mem.indexOfScalar(?Item, &out, it) != null) continue;
            out[std.mem.indexOfScalar(?Item, &out, null).?] = it;
        }
        return out;
    }

    /// the kept left item at grid place g
    pub fn kept_at(self: *const Inventory, g: u8) ?Item {
        return self.grid()[g];
    }

    /// the bag sets a left item down at grid place g (no_place: the first free place)
    pub fn set_place(self: *Inventory, it: Item, g: u8) void {
        self.shelf.set(it, g);
    }

    // all or nothing: false (and no change) when the bag has no room for all of amount
    pub fn add(self: *Inventory, item: Item, amount: u8) bool {
        const about = info.get(item);
        if (about.kind == .key) {
            const new = !self.keys.contains(item);
            self.keys.insert(item);
            if (new and about.hand == .left) {
                const free = std.mem.indexOfScalar(?Item, &self.left, null);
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
            const free = std.mem.indexOfScalar(?Item, &self.left, null);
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
    pub fn take(self: *Inventory, item: Item) bool {
        if (!self.take_one(item)) return false;
        if (!self.has(item)) {
            if (std.mem.indexOfScalar(?Item, &self.left, item)) |k| self.left[k] = null;
        }
        return true;
    }

    fn take_one(self: *Inventory, item: Item) bool {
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

    // the item in the active left quickslot
    pub fn held(self: *const Inventory) ?Item {
        return self.left[self.left_at];
    }

    // the next left quickslot becomes the active one (an empty one: empty hands)
    pub fn cycle_held(self: *Inventory) void {
        self.left_at = (self.left_at + 1) % quickslots;
    }

    // an owned left item into quickslot k: out of the slot it was in, k's old item back to
    // the bag
    pub fn put_left_at(self: *Inventory, item: Item, k: u8) void {
        if (info.get(item).hand != .left or !self.has(item)) return;
        if (std.mem.indexOfScalar(?Item, &self.left, item)) |was| self.left[was] = null;
        self.left[k] = item;
    }

    pub fn put_left(self: *Inventory, item: Item) void {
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

    pub fn slotted(self: *const Inventory, item: Item) bool {
        return std.mem.indexOfScalar(?Item, &self.left, item) != null;
    }

    // the light of the held item, if it gives one
    pub fn light(self: *const Inventory) ?Light {
        const it = self.held() orelse return null;
        return info.get(it).light;
    }

    // the ring in the active quickslot
    pub fn ring(self: *const Inventory) ?Ring {
        const it = self.held() orelse return null;
        return info.get(it).ring;
    }

    // what the right hand cycles: the blades and every owned scroll
    pub fn arms(self: *const Inventory) combat.Arms {
        return self.right.arms();
    }
};

test "left items: owned once, into the first free quickslot; cycling walks the three" {
    const t = std.testing;
    var inv: Inventory = .{};
    try t.expect(!inv.has(.lantern));
    try t.expect(inv.add(.lantern, 1));
    try t.expect(inv.has(.lantern) and inv.held() == .lantern);
    try t.expect(inv.light() != null and inv.ring() == null);
    try t.expect(inv.add(.moon_ring, 1) and inv.add(.moon_ring, 1));
    try t.expectEqual([3]?Item{ .lantern, .moon_ring, null }, inv.left);
    inv.cycle_held();
    try t.expectEqual(@as(?Item, .moon_ring), inv.held());
    try t.expect(inv.light() == null and inv.ring().?.form == .wolf);
    inv.cycle_held();
    try t.expectEqual(@as(?Item, null), inv.held());
    inv.cycle_held();
    try t.expectEqual(@as(?Item, .lantern), inv.held());
}

test "a fourth left item waits in the bag; put_left_at sets a slot, its old item out" {
    const t = std.testing;
    var inv: Inventory = .{};
    for ([_]Item{ .moon_ring, .lantern, .plated_ring, .blood_ring }) |it| _ = inv.add(it, 1);
    try t.expect(!inv.slotted(.blood_ring) and inv.has(.blood_ring));
    inv.put_left_at(.blood_ring, 2);
    try t.expectEqual([3]?Item{ .moon_ring, .lantern, .blood_ring }, inv.left);
    try t.expect(!inv.slotted(.plated_ring));
    inv.put_left_at(.blood_ring, 0);
    try t.expectEqual([3]?Item{ .blood_ring, .lantern, null }, inv.left);
    inv.unslot(1);
    try t.expectEqual([3]?Item{ .blood_ring, null, null }, inv.left);
    inv.put_left_at(.apple, 1);
    inv.put_left_at(.thunder_scroll, 1);
    try t.expectEqual([3]?Item{ .blood_ring, null, null }, inv.left);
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
    for ([_]Item{ .lantern, .moon_ring }) |it| _ = inv.add(it, 1);
    try t.expect(inv.add(.ragebait, 0) and !inv.slotted(.ragebait));
    try t.expect(inv.add(.scare_em, 2) and inv.add(.apple, 1));
    try t.expectEqual([3]?Item{ .lantern, .moon_ring, .scare_em }, inv.left);
    try t.expect(inv.add(.slowheal, 1) and !inv.slotted(.slowheal));
    inv.put_left_at(.slowheal, 0);
    try t.expectEqual([3]?Item{ .slowheal, .moon_ring, .scare_em }, inv.left);
    inv.cycle_held();
    inv.cycle_held();
    try t.expectEqual(@as(?Item, .scare_em), inv.held());
    try t.expectEqual(@as(u8, 2), inv.count_of(.scare_em));
    try t.expect(inv.take(.scare_em) and inv.slotted(.scare_em));
    try t.expect(inv.take(.scare_em) and !inv.slotted(.scare_em));
    try t.expectEqual(@as(?Item, null), inv.held());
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
