//! exhaustive walk of the card binder's rules over every reachable state and world context

const std = @import("std");
const sim = @import("sim");

const all_cards = std.enums.values(sim.cards.Id);
const slot_inputs = sim.CardsBinder.slots + 1;
const wear_inputs = all_cards.len * slot_inputs * 2;
const take_inputs = slot_inputs * 2;
const input_total = wear_inputs + take_inputs + 2 * all_cards.len;

const Input = union(enum) {
    wear: struct { card: sim.cards.Id, slot: u8, may: bool },
    take_off: struct { slot: u8, may: bool },
    fire: sim.cards.Id,
    ready: sim.cards.Id,
};

const Fail = error{Invariant};

fn input_at(i: usize) Input {
    if (i < wear_inputs) {
        return .{ .wear = .{
            .card = all_cards[i / (slot_inputs * 2)],
            .slot = @intCast(i / 2 % slot_inputs),
            .may = i % 2 == 1,
        } };
    }
    const j = i - wear_inputs;
    if (j < take_inputs) return .{ .take_off = .{ .slot = @intCast(j / 2), .may = j % 2 == 1 } };
    const k = j - take_inputs;
    if (k < all_cards.len) return .{ .fire = all_cards[k] };
    return .{ .ready = all_cards[k - all_cards.len] };
}

fn fail(comptime what: []const u8, was: sim.CardsBinder, input: Input, now: sim.CardsBinder) Fail {
    const fmt = "cards invariant: " ++ what ++ "\n  from {any}\n  input {any}\n  to {any}\n";
    std.debug.print(fmt, .{ was.worn, input, now.worn });
    return error.Invariant;
}

fn worn_at(binder: sim.CardsBinder, card: sim.cards.Id) bool {
    for (binder.worn) |worn_card| if (worn_card == card) return true;
    return false;
}

fn gold_count(binder: sim.CardsBinder) usize {
    var n: usize = 0;
    for (binder.worn) |worn_card| if (worn_card) |card| {
        n += @intFromBool(sim.cards.info(card).gold);
    };
    return n;
}

fn check_state(was: sim.CardsBinder, input: Input, now: sim.CardsBinder) Fail!void {
    for (now.worn, 0..) |worn_card, i| if (worn_card) |card| {
        if (!now.owned.contains(card)) return fail("a worn card not owned", was, input, now);
        for (now.worn[i + 1 ..]) |other| {
            if (other == card) return fail("a card worn twice", was, input, now);
        }
    };
    if (gold_count(now) > 1) return fail("two gold cards worn", was, input, now);
    for (all_cards) |card| if (now.down.contains(card)) {
        if (!worn_at(now, card)) return fail("a face down card not worn", was, input, now);
        const turns = sim.cards.info(card).face_down;
        if (!turns) return fail("a face down card that never turns", was, input, now);
    };
}

fn spec_wear(was: sim.CardsBinder, card: sim.cards.Id, slot: u8, may: bool) sim.CardsBinder.Wear {
    if (slot >= sim.CardsBinder.slots) return .no_slot;
    if (!was.owned.contains(card)) return .not_owned;
    if (!may) return .not_here;
    if (worn_at(was, card)) return .already;
    if (sim.cards.info(card).gold) for (was.worn, 0..) |worn_card, i| if (worn_card) |other| {
        if (i != slot and sim.cards.info(other).gold) return .gold_taken;
    };
    return .worn;
}

fn check_step(
    was: sim.CardsBinder,
    input: Input,
    now: sim.CardsBinder,
    got: ?sim.CardsBinder.Wear,
) Fail!void {
    try check_state(was, input, now);
    switch (input) {
        .wear => |wear| {
            const want = spec_wear(was, wear.card, wear.slot, wear.may);
            if (got.? != want) return fail("a wear result off the spec", was, input, now);
            var next = was;
            if (want == .worn) {
                if (was.worn[wear.slot]) |old| next.down.remove(old);
                next.worn[wear.slot] = wear.card;
                next.down.remove(wear.card);
            }
            if (!std.meta.eql(next, now)) return fail("a wear off the spec", was, input, now);
        },
        .take_off => |t| {
            var next = was;
            var want: sim.CardsBinder.Wear = .worn;
            if (t.slot >= sim.CardsBinder.slots) {
                want = .no_slot;
            } else if (!t.may) {
                want = .not_here;
            } else if (was.worn[t.slot]) |card| {
                next.down.remove(card);
                next.worn[t.slot] = null;
            } else want = .no_slot;
            if (got.? != want) return fail("a take off result off the spec", was, input, now);
            if (!std.meta.eql(next, now)) return fail("a take off off the spec", was, input, now);
        },
        .fire => |card| {
            var next = was;
            if (worn_at(was, card) and sim.cards.info(card).face_down) next.down.insert(card);
            if (!std.meta.eql(next, now)) return fail("a fire off the spec", was, input, now);
        },
        .ready => |card| {
            var next = was;
            next.down.remove(card);
            if (!std.meta.eql(next, now)) return fail("a ready off the spec", was, input, now);
        },
    }
}

fn apply(was: sim.CardsBinder, input: Input) struct { sim.CardsBinder, ?sim.CardsBinder.Wear } {
    var now = was;
    const got: ?sim.CardsBinder.Wear = switch (input) {
        .wear => |wear| now.wear(wear.card, wear.slot, wear.may),
        .take_off => |t| now.take_off(t.slot, t.may),
        .fire => |card| blk: {
            now.fire(card);
            break :blk null;
        },
        .ready => |card| blk: {
            now.ready(card);
            break :blk null;
        },
    };
    return .{ now, got };
}

const flag_names = @typeInfo(sim.CardsBinder.Context).@"struct".field_names;

const contexts = blk: {
    var list: [2 + flag_names.len]sim.CardsBinder.Context = undefined;
    list[0] = .{};
    var all: sim.CardsBinder.Context = .{};
    for (flag_names, 0..) |name, i| {
        @field(all, name) = true;
        var one: sim.CardsBinder.Context = .{};
        @field(one, name) = true;
        list[2 + i] = one;
    }
    list[1] = all;
    break :blk list;
};

fn check_minis(binder: sim.CardsBinder) Fail!void {
    for (contexts) |ctx| for (0..sim.CardsBinder.slots) |slot| {
        const got = binder.mini_of(@intCast(slot), ctx);
        const want: sim.CardsBinder.Mini = want: {
            const card = binder.worn[slot] orelse break :want .empty;
            if (binder.down.contains(card)) break :want .down;
            if (sim.CardsBinder.live(card, ctx)) break :want .lit;
            break :want .dim;
        };
        if (got != want) {
            return fail("a mini state off the spec", binder, .{ .ready = all_cards[0] }, binder);
        }
    };
}

const Walked = struct { states: usize, transitions: usize, golds: usize, downs: usize };

fn walk(gpa: std.mem.Allocator, owned: sim.CardsBinder.Set) !Walked {
    var seen: std.AutoHashMapUnmanaged(sim.CardsBinder, void) = .empty;
    defer seen.deinit(gpa);
    var queue: std.ArrayList(sim.CardsBinder) = .empty;
    defer queue.deinit(gpa);
    const start: sim.CardsBinder = .{ .owned = owned };
    try seen.put(gpa, start, {});
    try queue.append(gpa, start);
    var out: Walked = .{ .states = 0, .transitions = 0, .golds = 0, .downs = 0 };
    var head: usize = 0;
    while (head < queue.items.len) : (head += 1) {
        const was = queue.items[head];
        try check_minis(was);
        out.golds += gold_count(was);
        out.downs += @intFromBool(was.down.count() > 0);
        for (0..input_total) |i| {
            const input = input_at(i);
            const b, const got = apply(was, input);
            try check_step(was, input, b, got);
            out.transitions += 1;
            const entry = try seen.getOrPut(gpa, b);
            if (!entry.found_existing) try queue.append(gpa, b);
        }
    }
    out.states = seen.count();
    return out;
}

fn owned_sets() [5]sim.CardsBinder.Set {
    var even: sim.CardsBinder.Set = .empty;
    var odd: sim.CardsBinder.Set = .empty;
    var golds: sim.CardsBinder.Set = .empty;
    for (all_cards, 0..) |card, i| {
        if (i % 2 == 0) even.insert(card) else odd.insert(card);
        if (sim.cards.info(card).gold) golds.insert(card);
    }
    return .{ sim.CardsBinder.full(), even, odd, golds, .empty };
}

test "card binder: every reachable state keeps the rules, every step matches the spec" {
    const gpa = std.testing.allocator;
    for (owned_sets(), 0..) |owned, which| {
        const walked = try walk(gpa, owned);
        std.debug.print(
            "cards walk {d}: {d} states, {d} transitions\n",
            .{ which, walked.states, walked.transitions },
        );
        if (which == 0) {
            try std.testing.expect(walked.golds > 0 and walked.downs > 0);
        }
        if (owned.count() == 0) try std.testing.expectEqual(@as(usize, 1), walked.states);
    }
}

test "live: every card in all 128 world contexts reads exactly its own flag" {
    var ctx_bits: u7 = 0;
    while (true) : (ctx_bits += 1) {
        var ctx: sim.CardsBinder.Context = .{};
        inline for (flag_names, 0..) |name, i| {
            @field(ctx, name) = (ctx_bits >> i) & 1 == 1;
        }
        for (all_cards) |card| {
            const want = switch (sim.cards.info(card).rule) {
                .always, .fires => true,
                .field => |flag| switch (flag) {
                    inline else => |tag| @field(ctx, @tagName(tag)),
                },
                .bound => |flag| switch (flag) {
                    inline else => |tag| @field(ctx, @tagName(tag)),
                },
            };
            try std.testing.expectEqual(want, sim.CardsBinder.live(card, ctx));
        }
        if (ctx_bits == std.math.maxInt(u7)) break;
    }
}

const MenuKey = struct {
    cards: sim.CardsBinder,
    pocket: u8,
    picking: ?sim.cards.Id,
    slot: u8,
    anim: ?sim.UiCardsMenu.Anim,
};

const MenuInput = struct {
    dir: [2]i8 = .{ 0, 0 },
    confirm: bool = false,
    back: bool = false,
    may: bool,
};

const menu_actions = [_]sim.UiCardsMenu.Input{
    .{},
    .{ .dir = .{ -1, 0 } },
    .{ .dir = .{ 1, 0 } },
    .{ .dir = .{ 0, -1 } },
    .{ .dir = .{ 0, 1 } },
    .{ .confirm = true },
    .{ .back = true },
};

fn menu_of(key: MenuKey) sim.UiCardsMenu {
    return .{ .pocket = key.pocket, .picking = key.picking, .slot = key.slot, .anim = key.anim };
}

fn key_of(cards: sim.CardsBinder, menu: sim.UiCardsMenu) MenuKey {
    return .{
        .cards = cards,
        .pocket = menu.pocket,
        .picking = menu.picking,
        .slot = menu.slot,
        .anim = menu.anim,
    };
}

fn menu_fail(comptime what: []const u8, was: MenuKey, now: MenuKey, may: bool) Fail {
    const fmt = "menu invariant: " ++ what ++ "\n  from {any} {any} pocket {d}\n  to {any} {any}" ++
        " may {any}\n";
    std.debug.print(fmt, .{ was.cards.worn, was.anim, was.pocket, now.cards.worn, now.anim, may });
    return error.Invariant;
}

fn in_the_air(anim: sim.UiCardsMenu.Anim) bool {
    return switch (anim.way) {
        .wear => anim.t < sim.UiCardsMenu.lift_ticks + sim.UiCardsMenu.turn_ticks +
            sim.UiCardsMenu.slide_ticks,
        .off => anim.t < sim.UiCardsMenu.off_ticks,
    };
}

fn check_places(k: MenuKey) Fail!void {
    for (all_cards) |card| {
        if (!k.cards.owned.contains(card)) continue;
        const flying = k.anim != null and k.anim.?.card == card;
        const pocket = !flying;
        const belt = worn_at(k.cards, card);
        const air = flying and in_the_air(k.anim.?);
        const places = @as(u8, @intFromBool(pocket)) + @intFromBool(belt) + @intFromBool(air);
        if (places == 0) return menu_fail("a card nowhere", k, k, true);
        if (air and belt) return menu_fail("a flying card also on the belt", k, k, true);
        if (flying and k.anim.?.way == .off and belt) {
            return menu_fail("a card taken off still on the belt", k, k, true);
        }
        if (flying and k.anim.?.way == .wear and !air and !belt) {
            return menu_fail("a card landed but not on the belt", k, k, true);
        }
    }
}

fn free_slot_of(binder: sim.CardsBinder) ?u8 {
    for (binder.worn, 0..) |worn_card, i| if (worn_card == null) return @intCast(i);
    return null;
}

fn gold_slot_of(binder: sim.CardsBinder) ?u8 {
    for (binder.worn, 0..) |worn_card, i| if (worn_card) |card| {
        if (sim.cards.info(card).gold) return @intCast(i);
    };
    return null;
}

fn check_put_on(was: MenuKey, card: sim.cards.Id, now: MenuKey) Fail!void {
    const free = free_slot_of(was.cards) orelse {
        if (now.picking != card or now.slot != 0 or now.anim != null) {
            return menu_fail("a full belt must open the pick on slot 0", was, now, true);
        }
        return;
    };
    if (spec_wear(was.cards, card, free, true) == .worn) {
        const anim = now.anim orelse
            return menu_fail("a free slot without a flight", was, now, true);
        if (anim.slot != free or anim.card != card or now.picking != null) {
            return menu_fail("a free slot flight off the spec", was, now, true);
        }
        return;
    }
    const gold = gold_slot_of(was.cards) orelse {
        return menu_fail("a refusal without a gold", was, now, true);
    };
    if (now.picking != card or now.slot != gold or now.anim != null) {
        return menu_fail("a gold on a free slot must open the pick on the gold", was, now, true);
    }
}

fn check_menu_step(was: MenuKey, input: sim.UiCardsMenu.Input, may: bool, now: MenuKey) Fail!void {
    try check_places(now);
    try check_state(was.cards, .{ .ready = all_cards[0] }, now.cards);
    if (was.anim) |anim| {
        if (was.pocket != now.pocket or was.picking != now.picking or was.slot != now.slot) {
            return menu_fail("input moved the menu during a flight", was, now, may);
        }
        const next = anim.t + 1;
        if (next >= anim.ticks()) {
            if (now.anim != null) return menu_fail("a flight that never ends", was, now, may);
        } else if (now.anim == null or now.anim.?.t != next or now.anim.?.card != anim.card or
            now.anim.?.slot != anim.slot or now.anim.?.way != anim.way)
        {
            return menu_fail("a flight off its timeline", was, now, may);
        }
        var want = was.cards;
        const landing = sim.UiCardsMenu.lift_ticks + sim.UiCardsMenu.turn_ticks +
            sim.UiCardsMenu.slide_ticks;
        if (anim.way == .wear and next == landing) {
            if (want.worn[anim.slot]) |old| want.down.remove(old);
            want.worn[anim.slot] = anim.card;
        }
        if (!std.meta.eql(want, now.cards)) {
            return menu_fail("cards moved off the timeline", was, now, may);
        }
        return;
    }
    const off_start = blk: {
        if (was.picking != null or !input.confirm) break :blk false;
        const card = sim.UiCardsMenu.card_at(was.pocket) orelse break :blk false;
        break :blk was.cards.owned.contains(card) and worn_at(was.cards, card) and may;
    };
    if (!off_start and !std.meta.eql(was.cards, now.cards)) {
        return menu_fail("cards changed outside a take off", was, now, may);
    }
    if (!input.confirm and now.anim != null) {
        return menu_fail("a flight without a confirm", was, now, may);
    }
    if (was.picking == null and input.confirm) {
        const card = sim.UiCardsMenu.card_at(was.pocket);
        const owned = card != null and was.cards.owned.contains(card.?);
        if (owned and worn_at(was.cards, card.?) and may) {
            const slot = was.cards.slot_of(card.?).?;
            var want = was.cards;
            want.worn[slot] = null;
            want.down.remove(card.?);
            if (!std.meta.eql(want, now.cards)) {
                return menu_fail("a take off off the spec", was, now, may);
            }
            const anim = now.anim orelse
                return menu_fail("a take off without a flight", was, now, may);
            if (anim.way != .off or anim.card != card.? or anim.slot != slot or anim.t != 0) {
                return menu_fail("a take off flight off the spec", was, now, may);
            }
        } else if (now.anim) |anim| {
            if (!owned or !may or anim.way != .wear) {
                return menu_fail("a stray flight", was, now, may);
            }
            if (anim.t != 0 or !std.meta.eql(was.cards, now.cards)) {
                return menu_fail("a wear began off the spec", was, now, may);
            }
        }
        if (owned and may and !worn_at(was.cards, card.?)) try check_put_on(was, card.?, now);
    }
    if (was.picking) |card| if (input.confirm and !input.back) {
        const want = spec_wear(was.cards, card, was.slot, may) == .worn;
        if (want != (now.anim != null)) return menu_fail("a pick off the spec", was, now, may);
        const off_spec = now.picking != null or now.anim.?.slot != was.slot or
            now.anim.?.card != card;
        if (want and off_spec) {
            return menu_fail("a pick flight off the spec", was, now, may);
        }
        if (!want and (now.picking != card or now.slot != was.slot)) {
            return menu_fail("a refused pick closed", was, now, may);
        }
    };
}

const MenuWalked = struct { states: usize, offs: usize, golds_opened: usize };

fn walk_menu(gpa: std.mem.Allocator, owned: sim.CardsBinder.Set) !MenuWalked {
    var seen: std.AutoHashMapUnmanaged(MenuKey, void) = .empty;
    defer seen.deinit(gpa);
    var queue: std.ArrayList(MenuKey) = .empty;
    defer queue.deinit(gpa);
    const start = key_of(.{ .owned = owned }, .{});
    try seen.put(gpa, start, {});
    try queue.append(gpa, start);
    var head: usize = 0;
    var offs: usize = 0;
    var golds_opened: usize = 0;
    while (head < queue.items.len) : (head += 1) {
        const was = queue.items[head];
        try check_places(was);
        for (menu_actions) |input| for ([_]bool{ false, true }) |may| {
            var cards = was.cards;
            var menu = menu_of(was);
            _ = menu.step(&cards, may, input);
            const now = key_of(cards, menu);
            try check_menu_step(was, input, may, now);
            offs += @intFromBool(now.anim != null and now.anim.?.way == .off and now.anim.?.t == 0);
            if (was.anim == null and was.picking == null and now.picking != null and
                free_slot_of(was.cards) != null) golds_opened += 1;
            const entry = try seen.getOrPut(gpa, now);
            if (!entry.found_existing) try queue.append(gpa, now);
        };
    }
    return .{ .states = seen.count(), .offs = offs, .golds_opened = golds_opened };
}

test "card menu: a card is never in two places or lost, belt and binder agree at every tick" {
    const gpa = std.testing.allocator;
    const sets = [_]sim.CardsBinder.Set{
        .initMany(&.{ .slow_soul, .homesick, .short_fuse, .haki }),
        .initMany(&.{ .homesick, .dont_stop, .short_fuse, .slow_soul }),
        sim.CardsBinder.dev().owned,
    };
    for (sets, 0..) |owned, which| {
        const walked = try walk_menu(gpa, owned);
        std.debug.print("cards menu walk {d}: {d} states\n", .{ which, walked.states });
        try std.testing.expect(walked.states > 1000 and walked.offs > 0);
        var golds: usize = 0;
        for (all_cards) |card| {
            golds += @intFromBool(owned.contains(card) and sim.cards.info(card).gold);
        }
        try std.testing.expectEqual(golds >= 2, walked.golds_opened > 0);
    }
}
