// exhaustive state exploration of the player's move logic (playbooks/verify.txt, tier 1):
// every state reachable from the start under every input class, each one checked. A finite
// abstraction of Player (position, the drawing clock and fields the logic never reads in a
// state left out, counters clamped where the logic stops telling them apart), so a pass is
// a proof for the logic, not a sample.
const std = @import("std");
const sim = @import("sim");
const Player = sim.Player;
const combat = sim.combat;
const Press = combat.Press;

const center = [2]f32{ 48 * 16, 32 * 16 };
const empty: sim.world.Solid = @splat(false);
// a cap far above what the logic can reach: hitting it means the abstraction leaks
const max_states = 1 << 20;

/// The logic state: equal keys behave the same under every input (see `key`).
const Key = struct {
    mode: Player.Mode,
    mode_ticks: u32,
    move: combat.Move,
    buffered: Press,
    buffer_age: u8,
    hold: bool,
    charge_from: combat.Move,
    since_roll: u16,
    running: u16,
    wolf: bool,
    morph_to: bool,
    weapon: combat.Weapon,
};

fn key(p: *const Player) Key {
    const attack = p.mode == .attack;
    return .{
        .mode = p.mode,
        // free stances count ticks only for the drawing
        .mode_ticks = if (free(p.mode)) 0 else p.mode_ticks,
        .move = if (attack) p.move else .light1,
        .buffered = p.buffered,
        .buffer_age = if (p.buffered == .none) 0 else @min(p.buffer_age, combat.buffer_ticks + 1),
        .hold = attack and p.hold,
        .charge_from = if (attack and p.move == .charge) p.charge_from else .light1,
        .since_roll = @min(p.since_roll, combat.roll_attack_grace + 1),
        // read only from a run (every move ends through idle before a pick)
        .running = if (p.mode == .run) @min(p.running, combat.sprint_min) else 0,
        .wolf = p.wolf,
        .morph_to = p.mode == .morph and p.morph_to,
        .weapon = p.weapon,
    };
}

fn free(m: Player.Mode) bool {
    return m == .idle or m == .walk or m == .run;
}

// facing and direction only move the player (position, roll velocity), the logic reads
// whether it moves: one direction stands for all
const dirs = [_][2]i2{ .{ 0, 0 }, .{ 1, 0 } };
const presses = std.enums.values(Press);
const Extra = enum { none, swap, morph };
// stamina and mana: both there, an empty bar, no mana
const Bars = struct { tired: bool, mana: f32 };
const bars = [_]Bars{
    .{ .tired = false, .mana = 100 },
    .{ .tired = true, .mana = 100 },
    .{ .tired = false, .mana = 0 },
};

fn inputCount() usize {
    return dirs.len * 2 * presses.len * 2 * bars.len * 2 * 3;
}

fn inputAt(i: usize) Player.Input {
    var r = i;
    const d = dirs[r % dirs.len];
    r /= dirs.len;
    const run = r % 2 == 1;
    r /= 2;
    const press = presses[r % presses.len];
    r /= presses.len;
    const held = r % 2 == 1;
    r /= 2;
    const b = bars[r % bars.len];
    r /= bars.len;
    const riposte = r % 2 == 1;
    r /= 2;
    const extra: Extra = @fromBackingInt(@intCast(r % 3));
    return .{
        .x = d[0],
        .y = d[1],
        .run = run,
        .press = press,
        .attack_held = held,
        .tired = b.tired,
        .mana = b.mana,
        .riposte_ok = riposte,
        .swap = extra == .swap,
        .morph = extra == .morph,
    };
}

fn step(p: Player, in: Player.Input) Player {
    var n = p;
    n.pos = center;
    n.prev_pos = center;
    n.update(in, &empty);
    return n;
}

const Fail = error{Invariant};

fn fail(comptime what: []const u8, p: Player, in: Player.Input, n: Player) Fail {
    std.debug.print("invariant: " ++ what ++ "\n  from {any}\n  input {any}\n  to {any}\n", .{
        key(&p), in, key(&n),
    });
    return error.Invariant;
}

// every transition: what a tick may do
fn checkStep(p: Player, in: Player.Input, n: Player) Fail!void {
    if (n.started == null and n.spend != 0) return fail("spend without a start", p, in, n);
    if (n.spend < 0) return fail("negative spend", p, in, n);
    if (n.buffered != .none and n.buffer_age > combat.buffer_ticks)
        return fail("a press older than the buffer waits", p, in, n);
    if (n.mode == .attack) {
        const s = n.spec();
        const limit = if (n.move == .charge) combat.charge_max else s.total();
        if (n.mode_ticks >= limit) return fail("a move past its end", p, in, n);
        if (n.wolf and n.move == .parry) return fail("the wolf parries", p, in, n);
    }
    if (n.mode == .roll and n.mode_ticks >= Player.roll_ticks)
        return fail("a roll past its end", p, in, n);
    if (n.started) |m| {
        const s = combat.spec(n.fighter(), m);
        const upgrade = p.mode == .attack and p.move == .charge;
        if (!upgrade and s.mana > in.mana) return fail("a spell without mana", p, in, n);
        if (!upgrade and in.tired and s.stamina > 0 and m != .riposte)
            return fail("a paid move on an empty bar", p, in, n);
    }
    // a swap happens only once the player is free this tick (a move may end on it)
    const freed = free(n.mode) or n.started != null or n.mode == .roll;
    if (n.swapped and (p.wolf or !freed)) return fail("a swap outside a free stance", p, in, n);
}

// the longest any move, roll or change can keep the player busy with no input
const busy_max = combat.charge_max + 200 + Player.morph_in + Player.roll_ticks;

const KeySet = std.AutoHashMapUnmanaged(Key, void);

// with nothing pressed, every state comes back to a free stance (states known to settle
// end the walk early)
fn checkSettles(gpa: std.mem.Allocator, settled: *KeySet, p: Player) !void {
    var path: [busy_max]Key = undefined;
    var n = p;
    for (0..busy_max) |i| {
        const k = key(&n);
        if (free(n.mode) or settled.contains(k)) {
            for (path[0..i]) |done| try settled.put(gpa, done, {});
            return;
        }
        path[i] = k;
        n = step(n, .{});
    }
    return fail("never settles with no input", p, .{}, n);
}

// from a free stance a press with the bars full starts its move on this very tick
fn checkFreePress(p: Player) Fail!void {
    if (!free(p.mode)) return;
    for (presses) |press| {
        if (press == .none or (press == .parry and p.wolf)) continue;
        const in: Player.Input = .{ .press = press, .mana = combat.max_mana };
        const n = step(p, in);
        if (n.started == null and n.mode != .roll)
            return fail("a press from a free stance dropped", p, in, n);
    }
}

test "player logic: every reachable state keeps the invariants, settles, takes presses" {
    const gpa = std.testing.allocator;
    var seen: KeySet = .empty;
    defer seen.deinit(gpa);
    var settled: KeySet = .empty;
    defer settled.deinit(gpa);
    var queue: std.ArrayList(Player) = .empty;
    defer queue.deinit(gpa);

    const start = Player.init(center);
    try seen.put(gpa, key(&start), {});
    try queue.append(gpa, start);
    var head: usize = 0;
    var steps: usize = 0;
    while (head < queue.items.len) : (head += 1) {
        const p = queue.items[head];
        try checkSettles(gpa, &settled, p);
        try checkFreePress(p);
        for (0..inputCount()) |i| {
            const in = inputAt(i);
            const n = step(p, in);
            steps += 1;
            try checkStep(p, in, n);
            const gop = try seen.getOrPut(gpa, key(&n));
            if (gop.found_existing) continue;
            if (seen.count() > max_states) {
                var by_mode = std.EnumArray(Player.Mode, usize).initFill(0);
                var it = seen.keyIterator();
                while (it.next()) |k| by_mode.getPtr(k.mode).* += 1;
                std.debug.print("state space over {d}: {any}\n", .{ max_states, by_mode.values });
                return error.StateSpaceTooBig;
            }
            try queue.append(gpa, n);
        }
    }
    std.debug.print("player logic: {d} states, {d} transitions\n", .{ seen.count(), steps });
    try std.testing.expect(seen.count() > 1000);
}
