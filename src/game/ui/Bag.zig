//! the bag's places (the hands row over one item grid), the cursor, lift and drop

const std = @import("std");
const item_catalog = @import("../item/catalog.zig");
const combat = @import("../fight/combat.zig");
const class = @import("../fight/class.zig");
const Inventory = @import("../player/Inventory.zig");
const game_item = @import("../item.zig");
const exhaustive = @import("engine:dev/exhaustive.zig");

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

// px from the window's inner corner; up and down between the hands row and the grid go to
// the nearest slot by x
pub const slot_pitch = 18;
pub const slot_px = 16;
const grid_w = (cols - 1) * slot_pitch + slot_px;
pub const line_x = grid_w + 10;
pub const line_w = 98;
pub const inner_w = line_x + line_w;
const hands_y = 11;
pub const grid_y = 40;
pub const right_x = inner_w - (combat.right_slots - 1) * slot_pitch - slot_px;

pub const Row = enum { left, right, grid };
pub const Event = enum { none, moved, lifted, dropped, put_back, refused, use, close };

at: u8 = first_grid,
// how many places of the hands row the cursor reaches: a form's right hand has no slots
hands: u8 = first_grid,
// the carried thing stays at this place in the inventory until the drop
lift: ?u8 = null,

pub fn row_of(place: u8) Row {
    if (place < Inventory.quickslots) return .left;
    return if (place < first_grid) .right else .grid;
}

pub fn index_in_row(place: u8) u8 {
    const start: u8 = switch (row_of(place)) {
        .left => 0,
        .right => Inventory.quickslots,
        .grid => first_grid,
    };
    return place - start;
}

pub fn px_of(place: u8) [2]i16 {
    const index: i16 = index_in_row(place);
    return switch (row_of(place)) {
        .left => .{ index * slot_pitch, hands_y },
        .right => .{ right_x + index * slot_pitch, hands_y },
        .grid => .{ @rem(index, cols) * slot_pitch, grid_y + @divTrunc(index, cols) * slot_pitch },
    };
}

// an inventory index: food fills the grid places the kept items leave free, in order
pub fn food_index(inventory: *const Inventory, place: u8) ?u8 {
    if (row_of(place) != .grid) return null;
    const grid_index = index_in_row(place);
    const kept = inventory.grid();
    if (kept[grid_index] != null) return null;
    var before: u8 = 0;
    for (kept[0..grid_index]) |thing| before += @intFromBool(thing == null);
    return if (before < inventory.len) before else null;
}

pub fn thing_at(inventory: *const Inventory, place: u8) ?Inventory.Thing {
    const index = index_in_row(place);
    return switch (row_of(place)) {
        .left => if (inventory.left[index]) |id| .{ .item = id } else null,
        .right => if (inventory.right_hand.slots[index]) |weapon| .{ .weapon = weapon } else null,
        .grid => inventory.kept_at(index) orelse
            if (food_index(inventory, place)) |food|
                .{ .item = inventory.bag_item[food] }
            else
                null,
    };
}

/// a place's thing and, for food, its inventory index
const Laid = struct { thing: ?Inventory.Thing = null, food: ?u8 = null };

/// thing_at and food_index of every place from one grid(): a bag frame's whole layout
pub fn lay_out(inventory: *const Inventory) [places]Laid {
    const kept = inventory.grid();
    var out: [places]Laid = undefined;
    var free: u8 = 0;
    for (&out, 0..) |*laid, place| {
        const index = index_in_row(@intCast(place));
        laid.* = switch (row_of(@intCast(place))) {
            .left => .{ .thing = if (inventory.left[index]) |id| .{ .item = id } else null },
            .right => right: {
                const slot_weapon = inventory.right_hand.slots[index] orelse break :right .{};
                break :right .{ .thing = .{ .weapon = slot_weapon } };
            },
            .grid => grid: {
                if (kept[index]) |thing| break :grid .{ .thing = thing };
                defer free += 1;
                if (free >= inventory.len) break :grid .{};
                break :grid .{ .thing = .{ .item = inventory.bag_item[free] }, .food = free };
            },
        };
    }
    return out;
}

// the cursor on opening: the first grid place holding something, else the first one
pub fn opened(inventory: *const Inventory, right_shown: bool) Bag {
    const hands: u8 = if (right_shown) first_grid else Inventory.quickslots;
    for (first_grid..places) |place| {
        const kept = thing_at(inventory, @intCast(place)) != null;
        if (kept) return .{ .at = @intCast(place), .hands = hands };
    }
    return .{ .hands = hands };
}

pub fn nav(self: *Bag, dir: [2]i8) Event {
    const to = step_y(step_x(self.at, dir[0], self.hands), dir[1], self.hands);
    if (to == self.at) return .none;
    self.at = to;
    return .moved;
}

// the hands row is one line, the left slots then the right ones; each grid row clamps
fn step_x(place: u8, dx: i8, hands: u8) u8 {
    if (dx == 0) return place;
    const first: i16, const len: i16 = switch (row_of(place)) {
        .left, .right => .{ 0, hands },
        .grid => .{ place - (place - first_grid) % cols, cols },
    };
    return @intCast(std.math.clamp(@as(i16, place) + dx, first, first + len - 1));
}

fn step_y(place: u8, dy: i8, hands: u8) u8 {
    if (dy == 0) return place;
    const x = px_of(place)[0];
    switch (row_of(place)) {
        .left, .right => return if (dy > 0) nearest(first_grid, cols, x) else place,
        .grid => {
            const grid_index = place - first_grid;
            const row: i16 = grid_index / cols;
            if (dy < 0 and row == 0) return nearest(0, hands, x);
            const next: u8 = @intCast(std.math.clamp(row + dy, 0, grid_rows - 1));
            return first_grid + next * cols + grid_index % cols;
        },
    }
}

fn nearest(from: u8, count: u8, x: i16) u8 {
    var best = from;
    for (from..from + count) |place| {
        const distance = @abs(px_of(@intCast(place))[0] - x);
        if (distance < @abs(px_of(best)[0] - x)) best = @intCast(place);
    }
    return best;
}

// food at a place the game eats on E; a left hand consumable is lifted like a kept item
fn eaten_at(inventory: *const Inventory, place: u8) bool {
    const food = food_index(inventory, place) orelse return false;
    return item_catalog.table.getPtrConst(inventory.bag_item[food]).hand != .left;
}

// E / cross: lift what is under the cursor, or set the carried thing down here; food is
// used instead (the game eats it)
pub fn press(self: *Bag, inventory: *Inventory) Event {
    const from = self.lift orelse {
        if (eaten_at(inventory, self.at)) return .use;
        if (thing_at(inventory, self.at) == null) return .none;
        self.lift = self.at;
        return .lifted;
    };
    const carried = thing_at(inventory, from) orelse return self.back();
    var after = inventory.*;
    const to = index_in_row(self.at);
    switch (row_of(self.at)) {
        .left => {
            const id = switch (carried) {
                .item => |id| id,
                .weapon => return .refused,
            };
            const out = inventory.left[to];
            after.put_left_at(id, to);
            if (out) |other| if (row_of(from) == .grid) {
                after.set_place(.{ .item = other }, index_in_row(from));
            };
        },
        .right => {
            const weapon = switch (carried) {
                .weapon => |weapon| weapon,
                .item => return .refused,
            };
            const out = inventory.right_hand.slots[to];
            after.put_right_at(weapon, to);
            if (out) |other| if (row_of(from) == .grid) {
                after.set_place(.{ .weapon = other }, index_in_row(from));
            };
        },
        // a stack stays where the food goes; set down in the grid a thing leaves its hand (the
        // right hand keeps its last class)
        .grid => switch (carried) {
            .item => |id| if (item_catalog.table.getPtrConst(id).kind == .consumable) {
                const slot = std.mem.indexOfScalar(?game_item.Id, &inventory.left, id);
                if (slot) |index| after.unslot(@intCast(index));
            } else {
                if (row_of(from) == .left) after.unslot(index_in_row(from));
                set_down(&after, inventory, carried, from, to);
            },
            .weapon => {
                if (row_of(from) == .right) {
                    if (inventory.right_hand.filled() == 1) return .refused;
                    after.unslot_right(index_in_row(from));
                }
                set_down(&after, inventory, carried, from, to);
            },
        },
    }
    inventory.* = after;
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
    const State = struct { inventory: Inventory, bag: Bag };
    const Part = enum { left, right };
    const no_lift = 63;

    // each walk keys on its own hand's slots and the cursor (the grid places are left out);
    // the food never changes in the bag (eating is the game's)
    fn key(state: State, part: Part) u64 {
        var index: u64 = state.bag.at;
        index = index << 6 | (if (state.bag.lift) |lifted| @as(u64, lifted) else no_lift);
        switch (part) {
            .left => for (state.inventory.left) |slot| {
                index = index << 5 | (if (slot) |id| @as(u64, @backingInt(id)) + 1 else 0);
            },
            .right => for (state.inventory.right_hand.slots) |slot| {
                index = index << 5 | (if (slot) |weapon| @as(u64, @backingInt(weapon)) + 1 else 0);
            },
        }
        return index;
    }

    // every owned left key item once outside the right row, every food stack once with its
    // own item, a left hand consumable in at most one quickslot and only while owned, every
    // owned right class once in the right row
    fn shown_once(inventory: *const Inventory) !void {
        const t = std.testing;
        for (inventory.left, 0..) |slot, index| if (slot) |id| {
            try t.expect(inventory.has(id));
            const later = inventory.left[index + 1 ..];
            try t.expect(std.mem.indexOfScalar(?game_item.Id, later, id) == null);
        };
        for (std.enums.values(game_item.Id)) |id| {
            const about = item_catalog.table.getPtrConst(id);
            if (about.hand != .left or about.kind != .key) continue;
            var count: usize = 0;
            for (0..places) |place| {
                if (row_of(@intCast(place)) == .right) continue;
                const thing = thing_at(inventory, @intCast(place)) orelse continue;
                count += @intFromBool(thing == .item and thing.item == id);
            }
            try t.expectEqual(@as(usize, @intFromBool(inventory.keys.contains(id))), count);
        }
        var stacks: [Inventory.bag_slots]u8 = @splat(0);
        for (first_grid..places) |place| if (food_index(inventory, @intCast(place))) |food| {
            stacks[food] += 1;
            const thing = thing_at(inventory, @intCast(place)).?;
            try t.expectEqual(inventory.bag_item[food], thing.item);
        };
        for (stacks, 0..) |count, food| {
            try t.expectEqual(@as(u8, @intFromBool(food < inventory.len)), count);
        }
        // every owned class once, in the right hand or the grid; the right hand never empty
        try t.expect(inventory.right_hand.filled() > 0);
        for (std.enums.values(combat.Weapon)[0..class.in_hand]) |weapon| {
            var count: usize = 0;
            for (0..places) |place| {
                if (row_of(@intCast(place)) == .left) continue;
                const thing = thing_at(inventory, @intCast(place)) orelse continue;
                count += @intFromBool(thing == .weapon and thing.weapon == weapon);
            }
            try t.expectEqual(@as(usize, @intFromBool(inventory.owned.contains(weapon))), count);
        }
    }

    fn check(from: State, input: Input, event: Event, to: State) !void {
        const t = std.testing;
        try shown_once(&to.inventory);
        try t.expect(from.inventory.keys.eql(to.inventory.keys));
        try t.expect(from.inventory.owned.eql(to.inventory.owned));
        try t.expect(to.bag.at < places);
        if (to.bag.lift) |lifted| {
            try t.expect(!eaten_at(&to.inventory, lifted));
            try t.expect(thing_at(&to.inventory, lifted) != null);
        }
        const same = std.meta.eql(from.inventory, to.inventory);
        if (input == .press) if (from.bag.lift) |lifted| {
            const last = row_of(lifted) == .right and from.inventory.right_hand.filled() == 1;
            const fits = switch (thing_at(&from.inventory, lifted).?) {
                .item => row_of(from.bag.at) != .right,
                .weapon => switch (row_of(from.bag.at)) {
                    .left => false,
                    .right => true,
                    .grid => !last,
                },
            };
            try t.expectEqual(fits, event == .dropped);
        } else {
            const food = eaten_at(&from.inventory, from.bag.at);
            try t.expectEqual(food, event == .use);
        };
        switch (event) {
            .dropped => {
                const carried = thing_at(&from.inventory, from.bag.lift.?).?;
                const index = index_in_row(to.bag.at);
                switch (row_of(to.bag.at)) {
                    .left => try t.expectEqual(carried.item, to.inventory.left[index].?),
                    .grid => switch (carried) {
                        .item => |id| try t.expect(!to.inventory.slotted(id)),
                        .weapon => |weapon| try t.expect(!to.inventory.right_hand.holds(weapon)),
                    },
                    .right => {
                        const held = to.inventory.right_hand.slots[index].?;
                        try t.expectEqual(carried.weapon, held);
                    },
                }
                try t.expect(to.bag.lift == null);
            },
            .put_back => try t.expect(same and from.bag.lift != null and to.bag.lift == null),
            .close => try t.expect(same and from.bag.lift == null and input == .back),
            .none, .moved, .lifted, .refused, .use => try t.expect(same),
        }
        if (input == .back) try t.expect(to.bag.lift == null);
    }

    const Seen = struct { states: usize, lefts: usize, rights: usize, eaten: usize };

    fn run(start: Inventory, part: Part) !Seen {
        const gpa = std.testing.allocator;
        var seen: std.AutoHashMapUnmanaged(u64, void) = .empty;
        defer seen.deinit(gpa);
        var lefts: std.AutoHashMapUnmanaged([Inventory.quickslots]?game_item.Id, void) = .empty;
        defer lefts.deinit(gpa);
        var rights: std.AutoHashMapUnmanaged(
            [combat.right_slots]?combat.Weapon,
            void,
        ) = .empty;
        defer rights.deinit(gpa);
        var eaten: std.AutoHashMapUnmanaged(u8, void) = .empty;
        defer eaten.deinit(gpa);
        var todo: std.ArrayList(State) = .empty;
        defer todo.deinit(gpa);
        const first: State = .{ .inventory = start, .bag = opened(&start, true) };
        try seen.put(gpa, key(first, part), {});
        try todo.append(gpa, first);
        while (todo.pop()) |state| {
            try lefts.put(gpa, state.inventory.left, {});
            try rights.put(gpa, state.inventory.right_hand.slots, {});
            for (inputs) |input| {
                var to = state;
                const event = switch (input) {
                    .nav => |direction| to.bag.nav(direction),
                    .press => to.bag.press(&to.inventory),
                    .back => to.bag.back(),
                };
                try check(state, input, event, to);
                if (event == .use) try eaten.put(gpa, food_index(&to.inventory, to.bag.at).?, {});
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
    fn owning(list: []const game_item.Id, stacks: u8) Inventory {
        var inventory: Inventory = .{};
        inventory.owned = .initMany(&.{ .hedgecutter, .moon });
        for (list) |id| _ = inventory.add(id, 1);
        const foods = [_]game_item.Id{ .apple, .soda };
        for (0..stacks) |index| _ = inventory.add(foods[index % foods.len], 9);
        return inventory;
    }

    // right slot fillings of `owned` classes, each once at most, at least one filled
    fn legal_rights(owned: usize) usize {
        var count: usize = 0;
        for (1..combat.right_slots + 1) |filled| {
            if (filled > owned) continue;
            var ways: usize = 1;
            for (0..filled) |i| ways *= owned - i;
            var slots: usize = 1;
            for (0..filled) |i| slots *= combat.right_slots - i;
            for (1..filled + 1) |i| slots /= i;
            count += ways * slots;
        }
        return count;
    }

    // quickslot fillings with every owned left item once at most and the rest in the grid
    fn legal_lefts(owned: usize) usize {
        var count: usize = 0;
        for (0..Inventory.quickslots + 1) |filled| {
            if (filled > owned or owned - filled > Inventory.kept_n) continue;
            var ways: usize = 1;
            for (0..filled) |i| ways *= owned - i;
            var slots: usize = 1;
            for (0..filled) |i| slots *= Inventory.quickslots - i;
            for (1..filled + 1) |i| slots /= i;
            count += ways * slots;
        }
        return count;
    }
};

const all_left = [_]game_item.Id{
    .lantern, .moon_ring, .plated_ring, .blood_ring, .animal_ring, .salt_ring,
};
// two more than the hand holds: the walks learn nothing from the rest and grow by the factorial
const walked_left = all_left[0..5];

test "exhaustive: the bag: every lift and drop keeps each thing once, reaches every order" {
    try exhaustive.optimized_only();
    const t = std.testing;
    const scrolls = [_]game_item.Id{ .thunder_scroll, .fire_scroll };
    for ([_]u8{ 0, 1, Inventory.bag_slots }) |stacks| for (0..walked_left.len + 1) |owned| {
        const left = try Walk.run(Walk.owning(walked_left[0..owned], stacks), .left);
        try t.expectEqual(Walk.legal_lefts(owned), left.lefts);
        try t.expectEqual(@as(usize, stacks), left.eaten);
    };
    // the walk owns the first 5 blades and the scrolls found (7 classes at most: 357 fillings),
    // each set down in hand or grid
    for (0..scrolls.len + 1) |owned| {
        var start = Walk.owning(walked_left, 1);
        start.owned = .initMany(class.all_blades[0..5]);
        for (scrolls[0..owned]) |id| _ = start.add(id, 1);
        const right = try Walk.run(start, .right);
        try t.expectEqual(Walk.legal_rights(5 + owned), right.rights);
    }
}

// quickslot fillings of n distinct items, each in one slot at most (k key items fit the grid
// whenever k <= PlayerInventory.kept_n, so no filling is cut)
fn fillings(count: usize) usize {
    var total: usize = 0;
    const most: usize = @min(count, Inventory.quickslots);
    for (0..most + 1) |filled| {
        var ways: usize = 1;
        for (0..filled) |i| ways *= count - i;
        var slots: usize = 1;
        for (0..filled) |i| slots *= Inventory.quickslots - i;
        for (1..filled + 1) |i| slots /= i;
        total += ways * slots;
    }
    return total;
}

test "exhaustive: the bag, left hand consumables: lifted into any slot, never eaten there" {
    try exhaustive.optimized_only();
    const t = std.testing;
    const held = [_]game_item.Id{ .scare_em, .slowheal, .ragebait };
    // a consumable alone, then one beside a key item and another consumable (every pair of
    // kinds swaps); the walk grows with the fillings: 34 at three things, 229 at six
    const mixes = [_][2]usize{ .{ 0, 1 }, .{ 1, 2 } };
    for (mixes) |mix| {
        const keys = mix[0];
        const consumables = mix[1];
        var inventory = Walk.owning(all_left[0..keys], 1);
        for (held[0..consumables]) |id| try t.expect(inventory.add(id, 3));
        const seen = try Walk.run(inventory, .left);
        try t.expectEqual(fillings(keys + consumables), seen.lefts);
        try t.expectEqual(@as(usize, 1), seen.eaten);
    }
}

test "the bag: lift a kept ring onto a filled slot, its ring goes back; Esc puts back" {
    const t = std.testing;
    var inventory = Walk.owning(&.{ .lantern, .moon_ring, .plated_ring, .blood_ring }, 1);
    var bag = opened(&inventory, true);
    try t.expectEqual(@as(u8, first_grid), bag.at);
    try t.expectEqual(Event.lifted, bag.press(&inventory));
    try t.expectEqual(Event.moved, bag.nav(.{ 0, -1 }));
    try t.expectEqual(@as(u8, 0), bag.at);
    try t.expectEqual(Event.moved, bag.nav(.{ 1, 0 }));
    try t.expectEqual(Event.dropped, bag.press(&inventory));
    try t.expectEqual([3]?game_item.Id{ .lantern, .blood_ring, .plated_ring }, inventory.left);
    try t.expectEqual(Inventory.Thing{ .item = .moon_ring }, inventory.kept_at(0).?);
    try t.expectEqual(Event.lifted, bag.press(&inventory));
    try t.expectEqual(Event.put_back, bag.back());
    try t.expectEqual(Event.close, bag.back());
    try t.expectEqual([3]?game_item.Id{ .lantern, .blood_ring, .plated_ring }, inventory.left);
}

test "the bag: every left item out of the hand at once, all of them in the grid, food after" {
    const t = std.testing;
    var inventory = Walk.owning(&all_left, Inventory.bag_slots);
    var bag: Bag = .{};
    for (0..Inventory.quickslots) |index| {
        bag.at = @intCast(index);
        try t.expectEqual(Event.lifted, bag.press(&inventory));
        bag.at = first_grid + @as(u8, @intCast(index));
        try t.expectEqual(Event.dropped, bag.press(&inventory));
    }
    try t.expectEqual([Inventory.quickslots]?game_item.Id{ null, null, null }, inventory.left);
    for (0..Inventory.kept_n) |index| {
        try t.expect(inventory.kept_at(@intCast(index)) != null);
    }
    const last_food = first_grid + Inventory.kept_n + Inventory.bag_slots - 1;
    try t.expectEqual(@as(?u8, 0), food_index(&inventory, first_grid + Inventory.kept_n));
    try t.expectEqual(@as(?u8, Inventory.bag_slots - 1), food_index(&inventory, last_food));
}

test "the bag: lay_out is thing_at and food_index at every place" {
    const t = std.testing;
    var lifted = Walk.owning(&all_left, Inventory.bag_slots);
    var bag: Bag = .{};
    for (0..2) |index| {
        bag.at = @intCast(index);
        _ = bag.press(&lifted);
        bag.at = first_grid + 3 * @as(u8, @intCast(index)) + 1;
        _ = bag.press(&lifted);
    }
    const inventories = [_]Inventory{ lifted, Walk.owning(&.{.lantern}, 3), .{} };
    for (&inventories) |*inventory| {
        const laid = lay_out(inventory);
        for (0..places) |place| {
            try t.expectEqual(thing_at(inventory, @intCast(place)), laid[place].thing);
            try t.expectEqual(food_index(inventory, @intCast(place)), laid[place].food);
        }
    }
}

test "the bag: a left item set down in the grid stays at that place, food shifts" {
    const t = std.testing;
    var inventory = Walk.owning(&.{ .lantern, .moon_ring, .plated_ring, .blood_ring }, 2);
    var bag: Bag = .{ .at = first_grid };
    try t.expectEqual(Event.lifted, bag.press(&inventory));
    bag.at = first_grid + 11;
    try t.expectEqual(Event.dropped, bag.press(&inventory));
    try t.expectEqual(@as(?Inventory.Thing, .{ .item = .blood_ring }), inventory.kept_at(11));
    try t.expectEqual(@as(?Inventory.Thing, null), inventory.kept_at(0));
    try t.expectEqual(@as(?u8, 0), food_index(&inventory, first_grid));
    try t.expectEqual(@as(?u8, 1), food_index(&inventory, first_grid + 1));
    try t.expectEqual(@as(?u8, null), food_index(&inventory, first_grid + 11));
    bag.at = 0;
    try t.expectEqual(Event.lifted, bag.press(&inventory));
    bag.at = first_grid + 11;
    try t.expectEqual(Event.dropped, bag.press(&inventory));
    try t.expectEqual(@as(?Inventory.Thing, .{ .item = .lantern }), inventory.kept_at(11));
    try t.expectEqual(@as(?Inventory.Thing, .{ .item = .blood_ring }), inventory.kept_at(0));
    bag.at = first_grid;
    try t.expectEqual(Event.lifted, bag.press(&inventory));
    bag.at = 1;
    try t.expectEqual(Event.dropped, bag.press(&inventory));
    try t.expectEqual(@as(?Inventory.Thing, .{ .item = .moon_ring }), inventory.kept_at(0));
    try t.expectEqual(@as(?game_item.Id, .blood_ring), inventory.left[1]);
}

test "the bag: a ring refused on the right row, set down on food goes to the grid; E eats" {
    const t = std.testing;
    var inventory = Walk.owning(&.{ .moon_ring, .thunder_scroll }, 2);
    var bag: Bag = .{ .at = 0 };
    try t.expectEqual(Event.lifted, bag.press(&inventory));
    bag.at = Inventory.quickslots;
    try t.expectEqual(Event.refused, bag.press(&inventory));
    bag.at = first_grid;
    try t.expectEqual(Event.dropped, bag.press(&inventory));
    try t.expectEqual(@as(?Inventory.Thing, .{ .item = .moon_ring }), inventory.kept_at(0));
    bag.at = first_grid + 1;
    try t.expectEqual(Event.use, bag.press(&inventory));
    try t.expectEqual(@as(?u8, 0), food_index(&inventory, bag.at));
    const W = combat.Weapon;
    try t.expectEqual([3]?W{ .hedgecutter, .moon, .thunder }, inventory.right_hand.slots);
    bag.at = first_grid - 1;
    try t.expectEqual(Event.lifted, bag.press(&inventory));
    bag.at = 0;
    try t.expectEqual(Event.refused, bag.press(&inventory));
    bag.at = Inventory.quickslots;
    try t.expectEqual(Event.dropped, bag.press(&inventory));
    try t.expectEqual([3]?W{ .thunder, .moon, .hedgecutter }, inventory.right_hand.slots);
    for ([_]u8{ 2, 1 }) |index| {
        bag.at = Inventory.quickslots + index;
        try t.expectEqual(Event.lifted, bag.press(&inventory));
        bag.at = first_grid + 4 + index;
        try t.expectEqual(Event.dropped, bag.press(&inventory));
    }
    try t.expectEqual([3]?W{ .thunder, null, null }, inventory.right_hand.slots);
    try t.expectEqual(Inventory.Thing{ .weapon = .hedgecutter }, inventory.kept_at(6).?);
    bag.at = Inventory.quickslots;
    try t.expectEqual(Event.lifted, bag.press(&inventory));
    bag.at = first_grid + 7;
    try t.expectEqual(Event.refused, bag.press(&inventory));
}

test "the bag: a class from the grid onto a filled right slot, the old one takes its place" {
    const t = std.testing;
    var inventory: Inventory = .{};
    const W = combat.Weapon;
    try t.expectEqual(Inventory.Thing{ .weapon = .bridgebreaker }, inventory.kept_at(0).?);
    var bag: Bag = .{ .at = first_grid };
    try t.expectEqual(Event.lifted, bag.press(&inventory));
    bag.at = Inventory.quickslots + 1;
    try t.expectEqual(Event.dropped, bag.press(&inventory));
    try t.expectEqual([3]?W{ .hedgecutter, .bridgebreaker, null }, inventory.right_hand.slots);
    try t.expectEqual(Inventory.Thing{ .weapon = .moon }, inventory.kept_at(0).?);
}

test "a form's bag: the cursor never comes onto the right hand's slots" {
    const t = std.testing;
    const inventory = Walk.owning(&.{}, 1);
    for (first_grid..places) |from| {
        var bag = opened(&inventory, false);
        bag.at = @intCast(from);
        for (0..grid_rows) |_| _ = bag.nav(.{ 0, -1 });
        try t.expectEqual(Row.left, row_of(bag.at));
        for (0..first_grid) |_| _ = bag.nav(.{ 1, 0 });
        try t.expectEqual(@as(u8, Inventory.quickslots - 1), bag.at);
    }
}

test "the arrows: the hands row as one line, up and down to the nearest slot by x" {
    const t = std.testing;
    var bag: Bag = .{ .at = first_grid + cols - 1 };
    _ = bag.nav(.{ 0, -1 });
    // the grid's last column lies nearest the right hand's first slot
    try t.expect((cols - 1) * slot_pitch < right_x);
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
