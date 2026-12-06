//! the bag's places (the hands row over the kept and food grid), the cursor, lift and drop

const std = @import("std");
const items = @import("items.zig");
const combat = @import("combat.zig");
const Inventory = items.Inventory;

const Bag = @This();

pub const cols = 4;
pub const left_n = items.quickslots;
pub const right_n = combat.in_hand;
pub const food_n = items.bag_slots;
pub const first_right = left_n;
pub const first_kept = first_right + right_n;
pub const first_food = first_kept + cols;
pub const places = first_food + food_n;
pub const grid_rows = 1 + food_n / cols;

// where each slot sits from the window's inner corner; up and down between the hands row
// and the grid go to the nearest slot by x
pub const pitch = 22;
pub const slot_px = 16;
pub const heading_w = 30;
pub const inner_w = 222;
pub const hands_y = 11;
pub const grid_y = 44;
pub const right_x = inner_w - (right_n - 1) * pitch - slot_px;

pub const Row = enum { left, right, kept, food };
pub const Thing = union(enum) { item: items.Item, weapon: combat.Weapon };
pub const Event = enum { none, moved, lifted, dropped, put_back, refused, use, close };

at: u8 = first_kept,
// the place the carried thing came from; it stays there in the inventory until the drop
lift: ?u8 = null,

pub fn row_of(p: u8) Row {
    if (p < first_right) return .left;
    if (p < first_kept) return .right;
    return if (p < first_food) .kept else .food;
}

pub fn index_in_row(p: u8) u8 {
    const start: u8 = switch (row_of(p)) {
        .left => 0,
        .right => first_right,
        .kept => first_kept,
        .food => first_food,
    };
    return p - start;
}

pub fn px_of(p: u8) [2]i16 {
    const k: i16 = index_in_row(p);
    return switch (row_of(p)) {
        .left => .{ k * pitch, hands_y },
        .right => .{ right_x + k * pitch, hands_y },
        .kept => .{ heading_w + k * pitch, grid_y },
        .food => .{ heading_w + @rem(k, cols) * pitch, grid_y + (1 + @divTrunc(k, cols)) * pitch },
    };
}

// the k-th owned left item not in a quickslot, in item order
pub fn kept_item(inv: *const Inventory, k: u8) ?items.Item {
    var seen: u8 = 0;
    for (std.enums.values(items.Item)) |it| {
        if (items.info.get(it).hand != .left or !inv.keys.contains(it) or inv.slotted(it)) continue;
        if (seen == k) return it;
        seen += 1;
    }
    return null;
}

fn kept_count(inv: *const Inventory) u8 {
    var n: u8 = 0;
    for (std.enums.values(items.Item)) |it| {
        const left = items.info.get(it).hand == .left;
        n += @intFromBool(left and inv.keys.contains(it) and !inv.slotted(it));
    }
    return n;
}

pub fn thing_at(inv: *const Inventory, p: u8) ?Thing {
    const k = index_in_row(p);
    return switch (row_of(p)) {
        .left => if (inv.left[k]) |it| .{ .item = it } else null,
        .right => if (k < inv.right.len) .{ .weapon = inv.right.order[k] } else null,
        .kept => if (kept_item(inv, k)) |it| .{ .item = it } else null,
        .food => if (k < inv.len) .{ .item = inv.item[k] } else null,
    };
}

// the cursor on opening: the first grid place holding something, else the first kept one
pub fn opened(inv: *const Inventory) Bag {
    for (first_kept..places) |p| {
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

// the hands row is one line, left slots then the owned right ones; a grid row clamps
fn step_x(p: u8, dx: i8, right_len: u8) u8 {
    if (dx == 0) return p;
    if (p < first_kept) {
        const last: i16 = first_right + right_len - 1;
        return @intCast(std.math.clamp(@as(i16, p) + dx, 0, last));
    }
    const col = (p - first_kept) % cols;
    const next: i16 = std.math.clamp(@as(i16, col) + dx, 0, cols - 1);
    return p - col + @as(u8, @intCast(next));
}

fn step_y(p: u8, dy: i8, right_len: u8) u8 {
    if (dy == 0) return p;
    if (p < first_kept) {
        return if (dy > 0) nearest(first_kept, cols, px_of(p)[0]) else p;
    }
    const g = p - first_kept;
    const row: i16 = g / cols;
    if (dy < 0 and row == 0) return nearest(0, first_right + right_len, px_of(p)[0]);
    const next: u8 = @intCast(std.math.clamp(row + dy, 0, grid_rows - 1));
    return first_kept + next * cols + g % cols;
}

fn nearest(from: u8, count: u8, x: i16) u8 {
    var best = from;
    for (from..from + count) |p| {
        const d = @abs(px_of(@intCast(p))[0] - x);
        if (d < @abs(px_of(best)[0] - x)) best = @intCast(p);
    }
    return best;
}

// E / cross: lift what is under the cursor, or set the carried thing down here; food is
// used instead (the game eats it)
pub fn press(self: *Bag, inv: *Inventory) Event {
    const from = self.lift orelse {
        if (row_of(self.at) == .food) return .use;
        if (thing_at(inv, self.at) == null) return .none;
        self.lift = self.at;
        return .lifted;
    };
    const carried = thing_at(inv, from) orelse return self.back();
    var after = inv.*;
    const to = index_in_row(self.at);
    switch (carried) {
        .item => |it| switch (row_of(self.at)) {
            .left => after.put_left_at(it, to),
            .kept => if (row_of(from) == .left) after.unslot(index_in_row(from)),
            else => return .refused,
        },
        .weapon => switch (row_of(self.at)) {
            .right => after.move_right(index_in_row(from), to),
            else => return .refused,
        },
    }
    if (kept_count(&after) > cols) return .refused;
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

    // the left part never reads the right order (only its length, in step_x), the right part
    // never reads the quickslots, so each walk keys on its own part and the cursor
    fn key(s: State, part: Part) u64 {
        var k: u64 = s.bag.at;
        k = k << 5 | (if (s.bag.lift) |l| @as(u64, l) else 31);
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

    fn shown_once(inv: *const Inventory) !void {
        const t = std.testing;
        for (std.enums.values(items.Item)) |it| {
            if (items.info.get(it).hand != .left) continue;
            var n: usize = 0;
            for (0..first_food) |p| {
                if (row_of(@intCast(p)) == .right) continue;
                const th = thing_at(inv, @intCast(p)) orelse continue;
                n += @intFromBool(th.item == it);
            }
            try t.expectEqual(@as(usize, @intFromBool(inv.keys.contains(it))), n);
        }
        var arms = combat.blade_arms;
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
            try t.expect(row_of(l) != .food and thing_at(&to.inv, l) != null);
        }
        const same = std.meta.eql(from.inv, to.inv);
        switch (ev) {
            .dropped => {
                const carried = thing_at(&from.inv, from.bag.lift.?).?;
                const k = index_in_row(to.bag.at);
                switch (row_of(to.bag.at)) {
                    .left => try t.expectEqual(carried.item, to.inv.left[k].?),
                    .kept => try t.expect(!to.inv.slotted(carried.item)),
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
                    .food => return error.DroppedOnFood,
                }
                try t.expect(to.bag.lift == null);
            },
            .put_back => try t.expect(same and from.bag.lift != null and to.bag.lift == null),
            .close => try t.expect(same and from.bag.lift == null and in == .back),
            else => try t.expect(same),
        }
        if (in == .back) try t.expect(to.bag.lift == null);
    }

    fn run(start: Inventory, part: Part) !struct { states: usize, lefts: usize, orders: usize } {
        const gpa = std.testing.allocator;
        var seen: std.AutoHashMapUnmanaged(u64, void) = .empty;
        defer seen.deinit(gpa);
        var lefts: std.AutoHashMapUnmanaged([left_n]?items.Item, void) = .empty;
        defer lefts.deinit(gpa);
        var orders: std.AutoHashMapUnmanaged([right_n]combat.Weapon, void) = .empty;
        defer orders.deinit(gpa);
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
                const got = try seen.getOrPut(gpa, key(to, part));
                if (!got.found_existing) try todo.append(gpa, to);
            }
        }
        return .{ .states = seen.count(), .lefts = lefts.count(), .orders = orders.count() };
    }

    fn owning(list: []const items.Item) Inventory {
        var inv: Inventory = .{};
        for (list) |it| _ = inv.add(it, 1);
        _ = inv.add(.apple, 3);
        return inv;
    }

    // quickslot fillings with every owned left item once at most and at most `cols` left over
    fn legal_lefts(owned: usize) usize {
        var n: usize = 0;
        for (0..left_n + 1) |filled| {
            if (filled > owned or owned - filled > cols) continue;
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

test "the bag walked whole: every lift and drop keeps each thing once, reaches every order" {
    const t = std.testing;
    const all_left = [_]items.Item{ .lantern, .moon_ring, .plated_ring, .blood_ring, .animal_ring };
    const scrolls = [_]items.Item{ .spark_scroll, .burst_scroll };
    for (0..all_left.len + 1) |owned| {
        const left = try Walk.run(Walk.owning(all_left[0..owned]), .left);
        try t.expectEqual(Walk.legal_lefts(owned), left.lefts);
    }
    for (0..scrolls.len + 1) |owned| {
        var list = all_left ++ scrolls;
        const right = try Walk.run(Walk.owning(list[0 .. all_left.len + owned]), .right);
        var perms: usize = 1;
        for (1..combat.blades + owned + 1) |i| perms *= i;
        try t.expectEqual(perms, right.orders);
    }
}

test "the bag: lift a kept ring onto a filled slot, its ring goes back; Esc puts back" {
    const t = std.testing;
    var inv = Walk.owning(&.{ .lantern, .moon_ring, .plated_ring, .blood_ring });
    var bag = opened(&inv);
    try t.expectEqual(@as(u8, first_kept), bag.at);
    try t.expectEqual(Event.lifted, bag.press(&inv));
    try t.expectEqual(Event.moved, bag.nav(.{ 0, -1 }, &inv));
    try t.expectEqual(@as(u8, 1), bag.at);
    try t.expectEqual(Event.dropped, bag.press(&inv));
    try t.expectEqual([3]?items.Item{ .lantern, .blood_ring, .plated_ring }, inv.left);
    try t.expectEqual(@as(?items.Item, .moon_ring), kept_item(&inv, 0));
    try t.expectEqual(Event.lifted, bag.press(&inv));
    try t.expectEqual(Event.put_back, bag.back());
    try t.expectEqual(Event.close, bag.back());
    try t.expectEqual([3]?items.Item{ .lantern, .blood_ring, .plated_ring }, inv.left);
}

test "the bag: a ring refused on the right row and on food, a sword only in the right row" {
    const t = std.testing;
    var inv = Walk.owning(&.{ .moon_ring, .spark_scroll });
    var bag: Bag = .{ .at = 0 };
    try t.expectEqual(Event.lifted, bag.press(&inv));
    bag.at = first_right;
    try t.expectEqual(Event.refused, bag.press(&inv));
    bag.at = first_food;
    try t.expectEqual(Event.refused, bag.press(&inv));
    try t.expectEqual(Event.put_back, bag.back());
    try t.expectEqual(Event.use, bag.press(&inv));
    bag.at = first_right + 3;
    try t.expectEqual(Event.lifted, bag.press(&inv));
    bag.at = first_right;
    try t.expectEqual(Event.dropped, bag.press(&inv));
    const W = combat.Weapon;
    try t.expectEqualSlices(W, &.{ .spark, .rusty, .great, .saber }, inv.right.owned());
}

test "the arrows: the hands row as one line, up and down to the nearest slot by x" {
    const t = std.testing;
    var inv = Walk.owning(&.{});
    var bag: Bag = .{ .at = first_kept + cols - 1 };
    _ = bag.nav(.{ 0, -1 }, &inv);
    try t.expectEqual(@as(u8, first_right), bag.at);
    _ = bag.nav(.{ 1, 0 }, &inv);
    _ = bag.nav(.{ 1, 0 }, &inv);
    _ = bag.nav(.{ 1, 0 }, &inv);
    try t.expectEqual(@as(u8, first_right + combat.blades - 1), bag.at);
    _ = bag.nav(.{ 0, 1 }, &inv);
    try t.expectEqual(@as(u8, first_kept + cols - 1), bag.at);
    bag.at = 0;
    _ = bag.nav(.{ 0, 1 }, &inv);
    try t.expectEqual(@as(u8, first_kept), bag.at);
    for (0..grid_rows) |_| _ = bag.nav(.{ 0, 1 }, &inv);
    try t.expectEqual(@as(u8, first_food + cols), bag.at);
}
