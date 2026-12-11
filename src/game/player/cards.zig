//! the card binder's rules: cards owned, worn slots, face down triggers, what is live

const std = @import("std");
const info_file = @import("cards/info.zig");
const menu_file = @import("../ui/cards_menu.zig");

const Cards = @This();
// FIXME: twelve re-exports of cards/info.zig, info_mod among them (the whole file again under a
// second name): one way in, callers import cards/info.zig for its table (as tree.zig's FIXME)
pub const Card = info_file.Card;
pub const Kind = info_file.Kind;
pub const Info = info_file.Info;
pub const Rule = info_file.Rule;
pub const info = info_file.info;
pub const count = info_file.count;
pub const kinds = info_file.kinds;
pub const kind_names = info_file.kind_names;
pub const name_lines = info_file.name_lines;
pub const about_lines = info_file.about_lines;
pub const Menu = menu_file;
pub const info_mod = info_file;

pub const slots = 3;
pub const dev_start = true;

pub const Set = std.EnumSet(Card);

pub fn full() Set {
    return .initMany(std.enums.values(Card));
}

pub const Wear = enum { worn, not_owned, not_here, already, gold_taken, no_slot };

pub const Context = struct {
    night: bool = false,
    tall_plants: bool = false,
    wolf: bool = false,
    vampire: bool = false,
    cyborg: bool = false,
    blades: bool = false,
    lantern: bool = false,
};

owned: Set = .empty,
worn: [slots]?Card = @splat(null),
down: Set = .empty,

pub fn start() Cards {
    var cards: Cards = .{};
    if (dev_start) {
        cards.owned = .initMany(&.{ .slow_soul, .homesick, .haki, .hand_me_down, .field_mouse });
    }
    return cards;
}

pub fn gold_worn(self: *const Cards, except: ?u8) bool {
    for (self.worn, 0..) |w, i| {
        if (except != null and except.? == i) continue;
        if (w) |card| if (info(card).gold) return true;
    }
    return false;
}

pub fn gold_slot(self: *const Cards) ?u8 {
    for (self.worn, 0..) |w, i| if (w) |card| if (info(card).gold) return @intCast(i);
    return null;
}

pub fn slot_of(self: *const Cards, card: Card) ?u8 {
    for (self.worn, 0..) |w, i| if (w == card) return @intCast(i);
    return null;
}

pub fn worn_count(self: *const Cards) u8 {
    var n: u8 = 0;
    for (self.worn) |w| n += @intFromBool(w != null);
    return n;
}

pub fn free_slot(self: *const Cards) ?u8 {
    for (self.worn, 0..) |w, i| if (w == null) return @intCast(i);
    return null;
}

pub fn can_wear(self: *const Cards, card: Card, slot: u8, may_swap: bool) Wear {
    if (slot >= slots) return .no_slot;
    if (!self.owned.contains(card)) return .not_owned;
    if (!may_swap) return .not_here;
    if (self.slot_of(card) != null) return .already;
    if (info(card).gold and self.gold_worn(slot)) return .gold_taken;
    return .worn;
}

pub fn wear(self: *Cards, card: Card, slot: u8, may_swap: bool) Wear {
    const result = self.can_wear(card, slot, may_swap);
    if (result != .worn) return result;
    if (self.worn[slot]) |old| self.down.remove(old);
    self.worn[slot] = card;
    self.down.remove(card);
    return .worn;
}

pub fn take_off(self: *Cards, slot: u8, may_swap: bool) Wear {
    if (slot >= slots) return .no_slot;
    if (!may_swap) return .not_here;
    const card = self.worn[slot] orelse return .no_slot;
    self.down.remove(card);
    self.worn[slot] = null;
    return .worn;
}

pub fn fire(self: *Cards, card: Card) void {
    if (self.slot_of(card) == null) return;
    if (info(card).face_down) self.down.insert(card);
}

pub fn ready(self: *Cards, card: Card) void {
    self.down.remove(card);
}

pub fn is_down(self: *const Cards, card: Card) bool {
    return self.down.contains(card);
}

pub fn live(card: Card, ctx: Context) bool {
    return switch (info(card).rule) {
        .always, .fires => true,
        .field => |f| switch (f) {
            .tall_plants => ctx.tall_plants,
            .night => ctx.night,
        },
        .bound => |b| switch (b) {
            .blades => ctx.blades,
            .wolf => ctx.wolf,
            .vampire => ctx.vampire,
            .cyborg => ctx.cyborg,
            .lantern => ctx.lantern,
        },
    };
}

pub const Mini = enum { empty, lit, dim, down };

pub fn mini_of(self: *const Cards, slot: u8, ctx: Context) Mini {
    const card = self.worn[slot] orelse return .empty;
    if (self.is_down(card)) return .down;
    return if (live(card, ctx)) .lit else .dim;
}

test "wearing fills a slot, a worn card cannot be worn twice, an unowned one not at all" {
    const t = std.testing;
    var c: Cards = .{ .owned = .initMany(&.{ .haki, .still_frame }) };
    try t.expectEqual(Wear.worn, c.wear(.haki, 0, true));
    try t.expectEqual(Wear.already, c.wear(.haki, 1, true));
    try t.expectEqual(Wear.not_owned, c.wear(.afterclap, 1, true));
    try t.expectEqual(Wear.no_slot, c.wear(.haki, 3, true));
    try t.expectEqual(Wear.worn, c.wear(.still_frame, 1, true));
    try t.expectEqual(@as(u8, 2), c.worn_count());
    try t.expectEqual(@as(?u8, 0), c.slot_of(.haki));
    try t.expectEqual(@as(?u8, 2), c.free_slot());
}

test "a swap only where the player may: nothing changes elsewhere" {
    const t = std.testing;
    var c: Cards = .{ .owned = .initMany(&.{ .haki, .still_frame }) };
    try t.expectEqual(Wear.not_here, c.wear(.haki, 0, false));
    try t.expectEqual(@as(u8, 0), c.worn_count());
    _ = c.wear(.haki, 0, true);
    try t.expectEqual(Wear.not_here, c.take_off(0, false));
    try t.expectEqual(Wear.not_here, c.wear(.still_frame, 0, false));
    try t.expectEqual(@as(?Card, .haki), c.worn[0]);
    try t.expectEqual(Wear.worn, c.take_off(0, true));
    try t.expectEqual(@as(?Card, null), c.worn[0]);
    try t.expectEqual(Wear.no_slot, c.take_off(0, true));
}

test "wearing into a taken slot swaps the old card out" {
    const t = std.testing;
    var c: Cards = .{ .owned = .initMany(&.{ .haki, .still_frame }) };
    _ = c.wear(.haki, 0, true);
    try t.expectEqual(Wear.worn, c.wear(.still_frame, 0, true));
    try t.expectEqual(@as(?u8, null), c.slot_of(.haki));
    try t.expectEqual(Wear.worn, c.wear(.haki, 1, true));
}

test "one gold card at a time, every pair of golds and every slot" {
    const t = std.testing;
    const golds = comptime blk: {
        var out: []const Card = &.{};
        for (std.enums.values(Card)) |card| if (info(card).gold) {
            out = out ++ .{card};
        };
        break :blk out;
    };
    for (golds) |a| for (golds) |b| {
        for (0..slots) |sa| for (0..slots) |sb| {
            var c: Cards = .{ .owned = full() };
            try t.expectEqual(Wear.worn, c.wear(a, @intCast(sa), true));
            const got = c.wear(b, @intCast(sb), true);
            if (a == b) {
                try t.expectEqual(Wear.already, got);
            } else if (sa == sb) {
                try t.expectEqual(Wear.worn, got);
                try t.expectEqual(@as(?u8, null), c.slot_of(a));
            } else {
                try t.expectEqual(Wear.gold_taken, got);
                try t.expectEqual(@as(?u8, null), c.slot_of(b));
            }
            var gold: usize = 0;
            for (c.worn) |w| if (w) |card| {
                gold += @intFromBool(info(card).gold);
            };
            try t.expect(gold <= 1);
        };
    };
}

test "at most 3 worn however the full deck is thrown at the slots" {
    const t = std.testing;
    var c: Cards = .{ .owned = full() };
    for (std.enums.values(Card)) |card| {
        for (0..slots) |s| _ = c.wear(card, @intCast(s), true);
        try t.expect(c.worn_count() <= slots);
        var gold: usize = 0;
        for (c.worn) |w| if (w) |worn| {
            gold += @intFromBool(info(worn).gold);
        };
        try t.expect(gold <= 1);
    }
    var seen: Set = .empty;
    for (c.worn) |w| if (w) |card| {
        try t.expect(!seen.contains(card));
        seen.insert(card);
    };
}

test "only a worn trigger lies down after it fires, and a swap stands it up" {
    const t = std.testing;
    var c: Cards = .{ .owned = full() };
    c.fire(.slow_soul);
    try t.expect(!c.is_down(.slow_soul));
    _ = c.wear(.slow_soul, 0, true);
    _ = c.wear(.haki, 1, true);
    c.fire(.haki);
    try t.expect(!c.is_down(.haki));
    c.fire(.slow_soul);
    try t.expectEqual(Mini.down, c.mini_of(0, .{}));
    c.ready(.slow_soul);
    try t.expectEqual(Mini.lit, c.mini_of(0, .{}));
    c.fire(.slow_soul);
    _ = c.wear(.ring_true, 0, true);
    try t.expect(!c.is_down(.slow_soul));
}

test "live: every card in every world condition, constants always, bound by form" {
    const t = std.testing;
    for (std.enums.values(Card)) |card| {
        const on: Context = .{
            .night = true,
            .tall_plants = true,
            .wolf = true,
            .vampire = true,
            .cyborg = true,
            .blades = true,
            .lantern = true,
        };
        try t.expect(live(card, on));
        const i = info(card);
        const alive = live(card, .{});
        try t.expectEqual(i.rule == .always or i.rule == .fires, alive);
    }
    try t.expect(live(.hackles, .{ .wolf = true }) and !live(.hackles, .{ .cyborg = true }));
    try t.expect(live(.lights_out, .{ .night = true }) and !live(.lights_out, .{}));
}

test "mini states: empty, lit, dim out of its field, down" {
    const t = std.testing;
    var c: Cards = .{ .owned = full() };
    try t.expectEqual(Mini.empty, c.mini_of(0, .{}));
    _ = c.wear(.hackles, 0, true);
    try t.expectEqual(Mini.dim, c.mini_of(0, .{}));
    try t.expectEqual(Mini.lit, c.mini_of(0, .{ .wolf = true }));
}

test {
    _ = menu_file;
}
