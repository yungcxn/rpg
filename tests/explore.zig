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
const max_states = 1 << 20;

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
        .mode_ticks = if (free(p.mode)) 0 else p.mode_ticks,
        .move = if (attack) p.move else .light1,
        .buffered = p.buffered,
        .buffer_age = if (p.buffered == .none) 0 else @min(p.buffer_age, combat.buffer_ticks + 1),
        .hold = attack and p.hold,
        .charge_from = if (attack and p.move == .charge) p.charge_from else .light1,
        .since_roll = @min(p.since_roll, combat.roll_attack_grace + 1),
        .running = if (p.mode == .run) @min(p.running, combat.sprint_min) else 0,
        .form = p.form,
        .morph_to = if (p.mode == .morph) p.morph_to else .human,
        .weapon = p.weapon,
    };
}

fn free(m: Player.Mode) bool {
    return m == .idle or m == .walk or m == .run;
}

const dirs = [_][2]i2{ .{ 0, 0 }, .{ 1, 0 } };
const presses = std.enums.values(Press);
const Extra = enum { none, swap, morph };
const Bars = struct { tired: bool, mana: f32 };
const bars = [_]Bars{
    .{ .tired = false, .mana = 100 },
    .{ .tired = true, .mana = 100 },
    .{ .tired = false, .mana = 0 },
};

fn input_count() usize {
    return dirs.len * 2 * presses.len * 2 * bars.len * 2 * 3;
}

fn input_at(i: usize) Player.Input {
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

fn check_step(p: Player, in: Player.Input, n: Player) Fail!void {
    const unstarted_spend = n.events.started == null and n.events.spend != 0;
    if (unstarted_spend) return fail("spend without a start", p, in, n);
    if (n.events.spend < 0) return fail("negative spend", p, in, n);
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
    const freed = free(n.mode) or n.events.started != null or n.mode == .roll;
    if (n.events.swapped and (p.shape().weapon != null or !freed))
        return fail("a swap outside a free stance", p, in, n);
}

const busy_max = combat.charge_max + 200 + Player.morph_in_ticks + Player.roll_ticks;

const KeySet = std.AutoHashMapUnmanaged(Key, void);

fn check_settles(gpa: std.mem.Allocator, settled: *KeySet, p: Player) !void {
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

fn check_free_press(p: Player) Fail!void {
    if (!free(p.mode)) return;
    for (presses) |press| {
        if (press == .none or (press == .parry and !p.shape().can_parry)) continue;
        const in: Player.Input = .{ .press = press, .mana = combat.max_mana };
        const n = step(p, in);
        if (n.events.started == null and n.mode != .roll)
            return fail("a press from a free stance dropped", p, in, n);
    }
}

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
            try check_free_press(p);
            for (0..input_count()) |i| {
                const in = input_at(i);
                const n = step(p, in);
                w.steps += 1;
                try check_step(p, in, n);
                const k = key(&n);
                if (w.seen.contains(k)) continue;
                const gop = try w.mine.getOrPut(gpa, k);
                if (!gop.found_existing) try w.found.append(gpa, n);
            }
        }
    }
};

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
        for (queue.items[level..end]) |p| try check_settles(gpa, &settled, p);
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
    try std.testing.expect(seen.count() > 100_000 and steps > 100_000_000);
}

const robots = sim.robots;
const robot_home = [2]f32{ 40 * 16, 30 * 16 };
const RobotEvent = enum { none, hit, parried, landed };
const robot_busy_max = 400;
const robot_states = std.EnumArray(robots.Kind, usize).init(.{
    .grazer = 696,
    .crab = 2759,
    .collie = 1039,
    .banger = 5459,
    .tripod = 42982,
});
const grazer_exact_states = 73962;
const hitter_px = 30;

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
    hp: u8,
    poise: u8,
    rest: u8,
    pick: u8,
    count: u8,
    lost: u8,
};

fn robot_key(r: *const robots.Robots) RobotKey {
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
        .count = r.tripods.of(0).count,
        .lost = r.tripods.of(0).lost,
    };
}

const Blow = struct { damage: u8 = 0, poise: u8 = 0, back: bool = false };

fn robot_target(r: *const robots.Robots, band: f32) [2]f32 {
    var n = r.*;
    n.pos[0] = robot_home;
    const mid = n.middle(0);
    return .{ mid[0] + band, mid[1] };
}

fn robot_tick(r: robots.Robots, at: [2]f32) robots.Robots {
    var n = r;
    n.pos[0] = robot_home;
    _ = n.update(0, at, 0, &empty);
    return n;
}

fn robot_sees(r: robots.Robots, at: [2]f32) bool {
    var n = r;
    n.pos[0] = robot_home;
    return n.sees(0, at);
}

fn robot_event(r: robots.Robots, at: [2]f32, ev: RobotEvent, blow: Blow) robots.Robots {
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

fn robot_step(r: robots.Robots, band: f32, ev: RobotEvent, blow: Blow) robots.Robots {
    const at = robot_target(&r, band);
    return robot_event(robot_tick(r, at), at, ev, blow);
}

fn pinned(c: *const robots.Creature, r: robots.Robots) robots.Robots {
    var n = r;
    if (n.poise_rest[0] > 0) n.poise_rest[0] = c.rest;
    if (n.hp[0] > 0) n.hp[0] = c.hp;
    return n;
}

fn damage_class(c: *const robots.Creature, hp: u8, damage: u8) u8 {
    return if (damage >= hp) c.hp else @min(damage, 1);
}

fn robot_fail(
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

fn check_robot_step(
    c: *const robots.Creature,
    a: RobotKey,
    seen: bool,
    band: f32,
    ev: RobotEvent,
    blow: Blow,
    b: RobotKey,
) Fail!void {
    if (b.hp > c.hp) return robot_fail("hp over max", a, band, ev, b);
    if ((b.state == .down) != (b.hp == 0))
        return robot_fail("down and hp disagree", a, band, ev, b);
    if (b.poise == 0 or b.poise > c.poise)
        return robot_fail("poise out of its bar", a, band, ev, b);
    if ((b.poise < c.poise) != (b.rest > 0))
        return robot_fail("a chipped bar without its rest", a, band, ev, b);
    if (b.rest > c.rest) return robot_fail("a rest too long", a, band, ev, b);
    if (b.timer > longest(c)) return robot_fail("a timer past the longest wait", a, band, ev, b);
    const at = c.attack(b.pick);
    if (b.state == .windup and a.state != .windup and b.timer != at.windup)
        return robot_fail("a wind up cut short at its start", a, band, ev, b);
    const told = a.state == .windup and a.timer <= 1;
    if (b.state == .lunge and a.state != .lunge and !told)
        return robot_fail("a lunge without its full telegraph", a, band, ev, b);
    if (b.state == .gap and a.state != .gap and a.state != .lunge and !told)
        return robot_fail("a gap without a first snap", a, band, ev, b);
    if (b.state == .again and a.state != .again and !(a.state == .gap and a.timer <= 1))
        return robot_fail("a second snap without its whole gap", a, band, ev, b);
    const guards = b.pick >= c.attacks.len;
    if (b.state == .windup and a.state != .windup and !at.parry and guards and
        !(a.state == .guard and a.timer <= 1))
        return robot_fail("a roll only attack without its guard", a, band, ev, b);
    const struck = a.state == .lunge or a.state == .again;
    const goes_on = b.state == .lunge or b.state == .gap or b.state == .again;
    const opening = switch (b.state) {
        .recover, .open, .flipped, .stagger, .down, .patrol => true,
        .guard => ev == .hit,
        else => false,
    };
    if (struck and !goes_on and !opening)
        return robot_fail("a lunge not followed by an opening", a, band, ev, b);
    if (b.state == .guard and a.state != .guard and (ev != .hit or a.rest == 0))
        return robot_fail("a guard without a chain", a, band, ev, b);
    if (a.state == .guard and b.state == .guard and ev == .hit and !blow.back and
        blow.poise < c.guard.?.holds and b.hp != a.hp)
        return robot_fail("a guard that lets a light through", a, band, ev, b);
    if (b.state == .flipped and a.state != .flipped and
        !(ev == .hit and b.poise == c.poise and b.rest == 0))
        return robot_fail("on its back without a break", a, band, ev, b);
    if (b.state == .hiss and a.state != .hiss and !(a.state == .brace and a.timer <= 1))
        return robot_fail("a hiss before its wait ran out", a, band, ev, b);
    if (b.state == .bang and a.state != .bang and !(a.state == .hiss and a.timer <= 1))
        return robot_fail("a bang without its whole hiss", a, band, ev, b);
    const off_brace = b.state == .flipped or b.state == .stagger or b.state == .down;
    if (a.state == .bang and b.state != .bang and b.state != .vent and !off_brace)
        return robot_fail("a bang not followed by its vent", a, band, ev, b);
    if (b.state == .turn and a.state != .turn and !(a.state == .vent and a.timer <= 1))
        return robot_fail("a turn without its whole vent", a, band, ev, b);
    if (c.beam) |m| try check_beam_step(m, a, seen, band, ev, b);
}

fn check_beam_step(
    m: robots.Beam,
    a: RobotKey,
    seen: bool,
    band: f32,
    ev: RobotEvent,
    b: RobotKey,
) Fail!void {
    const in_count = a.state == .count and b.state == .count;
    if (b.count > a.count and !(a.state == .count and seen and b.count == a.count + 1))
        return robot_fail("a count that grows unseen or by leaps", a, band, ev, b);
    if (in_count and !seen and b.count > m.snow)
        return robot_fail("a count past the snow with the player unseen", a, band, ev, b);
    if (b.lost > m.grace or (b.lost > 0 and b.state != .count))
        return robot_fail("a lost count past its grace", a, band, ev, b);
    if (b.state == .count and a.state != .count and
        !(a.state == .plant and b.count == 0) and !(a.state == .chase and b.count == a.count))
        return robot_fail("a count without its plant", a, band, ev, b);
    if (b.state == .burst and a.state != .burst and !(a.state == .count and b.count == m.count))
        return robot_fail("a burst without its whole count", a, band, ev, b);
    const off = b.state == .stagger or b.state == .flipped or b.state == .down;
    if (a.state == .burst and b.state != .burst and b.state != .cool and !off)
        return robot_fail("a burst not followed by its cool", a, band, ev, b);
    const kept = switch (b.state) {
        .count, .burst, .windup, .lunge, .recover => true,
        .chase => a.state == .recover,
        else => false,
    };
    if (b.count > 0 and !kept) return robot_fail("a count kept outside its kick", a, band, ev, b);
    if (a.state == .chase and a.count > 0 and b.state != .count and b.count != 0)
        return robot_fail("a kick that keeps its count from it", a, band, ev, b);
}

fn check_robot_calms(c: *const robots.Creature, r: robots.Robots) Fail!void {
    const away = bands(c).away;
    const rest: robots.State = if (c.blast != null) .brace else .patrol;
    var n = r;
    for (0..robot_busy_max) |_| {
        const calm = n.state[0] == rest or n.state[0] == .down;
        if (calm and n.poise[0] == c.poise) return;
        n = robot_step(n, away, .none, .{});
    }
    const what = "never calms with the player away";
    return robot_fail(what, robot_key(&r), away, .none, robot_key(&n));
}

fn check_twin(
    c: *const robots.Creature,
    r: robots.Robots,
    band: f32,
    ev: RobotEvent,
    blow: Blow,
    n: robots.Robots,
) Fail!void {
    var from = pinned(c, r);
    if (r.poise_rest[0] == 1) from.poise_rest[0] = 1;
    const at = robot_target(&r, band);
    var b = blow;
    b.damage = damage_class(c, robot_tick(r, at).hp[0], blow.damage);
    const twin = pinned(c, robot_step(from, band, ev, b));
    const end = pinned(c, n);
    if (!std.meta.eql(robot_key(&twin), robot_key(&end)))
        return robot_fail("a step the main walk misses", robot_key(&r), band, ev, robot_key(&n));
}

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
    if (c.blast == null) {
        for ([_]robots.State{ .brace, .hiss, .bang, .vent, .turn }) |b| s.remove(b);
    } else s.remove(.alert);
    const beams = [_]robots.State{ .plant, .count, .burst, .cool, .fold };
    if (c.beam == null) for (beams) |b| s.remove(b);
    return s;
}

const Walk = enum { main, exact };

fn explore_robot(gpa: std.mem.Allocator, k: robots.Kind, comptime walk: Walk) !usize {
    const c = robots.creatures.getPtrConst(k);
    var seen: std.AutoHashMapUnmanaged(RobotKey, void) = .empty;
    defer seen.deinit(gpa);
    var queue: std.ArrayList(robots.Robots) = .empty;
    defer queue.deinit(gpa);
    const start = robots.Robots.init(&.{robot_home}, &.{k});
    try seen.put(gpa, robot_key(&start), {});
    try queue.append(gpa, start);
    const bnd = bands(c);
    const sides: usize = if (c.back > 1 or c.guard != null) 2 else 1;
    const bar = @as(usize, c.poise) + 1;
    const damages: usize = if (walk == .main) 3 else @as(usize, c.hp) + 1;
    const blows = damages * bar * sides;
    const nights: usize = if (c.beam != null) 2 else 1;
    var head: usize = 0;
    while (head < queue.items.len) : (head += 1) {
        const r = queue.items[head];
        if (walk == .main) try check_robot_calms(c, r);
        const refills: usize = if (walk == .main and r.poise_rest[0] > 0) 2 else 1;
        for (bnd.all[0..bnd.n]) |band| for (0..refills) |refill| for (0..nights) |night| {
            var from = r;
            if (refill == 1) from.poise_rest[0] = 1;
            from.quiet = night == 1;
            const at = robot_target(&r, band);
            const sighted = robot_sees(from, at);
            const ticked = robot_tick(from, at);
            for (std.enums.values(RobotEvent)) |ev| for (0..if (ev == .hit) blows else 1) |x| {
                const d: u8 = @intCast(x / sides / bar);
                const blow: Blow = .{
                    .damage = if (walk == .main) ([3]u8{ 0, 1, c.hp })[d] else d,
                    .poise = @intCast(x / sides % bar),
                    .back = x % sides == 1,
                };
                const n = robot_event(ticked, at, ev, blow);
                if (walk == .exact) try check_twin(c, r, band, ev, blow, n);
                try check_robot_step(c, robot_key(&r), sighted, band, ev, blow, robot_key(&n));
                var kept = if (walk == .main) pinned(c, n) else n;
                kept.quiet = false;
                const gop = try seen.getOrPut(gpa, robot_key(&kept));
                if (!gop.found_existing) try queue.append(gpa, kept);
            };
        };
    }
    var states: std.EnumSet(robots.State) = .empty;
    var it = seen.keyIterator();
    while (it.next()) |s| states.insert(s.state);
    try std.testing.expect(states.eql(reachable(c)));
    return seen.count();
}

fn bar_rule(c: *const robots.Creature, poise: u8, rest: u8, q: u8) [2]u8 {
    const p = if (rest == 1) c.poise else poise;
    if (q >= p) return .{ c.poise, 0 };
    if (q > 0) return .{ p - q, c.rest };
    return .{ p, rest -| 1 };
}

fn bar_fail(comptime what: []const u8, from: [2]u8, q: usize, to: [2]u8) Fail {
    std.debug.print("bar: " ++ what ++ "\n  from {any} taking {d}\n  to {any}\n", .{ from, q, to });
    return error.Invariant;
}

fn explore_bar(gpa: std.mem.Allocator, k: robots.Kind) !usize {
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
                robot_step(r, b.far, .none, .{})
            else
                robot_step(r, b.away, .hit, .{ .poise = @intCast(q) });
            const to = [2]u8{ n.poise[0], n.poise_rest[0] };
            const want: [2]u8 =
                if (reset) .{ c.poise, 0 } else bar_rule(c, from[0], from[1], @intCast(q));
            if (!std.meta.eql(to, want)) return bar_fail("a step off the rules", from, q, to);
            if ((try seen.getOrPut(gpa, to)).found_existing) continue;
            const whole = to[0] == c.poise;
            if (to[0] == 0 or to[0] > c.poise or whole == (to[1] > 0) or to[1] > c.rest)
                return bar_fail("a pair outside the pinned classes", from, q, to);
            try queue.append(gpa, to);
        }
    }
    return queue.items.len;
}

test "robot logic: every reachable state keeps the telegraph, the opening, and calms down" {
    for (std.enums.values(robots.Kind)) |k| {
        const reached = try explore_robot(std.testing.allocator, k, .main);
        try std.testing.expectEqual(robot_states.get(k), reached);
    }
}

test "robot bar: every pair reached keeps the rules, and every pinned class is reached" {
    for (std.enums.values(robots.Kind)) |k| {
        const c = robots.creatures.get(k);
        const pairs = 1 + (@as(usize, c.poise) - 1) * c.rest;
        try std.testing.expectEqual(pairs, try explore_bar(std.testing.allocator, k));
    }
}

test "robot abstraction: every concrete step of the grazer has its twin in the main walk" {
    const reached = try explore_robot(std.testing.allocator, .grazer, .exact);
    try std.testing.expectEqual(grazer_exact_states, reached);
}

test {
    _ = @import("explore/cards.zig");
}
