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
    form: Player.FormId,
    morph_to: Player.FormId,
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
        .form = p.form,
        .morph_to = if (p.mode == .morph) p.morph_to else .human,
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
    const unstarted_spend = n.events.started == null and n.events.spend != 0;
    if (unstarted_spend) return fail("spend without a start", p, in, n);
    if (n.events.spend < 0) return fail("negative spend", p, in, n);
    // nothing costs stamina on an empty bar, a charge let go included
    if (in.tired and n.events.spend > 0) return fail("stamina spent on an empty bar", p, in, n);
    if (n.buffered != .none and n.buffer_age > combat.buffer_ticks)
        return fail("a press older than the buffer waits", p, in, n);
    if (n.mode == .attack) {
        const s = n.spec();
        const limit = if (n.move == .charge) combat.charge_max else s.total();
        if (n.mode_ticks >= limit) return fail("a move past its end", p, in, n);
        if (n.move == .parry and !n.shape().can_parry)
            return fail("a form parries that cannot", p, in, n);
    }
    if (n.mode == .roll and n.mode_ticks >= Player.roll_ticks)
        return fail("a roll past its end", p, in, n);
    if (n.events.started) |m| {
        const s = combat.spec(n.fighter(), m);
        const upgrade = p.mode == .attack and p.move == .charge;
        if (!upgrade and s.mana > in.mana) return fail("a spell without mana", p, in, n);
        if (!upgrade and in.tired and s.stamina > 0 and m != .riposte)
            return fail("a paid move on an empty bar", p, in, n);
    }
    // a swap happens only once the player is free this tick (a move may end on it)
    const freed = free(n.mode) or n.events.started != null or n.mode == .roll;
    if (n.events.swapped and (p.shape().weapon != null or !freed))
        return fail("a swap outside a free stance", p, in, n);
}

// the longest any move, roll or change can keep the player busy with no input
const busy_max = combat.charge_max + 200 + Player.morph_in_ticks + Player.roll_ticks;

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
        if (press == .none or (press == .parry and !p.shape().can_parry)) continue;
        const in: Player.Input = .{ .press = press, .mana = combat.max_mana };
        const n = step(p, in);
        if (n.events.started == null and n.mode != .roll)
            return fail("a press from a free stance dropped", p, in, n);
    }
}

// one worker's share of a level: steps and checks every input of its states; successors
// not in `seen` (frozen while the level runs) are kept for the merge, each once
const Worker = struct {
    states: []const Player,
    seen: *const KeySet,
    found: std.ArrayList(Player) = .empty,
    mine: KeySet = .empty,
    steps: usize = 0,
    err: ?anyerror = null,

    fn run(w: *Worker, gpa: std.mem.Allocator) void {
        w.walk(gpa) catch |e| {
            w.err = e;
        };
    }

    fn walk(w: *Worker, gpa: std.mem.Allocator) !void {
        for (w.states) |p| {
            try checkFreePress(p);
            for (0..inputCount()) |i| {
                const in = inputAt(i);
                const n = step(p, in);
                w.steps += 1;
                try checkStep(p, in, n);
                const k = key(&n);
                if (w.seen.contains(k)) continue;
                const gop = try w.mine.getOrPut(gpa, k);
                if (!gop.found_existing) try w.found.append(gpa, n);
            }
        }
    }
};

// threads for the walk: a few, the build runs beside it
const max_workers = 8;

test "player logic: every reachable state keeps the invariants, settles, takes presses" {
    const gpa = std.heap.smp_allocator;
    var seen: KeySet = .empty;
    defer seen.deinit(gpa);
    var settled: KeySet = .empty;
    defer settled.deinit(gpa);
    var queue: std.ArrayList(Player) = .empty;
    defer queue.deinit(gpa);

    const start = Player.init(center);
    try seen.put(gpa, key(&start), {});
    try queue.append(gpa, start);
    const n_workers = @min(max_workers, std.Thread.getCpuCount() catch 1);
    var workers: [max_workers]Worker = undefined;
    var threads: [max_workers]std.Thread = undefined;
    var level: usize = 0;
    var steps: usize = 0;
    while (level < queue.items.len) {
        const end = queue.items.len;
        for (queue.items[level..end]) |p| try checkSettles(gpa, &settled, p);
        const share = (end - level + n_workers - 1) / n_workers;
        for (0..n_workers) |t| {
            const from = @min(end, level + t * share);
            const to = @min(end, from + share);
            workers[t] = .{ .states = queue.items[from..to], .seen = &seen };
            threads[t] = try std.Thread.spawn(.{}, Worker.run, .{ &workers[t], gpa });
        }
        for (threads[0..n_workers]) |t| t.join();
        level = end;
        for (workers[0..n_workers]) |*w| {
            defer w.found.deinit(gpa);
            defer w.mine.deinit(gpa);
            if (w.err) |e| return e;
            steps += w.steps;
            for (w.found.items) |n| {
                const gop = try seen.getOrPut(gpa, key(&n));
                if (gop.found_existing) continue;
                try queue.append(gpa, n);
            }
        }
        if (seen.count() > max_states) {
            var by_mode = std.EnumArray(Player.Mode, usize).initFill(0);
            var it = seen.keyIterator();
            while (it.next()) |k| by_mode.getPtr(k.mode).* += 1;
            std.debug.print("state space over {d}: {any}\n", .{ max_states, by_mode.values });
            return error.StateSpaceTooBig;
        }
    }
    // 253k states, 219M transitions on 2026-12-02: far fewer means the inputs stopped reaching
    try std.testing.expect(seen.count() > 100_000 and steps > 100_000_000);
}

// robots (src/game/robots.zig), every kind with the same invariants: the logic state is state,
// timer, hp, poise, whether the bar rests and the attack it is in; position, aim and face only
// move or turn the body. The player stands in one distance band per tick (one inside each of
// the row's ranges), the game's events follow with its own guards: a hit on a living robot
// (damage: none for a howl, some, or all it has left; poise 0 to a whole bar: more takes the
// same branches; from in front and from behind where the row tells them apart), parried (a
// parryable lunge) or landed only on a lunging one.
// Two counters stay out of the main walk, each read only where it runs out: the rest (update
// reads it as "rests" and "runs out on this tick", hit and the reset only write it) and the hp
// (hit reads it as "nothing left", the reset only writes it). So a resting bar is pinned to its
// row's rest and a free refill stands for the tick it runs out; a living robot is pinned to its
// row's hp and a hit takes none, some (one) or all of it. Every concrete step has a twin step
// there, and the main walk's checks hold on every concrete run (playbooks/verify.txt). The bar
// walk checks the rest's own rules, the grazer's exact walk every concrete step's twin.
const robots = sim.robots;
const robot_home = [2]f32{ 40 * 16, 30 * 16 };
const RobotEvent = enum { none, hit, parried, landed };
const robot_busy_max = 400;
// the states each kind reaches: another count means the logic or the abstraction changed
const robot_states = std.EnumArray(robots.Kind, usize).init(.{
    .grazer = 696,
    .crab = 2759,
    .collie = 1039,
    .banger = 5459,
    .tripod = 42982,
});
// the grazer with the rest and hp counted (as the main walk was before the pins, 2026-12-03)
const grazer_exact_states = 73962;
// a hitter stands this far in front of the robot's middle, or behind it
const hitter_px = 30;

// one distance inside each of the row's ranges: under each attack's reach (closest first),
// spotted, past give up (`away`: it calms), past the reset (`far`: it goes home)
const Bands = struct {
    all: [8]f32 = undefined,
    n: usize = 0,
    away: f32,
    far: f32,
};

fn bands(c: *const robots.Creature) Bands {
    const s = c.senses;
    const reset = robots.reset_px;
    var b: Bands = .{ .away = (s.give_up + reset) / 2, .far = reset * 2 };
    var near: f32 = 0;
    for (c.attacks) |a| {
        b.all[b.n] = (near + a.reach) / 2;
        b.n += 1;
        near = a.reach;
    }
    for ([_]f32{ (near + s.spot) / 2, (s.spot + s.give_up) / 2, b.away, b.far }) |d| {
        b.all[b.n] = d;
        b.n += 1;
    }
    return b;
}

const RobotKey = struct {
    kind: robots.Kind,
    state: robots.State,
    timer: u16,
    // in the main walk 0 or the row's hp (pinned): a flag
    hp: u8,
    poise: u8,
    // in the main walk 0 or the row's rest (pinned): a flag
    rest: u8,
    // read only in a wind up, a snap and a gap (a recover's ticks are set as it starts)
    pick: u8,
    // a beam kind's count and the ticks it has not seen the player (counted, not pinned: the
    // burst comes on one exact tick)
    count: u8,
    lost: u8,
};

fn robotKey(r: *const robots.Robots) RobotKey {
    const s = r.state[0];
    const attacking = s == .windup or s == .lunge or s == .gap or s == .again;
    return .{
        .kind = r.kind[0],
        .state = s,
        .timer = r.timer[0],
        .hp = r.hp[0],
        .poise = r.poise[0],
        .rest = r.poise_rest[0],
        .pick = if (attacking) r.pick[0] else 0,
        .count = r.count[0],
        .lost = r.lost[0],
    };
}

const Blow = struct { damage: u8 = 0, poise: u8 = 0, back: bool = false };

// the player `band` px right of the robot standing at home
fn robotTarget(r: *const robots.Robots, band: f32) [2]f32 {
    var n = r.*;
    n.pos[0] = robot_home;
    const mid = n.middle(0);
    return .{ mid[0] + band, mid[1] };
}

// a tick of the robot at home against the player at `at`
fn robotTick(r: robots.Robots, at: [2]f32) robots.Robots {
    var n = r;
    n.pos[0] = robot_home;
    _ = n.update(0, at, 0, &empty);
    return n;
}

// a beam kind at home sees the player at `at` (what its tick reads)
fn robotSees(r: robots.Robots, at: [2]f32) bool {
    var n = r;
    n.pos[0] = robot_home;
    return n.sees(0, at);
}

// the game's event after the tick, with the game's guards
fn robotEvent(r: robots.Robots, at: [2]f32, ev: RobotEvent, blow: Blow) robots.Robots {
    var n = r;
    switch (ev) {
        .none => {},
        .hit => if (n.alive(0)) {
            const m = n.middle(0);
            const f = n.face[0];
            const side: f32 = if (blow.back) -hitter_px else hitter_px;
            _ = n.hit(0, .{ m[0] + f[0] * side, m[1] + f[1] * side }, blow.damage, blow.poise);
        },
        .parried => if (n.lunging(0) and n.strike(0).parry) n.parried(0, at),
        .landed => if (n.lunging(0)) n.landed(0),
    }
    return n;
}

fn robotStep(r: robots.Robots, band: f32, ev: RobotEvent, blow: Blow) robots.Robots {
    const at = robotTarget(&r, band);
    return robotEvent(robotTick(r, at), at, ev, blow);
}

// a robot as the main walk keeps it: a resting bar at its row's whole rest (the slowest
// refill), a living robot at its row's whole hp
fn pinned(c: *const robots.Creature, r: robots.Robots) robots.Robots {
    var n = r;
    if (n.poise_rest[0] > 0) n.poise_rest[0] = c.rest;
    if (n.hp[0] > 0) n.hp[0] = c.hp;
    return n;
}

// the damage class of a hit taking `damage` from a robot with `hp` left after its tick: none,
// some (1) or all (the row's hp)
fn damageClass(c: *const robots.Creature, hp: u8, damage: u8) u8 {
    return if (damage >= hp) c.hp else @min(damage, 1);
}

fn robotFail(
    comptime what: []const u8,
    a: RobotKey,
    band: f32,
    ev: RobotEvent,
    b: RobotKey,
) Fail {
    const fmt = "robot invariant: " ++ what ++ "\n  from {any}\n  band {d} event {s}\n  to {any}\n";
    std.debug.print(fmt, .{ a, band, @tagName(ev), b });
    return error.Invariant;
}

// the longest any state waits
fn longest(c: *const robots.Creature) u16 {
    var m: u16 = @max(robots.open_ticks, c.flip, c.death);
    if (c.guard) |g| m = @max(m, g.ticks);
    if (c.blast) |b| m = @max(m, b.wait + b.jitter, b.hiss, b.active, b.vent, b.turn);
    if (c.beam) |b| m = @max(m, b.plant, b.active, b.cool);
    for (0..c.attacks.len + @intFromBool(c.guard != null)) |k| {
        const a = c.attack(@intCast(k));
        m = @max(m, a.windup, a.active, a.gap, a.again, a.recover);
    }
    return m;
}

fn checkRobotStep(
    c: *const robots.Creature,
    a: RobotKey,
    seen: bool,
    band: f32,
    ev: RobotEvent,
    blow: Blow,
    b: RobotKey,
) Fail!void {
    if (b.hp > c.hp) return robotFail("hp over max", a, band, ev, b);
    if ((b.state == .down) != (b.hp == 0)) return robotFail("down and hp disagree", a, band, ev, b);
    // a bar is never empty (a break makes it whole), chipped exactly while it rests
    if (b.poise == 0 or b.poise > c.poise) return robotFail("poise out of its bar", a, band, ev, b);
    if ((b.poise < c.poise) != (b.rest > 0))
        return robotFail("a chipped bar without its rest", a, band, ev, b);
    // told by the walks that count the rest (the main walk pins it)
    if (b.rest > c.rest) return robotFail("a rest too long", a, band, ev, b);
    if (b.timer > longest(c)) return robotFail("a timer past the longest wait", a, band, ev, b);
    // the telegraph: a wind up starts full, a snap comes only out of a finished wind up or gap
    const at = c.attack(b.pick);
    if (b.state == .windup and a.state != .windup and b.timer != at.windup)
        return robotFail("a wind up cut short at its start", a, band, ev, b);
    const told = a.state == .windup and a.timer <= 1;
    if (b.state == .lunge and a.state != .lunge and !told)
        return robotFail("a lunge without its full telegraph", a, band, ev, b);
    // a gap after a first snap (one that lands on its first tick too)
    if (b.state == .gap and a.state != .gap and a.state != .lunge and !told)
        return robotFail("a gap without a first snap", a, band, ev, b);
    if (b.state == .again and a.state != .again and !(a.state == .gap and a.timer <= 1))
        return robotFail("a second snap without its whole gap", a, band, ev, b);
    // a guard's roll only attack comes only out of a whole guard (the row's own are told by
    // their length, robots.creature checks it)
    const guards = b.pick >= c.attacks.len;
    if (b.state == .windup and a.state != .windup and !at.parry and guards and
        !(a.state == .guard and a.timer <= 1))
        return robotFail("a roll only attack without its guard", a, band, ev, b);
    // after an attack the robot stands open to a counter (recover, open, on its back, stagger;
    // tucked by the counter's hits, its back and the heavies still open)
    const struck = a.state == .lunge or a.state == .again;
    const goes_on = b.state == .lunge or b.state == .gap or b.state == .again;
    const opening = switch (b.state) {
        .recover, .open, .flipped, .stagger, .down, .patrol => true,
        .guard => ev == .hit,
        else => false,
    };
    if (struck and !goes_on and !opening)
        return robotFail("a lunge not followed by an opening", a, band, ev, b);
    // tucked only by a chain's second hit, and it holds: a front hit under the hold takes nothing
    if (b.state == .guard and a.state != .guard and (ev != .hit or a.rest == 0))
        return robotFail("a guard without a chain", a, band, ev, b);
    if (a.state == .guard and b.state == .guard and ev == .hit and !blow.back and
        blow.poise < c.guard.?.holds and b.hp != a.hp)
        return robotFail("a guard that lets a light through", a, band, ev, b);
    // on its back only by a break, whole again
    if (b.state == .flipped and a.state != .flipped and
        !(ev == .hit and b.poise == c.poise and b.rest == 0))
        return robotFail("on its back without a break", a, band, ev, b);
    // a blast kind: the hiss only out of a whole wait braced, the bang only out of a whole hiss
    // (roll only, never cut short), then it vents (its opening) unless a hit knocks it off its
    // brace; the turn only after a whole vent
    if (b.state == .hiss and a.state != .hiss and !(a.state == .brace and a.timer <= 1))
        return robotFail("a hiss before its wait ran out", a, band, ev, b);
    if (b.state == .bang and a.state != .bang and !(a.state == .hiss and a.timer <= 1))
        return robotFail("a bang without its whole hiss", a, band, ev, b);
    const off_brace = b.state == .flipped or b.state == .stagger or b.state == .down;
    if (a.state == .bang and b.state != .bang and b.state != .vent and !off_brace)
        return robotFail("a bang not followed by its vent", a, band, ev, b);
    if (b.state == .turn and a.state != .turn and !(a.state == .vent and a.timer <= 1))
        return robotFail("a turn without its whole vent", a, band, ev, b);
    if (c.beam) |m| try checkBeamStep(m, a, seen, band, ev, b);
}

// a beam kind: a count starts at 0 out of its plant (or goes on after its kick), grows one a
// tick only while it sees the player, unseen it drops to the snow and past the grace it is lost
// (0); the burst only out of a whole count, then it cools unless a hit knocks it off; a count is
// kept only through its kick
fn checkBeamStep(
    m: robots.Beam,
    a: RobotKey,
    seen: bool,
    band: f32,
    ev: RobotEvent,
    b: RobotKey,
) Fail!void {
    const in_count = a.state == .count and b.state == .count;
    if (b.count > a.count and !(a.state == .count and seen and b.count == a.count + 1))
        return robotFail("a count that grows unseen or by leaps", a, band, ev, b);
    if (in_count and !seen and b.count > m.snow)
        return robotFail("a count past the snow with the player unseen", a, band, ev, b);
    if (b.lost > m.grace or (b.lost > 0 and b.state != .count))
        return robotFail("a lost count past its grace", a, band, ev, b);
    if (b.state == .count and a.state != .count and
        !(a.state == .plant and b.count == 0) and !(a.state == .chase and b.count == a.count))
        return robotFail("a count without its plant", a, band, ev, b);
    if (b.state == .burst and a.state != .burst and !(a.state == .count and b.count == m.count))
        return robotFail("a burst without its whole count", a, band, ev, b);
    const off = b.state == .stagger or b.state == .flipped or b.state == .down;
    if (a.state == .burst and b.state != .burst and b.state != .cool and !off)
        return robotFail("a burst not followed by its cool", a, band, ev, b);
    const kept = switch (b.state) {
        .count, .burst, .windup, .lunge, .recover => true,
        .chase => a.state == .recover,
        else => false,
    };
    if (b.count > 0 and !kept) return robotFail("a count kept outside its kick", a, band, ev, b);
    if (a.state == .chase and a.count > 0 and b.state != .count and b.count != 0)
        return robotFail("a kick that keeps its count from it", a, band, ev, b);
}

// with the player past give up, every robot calms down (patrol, a blast kind braced, or down
// for good) and its bar is whole again. Pinned, a bar waits its slowest refill: a shorter
// count calms no later
fn checkRobotCalms(c: *const robots.Creature, r: robots.Robots) Fail!void {
    const away = bands(c).away;
    const rest: robots.State = if (c.blast != null) .brace else .patrol;
    var n = r;
    for (0..robot_busy_max) |_| {
        const calm = n.state[0] == rest or n.state[0] == .down;
        if (calm and n.poise[0] == c.poise) return;
        n = robotStep(n, away, .none, .{});
    }
    const what = "never calms with the player away";
    return robotFail(what, robotKey(&r), away, .none, robotKey(&n));
}

// the abstraction on a concrete step from `r` to `n`: the main walk's twin (from `r` pinned,
// a refill exactly when the count runs out now, the hit's damage class) ends where `n` pinned
// does
fn checkTwin(
    c: *const robots.Creature,
    r: robots.Robots,
    band: f32,
    ev: RobotEvent,
    blow: Blow,
    n: robots.Robots,
) Fail!void {
    var from = pinned(c, r);
    if (r.poise_rest[0] == 1) from.poise_rest[0] = 1;
    const at = robotTarget(&r, band);
    var b = blow;
    b.damage = damageClass(c, robotTick(r, at).hp[0], blow.damage);
    const twin = pinned(c, robotStep(from, band, ev, b));
    const end = pinned(c, n);
    if (!std.meta.eql(robotKey(&twin), robotKey(&end)))
        return robotFail("a step the main walk misses", robotKey(&r), band, ev, robotKey(&n));
}

// the states a row can reach: a second snap, a guard, its back only if it has them
fn reachable(c: *const robots.Creature) std.EnumSet(robots.State) {
    var s: std.EnumSet(robots.State) = .full;
    var snaps = false;
    for (c.attacks) |a| snaps = snaps or a.gap > 0;
    if (c.guard) |g| snaps = snaps or g.then.gap > 0;
    if (!snaps) {
        s.remove(.gap);
        s.remove(.again);
    }
    if (c.guard == null) s.remove(.guard);
    if (c.flip == 0) s.remove(.flipped);
    // a blast kind never spots: it walks back to its spot and braces
    if (c.blast == null) {
        for ([_]robots.State{ .brace, .hiss, .bang, .vent, .turn }) |b| s.remove(b);
    } else s.remove(.alert);
    const beams = [_]robots.State{ .plant, .count, .burst, .cool, .fold };
    if (c.beam == null) for (beams) |b| s.remove(b);
    return s;
}

// main: rest and hp pinned, a free refill while the bar rests, hits by damage class; exact:
// both counted, every damage, every step checked against its twin in the main walk (the main
// walk checks the calms of both)
const Walk = enum { main, exact };

// every state a robot of kind `k` reaches under every band and event, each step checked
fn exploreRobot(gpa: std.mem.Allocator, k: robots.Kind, comptime walk: Walk) !usize {
    const c = robots.creatures.getPtrConst(k);
    var seen: std.AutoHashMapUnmanaged(RobotKey, void) = .empty;
    defer seen.deinit(gpa);
    var queue: std.ArrayList(robots.Robots) = .empty;
    defer queue.deinit(gpa);
    const start = robots.Robots.init(&.{robot_home}, &.{k});
    try seen.put(gpa, robotKey(&start), {});
    try queue.append(gpa, start);
    // a hit deals every damage up to the hp (the main walk: each class) with every poise up
    // to the bar, from each side the row tells apart
    const bnd = bands(c);
    const sides: usize = if (c.back > 1 or c.guard != null) 2 else 1;
    const bar = @as(usize, c.poise) + 1;
    const damages: usize = if (walk == .main) 3 else @as(usize, c.hp) + 1;
    const blows = damages * bar * sides;
    // the hour: a beam kind sleeps in the quiet (the night)
    const nights: usize = if (c.beam != null) 2 else 1;
    var head: usize = 0;
    while (head < queue.items.len) : (head += 1) {
        const r = queue.items[head];
        if (walk == .main) try checkRobotCalms(c, r);
        const refills: usize = if (walk == .main and r.poise_rest[0] > 0) 2 else 1;
        for (bnd.all[0..bnd.n]) |band| for (0..refills) |refill| for (0..nights) |night| {
            var from = r;
            if (refill == 1) from.poise_rest[0] = 1;
            from.quiet = night == 1;
            const at = robotTarget(&r, band);
            const sighted = robotSees(from, at);
            const ticked = robotTick(from, at);
            for (std.enums.values(RobotEvent)) |ev| for (0..if (ev == .hit) blows else 1) |x| {
                const d: u8 = @intCast(x / sides / bar);
                const blow: Blow = .{
                    .damage = if (walk == .main) ([3]u8{ 0, 1, c.hp })[d] else d,
                    .poise = @intCast(x / sides % bar),
                    .back = x % sides == 1,
                };
                const n = robotEvent(ticked, at, ev, blow);
                if (walk == .exact) try checkTwin(c, r, band, ev, blow, n);
                try checkRobotStep(c, robotKey(&r), sighted, band, ev, blow, robotKey(&n));
                var kept = if (walk == .main) pinned(c, n) else n;
                kept.quiet = false;
                const gop = try seen.getOrPut(gpa, robotKey(&kept));
                if (!gop.found_existing) try queue.append(gpa, kept);
            };
        };
    }
    // every state the row has is reached: the bands and events cover it
    var states: std.EnumSet(robots.State) = .empty;
    var it = seen.keyIterator();
    while (it.next()) |s| states.insert(s.state);
    try std.testing.expect(states.eql(reachable(c)));
    return seen.count();
}

// the bar's rules from (poise, rest) under a hit taking `q` (0: none): a quiet tick counts the
// rest down and one run out makes the bar whole; then a hit breaks the bar (whole, no rest) or
// chips it (its rest anew)
fn barRule(c: *const robots.Creature, poise: u8, rest: u8, q: u8) [2]u8 {
    const p = if (rest == 1) c.poise else poise;
    if (q >= p) return .{ c.poise, 0 };
    if (q > 0) return .{ p - q, c.rest };
    return .{ p, rest -| 1 };
}

fn barFail(comptime what: []const u8, from: [2]u8, q: usize, to: [2]u8) Fail {
    std.debug.print("bar: " ++ what ++ "\n  from {any} taking {d}\n  to {any}\n", .{ from, q, to });
    return error.Invariant;
}

// the bar alone, exact over (poise, rest), on the real update and hit. The bar reads no
// state but whether the hit takes poise: a patrolling robot hit from the front stands for all,
// a quiet tick then a hit taking q (0: no hit, a hit on a downed or downing robot, one that
// clinks off a guard; from behind it takes more, the same branches), or the reset far away (q
// past the bar). Each pair reached is whole at rest 0 or chipped at a rest of 1 to the row's:
// the class the main walk pins
fn exploreBar(gpa: std.mem.Allocator, k: robots.Kind) !usize {
    const c = robots.creatures.getPtrConst(k);
    const b = bands(c);
    const start = robots.Robots.init(&.{robot_home}, &.{k});
    var seen: std.AutoHashMapUnmanaged([2]u8, void) = .empty;
    defer seen.deinit(gpa);
    var queue: std.ArrayList([2]u8) = .empty;
    defer queue.deinit(gpa);
    try seen.put(gpa, .{ c.poise, 0 }, {});
    try queue.append(gpa, .{ c.poise, 0 });
    var head: usize = 0;
    while (head < queue.items.len) : (head += 1) {
        const from = queue.items[head];
        var r = start;
        r.poise[0] = from[0];
        r.poise_rest[0] = from[1];
        for (0..@as(usize, c.poise) + 2) |q| {
            const reset = q > c.poise;
            const n = if (reset)
                robotStep(r, b.far, .none, .{})
            else
                robotStep(r, b.away, .hit, .{ .poise = @intCast(q) });
            const to = [2]u8{ n.poise[0], n.poise_rest[0] };
            const want: [2]u8 =
                if (reset) .{ c.poise, 0 } else barRule(c, from[0], from[1], @intCast(q));
            if (!std.meta.eql(to, want)) return barFail("a step off the rules", from, q, to);
            if ((try seen.getOrPut(gpa, to)).found_existing) continue;
            const whole = to[0] == c.poise;
            if (to[0] == 0 or to[0] > c.poise or whole == (to[1] > 0) or to[1] > c.rest)
                return barFail("a pair outside the pinned classes", from, q, to);
            try queue.append(gpa, to);
        }
    }
    return queue.items.len;
}

test "robot logic: every reachable state keeps the telegraph, the opening, and calms down" {
    for (std.enums.values(robots.Kind)) |k| {
        const reached = try exploreRobot(std.testing.allocator, k, .main);
        try std.testing.expectEqual(robot_states.get(k), reached);
    }
}

test "robot bar: every pair reached keeps the rules, and every pinned class is reached" {
    for (std.enums.values(robots.Kind)) |k| {
        const c = robots.creatures.get(k);
        const pairs = 1 + (@as(usize, c.poise) - 1) * c.rest;
        try std.testing.expectEqual(pairs, try exploreBar(std.testing.allocator, k));
    }
}

test "robot abstraction: every concrete step of the grazer has its twin in the main walk" {
    const reached = try exploreRobot(std.testing.allocator, .grazer, .exact);
    try std.testing.expectEqual(grazer_exact_states, reached);
}
