//! exhaustive walk of the card binder's rules over every reachable state and world context

const std = @import("std");
const sim = @import("sim");

const all_cards = std.enums.values(sim.cards.Id);
const slot_inputs = sim.Binder.slots + 1;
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

fn fail(comptime what: []const u8, a: sim.Binder, in: Input, b: sim.Binder) Fail {
    const fmt = "cards invariant: " ++ what ++ "\n  from {any}\n  input {any}\n  to {any}\n";
    std.debug.print(fmt, .{ a.worn, in, b.worn });
    return error.Invariant;
}

fn worn_at(c: sim.Binder, card: sim.cards.Id) bool {
    for (c.worn) |w| if (w == card) return true;
    return false;
}

fn gold_count(c: sim.Binder) usize {
    var n: usize = 0;
    for (c.worn) |w| if (w) |card| {
        n += @intFromBool(sim.cards.info(card).gold);
    };
    return n;
}

fn check_state(a: sim.Binder, in: Input, b: sim.Binder) Fail!void {
    for (b.worn, 0..) |w, i| if (w) |card| {
        if (!b.owned.contains(card)) return fail("a worn card not owned", a, in, b);
        for (b.worn[i + 1 ..]) |other| {
            if (other == card) return fail("a card worn twice", a, in, b);
        }
    };
    if (gold_count(b) > 1) return fail("two gold cards worn", a, in, b);
    for (all_cards) |card| if (b.down.contains(card)) {
        if (!worn_at(b, card)) return fail("a face down card not worn", a, in, b);
        const turns = sim.cards.info(card).face_down;
        if (!turns) return fail("a face down card that never turns", a, in, b);
    };
}

fn spec_wear(a: sim.Binder, card: sim.cards.Id, slot: u8, may: bool) sim.Binder.Wear {
    if (slot >= sim.Binder.slots) return .no_slot;
    if (!a.owned.contains(card)) return .not_owned;
    if (!may) return .not_here;
    if (worn_at(a, card)) return .already;
    if (sim.cards.info(card).gold) for (a.worn, 0..) |w, i| if (w) |other| {
        if (i != slot and sim.cards.info(other).gold) return .gold_taken;
    };
    return .worn;
}

fn check_step(a: sim.Binder, in: Input, b: sim.Binder, got: ?sim.Binder.Wear) Fail!void {
    try check_state(a, in, b);
    switch (in) {
        .wear => |w| {
            const want = spec_wear(a, w.card, w.slot, w.may);
            if (got.? != want) return fail("a wear result off the spec", a, in, b);
            var next = a;
            if (want == .worn) {
                if (a.worn[w.slot]) |old| next.down.remove(old);
                next.worn[w.slot] = w.card;
                next.down.remove(w.card);
            }
            if (!std.meta.eql(next, b)) return fail("a wear off the spec", a, in, b);
        },
        .take_off => |t| {
            var next = a;
            var want: sim.Binder.Wear = .worn;
            if (t.slot >= sim.Binder.slots) {
                want = .no_slot;
            } else if (!t.may) {
                want = .not_here;
            } else if (a.worn[t.slot]) |card| {
                next.down.remove(card);
                next.worn[t.slot] = null;
            } else want = .no_slot;
            if (got.? != want) return fail("a take off result off the spec", a, in, b);
            if (!std.meta.eql(next, b)) return fail("a take off off the spec", a, in, b);
        },
        .fire => |card| {
            var next = a;
            if (worn_at(a, card) and sim.cards.info(card).face_down) next.down.insert(card);
            if (!std.meta.eql(next, b)) return fail("a fire off the spec", a, in, b);
        },
        .ready => |card| {
            var next = a;
            next.down.remove(card);
            if (!std.meta.eql(next, b)) return fail("a ready off the spec", a, in, b);
        },
    }
}

fn apply(a: sim.Binder, in: Input) struct { sim.Binder, ?sim.Binder.Wear } {
    var b = a;
    const got: ?sim.Binder.Wear = switch (in) {
        .wear => |w| b.wear(w.card, w.slot, w.may),
        .take_off => |t| b.take_off(t.slot, t.may),
        .fire => |card| blk: {
            b.fire(card);
            break :blk null;
        },
        .ready => |card| blk: {
            b.ready(card);
            break :blk null;
        },
    };
    return .{ b, got };
}

const flag_names = @typeInfo(sim.Binder.Context).@"struct".field_names;

const contexts = blk: {
    var list: [2 + flag_names.len]sim.Binder.Context = undefined;
    list[0] = .{};
    var all: sim.Binder.Context = .{};
    for (flag_names, 0..) |name, i| {
        @field(all, name) = true;
        var one: sim.Binder.Context = .{};
        @field(one, name) = true;
        list[2 + i] = one;
    }
    list[1] = all;
    break :blk list;
};

fn check_minis(c: sim.Binder) Fail!void {
    for (contexts) |ctx| for (0..sim.Binder.slots) |slot| {
        const got = c.mini_of(@intCast(slot), ctx);
        const want: sim.Binder.Mini = want: {
            const card = c.worn[slot] orelse break :want .empty;
            if (c.down.contains(card)) break :want .down;
            if (sim.Binder.live(card, ctx)) break :want .lit;
            break :want .dim;
        };
        if (got != want) return fail("a mini state off the spec", c, .{ .ready = all_cards[0] }, c);
    };
}

const Walked = struct { states: usize, transitions: usize, golds: usize, downs: usize };

fn walk(gpa: std.mem.Allocator, owned: sim.Binder.Set) !Walked {
    var seen: std.AutoHashMapUnmanaged(sim.Binder, void) = .empty;
    defer seen.deinit(gpa);
    var queue: std.ArrayList(sim.Binder) = .empty;
    defer queue.deinit(gpa);
    const start: sim.Binder = .{ .owned = owned };
    try seen.put(gpa, start, {});
    try queue.append(gpa, start);
    var out: Walked = .{ .states = 0, .transitions = 0, .golds = 0, .downs = 0 };
    var head: usize = 0;
    while (head < queue.items.len) : (head += 1) {
        const a = queue.items[head];
        try check_minis(a);
        out.golds += gold_count(a);
        out.downs += @intFromBool(a.down.count() > 0);
        for (0..input_total) |i| {
            const in = input_at(i);
            const b, const got = apply(a, in);
            try check_step(a, in, b, got);
            out.transitions += 1;
            const entry = try seen.getOrPut(gpa, b);
            if (!entry.found_existing) try queue.append(gpa, b);
        }
    }
    out.states = seen.count();
    return out;
}

fn owned_sets() [5]sim.Binder.Set {
    var even: sim.Binder.Set = .empty;
    var odd: sim.Binder.Set = .empty;
    var golds: sim.Binder.Set = .empty;
    for (all_cards, 0..) |card, i| {
        if (i % 2 == 0) even.insert(card) else odd.insert(card);
        if (sim.cards.info(card).gold) golds.insert(card);
    }
    return .{ sim.Binder.full(), even, odd, golds, .empty };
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
        var ctx: sim.Binder.Context = .{};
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
            try std.testing.expectEqual(want, sim.Binder.live(card, ctx));
        }
        if (ctx_bits == std.math.maxInt(u7)) break;
    }
}

const MenuKey = struct {
    cards: sim.Binder,
    pocket: u8,
    picking: ?sim.cards.Id,
    slot: u8,
    anim: ?sim.CardsMenu.Anim,
};

const MenuInput = struct {
    dir: [2]i8 = .{ 0, 0 },
    confirm: bool = false,
    back: bool = false,
    may: bool,
};

const menu_actions = [_]sim.CardsMenu.Input{
    .{},
    .{ .dir = .{ -1, 0 } },
    .{ .dir = .{ 1, 0 } },
    .{ .dir = .{ 0, -1 } },
    .{ .dir = .{ 0, 1 } },
    .{ .confirm = true },
    .{ .back = true },
};

fn menu_of(key: MenuKey) sim.CardsMenu {
    return .{ .pocket = key.pocket, .picking = key.picking, .slot = key.slot, .anim = key.anim };
}

fn key_of(cards: sim.Binder, m: sim.CardsMenu) MenuKey {
    return .{
        .cards = cards,
        .pocket = m.pocket,
        .picking = m.picking,
        .slot = m.slot,
        .anim = m.anim,
    };
}

fn menu_fail(comptime what: []const u8, a: MenuKey, b: MenuKey, may: bool) Fail {
    const fmt = "menu invariant: " ++ what ++ "\n  from {any} {any} pocket {d}\n  to {any} {any}" ++
        " may {any}\n";
    std.debug.print(fmt, .{ a.cards.worn, a.anim, a.pocket, b.cards.worn, b.anim, may });
    return error.Invariant;
}

fn in_the_air(anim: sim.CardsMenu.Anim) bool {
    return switch (anim.way) {
        .wear => anim.t < sim.CardsMenu.lift_ticks + sim.CardsMenu.turn_ticks +
            sim.CardsMenu.slide_ticks,
        .off => anim.t < sim.CardsMenu.off_ticks,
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

fn free_slot_of(c: sim.Binder) ?u8 {
    for (c.worn, 0..) |w, i| if (w == null) return @intCast(i);
    return null;
}

fn gold_slot_of(c: sim.Binder) ?u8 {
    for (c.worn, 0..) |w, i| if (w) |card| if (sim.cards.info(card).gold) return @intCast(i);
    return null;
}

fn check_put_on(a: MenuKey, card: sim.cards.Id, b: MenuKey) Fail!void {
    const free = free_slot_of(a.cards) orelse {
        if (b.picking != card or b.slot != 0 or b.anim != null) {
            return menu_fail("a full belt must open the pick on slot 0", a, b, true);
        }
        return;
    };
    if (spec_wear(a.cards, card, free, true) == .worn) {
        const anim = b.anim orelse return menu_fail("a free slot without a flight", a, b, true);
        if (anim.slot != free or anim.card != card or b.picking != null) {
            return menu_fail("a free slot flight off the spec", a, b, true);
        }
        return;
    }
    const gold = gold_slot_of(a.cards) orelse {
        return menu_fail("a refusal without a gold", a, b, true);
    };
    if (b.picking != card or b.slot != gold or b.anim != null) {
        return menu_fail("a gold on a free slot must open the pick on the gold", a, b, true);
    }
}

fn check_menu_step(a: MenuKey, in: sim.CardsMenu.Input, may: bool, b: MenuKey) Fail!void {
    try check_places(b);
    try check_state(a.cards, .{ .ready = all_cards[0] }, b.cards);
    if (a.anim) |anim| {
        if (a.pocket != b.pocket or a.picking != b.picking or a.slot != b.slot) {
            return menu_fail("input moved the menu during a flight", a, b, may);
        }
        const next = anim.t + 1;
        if (next >= anim.ticks()) {
            if (b.anim != null) return menu_fail("a flight that never ends", a, b, may);
        } else if (b.anim == null or b.anim.?.t != next or b.anim.?.card != anim.card or
            b.anim.?.slot != anim.slot or b.anim.?.way != anim.way)
        {
            return menu_fail("a flight off its timeline", a, b, may);
        }
        var want = a.cards;
        const landing = sim.CardsMenu.lift_ticks + sim.CardsMenu.turn_ticks +
            sim.CardsMenu.slide_ticks;
        if (anim.way == .wear and next == landing) {
            if (want.worn[anim.slot]) |old| want.down.remove(old);
            want.worn[anim.slot] = anim.card;
        }
        if (!std.meta.eql(want, b.cards)) {
            return menu_fail("cards moved off the timeline", a, b, may);
        }
        return;
    }
    const off_start = blk: {
        if (a.picking != null or !in.confirm) break :blk false;
        const card = sim.CardsMenu.card_at(a.pocket) orelse break :blk false;
        break :blk a.cards.owned.contains(card) and worn_at(a.cards, card) and may;
    };
    if (!off_start and !std.meta.eql(a.cards, b.cards)) {
        return menu_fail("cards changed outside a take off", a, b, may);
    }
    if (!in.confirm and b.anim != null) return menu_fail("a flight without a confirm", a, b, may);
    if (a.picking == null and in.confirm) {
        const card = sim.CardsMenu.card_at(a.pocket);
        const owned = card != null and a.cards.owned.contains(card.?);
        if (owned and worn_at(a.cards, card.?) and may) {
            const slot = a.cards.slot_of(card.?).?;
            var want = a.cards;
            want.worn[slot] = null;
            want.down.remove(card.?);
            if (!std.meta.eql(want, b.cards)) {
                return menu_fail("a take off off the spec", a, b, may);
            }
            const anim = b.anim orelse return menu_fail("a take off without a flight", a, b, may);
            if (anim.way != .off or anim.card != card.? or anim.slot != slot or anim.t != 0) {
                return menu_fail("a take off flight off the spec", a, b, may);
            }
        } else if (b.anim) |anim| {
            if (!owned or !may or anim.way != .wear) return menu_fail("a stray flight", a, b, may);
            if (anim.t != 0 or !std.meta.eql(a.cards, b.cards)) {
                return menu_fail("a wear began off the spec", a, b, may);
            }
        }
        if (owned and may and !worn_at(a.cards, card.?)) try check_put_on(a, card.?, b);
    }
    if (a.picking) |card| if (in.confirm and !in.back) {
        const want = spec_wear(a.cards, card, a.slot, may) == .worn;
        if (want != (b.anim != null)) return menu_fail("a pick off the spec", a, b, may);
        if (want and (b.picking != null or b.anim.?.slot != a.slot or b.anim.?.card != card)) {
            return menu_fail("a pick flight off the spec", a, b, may);
        }
        if (!want and (b.picking != card or b.slot != a.slot)) {
            return menu_fail("a refused pick closed", a, b, may);
        }
    };
}

const MenuWalked = struct { states: usize, offs: usize, golds_opened: usize };

fn walk_menu(gpa: std.mem.Allocator, owned: sim.Binder.Set) !MenuWalked {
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
        const a = queue.items[head];
        try check_places(a);
        for (menu_actions) |in| for ([_]bool{ false, true }) |may| {
            var cards = a.cards;
            var m = menu_of(a);
            _ = m.step(&cards, may, in);
            const b = key_of(cards, m);
            try check_menu_step(a, in, may, b);
            offs += @intFromBool(b.anim != null and b.anim.?.way == .off and b.anim.?.t == 0);
            if (a.anim == null and a.picking == null and b.picking != null and
                free_slot_of(a.cards) != null) golds_opened += 1;
            const entry = try seen.getOrPut(gpa, b);
            if (!entry.found_existing) try queue.append(gpa, b);
        };
    }
    return .{ .states = seen.count(), .offs = offs, .golds_opened = golds_opened };
}

test "card menu: a card is never in two places or lost, belt and binder agree at every tick" {
    const gpa = std.testing.allocator;
    const sets = [_]sim.Binder.Set{
        .initMany(&.{ .slow_soul, .homesick, .short_fuse, .haki }),
        .initMany(&.{ .homesick, .dont_stop, .short_fuse, .slow_soul }),
        sim.Binder.dev().owned,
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
