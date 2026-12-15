//! exhaustive walk of the trigger cards: Slow Soul, Homesick, Ring True worn, swapped, fired

const std = @import("std");
const sim = @import("sim");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");

const most = sim.Player.roll_ticks + sim.CardSlowSoul.stays_ticks;

const SoulSlot = enum { empty, soul, other };
const HomeSlot = enum { empty, home, other };
const RingSlot = enum { empty, ring, other };

// counters the logic reads only as run out or not and writes only to a constant or one step on
// (the image's and the spared ticks, the face down clocks, the hit window) are pinned to their
// slowest value while they run, with a twin one tick before they run out (verify.txt)
const Key = struct {
    soul_slot: SoulSlot,
    home_slot: HomeSlot,
    ring_slot: RingSlot,
    soul_down: bool,
    home_down: bool,
    ring_down: bool,
    soul_down_left: u16,
    home_down_left: u16,
    ring_down_left: u16,
    left: u16,
    spared: u8,
    since: u8,
    // health lost by a hit the image did not take, seen by the worn cards next tick
    pending: bool,
    trail: bool,
};

const Input = enum {
    none,
    roll,
    hit,
    roll_hit,
    parry,
    wear_soul,
    wear_home,
    soul_off,
    home_off,
    other_on_soul,
    other_on_home,
    wear_ring,
    ring_off,
    other_on_ring,
};

const Overworld = struct { cards: sim.CardBinder, worn: sim.CardWorn, pending: bool };
const others = [3]sim.card.Id{ .haki, .still_frame, .billardo };

const image_stub = engine_sheet_cell.sprite(0, 0, 0, 1, 2);

fn world_of(k: Key) Overworld {
    var cards: sim.CardBinder = .{
        .owned = .initMany(&(.{ .slow_soul, .homesick, .ring_true } ++ others)),
    };
    cards.worn[0] = switch (k.soul_slot) {
        .empty => null,
        .soul => .slow_soul,
        .other => others[0],
    };
    cards.worn[1] = switch (k.home_slot) {
        .empty => null,
        .home => .homesick,
        .other => others[1],
    };
    cards.worn[2] = switch (k.ring_slot) {
        .empty => null,
        .ring => .ring_true,
        .other => others[2],
    };
    if (k.soul_down) cards.down.insert(.slow_soul);
    if (k.home_down) cards.down.insert(.homesick);
    if (k.ring_down) cards.down.insert(.ring_true);
    var worn: sim.CardWorn = .{};
    worn.down_left.set(.slow_soul, k.soul_down_left);
    worn.down_left.set(.homesick, k.home_down_left);
    worn.down_left.set(.ring_true, k.ring_down_left);
    const image: ?engine_shader_layout.Sprite = if (k.left > 0) image_stub else null;
    worn.soul = .{ .image = image, .left = k.left, .spared = k.spared };
    worn.home = .{ .since_hit = k.since, .len = @intFromBool(k.trail) };
    return .{ .cards = cards, .worn = worn, .pending = k.pending };
}

fn key_of(w: Overworld) Key {
    const soul_slot: SoulSlot = if (w.cards.worn[0]) |c|
        (if (c == .slow_soul) .soul else .other)
    else
        .empty;
    const home_slot: HomeSlot = if (w.cards.worn[1]) |c|
        (if (c == .homesick) .home else .other)
    else
        .empty;
    const ring_slot: RingSlot = if (w.cards.worn[2]) |c|
        (if (c == .ring_true) .ring else .other)
    else
        .empty;
    std.debug.assert((w.worn.soul.image != null) == (w.worn.soul.left > 0));
    return .{
        .soul_slot = soul_slot,
        .home_slot = home_slot,
        .ring_slot = ring_slot,
        .soul_down = w.cards.is_down(.slow_soul),
        .home_down = w.cards.is_down(.homesick),
        .ring_down = w.cards.is_down(.ring_true),
        .soul_down_left = w.worn.down_left.get(.slow_soul),
        .home_down_left = w.worn.down_left.get(.homesick),
        .ring_down_left = w.worn.down_left.get(.ring_true),
        .left = w.worn.soul.left,
        .spared = w.worn.soul.spared,
        .since = w.worn.home.since_hit,
        .pending = w.pending,
        .trail = w.worn.home.len > 0,
    };
}

const Step = struct {
    soak: sim.CardSlowSoul.Soak = .none,
    out: sim.CardWorn.Out = .{},
    rang: bool = false,
};

fn ticks(in: Input) bool {
    return switch (in) {
        .none, .roll, .hit, .roll_hit, .parry => true,
        .wear_soul,
        .wear_home,
        .soul_off,
        .home_off,
        .other_on_soul,
        .other_on_home,
        .wear_ring,
        .ring_off,
        .other_on_ring,
        => false,
    };
}

fn apply(w: *Overworld, in: Input) Step {
    const c = &w.cards;
    switch (in) {
        .wear_soul => _ = c.wear(.slow_soul, 0, true),
        .wear_home => _ = c.wear(.homesick, 1, true),
        .soul_off => _ = c.take_off(0, true),
        .home_off => _ = c.take_off(1, true),
        .other_on_soul => _ = c.wear(others[0], 0, true),
        .other_on_home => _ = c.wear(others[1], 1, true),
        .wear_ring => _ = c.wear(.ring_true, 2, true),
        .ring_off => _ = c.take_off(2, true),
        .other_on_ring => _ = c.wear(others[2], 2, true),
        .none, .roll, .hit, .roll_hit, .parry => {
            const rolled = in == .roll or in == .roll_hit;
            var s: Step = .{};
            s.out = w.worn.tick(c, .{}, .{
                .rolled = if (rolled) image_stub else null,
                .lost_health = w.pending,
            });
            w.pending = false;
            if (in == .hit or in == .roll_hit) {
                s.soak = w.worn.take_hit(c);
                w.pending = s.soak == .none;
            }
            if (in == .parry) s.rang = w.worn.clang(c, .{});
            return s;
        },
    }
    return .{};
}

fn check(a: Key, in: Input, s: Step, b: Key) !void {
    const t = std.testing;
    try t.expect(!b.soul_down or b.soul_down_left > 0);
    try t.expect(!b.home_down or b.home_down_left > 0);
    try t.expect(!b.ring_down or b.ring_down_left > 0);
    if (!ticks(in)) {
        try t.expect(s.soak == .none and s.out.home == null and !s.rang);
        try t.expect(b.left == a.left and b.spared == a.spared and b.since == a.since);
        return;
    }
    const rolled = in == .roll or in == .roll_hit;
    const hit = in == .hit or in == .roll_hit;
    try t.expect(b.left == 0 or b.soul_slot == .soul);
    try t.expectEqual(hit and s.soak == .none, b.pending);

    const soul_armed = a.soul_slot == .soul and (!a.soul_down or a.soul_down_left == 1);
    const image_lasts = a.left > 1 and a.soul_slot == .soul;
    const spared = a.spared > 1 and a.soul_slot == .soul;
    const fresh_image = rolled and soul_armed;
    if (s.soak == .took) {
        try t.expect(
            hit and a.soul_slot == .soul and b.soul_down and b.soul_down_left ==
                sim.CardWorn.face_down_ticks,
        );
        try t.expect(b.left == 0 and b.spared == sim.CardSlowSoul.spared_ticks);
    }
    if (s.soak == .spared) try t.expect(hit and spared);
    if (hit and s.soak == .none) try t.expect(!image_lasts and !fresh_image and !spared);
    if (hit and (image_lasts or fresh_image) and !spared) try t.expect(s.soak == .took);
    if (fresh_image and !hit) try t.expect(b.left == most);
    if (!fresh_image and s.soak != .took) {
        try t.expect(b.left == if (a.soul_slot == .soul) a.left -| 1 else 0);
    }

    const home_armed = a.home_slot == .home and (!a.home_down or a.home_down_left == 1);
    const since: u8 = if (a.pending) 0 else @min(a.since + 1, sim.CardHomesick.window_ticks);
    const snaps = rolled and home_armed and since < sim.CardHomesick.window_ticks;
    try t.expectEqual(snaps, s.out.home != null);
    if (snaps) {
        try t.expect(
            b.home_down and b.home_down_left == sim.CardWorn.face_down_ticks and b.since ==
                sim.CardHomesick.window_ticks,
        );
    } else try t.expectEqual(since, b.since);
    try t.expect(b.trail);

    const ring_armed = a.ring_slot == .ring and (!a.ring_down or a.ring_down_left == 1);
    try t.expectEqual(in == .parry and ring_armed, s.rang);
    if (s.rang) try t.expect(b.ring_down and b.ring_down_left == sim.CardWorn.face_down_ticks);
    if (!s.rang and b.ring_slot == .ring) {
        try t.expect(b.ring_down == (a.ring_down and a.ring_down_left > 1));
    }
}

fn twin(comptime T: type, v: T, slow: T, bit: bool) T {
    if (v <= 1) return v;
    return if (bit) 1 else slow;
}

fn pinned(k: Key) [64]Key {
    var out: [64]Key = @splat(k);
    for (&out, 0..) |*o, bits| {
        o.left = twin(u16, k.left, most, bits & 1 != 0);
        o.spared = twin(u8, k.spared, sim.CardSlowSoul.spared_ticks, bits & 2 != 0);
        o.soul_down_left = twin(
            u16,
            k.soul_down_left,
            sim.CardWorn.face_down_ticks,
            bits & 4 != 0,
        );
        o.home_down_left = twin(
            u16,
            k.home_down_left,
            sim.CardWorn.face_down_ticks,
            bits & 8 != 0,
        );
        o.ring_down_left = twin(
            u16,
            k.ring_down_left,
            sim.CardWorn.face_down_ticks,
            bits & 32 != 0,
        );
        if (k.since > 0 and k.since < sim.CardHomesick.window_ticks -
            1) o.since = if (bits & 16 != 0) sim.CardHomesick.window_ticks - 1 else 0;
    }
    return out;
}

test "worn cards: every reachable state of the trigger cards; one use each, always stand up" {
    const t = std.testing;
    var seen: std.AutoHashMap(Key, void) = .init(t.allocator);
    defer seen.deinit();
    var todo: std.ArrayList(Key) = .empty;
    defer todo.deinit(t.allocator);
    const first = key_of(.{ .cards = .{}, .worn = .{}, .pending = false });
    try seen.put(first, {});
    try todo.append(t.allocator, first);
    var transitions: usize = 0;
    while (todo.pop()) |a| {
        for (std.enums.values(Input)) |in| {
            var w = world_of(a);
            const s = apply(&w, in);
            const b = key_of(w);
            transitions += 1;
            check(a, in, s, b) catch |e| {
                std.debug.print("cards walk: {any}\n  {t} {any}\n  -> {any}\n", .{ a, in, s, b });
                return e;
            };
            for (pinned(b)) |k| if (!seen.contains(k)) {
                try seen.put(k, {});
                try todo.append(t.allocator, k);
            };
        }
    }
    std.debug.print("cards walk: {d} states, {d} transitions\n", .{ seen.count(), transitions });
    const bound = @max(
        most,
        sim.CardSlowSoul.spared_ticks,
        sim.CardWorn.face_down_ticks,
        sim.CardHomesick.window_ticks,
    ) + 1;
    var it = seen.keyIterator();
    while (it.next()) |k| {
        var w = world_of(k.*);
        var n: usize = 0;
        while (true) : (n += 1) {
            const s = key_of(w);
            const busy = s.left > 0 or s.spared > 0 or s.soul_down or s.home_down or
                s.ring_down or s.soul_down_left > 0 or s.home_down_left > 0 or
                s.ring_down_left > 0 or s.pending or s.since < sim.CardHomesick.window_ticks;
            if (!busy) break;
            try t.expect(n <= bound);
            _ = apply(&w, .none);
        }
    }
}
