//! the bag's places (the hands row over one item grid), the cursor, lift and drop

const std = @import("std");
const catalog = @import("../items/catalog.zig");
const combat = @import("../fight/combat.zig");
const Inventory = @import("../player/Inventory.zig");
const items = @import("../items.zig");
const engine = @import("engine");

const Bag = @This();

pub const first_grid = Inventory.quickslots + combat.right_slots;
pub const cols = 10;
pub const grid_rows = Inventory.grid_n / cols;
pub const places = first_grid + Inventory.grid_n;
comptime {
    if (grid_rows * cols != Inventory.grid_n) @compileError(
        "the item grid is not a full rectangle",
    );
}

// where each slot sits from the window's inner corner; up and down between the hands row
// and the grid go to the nearest slot by x
pub const pitch = 18;
pub const slot_px = 16;
pub const grid_w = (cols - 1) * pitch + slot_px;
pub const line_x = grid_w + 10;
pub const line_w = 98;
pub const inner_w = line_x + line_w;
pub const hands_y = 11;
pub const grid_y = 40;
pub const right_x = inner_w - (combat.right_slots - 1) * pitch - slot_px;

pub const Row = enum { left, right, grid };
pub const Event = enum { none, moved, lifted, dropped, put_back, refused, use, close };

at: u8 = first_grid,
// the place the carried thing came from; it stays there in the inventory until the drop
lift: ?u8 = null,

pub fn row_of(p: u8) Row {
    if (p < Inventory.quickslots) return .left;
    return if (p < first_grid) .right else .grid;
}

pub fn index_in_row(p: u8) u8 {
    const start: u8 = switch (row_of(p)) {
        .left => 0,
        .right => Inventory.quickslots,
        .grid => first_grid,
    };
    return p - start;
}

pub fn px_of(p: u8) [2]i16 {
    const k: i16 = index_in_row(p);
    return switch (row_of(p)) {
        .left => .{ k * pitch, hands_y },
        .right => .{ right_x + k * pitch, hands_y },
        .grid => .{ @rem(k, cols) * pitch, grid_y + @divTrunc(k, cols) * pitch },
    };
}

// the food stack shown at a place, its index in the inventory: food fills the grid places
// the kept items leave free, in order
pub fn food_index(inv: *const Inventory, p: u8) ?u8 {
    if (row_of(p) != .grid) return null;
    const g = index_in_row(p);
    const kept = inv.grid();
    if (kept[g] != null) return null;
    var before: u8 = 0;
    for (kept[0..g]) |th| before += @intFromBool(th == null);
    return if (before < inv.len) before else null;
}

pub fn thing_at(inv: *const Inventory, p: u8) ?Inventory.Thing {
    const k = index_in_row(p);
    return switch (row_of(p)) {
        .left => if (inv.left[k]) |it| .{ .item = it } else null,
        .right => if (inv.right.slots[k]) |w| .{ .weapon = w } else null,
        .grid => inv.kept_at(k) orelse
            if (food_index(inv, p)) |f| .{ .item = inv.item[f] } else null,
    };
}

// the cursor on opening: the first grid place holding something, else the first one
pub fn opened(inv: *const Inventory) Bag {
    for (first_grid..places) |p| {
        if (thing_at(inv, @intCast(p)) != null) return .{ .at = @intCast(p) };
    }
    return .{};
}

pub fn nav(self: *Bag, dir: [2]i8) Event {
    const to = step_y(step_x(self.at, dir[0]), dir[1]);
    if (to == self.at) return .none;
    self.at = to;
    return .moved;
}

// the hands row is one line, the left slots then the right ones; each grid row clamps
fn step_x(p: u8, dx: i8) u8 {
    if (dx == 0) return p;
    const first: i16, const len: i16 = switch (row_of(p)) {
        .left, .right => .{ 0, first_grid },
        .grid => .{ p - (p - first_grid) % cols, cols },
    };
    return @intCast(std.math.clamp(@as(i16, p) + dx, first, first + len - 1));
}

fn step_y(p: u8, dy: i8) u8 {
    if (dy == 0) return p;
    const x = px_of(p)[0];
    switch (row_of(p)) {
        .left, .right => return if (dy > 0) nearest(first_grid, cols, x) else p,
        .grid => {
            const g = p - first_grid;
            const row: i16 = g / cols;
            if (dy < 0 and row == 0) return nearest(0, first_grid, x);
            const next: u8 = @intCast(std.math.clamp(row + dy, 0, grid_rows - 1));
            return first_grid + next * cols + g % cols;
        },
    }
}

fn nearest(from: u8, count: u8, x: i16) u8 {
    var best = from;
    for (from..from + count) |p| {
        const d = @abs(px_of(@intCast(p))[0] - x);
        if (d < @abs(px_of(best)[0] - x)) best = @intCast(p);
    }
    return best;
}

// food at a place the game eats on E; a left hand consumable is lifted like a kept item
fn eaten_at(inv: *const Inventory, p: u8) bool {
    const f = food_index(inv, p) orelse return false;
    return catalog.table.get(inv.item[f]).hand != .left;
}

// E / cross: lift what is under the cursor, or set the carried thing down here; food is
// used instead (the game eats it)
pub fn press(self: *Bag, inv: *Inventory) Event {
    const from = self.lift orelse {
        if (eaten_at(inv, self.at)) return .use;
        if (thing_at(inv, self.at) == null) return .none;
        self.lift = self.at;
        return .lifted;
    };
    const carried = thing_at(inv, from) orelse return self.back();
    var after = inv.*;
    const to = index_in_row(self.at);
    switch (row_of(self.at)) {
        .left => {
            const it = switch (carried) {
                .item => |it| it,
                .weapon => return .refused,
            };
            const out = inv.left[to];
            after.put_left_at(it, to);
            if (out) |other| if (row_of(from) == .grid) {
                after.set_place(.{ .item = other }, index_in_row(from));
            };
        },
        .right => {
            const w = switch (carried) {
                .weapon => |w| w,
                .item => return .refused,
            };
            const out = inv.right.slots[to];
            after.put_right_at(w, to);
            if (out) |other| if (row_of(from) == .grid) {
                after.set_place(.{ .weapon = other }, index_in_row(from));
            };
        },
        // a stack stays where the food goes; set down in the grid a thing leaves its hand (the
        // right hand keeps its last class)
        .grid => switch (carried) {
            .item => |it| if (catalog.table.get(it).kind == .consumable) {
                const slot = std.mem.indexOfScalar(?items.Id, &inv.left, it);
                if (slot) |k| after.unslot(@intCast(k));
            } else {
                if (row_of(from) == .left) after.unslot(index_in_row(from));
                set_down(&after, inv, carried, from, to);
            },
            .weapon => {
                if (row_of(from) == .right) {
                    if (inv.right.filled() == 1) return .refused;
                    after.unslot_right(index_in_row(from));
                }
                set_down(&after, inv, carried, from, to);
            },
        },
    }
    inv.* = after;
    self.lift = null;
    return .dropped;
}

// a kept thing set down at grid place `to`: what was kept there takes the carried thing's old
// grid place, or the first free one when it came out of a hand
fn set_down(
    after: *Inventory,
    before: *const Inventory,
    carried: Inventory.Thing,
    from: u8,
    to: u8,
) void {
    const there = before.kept_at(to);
    after.set_place(carried, to);
    const back_to = if (row_of(from) == .grid) index_in_row(from) else Inventory.no_place;
    if (there) |other| after.set_place(other, back_to);
}

// Esc / circle: the carried thing back where it was, else the bag closes
pub fn back(self: *Bag) Event {
    if (self.lift == null) return .close;
    self.lift = null;
    return .put_back;
}

const Walk = struct {
    const Input = union(enum) { nav: [2]i8, press, back };
    const inputs = [_]Input{
        .{ .nav = .{ -1, 0 } }, .{ .nav = .{ 1, 0 } }, .{ .nav = .{ 0, -1 } },
        .{ .nav = .{ 0, 1 } },  .{ .nav = .{ 1, 1 } }, .press,
        .back,
    };
    const State = struct { inv: Inventory, bag: Bag };
    const Part = enum { left, right };
    const no_lift = 63;

    // each walk keys on its own hand's slots and the cursor (the grid places are left out);
    // the food never changes in the bag (eating is the game's)
    fn key(s: State, part: Part) u64 {
        var k: u64 = s.bag.at;
        k = k << 6 | (if (s.bag.lift) |l| @as(u64, l) else no_lift);
        switch (part) {
            .left => for (s.inv.left) |slot| {
                k = k << 5 | (if (slot) |it| @as(u64, @backingInt(it)) + 1 else 0);
            },
            .right => for (s.inv.right.slots) |slot| {
                k = k << 5 | (if (slot) |w| @as(u64, @backingInt(w)) + 1 else 0);
            },
        }
        return k;
    }

    // every owned left key item once outside the right row, every food stack once with its
    // own item, a left hand consumable in at most one quickslot and only while owned, every
    // owned right class once in the right row
    fn shown_once(inv: *const Inventory) !void {
        const t = std.testing;
        for (inv.left, 0..) |slot, k| if (slot) |it| {
            try t.expect(inv.has(it));
            try t.expect(std.mem.indexOfScalar(?items.Id, inv.left[k + 1 ..], it) == null);
        };
        for (std.enums.values(items.Id)) |it| {
            const about = catalog.table.get(it);
            if (about.hand != .left or about.kind != .key) continue;
            var n: usize = 0;
            for (0..places) |p| {
                if (row_of(@intCast(p)) == .right) continue;
                const th = thing_at(inv, @intCast(p)) orelse continue;
                n += @intFromBool(th == .item and th.item == it);
            }
            try t.expectEqual(@as(usize, @intFromBool(inv.keys.contains(it))), n);
        }
        var stacks: [Inventory.bag_slots]u8 = @splat(0);
        for (first_grid..places) |p| if (food_index(inv, @intCast(p))) |f| {
            stacks[f] += 1;
            try t.expectEqual(inv.item[f], thing_at(inv, @intCast(p)).?.item);
        };
        for (stacks, 0..) |n, f| try t.expectEqual(@as(u8, @intFromBool(f < inv.len)), n);
        // every owned class once, in the right hand or the grid; the right hand never empty
        try t.expect(inv.right.filled() > 0);
        for (std.enums.values(combat.Weapon)[0..combat.in_hand]) |w| {
            var n: usize = 0;
            for (0..places) |p| {
                if (row_of(@intCast(p)) == .left) continue;
                const th = thing_at(inv, @intCast(p)) orelse continue;
                n += @intFromBool(th == .weapon and th.weapon == w);
            }
            try t.expectEqual(@as(usize, @intFromBool(inv.owned.contains(w))), n);
        }
    }

    fn check(from: State, in: Input, ev: Event, to: State) !void {
        const t = std.testing;
        try shown_once(&to.inv);
        try t.expect(from.inv.keys.eql(to.inv.keys) and from.inv.owned.eql(to.inv.owned));
        try t.expect(to.bag.at < places);
        if (to.bag.lift) |l| {
            try t.expect(!eaten_at(&to.inv, l) and thing_at(&to.inv, l) != null);
        }
        const same = std.meta.eql(from.inv, to.inv);
        if (in == .press) if (from.bag.lift) |l| {
            const last = row_of(l) == .right and from.inv.right.filled() == 1;
            const fits = switch (thing_at(&from.inv, l).?) {
                .item => row_of(from.bag.at) != .right,
                .weapon => switch (row_of(from.bag.at)) {
                    .left => false,
                    .right => true,
                    .grid => !last,
                },
            };
            try t.expectEqual(fits, ev == .dropped);
        } else {
            const food = eaten_at(&from.inv, from.bag.at);
            try t.expectEqual(food, ev == .use);
        };
        switch (ev) {
            .dropped => {
                const carried = thing_at(&from.inv, from.bag.lift.?).?;
                const k = index_in_row(to.bag.at);
                switch (row_of(to.bag.at)) {
                    .left => try t.expectEqual(carried.item, to.inv.left[k].?),
                    .grid => switch (carried) {
                        .item => |it| try t.expect(!to.inv.slotted(it)),
                        .weapon => |w| try t.expect(!to.inv.right.holds(w)),
                    },
                    .right => try t.expectEqual(carried.weapon, to.inv.right.slots[k].?),
                }
                try t.expect(to.bag.lift == null);
            },
            .put_back => try t.expect(same and from.bag.lift != null and to.bag.lift == null),
            .close => try t.expect(same and from.bag.lift == null and in == .back),
            else => try t.expect(same),
        }
        if (in == .back) try t.expect(to.bag.lift == null);
    }

    const Seen = struct { states: usize, lefts: usize, rights: usize, eaten: usize };

    fn run(start: Inventory, part: Part) !Seen {
        const gpa = std.testing.allocator;
        var seen: std.AutoHashMapUnmanaged(u64, void) = .empty;
        defer seen.deinit(gpa);
        var lefts: std.AutoHashMapUnmanaged([Inventory.quickslots]?items.Id, void) = .empty;
        defer lefts.deinit(gpa);
        var rights: std.AutoHashMapUnmanaged([combat.right_slots]?combat.Weapon, void) = .empty;
        defer rights.deinit(gpa);
        var eaten: std.AutoHashMapUnmanaged(u8, void) = .empty;
        defer eaten.deinit(gpa);
        var todo: std.ArrayList(State) = .empty;
        defer todo.deinit(gpa);
        const first: State = .{ .inv = start, .bag = opened(&start) };
        try seen.put(gpa, key(first, part), {});
        try todo.append(gpa, first);
        while (todo.pop()) |s| {
            try lefts.put(gpa, s.inv.left, {});
            try rights.put(gpa, s.inv.right.slots, {});
            for (inputs) |in| {
                var to = s;
                const ev = switch (in) {
                    .nav => |d| to.bag.nav(d),
                    .press => to.bag.press(&to.inv),
                    .back => to.bag.back(),
                };
                try check(s, in, ev, to);
                if (ev == .use) try eaten.put(gpa, food_index(&to.inv, to.bag.at).?, {});
                const got = try seen.getOrPut(gpa, key(to, part));
                if (!got.found_existing) try todo.append(gpa, to);
            }
        }
        return .{
            .states = seen.count(),
            .lefts = lefts.count(),
            .rights = rights.count(),
            .eaten = eaten.count(),
        };
    }

    // the left items of `list` and `stacks` food stacks; only the two classes in hand owned
    fn owning(list: []const items.Id, stacks: u8) Inventory {
        var inv: Inventory = .{};
        inv.owned = .initMany(&.{ .hedgecutter, .moon });
        for (list) |it| _ = inv.add(it, 1);
        const foods = [_]items.Id{ .apple, .soda };
        for (0..stacks) |k| _ = inv.add(foods[k % foods.len], 9);
        return inv;
    }

    // right slot fillings of `owned` classes, each once at most, at least one filled
    fn legal_rights(owned: usize) usize {
        var n: usize = 0;
        for (1..combat.right_slots + 1) |filled| {
            if (filled > owned) continue;
            var ways: usize = 1;
            for (0..filled) |i| ways *= owned - i;
            var slots: usize = 1;
            for (0..filled) |i| slots *= combat.right_slots - i;
            for (1..filled + 1) |i| slots /= i;
            n += ways * slots;
        }
        return n;
    }

    // quickslot fillings with every owned left item once at most and the rest in the grid
    fn legal_lefts(owned: usize) usize {
        var n: usize = 0;
        for (0..Inventory.quickslots + 1) |filled| {
            if (filled > owned or owned - filled > Inventory.kept_n) continue;
            var ways: usize = 1;
            for (0..filled) |i| ways *= owned - i;
            var slots: usize = 1;
            for (0..filled) |i| slots *= Inventory.quickslots - i;
            for (1..filled + 1) |i| slots /= i;
            n += ways * slots;
        }
        return n;
    }
};

const all_left = [_]items.Id{ .lantern, .moon_ring, .plated_ring, .blood_ring, .animal_ring };

test "exhaustive: the bag: every lift and drop keeps each thing once, reaches every order" {
    try engine.exhaustive.optimized_only();
    const t = std.testing;
    const scrolls = [_]items.Id{ .thunder_scroll, .fire_scroll };
    for ([_]u8{ 0, 1, Inventory.bag_slots }) |stacks| for (0..all_left.len + 1) |owned| {
        const left = try Walk.run(Walk.owning(all_left[0..owned], stacks), .left);
        try t.expectEqual(Walk.legal_lefts(owned), left.lefts);
        try t.expectEqual(@as(usize, stacks), left.eaten);
    };
    // the walk owns the first 5 blades and the scrolls found (7 classes at most: 357 fillings),
    // each set down in hand or grid
    for (0..scrolls.len + 1) |owned| {
        var start = Walk.owning(&all_left, 1);
        start.owned = .initMany(combat.all_blades[0..5]);
        for (scrolls[0..owned]) |it| _ = start.add(it, 1);
        const right = try Walk.run(start, .right);
        try t.expectEqual(Walk.legal_rights(5 + owned), right.rights);
    }
}

// quickslot fillings of n distinct items, each in one slot at most (k key items fit the grid
// whenever k <= Inventory.kept_n, so no filling is cut)
fn fillings(n: usize) usize {
    var total: usize = 0;
    const most: usize = @min(n, Inventory.quickslots);
    for (0..most + 1) |filled| {
        var ways: usize = 1;
        for (0..filled) |i| ways *= n - i;
        var slots: usize = 1;
        for (0..filled) |i| slots *= Inventory.quickslots - i;
        for (1..filled + 1) |i| slots /= i;
        total += ways * slots;
    }
    return total;
}

test "exhaustive: the bag, left hand consumables: lifted into any slot, never eaten there" {
    try engine.exhaustive.optimized_only();
    const t = std.testing;
    const held = [_]items.Id{ .scare_em, .slowheal, .ragebait };
    // a consumable alone, then one beside a key item and another consumable (every pair of
    // kinds swaps); the walk grows with the fillings: 34 at three things, 229 at six
    const mixes = [_][2]usize{ .{ 0, 1 }, .{ 1, 2 } };
    for (mixes) |m| {
        const k = m[0];
        const c = m[1];
        var inv = Walk.owning(all_left[0..k], 1);
        for (held[0..c]) |it| try t.expect(inv.add(it, 3));
        const seen = try Walk.run(inv, .left);
        try t.expectEqual(fillings(k + c), seen.lefts);
        try t.expectEqual(@as(usize, 1), seen.eaten);
    }
}

test "the bag: lift a kept ring onto a filled slot, its ring goes back; Esc puts back" {
    const t = std.testing;
    var inv = Walk.owning(&.{ .lantern, .moon_ring, .plated_ring, .blood_ring }, 1);
    var bag = opened(&inv);
    try t.expectEqual(@as(u8, first_grid), bag.at);
    try t.expectEqual(Event.lifted, bag.press(&inv));
    try t.expectEqual(Event.moved, bag.nav(.{ 0, -1 }));
    try t.expectEqual(@as(u8, 0), bag.at);
    try t.expectEqual(Event.moved, bag.nav(.{ 1, 0 }));
    try t.expectEqual(Event.dropped, bag.press(&inv));
    try t.expectEqual([3]?items.Id{ .lantern, .blood_ring, .plated_ring }, inv.left);
    try t.expectEqual(Inventory.Thing{ .item = .moon_ring }, inv.kept_at(0).?);
    try t.expectEqual(Event.lifted, bag.press(&inv));
    try t.expectEqual(Event.put_back, bag.back());
    try t.expectEqual(Event.close, bag.back());
    try t.expectEqual([3]?items.Id{ .lantern, .blood_ring, .plated_ring }, inv.left);
}

test "the bag: every left item out of the hand at once, all five in the grid, food after" {
    const t = std.testing;
    var inv = Walk.owning(&all_left, Inventory.bag_slots);
    var bag: Bag = .{};
    for (0..Inventory.quickslots) |k| {
        bag.at = @intCast(k);
        try t.expectEqual(Event.lifted, bag.press(&inv));
        bag.at = first_grid + @as(u8, @intCast(k));
        try t.expectEqual(Event.dropped, bag.press(&inv));
    }
    try t.expectEqual([Inventory.quickslots]?items.Id{ null, null, null }, inv.left);
    for (0..Inventory.kept_n) |k| try t.expect(inv.kept_at(@intCast(k)) != null);
    const last_food = first_grid + Inventory.kept_n + Inventory.bag_slots - 1;
    try t.expectEqual(@as(?u8, 0), food_index(&inv, first_grid + Inventory.kept_n));
    try t.expectEqual(@as(?u8, Inventory.bag_slots - 1), food_index(&inv, last_food));
}

test "the bag: a left item set down in the grid stays at that place, food shifts" {
    const t = std.testing;
    var inv = Walk.owning(&.{ .lantern, .moon_ring, .plated_ring, .blood_ring }, 2);
    var bag: Bag = .{ .at = first_grid };
    try t.expectEqual(Event.lifted, bag.press(&inv));
    bag.at = first_grid + 11;
    try t.expectEqual(Event.dropped, bag.press(&inv));
    try t.expectEqual(@as(?Inventory.Thing, .{ .item = .blood_ring }), inv.kept_at(11));
    try t.expectEqual(@as(?Inventory.Thing, null), inv.kept_at(0));
    try t.expectEqual(@as(?u8, 0), food_index(&inv, first_grid));
    try t.expectEqual(@as(?u8, 1), food_index(&inv, first_grid + 1));
    try t.expectEqual(@as(?u8, null), food_index(&inv, first_grid + 11));
    bag.at = 0;
    try t.expectEqual(Event.lifted, bag.press(&inv));
    bag.at = first_grid + 11;
    try t.expectEqual(Event.dropped, bag.press(&inv));
    try t.expectEqual(@as(?Inventory.Thing, .{ .item = .lantern }), inv.kept_at(11));
    try t.expectEqual(@as(?Inventory.Thing, .{ .item = .blood_ring }), inv.kept_at(0));
    bag.at = first_grid;
    try t.expectEqual(Event.lifted, bag.press(&inv));
    bag.at = 1;
    try t.expectEqual(Event.dropped, bag.press(&inv));
    try t.expectEqual(@as(?Inventory.Thing, .{ .item = .moon_ring }), inv.kept_at(0));
    try t.expectEqual(@as(?items.Id, .blood_ring), inv.left[1]);
}

test "the bag: a ring refused on the right row, set down on food goes to the grid; E eats" {
    const t = std.testing;
    var inv = Walk.owning(&.{ .moon_ring, .thunder_scroll }, 2);
    var bag: Bag = .{ .at = 0 };
    try t.expectEqual(Event.lifted, bag.press(&inv));
    bag.at = Inventory.quickslots;
    try t.expectEqual(Event.refused, bag.press(&inv));
    bag.at = first_grid;
    try t.expectEqual(Event.dropped, bag.press(&inv));
    try t.expectEqual(@as(?Inventory.Thing, .{ .item = .moon_ring }), inv.kept_at(0));
    bag.at = first_grid + 1;
    try t.expectEqual(Event.use, bag.press(&inv));
    try t.expectEqual(@as(?u8, 0), food_index(&inv, bag.at));
    const W = combat.Weapon;
    try t.expectEqual([3]?W{ .hedgecutter, .moon, .thunder }, inv.right.slots);
    bag.at = first_grid - 1;
    try t.expectEqual(Event.lifted, bag.press(&inv));
    bag.at = 0;
    try t.expectEqual(Event.refused, bag.press(&inv));
    bag.at = Inventory.quickslots;
    try t.expectEqual(Event.dropped, bag.press(&inv));
    try t.expectEqual([3]?W{ .thunder, .moon, .hedgecutter }, inv.right.slots);
    for ([_]u8{ 2, 1 }) |k| {
        bag.at = Inventory.quickslots + k;
        try t.expectEqual(Event.lifted, bag.press(&inv));
        bag.at = first_grid + 4 + k;
        try t.expectEqual(Event.dropped, bag.press(&inv));
    }
    try t.expectEqual([3]?W{ .thunder, null, null }, inv.right.slots);
    try t.expectEqual(Inventory.Thing{ .weapon = .hedgecutter }, inv.kept_at(6).?);
    bag.at = Inventory.quickslots;
    try t.expectEqual(Event.lifted, bag.press(&inv));
    bag.at = first_grid + 7;
    try t.expectEqual(Event.refused, bag.press(&inv));
}

test "the bag: a class from the grid onto a filled right slot, the old one takes its place" {
    const t = std.testing;
    var inv: Inventory = .{};
    const W = combat.Weapon;
    try t.expectEqual(Inventory.Thing{ .weapon = .bridgebreaker }, inv.kept_at(0).?);
    var bag: Bag = .{ .at = first_grid };
    try t.expectEqual(Event.lifted, bag.press(&inv));
    bag.at = Inventory.quickslots + 1;
    try t.expectEqual(Event.dropped, bag.press(&inv));
    try t.expectEqual([3]?W{ .hedgecutter, .bridgebreaker, null }, inv.right.slots);
    try t.expectEqual(Inventory.Thing{ .weapon = .moon }, inv.kept_at(0).?);
}

test "the arrows: the hands row as one line, up and down to the nearest slot by x" {
    const t = std.testing;
    var bag: Bag = .{ .at = first_grid + cols - 1 };
    _ = bag.nav(.{ 0, -1 });
    // the grid's last column lies nearest the right hand's first slot
    try t.expect((cols - 1) * pitch < right_x);
    try t.expectEqual(@as(u8, Inventory.quickslots), bag.at);
    bag.at = Inventory.quickslots;
    _ = bag.nav(.{ -1, 0 });
    try t.expectEqual(@as(u8, Inventory.quickslots - 1), bag.at);
    _ = bag.nav(.{ 0, 1 });
    try t.expectEqual(@as(u8, first_grid + Inventory.quickslots - 1), bag.at);
    bag.at = first_grid - 1;
    _ = bag.nav(.{ 0, 1 });
    try t.expectEqual(@as(u8, first_grid + cols - 1), bag.at);
    bag.at = 0;
    _ = bag.nav(.{ 0, 1 });
    try t.expectEqual(@as(u8, first_grid), bag.at);
    for (0..grid_rows + 1) |_| _ = bag.nav(.{ 0, 1 });
    try t.expectEqual(@as(u8, first_grid + (grid_rows - 1) * cols), bag.at);
    _ = bag.nav(.{ -1, 0 });
    try t.expectEqual(@as(u8, first_grid + (grid_rows - 1) * cols), bag.at);
}
