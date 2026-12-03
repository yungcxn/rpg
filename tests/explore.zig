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
    if (n.started == null and n.spend != 0) return fail("spend without a start", p, in, n);
    if (n.spend < 0) return fail("negative spend", p, in, n);
    // nothing costs stamina on an empty bar, a charge let go included
    if (in.tired and n.spend > 0) return fail("stamina spent on an empty bar", p, in, n);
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
    if (n.started) |m| {
        const s = combat.spec(n.fighter(), m);
        const upgrade = p.mode == .attack and p.move == .charge;
        if (!upgrade and s.mana > in.mana) return fail("a spell without mana", p, in, n);
        if (!upgrade and in.tired and s.stamina > 0 and m != .riposte)
            return fail("a paid move on an empty bar", p, in, n);
    }
    // a swap happens only once the player is free this tick (a move may end on it)
    const freed = free(n.mode) or n.started != null or n.mode == .roll;
    if (n.swapped and (p.shape().weapon != null or !freed))
        return fail("a swap outside a free stance", p, in, n);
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
        if (press == .none or (press == .parry and !p.shape().can_parry)) continue;
        const in: Player.Input = .{ .press = press, .mana = combat.max_mana };
        const n = step(p, in);
        if (n.started == null and n.mode != .roll)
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
// timer, hp, poise and its rest; position and aim only move the body. The player stands in
// one distance band per tick (one inside each of the row's ranges), the game's events follow
// with its own guards: a hit on a living robot (damage 0 for a howl, up to a whole robot's hp;
// poise 0 to a whole bar: more takes the same branches), parried or landed only on a lunging
// one.
const robots = sim.robots;
const robot_home = [2]f32{ 40 * 16, 30 * 16 };
const RobotEvent = enum { none, hit, parried, landed };
const robot_busy_max = 400;
// the states each kind reaches: another count means the logic or the abstraction changed
const robot_states = std.EnumArray(robots.Kind, usize).init(.{ .grazer = 73962 });

// in reach, between reach and spot, spotted, past give up, past the reset
fn bands(c: robots.Creature) [5]f32 {
    const s = c.senses;
    const reach = c.attack.reach;
    const reset = robots.reset_px;
    return .{
        reach / 2,
        (reach + s.spot) / 2,
        (s.spot + s.give_up) / 2,
        (s.give_up + reset) / 2,
        reset * 2,
    };
}

const RobotKey = struct {
    kind: robots.Kind,
    state: robots.State,
    timer: u16,
    hp: u8,
    poise: u8,
    rest: u8,
};

fn robotKey(r: *const robots.Robots) RobotKey {
    return .{
        .kind = r.kind[0],
        .state = r.state[0],
        .timer = r.timer[0],
        .hp = r.hp[0],
        .poise = r.poise[0],
        .rest = r.poise_rest[0],
    };
}

const Blow = struct { damage: u8 = 0, poise: u8 = 0 };

fn robotStep(r: robots.Robots, band: f32, ev: RobotEvent, blow: Blow) robots.Robots {
    var n = r;
    n.pos[0] = robot_home;
    const mid = n.middle(0);
    const target = [2]f32{ mid[0] + band, mid[1] };
    _ = n.update(0, target, 0, &empty);
    switch (ev) {
        .none => {},
        .hit => if (n.alive(0)) {
            _ = n.hit(0, .{ mid[0] - 30, mid[1] }, blow.damage, blow.poise);
        },
        .parried => if (n.lunging(0)) n.parried(0, target),
        .landed => if (n.lunging(0)) n.landed(0),
    }
    return n;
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

fn checkRobotStep(
    c: *const robots.Creature,
    a: RobotKey,
    band: f32,
    ev: RobotEvent,
    b: RobotKey,
) Fail!void {
    const attack = c.attack;
    if (b.hp > c.hp) return robotFail("hp over max", a, band, ev, b);
    if ((b.state == .down) != (b.hp == 0)) return robotFail("down and hp disagree", a, band, ev, b);
    // a bar is never empty (a break makes it whole), chipped exactly while it rests
    if (b.poise == 0 or b.poise > c.poise) return robotFail("poise out of its bar", a, band, ev, b);
    if ((b.poise < c.poise) != (b.rest > 0))
        return robotFail("a chipped bar without its rest", a, band, ev, b);
    if (b.rest > c.rest) return robotFail("a rest too long", a, band, ev, b);
    if (b.timer > @max(robots.open_ticks, attack.windup, attack.active, attack.recover))
        return robotFail("a timer past the longest wait", a, band, ev, b);
    // the telegraph: a wind up starts full, a lunge comes only out of a finished wind up
    if (b.state == .windup and a.state != .windup and b.timer != attack.windup)
        return robotFail("a wind up cut short at its start", a, band, ev, b);
    if (b.state == .lunge and a.state != .lunge and !(a.state == .windup and a.timer <= 1))
        return robotFail("a lunge without its full telegraph", a, band, ev, b);
    // after a lunge the robot stands open to a counter (recover, open or stagger)
    if (a.state == .lunge and b.state != .lunge and b.state != .recover and b.state != .open and
        b.state != .stagger and b.state != .down and b.state != .patrol)
        return robotFail("a lunge not followed by an opening", a, band, ev, b);
}

// with the player past give up, every robot calms down (patrol, or down for good) and its
// bar is whole again
fn checkRobotCalms(c: *const robots.Creature, r: robots.Robots) Fail!void {
    const away = bands(c.*)[3];
    var n = r;
    for (0..robot_busy_max) |_| {
        const calm = n.state[0] == .patrol or n.state[0] == .down;
        if (calm and n.poise[0] == c.poise) return;
        n = robotStep(n, away, .none, .{});
    }
    const what = "never calms with the player away";
    return robotFail(what, robotKey(&r), away, .none, robotKey(&n));
}

// every state a robot of kind `k` reaches under every band and event, each step checked
fn exploreRobot(gpa: std.mem.Allocator, k: robots.Kind) !usize {
    const c = robots.creatures.getPtrConst(k);
    var seen: std.AutoHashMapUnmanaged(RobotKey, void) = .empty;
    defer seen.deinit(gpa);
    var queue: std.ArrayList(robots.Robots) = .empty;
    defer queue.deinit(gpa);
    var start = robots.Robots.init(&.{robot_home});
    start.kind[0] = k;
    start.hp[0] = c.hp;
    start.poise[0] = c.poise;
    try seen.put(gpa, robotKey(&start), {});
    try queue.append(gpa, start);
    // a hit deals every damage up to the hp with every poise up to the bar
    const bar = @as(usize, c.poise) + 1;
    const blows = (@as(usize, c.hp) + 1) * bar;
    var head: usize = 0;
    while (head < queue.items.len) : (head += 1) {
        const r = queue.items[head];
        try checkRobotCalms(c, r);
        for (bands(c.*)) |band| for (std.enums.values(RobotEvent)) |ev| {
            for (0..if (ev == .hit) blows else 1) |x| {
                const blow: Blow = .{ .damage = @intCast(x / bar), .poise = @intCast(x % bar) };
                const n = robotStep(r, band, ev, blow);
                try checkRobotStep(c, robotKey(&r), band, ev, robotKey(&n));
                const gop = try seen.getOrPut(gpa, robotKey(&n));
                if (!gop.found_existing) try queue.append(gpa, n);
            }
        };
    }
    // every state of the machine is reached: the bands and events cover it
    var states: std.EnumSet(robots.State) = .empty;
    var it = seen.keyIterator();
    while (it.next()) |s| states.insert(s.state);
    try std.testing.expectEqual(std.enums.values(robots.State).len, states.count());
    return seen.count();
}

test "robot logic: every reachable state keeps the telegraph, the opening, and calms down" {
    for (std.enums.values(robots.Kind)) |k| {
        const reached = try exploreRobot(std.testing.allocator, k);
        try std.testing.expectEqual(robot_states.get(k), reached);
    }
}
