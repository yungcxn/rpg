//! the bag's places (the hands row over one item grid), the cursor, lift and drop

const std = @import("std");
const exhaustive = @import("engine").exhaustive;
const items = @import("../player/items.zig");
const combat = @import("../fight/combat.zig");
const Inventory = items.Inventory;

const Bag = @This();

pub const left_n = items.quickslots;
pub const right_n = combat.in_hand;
pub const first_right = left_n;
pub const first_grid = first_right + right_n;
// one grid place per left key item and per food stack (a left hand consumable is a food stack
// too), so taking any left item out of the hand always finds room; the kept left items come
// first, the food stacks after them
pub const kept_n = blk: {
    var n: comptime_int = 0;
    for (std.enums.values(items.Item)) |it| {
        const about = items.info.get(it);
        n += @intFromBool(about.hand == .left and about.kind == .key);
    }
    break :blk n;
};
pub const grid_n = kept_n + items.bag_slots;
pub const cols = 8;
pub const grid_rows = grid_n / cols;
pub const places = first_grid + grid_n;
comptime {
    if (grid_rows * cols != grid_n) @compileError("the item grid is not a full rectangle");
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
pub const right_x = inner_w - (right_n - 1) * pitch - slot_px;

pub const Row = enum { left, right, grid };
pub const Thing = union(enum) { item: items.Item, weapon: combat.Weapon };
pub const Event = enum { none, moved, lifted, dropped, put_back, refused, use, close };

at: u8 = first_grid,
// the place the carried thing came from; it stays there in the inventory until the drop
lift: ?u8 = null,

pub fn row_of(p: u8) Row {
    if (p < first_right) return .left;
    return if (p < first_grid) .right else .grid;
}

pub fn index_in_row(p: u8) u8 {
    const start: u8 = switch (row_of(p)) {
        .left => 0,
        .right => first_right,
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

fn kept(inv: *const Inventory, it: items.Item) bool {
    return items.info.get(it).hand == .left and inv.keys.contains(it) and !inv.slotted(it);
}

// the left items outside the quickslots at their grid places: where the bag set each down,
// the others in the first free places in item order
fn cells(inv: *const Inventory) [grid_n]?items.Item {
    var out: [grid_n]?items.Item = @splat(null);
    for (std.enums.values(items.Item)) |it| {
        const g = inv.shelf.get(it);
        if (kept(inv, it) and g < grid_n and out[g] == null) out[g] = it;
    }
    for (std.enums.values(items.Item)) |it| {
        if (!kept(inv, it) or std.mem.indexOfScalar(?items.Item, &out, it) != null) continue;
        out[std.mem.indexOfScalar(?items.Item, &out, null).?] = it;
    }
    return out;
}

// the kept left item at grid place g
pub fn kept_item(inv: *const Inventory, g: u8) ?items.Item {
    return cells(inv)[g];
}

// the food stack shown at a place, its index in the inventory: food fills the grid places
// the kept items leave free, in order
pub fn food_index(inv: *const Inventory, p: u8) ?u8 {
    if (row_of(p) != .grid) return null;
    const g = index_in_row(p);
    const held = cells(inv);
    if (held[g] != null) return null;
    const before = std.mem.count(?items.Item, held[0..g], &.{null});
    return if (before < inv.len) @intCast(before) else null;
}

pub fn thing_at(inv: *const Inventory, p: u8) ?Thing {
    const k = index_in_row(p);
    return switch (row_of(p)) {
        .left => if (inv.left[k]) |it| .{ .item = it } else null,
        .right => if (k < inv.right.len) .{ .weapon = inv.right.order[k] } else null,
        .grid => if (kept_item(inv, k)) |it|
            .{ .item = it }
        else if (food_index(inv, p)) |f|
            .{ .item = inv.item[f] }
        else
            null,
    };
}

// the cursor on opening: the first grid place holding something, else the first one
pub fn opened(inv: *const Inventory) Bag {
    for (first_grid..places) |p| {
        if (thing_at(inv, @intCast(p)) != null) return .{ .at = @intCast(p) };
    }
    return .{};
}

pub fn nav(self: *Bag, dir: [2]i8, inv: *const Inventory) Event {
    const to = step_y(step_x(self.at, dir[0], inv.right.len), dir[1], inv.right.len);
    if (to == self.at) return .none;
    self.at = to;
    return .moved;
}

// the hands row is one line, left slots then the owned right ones; each grid row clamps
fn step_x(p: u8, dx: i8, right_len: u8) u8 {
    if (dx == 0) return p;
    const first: i16, const len: i16 = switch (row_of(p)) {
        .left, .right => .{ 0, first_right + right_len },
        .grid => .{ p - (p - first_grid) % cols, cols },
    };
    return @intCast(std.math.clamp(@as(i16, p) + dx, first, first + len - 1));
}

fn step_y(p: u8, dy: i8, right_len: u8) u8 {
    if (dy == 0) return p;
    const x = px_of(p)[0];
    switch (row_of(p)) {
        .left, .right => return if (dy > 0) nearest(first_grid, cols, x) else p,
        .grid => {
            const g = p - first_grid;
            const row: i16 = g / cols;
            if (dy < 0 and row == 0) return nearest(0, first_right + right_len, x);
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
    return items.info.get(inv.item[f]).hand != .left;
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
    switch (carried) {
        .item => |it| switch (row_of(self.at)) {
            .left => {
                const out = inv.left[to];
                after.put_left_at(it, to);
                if (out) |other| if (row_of(from) == .grid) {
                    after.shelf.set(other, index_in_row(from));
                };
            },
            // a stack stays where the food goes; set down in the grid it leaves the hand
            .grid => if (items.info.get(it).kind == .consumable) {
                const slot = std.mem.indexOfScalar(?items.Item, &inv.left, it);
                if (slot) |k| after.unslot(@intCast(k));
            } else {
                const there = kept_item(inv, to);
                if (row_of(from) == .left) after.unslot(index_in_row(from));
                after.shelf.set(it, to);
                if (there) |other| after.shelf.set(other, if (row_of(from) == .grid)
                    index_in_row(from)
                else
                    items.no_place);
            },
            .right => return .refused,
        },
        .weapon => switch (row_of(self.at)) {
            .right => after.move_right(index_in_row(from), to),
            else => return .refused,
        },
    }
    inv.* = after;
    self.lift = null;
    return .dropped;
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

    // the left part never reads the right order (only its length, in step_x), the right part
    // never reads the quickslots, so each walk keys on its own part and the cursor; the food
    // never changes in the bag (eating is the game's)
    fn key(s: State, part: Part) u64 {
        var k: u64 = s.bag.at;
        k = k << 6 | (if (s.bag.lift) |l| @as(u64, l) else no_lift);
        k = k << 3 | s.inv.right.len;
        switch (part) {
            .left => for (s.inv.left) |slot| {
                k = k << 4 | (if (slot) |it| @as(u64, @backingInt(it)) + 1 else 0);
            },
            .right => for (s.inv.right.order) |w| {
                k = k << 3 | @backingInt(w);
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
            try t.expect(std.mem.indexOfScalar(?items.Item, inv.left[k + 1 ..], it) == null);
        };
        for (std.enums.values(items.Item)) |it| {
            const about = items.info.get(it);
            if (about.hand != .left or about.kind != .key) continue;
            var n: usize = 0;
            for (0..places) |p| {
                if (row_of(@intCast(p)) == .right) continue;
                const th = thing_at(inv, @intCast(p)) orelse continue;
                n += @intFromBool(th.item == it);
            }
            try t.expectEqual(@as(usize, @intFromBool(inv.keys.contains(it))), n);
        }
        var stacks: [items.bag_slots]u8 = @splat(0);
        for (first_grid..places) |p| if (food_index(inv, @intCast(p))) |f| {
            stacks[f] += 1;
            try t.expectEqual(inv.item[f], thing_at(inv, @intCast(p)).?.item);
        };
        for (stacks, 0..) |n, f| try t.expectEqual(@as(u8, @intFromBool(f < inv.len)), n);
        // the blades the walk started with (it may own fewer than all), each scroll owned
        var arms: combat.Arms = .empty;
        for (inv.right.owned()) |w| if (!combat.is_scroll(w)) arms.insert(w);
        var scrolls = inv.keys.iterator();
        while (scrolls.next()) |it| if (items.info.get(it).scroll) |w| arms.insert(w);
        try t.expectEqual(arms.count(), inv.right.len);
        try t.expect(inv.right.arms().eql(arms));
    }

    fn check(from: State, in: Input, ev: Event, to: State) !void {
        const t = std.testing;
        try shown_once(&to.inv);
        try t.expect(from.inv.keys.eql(to.inv.keys));
        try t.expect(to.bag.at < places);
        if (row_of(to.bag.at) == .right) try t.expect(index_in_row(to.bag.at) < to.inv.right.len);
        if (to.bag.lift) |l| {
            try t.expect(!eaten_at(&to.inv, l) and thing_at(&to.inv, l) != null);
        }
        const same = std.meta.eql(from.inv, to.inv);
        if (in == .press) if (from.bag.lift) |l| {
            const fits = switch (thing_at(&from.inv, l).?) {
                .item => row_of(from.bag.at) != .right,
                .weapon => row_of(from.bag.at) == .right,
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
                    .grid => try t.expect(!to.inv.slotted(carried.item)),
                    .right => {
                        try t.expectEqual(carried.weapon, to.inv.right.order[k]);
                        var rest: [right_n]combat.Weapon = undefined;
                        var n: usize = 0;
                        for (from.inv.right.owned()) |w| if (w != carried.weapon) {
                            rest[n] = w;
                            n += 1;
                        };
                        var m: usize = 0;
                        for (to.inv.right.owned()) |w| if (w != carried.weapon) {
                            try t.expectEqual(rest[m], w);
                            m += 1;
                        };
                    },
                }
                try t.expect(to.bag.lift == null);
            },
            .put_back => try t.expect(same and from.bag.lift != null and to.bag.lift == null),
            .close => try t.expect(same and from.bag.lift == null and in == .back),
            else => try t.expect(same),
        }
        if (in == .back) try t.expect(to.bag.lift == null);
    }

    const Seen = struct { states: usize, lefts: usize, orders: usize, eaten: usize };

    fn run(start: Inventory, part: Part) !Seen {
        const gpa = std.testing.allocator;
        var seen: std.AutoHashMapUnmanaged(u64, void) = .empty;
        defer seen.deinit(gpa);
        var lefts: std.AutoHashMapUnmanaged([left_n]?items.Item, void) = .empty;
        defer lefts.deinit(gpa);
        var orders: std.AutoHashMapUnmanaged([right_n]combat.Weapon, void) = .empty;
        defer orders.deinit(gpa);
        var eaten: std.AutoHashMapUnmanaged(u8, void) = .empty;
        defer eaten.deinit(gpa);
        var todo: std.ArrayList(State) = .empty;
        defer todo.deinit(gpa);
        const first: State = .{ .inv = start, .bag = opened(&start) };
        try seen.put(gpa, key(first, part), {});
        try todo.append(gpa, first);
        while (todo.pop()) |s| {
            try lefts.put(gpa, s.inv.left, {});
            try orders.put(gpa, s.inv.right.order, {});
            for (inputs) |in| {
                var to = s;
                const ev = switch (in) {
                    .nav => |d| to.bag.nav(d, &to.inv),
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
            .orders = orders.count(),
            .eaten = eaten.count(),
        };
    }

    fn owning(list: []const items.Item, stacks: u8) Inventory {
        var inv: Inventory = .{};
        for (list) |it| _ = inv.add(it, 1);
        const foods = [_]items.Item{ .apple, .soda };
        for (0..stacks) |k| _ = inv.add(foods[k % foods.len], 9);
        return inv;
    }

    // quickslot fillings with every owned left item once at most and the rest in the grid
    fn legal_lefts(owned: usize) usize {
        var n: usize = 0;
        for (0..left_n + 1) |filled| {
            if (filled > owned or owned - filled > kept_n) continue;
            var ways: usize = 1;
            for (0..filled) |i| ways *= owned - i;
            var slots: usize = 1;
            for (0..filled) |i| slots *= left_n - i;
            for (1..filled + 1) |i| slots /= i;
            n += ways * slots;
        }
        return n;
    }
};

const all_left = [_]items.Item{ .lantern, .moon_ring, .plated_ring, .blood_ring, .animal_ring };

test "exhaustive: the bag: every lift and drop keeps each thing once, reaches every order" {
    try exhaustive.optimized_only();
    const t = std.testing;
    const scrolls = [_]items.Item{ .thunder_scroll, .fire_scroll };
    for ([_]u8{ 0, 1, items.bag_slots }) |stacks| for (0..all_left.len + 1) |owned| {
        const left = try Walk.run(Walk.owning(all_left[0..owned], stacks), .left);
        try t.expectEqual(Walk.legal_lefts(owned), left.lefts);
        try t.expectEqual(@as(usize, stacks), left.eaten);
    };
    // orders grow as a factorial: the walk owns the first 5 blades (7! orders with both scrolls,
    // as before Dreck), so each new class doesn't multiply its time; fewer owned is a real hand
    const walked = @min(combat.blades, 5);
    for (0..scrolls.len + 1) |owned| {
        var list = all_left ++ scrolls;
        var start = Walk.owning(list[0..all_left.len], 1);
        start.right.len = walked;
        for (scrolls[0..owned]) |it| _ = start.add(it, 1);
        const right = try Walk.run(start, .right);
        var perms: usize = 1;
        for (1..walked + owned + 1) |i| perms *= i;
        try t.expectEqual(perms, right.orders);
    }
}

// quickslot fillings of n distinct items, each in one slot at most (k key items fit the grid
// whenever k <= kept_n, so no filling is cut)
fn fillings(n: usize) usize {
    var total: usize = 0;
    const most: usize = @min(n, left_n);
    for (0..most + 1) |filled| {
        var ways: usize = 1;
        for (0..filled) |i| ways *= n - i;
        var slots: usize = 1;
        for (0..filled) |i| slots *= left_n - i;
        for (1..filled + 1) |i| slots /= i;
        total += ways * slots;
    }
    return total;
}

test "exhaustive: the bag, left hand consumables: lifted into any slot, never eaten there" {
    try exhaustive.optimized_only();
    const t = std.testing;
    const held = [_]items.Item{ .scare_em, .slowheal, .ragebait };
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
    try t.expectEqual(Event.moved, bag.nav(.{ 0, -1 }, &inv));
    try t.expectEqual(@as(u8, 0), bag.at);
    try t.expectEqual(Event.moved, bag.nav(.{ 1, 0 }, &inv));
    try t.expectEqual(Event.dropped, bag.press(&inv));
    try t.expectEqual([3]?items.Item{ .lantern, .blood_ring, .plated_ring }, inv.left);
    try t.expectEqual(@as(?items.Item, .moon_ring), kept_item(&inv, 0));
    try t.expectEqual(Event.lifted, bag.press(&inv));
    try t.expectEqual(Event.put_back, bag.back());
    try t.expectEqual(Event.close, bag.back());
    try t.expectEqual([3]?items.Item{ .lantern, .blood_ring, .plated_ring }, inv.left);
}

test "the bag: every left item out of the hand at once, all five in the grid, food after" {
    const t = std.testing;
    var inv = Walk.owning(&all_left, items.bag_slots);
    var bag: Bag = .{};
    for (0..left_n) |k| {
        bag.at = @intCast(k);
        try t.expectEqual(Event.lifted, bag.press(&inv));
        bag.at = first_grid + @as(u8, @intCast(k));
        try t.expectEqual(Event.dropped, bag.press(&inv));
    }
    try t.expectEqual([left_n]?items.Item{ null, null, null }, inv.left);
    for (0..kept_n) |k| try t.expect(kept_item(&inv, @intCast(k)) != null);
    try t.expectEqual(@as(?u8, 0), food_index(&inv, first_grid + kept_n));
    try t.expectEqual(@as(?u8, items.bag_slots - 1), food_index(&inv, places - 1));
}

test "the bag: a left item set down in the grid stays at that place, food shifts" {
    const t = std.testing;
    var inv = Walk.owning(&.{ .lantern, .moon_ring, .plated_ring, .blood_ring }, 2);
    var bag: Bag = .{ .at = first_grid };
    try t.expectEqual(Event.lifted, bag.press(&inv));
    bag.at = first_grid + 11;
    try t.expectEqual(Event.dropped, bag.press(&inv));
    try t.expectEqual(@as(?items.Item, .blood_ring), kept_item(&inv, 11));
    try t.expectEqual(@as(?items.Item, null), kept_item(&inv, 0));
    try t.expectEqual(@as(?u8, 0), food_index(&inv, first_grid));
    try t.expectEqual(@as(?u8, 1), food_index(&inv, first_grid + 1));
    try t.expectEqual(@as(?u8, null), food_index(&inv, first_grid + 11));
    bag.at = 0;
    try t.expectEqual(Event.lifted, bag.press(&inv));
    bag.at = first_grid + 11;
    try t.expectEqual(Event.dropped, bag.press(&inv));
    try t.expectEqual(@as(?items.Item, .lantern), kept_item(&inv, 11));
    try t.expectEqual(@as(?items.Item, .blood_ring), kept_item(&inv, 0));
    bag.at = first_grid;
    try t.expectEqual(Event.lifted, bag.press(&inv));
    bag.at = 1;
    try t.expectEqual(Event.dropped, bag.press(&inv));
    try t.expectEqual(@as(?items.Item, .moon_ring), kept_item(&inv, 0));
    try t.expectEqual(@as(?items.Item, .blood_ring), inv.left[1]);
}

test "the bag: a ring refused on the right row, set down on food goes to the grid; E eats" {
    const t = std.testing;
    var inv = Walk.owning(&.{ .moon_ring, .thunder_scroll }, 2);
    var bag: Bag = .{ .at = 0 };
    try t.expectEqual(Event.lifted, bag.press(&inv));
    bag.at = first_right;
    try t.expectEqual(Event.refused, bag.press(&inv));
    bag.at = first_grid;
    try t.expectEqual(Event.dropped, bag.press(&inv));
    try t.expectEqual(@as(?items.Item, .moon_ring), kept_item(&inv, 0));
    bag.at = first_grid + 1;
    try t.expectEqual(Event.use, bag.press(&inv));
    try t.expectEqual(@as(?u8, 0), food_index(&inv, bag.at));
    bag.at = first_right + combat.blades;
    try t.expectEqual(Event.lifted, bag.press(&inv));
    bag.at = first_grid;
    try t.expectEqual(Event.refused, bag.press(&inv));
    bag.at = first_right;
    try t.expectEqual(Event.dropped, bag.press(&inv));
    const W = combat.Weapon;
    const want = [_]W{ .thunder, .hedgecutter, .bridgebreaker, .wren, .moon, .fallow, .dreck };
    try t.expectEqualSlices(W, &want, inv.right.owned());
}

test "the arrows: the hands row as one line, up and down to the nearest slot by x" {
    const t = std.testing;
    var inv = Walk.owning(&.{}, 0);
    var bag: Bag = .{ .at = first_grid + cols - 1 };
    _ = bag.nav(.{ 0, -1 }, &inv);
    const above: u8 = first_right + ((cols - 1) * pitch - right_x + pitch / 2) / pitch;
    try t.expectEqual(above, bag.at);
    bag.at = first_right;
    _ = bag.nav(.{ -1, 0 }, &inv);
    try t.expectEqual(@as(u8, first_right - 1), bag.at);
    _ = bag.nav(.{ 0, 1 }, &inv);
    try t.expectEqual(@as(u8, first_grid + left_n - 1), bag.at);
    bag.at = first_right + combat.blades - 1;
    _ = bag.nav(.{ 0, 1 }, &inv);
    try t.expectEqual(@as(u8, first_grid + cols - 1), bag.at);
    bag.at = 0;
    _ = bag.nav(.{ 0, 1 }, &inv);
    try t.expectEqual(@as(u8, first_grid), bag.at);
    for (0..grid_rows + 1) |_| _ = bag.nav(.{ 0, 1 }, &inv);
    try t.expectEqual(@as(u8, first_grid + (grid_rows - 1) * cols), bag.at);
    _ = bag.nav(.{ -1, 0 }, &inv);
    try t.expectEqual(@as(u8, first_grid + (grid_rows - 1) * cols), bag.at);
}
