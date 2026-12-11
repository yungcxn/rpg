//! exhaustive state exploration of the player's move logic, every reachable state checked

// every state reachable from the start under every input class, each one checked. A finite
// abstraction of Player (position, the drawing clock and fields the logic never reads in a
// state left out, counters clamped where the logic stops telling them apart), so a pass is
// a proof for the logic, not a sample.
// FIXME: 1415 lines, two walks: the player's (to ~line 560) and the robots' (the rest), while
// explore/ already holds cards.zig: explore/player.zig and explore/robots.zig, explore.zig
// only the shared walk and options
const std = @import("std");
const sim = @import("sim");
const explore_options = @import("explore_options");
const Player = sim.Player;
const combat = sim.combat;
const Press = combat.Press;
const cyborg = combat.cyborg;

const center = [2]f32{ 48 * 16, 32 * 16 };
const empty: sim.world.Solid = @splat(false);
// the player walk passed 2^20 with the moon sword (2026-12-08): every class walked whole
const max_states = 1 << 21;

// FIXME: the walk is only a proof if Key holds every Player field the logic reads; a new Player
// field (Player has 31) left out of Key makes it silently unsound. A comptime check that
// every Player field is in Key or in a named list of fields left out with their reason; the
// same for RobotKey against Robots' columns
const Key = struct {
    mode: Player.Mode,
    mode_ticks: u32,
    move: combat.Move,
    buffered: Press,
    buffer_age: u8,
    hold: bool,
    hold_heavy: bool,
    landed: bool,
    charge_from: combat.Move,
    since_roll: u16,
    running: u16,
    form: Player.FormId,
    morph_to: Player.FormId,
    weapon: combat.Weapon,
    arm: cyborg.Arm,
    released: u3,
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
        .hold_heavy = attack and p.hold and p.hold_heavy,
        .landed = attack and p.landed,
        .charge_from = if (attack and p.move == .charge) p.charge_from else .light1,
        .since_roll = @min(p.since_roll, combat.roll_attack_grace + 1),
        .running = if (p.mode == .run) @min(p.running, combat.sprint_min) else 0,
        .form = p.form,
        .morph_to = if (p.mode == .morph) p.morph_to else .human,
        // the dash trail is read by drawing only. The hand's class is read only in the human
        // form (a form fights with its own, `fighter`, and swaps its own or nothing); a change
        // back ends idle, a state the hand's swaps reach with any class
        .weapon = if (p.form == .human) p.weapon else .hedgecutter,
        // read only in the cyborg form (fighter, the hold, the swap: all through `Form.arms`);
        // a change into it ends idle, a state its swaps reach with any arm
        .arm = if (p.form == .cyborg) p.arm else .saber,
        // read only by the pick of a waiting light press of a class that releases
        .released = if (p.buffered == .light and p.releases()) p.released else 0,
    };
}

fn free(m: Player.Mode) bool {
    return m == .idle or m == .walk or m == .run;
}

// the stick as the branch rows read it, against a player always facing down (`step` turns
// it back: the facing is read only through `Player.stick`, and a diagonal counts by its part
// along the facing, so these four stand for every stick): none, forward, back, side
const dirs = [_][2]i2{ .{ 0, 0 }, .{ 0, 1 }, .{ 0, -1 }, .{ 1, 0 } };
const presses = std.enums.values(Press);
// the ring is read only with the morph key, so it rides on it: no ring, the wolf's, the
// cyborg's, the leopard's (a ring that cannot change yet reaches the player as no ring)
const Extra = enum { none, swap, morph, morph_wolf, morph_cyborg, morph_leopard };
// the keys held: none, the attack (a blade's or a fire scroll's charge), the heavy (the thunder
// scroll's charge); both at once reads as the attack's for every class
const Held = enum { none, attack, heavy };
const helds = std.enums.values(Held);
const Bars = struct { tired: bool, mana: f32 };
const bars = [_]Bars{
    .{ .tired = false, .mana = 100 },
    .{ .tired = true, .mana = 100 },
    .{ .tired = false, .mana = 0 },
};

fn input_count() usize {
    return dirs.len * 2 * presses.len * helds.len * bars.len * 2 * std.enums.values(Extra).len * 2;
}

fn input_at(i: usize) Player.Input {
    var r = i;
    const d = dirs[r % dirs.len];
    r /= dirs.len;
    const run = r % 2 == 1;
    r /= 2;
    const press = presses[r % presses.len];
    r /= presses.len;
    const held = helds[r % helds.len];
    r /= helds.len;
    const b = bars[r % bars.len];
    r /= bars.len;
    const riposte = r % 2 == 1;
    r /= 2;
    const extras = std.enums.values(Extra).len;
    const extra: Extra = @fromBackingInt(@intCast(r % extras));
    r /= extras;
    const landed = r % 2 == 1;
    return .{
        .landed = landed,
        .x = d[0],
        .y = d[1],
        .run = run,
        .press = press,
        .attack_held = held == .attack,
        .heavy_held = held == .heavy,
        .tired = b.tired,
        .mana = b.mana,
        .riposte_ok = riposte,
        .swap = extra == .swap,
        .cycle = combat.all_in_hand,
        .morph = extra != .none and extra != .swap,
        .ring = switch (extra) {
            .morph_wolf => .wolf,
            .morph_cyborg => .cyborg,
            .morph_leopard => .leopard,
            else => null,
        },
    };
}

fn step(p: Player, in: Player.Input) Player {
    return step_held(p, in, p.charge);
}

// a step from `p` with the hold at `held` ticks
fn step_held(p: Player, in: Player.Input, held: u16) Player {
    var n = p;
    n.charge = held;
    n.dir = .down;
    n.pos = center;
    n.prev_pos = center;
    n.update(in, &empty);
    // the charge is read only as the level a release goes off at: the walk pins it to none
    // and lets every release go off at any level the arm reaches, from any state
    // (`releases_at`), a superset of the real holds; the hold itself is walked whole alone
    n.charge = 0;
    return n;
}

// the charges a state is stepped from: none, and for a class that releases, a hold at each
// level the arm reaches (let go: that level goes off)
fn releases_at(p: Player, in: Player.Input, out: *[cyborg.charge_levels + 1]u16) []const u16 {
    out[0] = 0;
    if (!p.releases() or in.attack_held) return out[0..1];
    const cap = p.arm_levels.get(p.arm);
    for (cyborg.charge_at[0..cap], 1..) |at, k| out[k] = at;
    return out[0 .. @as(usize, cap) + 1];
}

// inputs a state never reads are walked once: run, swap and morph only matter where a free
// stance can start (every tick of a free state, the last tick of a move, a roll's end), a
// landed blade only inside a move
fn relevant(p: Player, in: Player.Input) bool {
    const attack = p.mode == .attack;
    const midway = (attack and (p.move == .charge or p.mode_ticks + 1 < p.spec().total())) or
        p.mode == .morph;
    if (midway and (in.run or in.swap or in.morph)) return false;
    return attack or !in.landed;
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
    try check_forms(p, in, n);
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

// the form rules: a form changes only where a change ends; a tap starts the change into the
// active ring's form (none: nothing changes, the no ring cue), the human back from any form;
// a change is never turned or called off; a scroll starts only casts and never charges; a
// form with no weapon starts no move; the dash trail lives only inside a dash
fn check_forms(p: Player, in: Player.Input, n: Player) Fail!void {
    if (n.form != p.form and !(p.mode == .morph and n.events.morphed and n.form == p.morph_to))
        return fail("a form changed outside the end of a change", p, in, n);
    if (n.events.morphing) {
        if (p.mode == .morph) return fail("a change turned mid change", p, in, n);
        const want: ?Player.FormId = if (p.form == .human) in.ring else .human;
        if (!in.morph or want == null or n.morph_to != want.?)
            return fail("a tap changed into the wrong form", p, in, n);
        if (n.mode != .morph or n.mode_ticks != 1)
            return fail("a change started wrongly", p, in, n);
    }
    if (n.mode == .morph and p.mode != .morph and p.form == .human and in.ring == null)
        return fail("a change with no ring in the left hand", p, in, n);
    if (n.events.no_ring and (p.form != .human or in.ring != null or !in.morph))
        return fail("the no ring cue without its cause", p, in, n);
    if (p.mode == .morph and n.mode != .morph and !n.events.morphed)
        return fail("a change called off", p, in, n);
    if (p.mode == .morph and n.mode == .morph and n.morph_to != p.morph_to)
        return fail("a change re-aimed", p, in, n);
    if (n.casts()) {
        if (n.events.started != null and n.spec().cast == .none)
            return fail("a scroll started a blade move", p, in, n);
        const from = combat.spec(n.fighter(), n.charge_from);
        if (n.mode == .attack and n.move == .charge and !from.charges)
            return fail("a scroll held into a charge from a move that does not charge", p, in, n);
    }
    const same_change = p.mode == .morph and n.mode == .morph and n.morph_to == p.morph_to;
    if (same_change and n.mode_ticks != p.mode_ticks + 1)
        return fail("a change skipped a tick", p, in, n);
    if (!n.armed() and n.events.started != null)
        return fail("a form with no weapon started a move", p, in, n);
    try check_arms(p, in, n);
    if (n.mode != .roll and n.trail_len != 0) return fail("a trail outside a dash", p, in, n);
    if (n.trail_len > Player.trail_ticks) return fail("a trail longer than its buffer", p, in, n);
}

// the cyborg's arms: a class that releases starts only its levels' moves, none past the
// arm's level, and no other class starts one; a swap lands on an owned arm; a hold never
// counts past its arm's top
fn check_arms(p: Player, in: Player.Input, n: Player) Fail!void {
    if (n.events.started) |m| {
        const level = cyborg.level_of_move(m);
        if (n.releases()) {
            if (level == null) return fail("a class that releases started a plain move", p, in, n);
            if (level.? > n.arm_levels.get(n.arm))
                return fail("a release past its arm's level", p, in, n);
        } else if (level != null) return fail("a release from a class that holds none", p, in, n);
    }
    if (n.events.swapped and n.shape().arms and n.arm_levels.get(n.arm) == 0)
        return fail("a swap onto an arm not owned", p, in, n);
}

const branches = combat.branches;
const weapons = std.enums.values(combat.Weapon);
const moves = std.enums.values(combat.Move);
const Cover = std.StaticBitSet(weapons.len * moves.len * branches.max_per_move);

fn cover_index(w: combat.Weapon, m: combat.Move, row: usize) usize {
    return (@as(usize, @backingInt(w)) * moves.len + @backingInt(m)) * branches.max_per_move + row;
}

fn rows_total() usize {
    var n: usize = 0;
    for (weapons) |w| for (moves) |m| {
        n += branches.of(w, m).len;
    };
    return n;
}

// a press inside a move starts the first row that fits it (the stick, the tick, the landed
// blow), whenever the start is not denied or a riposte; a branch move starts by no other
// way; each row fires by its own press, which `cover` records
fn check_branch(p: Player, in: Player.Input, n: Player, cover: *Cover) Fail!void {
    const branch_start = if (n.events.started) |m|
        std.mem.indexOfScalar(combat.Move, &branches.targets, m) != null
    else
        false;
    const inside = p.mode == .attack and p.move != .charge;
    if (!inside) {
        if (branch_start) return fail("a branch move outside a move", p, in, n);
        return;
    }
    const waiting = p.buffer_age + 1 <= combat.buffer_ticks;
    const press = if (in.press != .none) in.press else if (waiting) p.buffered else .none;
    const landed = p.landed or in.landed;
    const w = p.fighter();
    const row = for (branches.of(w, p.move), 0..) |b, i| {
        if (branches.fits(b, press, p.stick(in), p.mode_ticks, landed)) break i;
    } else null;
    const started = n.events.started;
    if (row == null) {
        if (branch_start) return fail("a branch move with no row that fits", p, in, n);
        return;
    }
    const b = branches.of(w, p.move)[row.?];
    if (started == null) return;
    const riposte = in.riposte_ok and press == .light;
    if (started.? == b.to) {
        cover.set(cover_index(w, p.move, row.?));
    } else if (!riposte) {
        return fail("a fitting row not taken", p, in, n);
    }
    if (b.turn and started.? == b.to and n.dir == .down)
        return fail("a turning row did not turn", p, in, n);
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
        const no_parry = p.casts() or !p.shape().can_parry;
        if (press == .none or (press == .parry and no_parry)) continue;
        const no_spell = combat.classes.get(p.fighter()).spell == null;
        if (press == .spell and no_spell) continue;
        if (press != .roll and !p.armed()) continue;
        // the attack keys of a class that releases charge it: the release starts the move
        if (p.releases() and (press == .light or press == .heavy)) continue;
        const in: Player.Input = .{ .press = press, .mana = combat.max_mana };
        const n = step(p, in);
        if (n.events.started == null and n.mode != .roll)
            return fail("a press from a free stance dropped", p, in, n);
    }
    if (!p.releases()) return;
    for (1..@as(usize, p.arm_levels.get(p.arm)) + 1) |level| {
        var held = p;
        held.charge = cyborg.charge_at[level - 1];
        const in: Player.Input = .{ .mana = combat.max_mana };
        const n = step(held, in);
        if (n.events.started != cyborg.release(@intCast(level)))
            return fail("a release from a free stance not its level's move", held, in, n);
    }
}

const Worker = struct {
    states: []const Player,
    seen: *const KeySet,
    stay: bool,
    found: std.ArrayList(Player) = .empty,
    mine: KeySet = .empty,
    steps: usize = 0,
    cover: Cover = Cover.empty,
    err: ?anyerror = null,

    fn run(w: *Worker, gpa: std.mem.Allocator) void {
        w.walk(gpa) catch |e| {
            w.err = e;
        };
    }

    fn walk(w: *Worker, gpa: std.mem.Allocator) !void {
        for (w.states) |queued| {
            var p = queued;
            p.dir = .down;
            try check_free_press(p);
            for (0..input_count()) |i| {
                const in = input_at(i);
                if (!relevant(p, in)) continue;
                if (w.stay and (in.swap or in.morph)) continue;
                var holds: [cyborg.charge_levels + 1]u16 = undefined;
                for (releases_at(p, in, &holds)) |held| {
                    const n = step_held(p, in, held);
                    w.steps += 1;
                    try check_step(p, in, n);
                    try check_branch(p, in, n, &w.cover);
                    const k = key(&n);
                    if (w.seen.contains(k)) continue;
                    const gop = try w.mine.getOrPut(gpa, k);
                    if (!gop.found_existing) try w.found.append(gpa, n);
                }
            }
        }
    }
};

const max_workers = 8;

test "player logic: every reachable state keeps the invariants, settles, takes presses" {
    // its own shard (build.zig heavy_walks)
    if (explore_options.heavy_apart) return error.SkipZigTest;
    var cover: Cover = Cover.empty;
    var start = Player.init(center);
    start.arm_levels = cyborg.full;
    const all = try walk_from(start, false, &cover);
    std.debug.print("player walk: {d} states, {d} transitions\n", .{ all.states, all.steps });
    try std.testing.expect(all.states > 100_000 and all.steps > 100_000_000);
    // a class outside the bag walks without swap and morph: both leave it into the cycle
    // the first walk covers (`Cycle.next` of a class not in the order is the first)
    for (combat.not_in_bag) |w| {
        var p = start;
        p.weapon = w;
        const own = try walk_from(p, true, &cover);
        std.debug.print("{t} walk: {d} states, {d} transitions\n", .{ w, own.states, own.steps });
    }
    // the cyborg with no arm owned (none drawn yet in the game: Game/Cyborg.zig)
    var bare = start;
    bare.form = .cyborg;
    bare.arm_levels = .initFill(0);
    const unarmed = try walk_from(bare, true, &cover);
    std.debug.print("unarmed cyborg walk: {d} states, {d} transitions\n", .{
        unarmed.states, unarmed.steps,
    });
    // the saber's lower levels: the first walk holds every arm at its top
    for (1..cyborg.saber_levels) |level| {
        var p = start;
        p.form = .cyborg;
        p.arm_levels.set(.saber, @intCast(level));
        const own = try walk_from(p, true, &cover);
        std.debug.print("{t} walk: {d} states, {d} transitions\n", .{
            p.fighter(), own.states, own.steps,
        });
    }
    try std.testing.expectEqual(rows_total(), cover.count());
}

// the hold alone, every count of every arm at every level, held or let go, standing, mid
// dash, mid move and mid change: it counts up to its arm's top and stays there, a level only
// grows with it, a let go hold goes off at its level once (from a free stance at once) and
// starts over, a change or a class that holds nothing drops it
test "the cyborg's hold: every charge of cannon and punch at every arm level, walked whole" {
    const t = std.testing;
    var states: usize = 0;
    for ([_]cyborg.Arm{ .cannon, .punch }) |arm| for (1..cyborg.charge_levels + 1) |cap_n| {
        const cap: u3 = @intCast(cap_n);
        const top = cyborg.charge_top(cap);
        for ([_]Player.Mode{ .idle, .roll, .attack, .morph }) |mode| for (0..top + 1) |c| {
            var p = Player.init(center);
            p.form = .cyborg;
            p.arm = arm;
            p.arm_levels = cyborg.full;
            p.arm_levels.set(arm, cap);
            p.mode = mode;
            p.move = cyborg.release(1);
            p.morph_to = .human;
            p.charge = @intCast(c);
            const level = cyborg.level_of(p.charge, cap);
            if (c > 0) try t.expect(level >= 1 and level <= cap);
            if (c + 1 <= top) try t.expect(cyborg.level_of(@intCast(c + 1), cap) >= level);
            var held = p;
            held.update(.{ .attack_held = true }, &empty);
            states += 2;
            if (mode == .morph) {
                try t.expectEqual(@as(u16, 0), held.charge);
            } else {
                try t.expectEqual(@min(p.charge + 1, top), held.charge);
                try t.expect(held.events.started == null or mode != .idle);
            }
            var let_go = p;
            let_go.update(.{}, &empty);
            try t.expectEqual(@as(u16, 0), let_go.charge);
            if (c == 0 or mode == .morph) {
                try t.expect(let_go.buffered == .none and let_go.events.started == null);
            } else if (mode == .idle) {
                try t.expectEqual(@as(?combat.Move, cyborg.release(level)), let_go.events.started);
            } else {
                try t.expect(let_go.buffered == .light and let_go.released == level);
            }
        };
        // a class that holds nothing drops the count
        var saber = Player.init(center);
        saber.form = .cyborg;
        saber.arm = .saber;
        saber.charge = top;
        saber.update(.{ .attack_held = true }, &empty);
        try t.expectEqual(@as(u16, 0), saber.charge);
    };
    std.debug.print("hold walk: {d} states\n", .{states});
}

const Walked = struct { states: usize, steps: usize };

fn walk_from(start: Player, stay: bool, cover: *Cover) !Walked {
    const gpa = std.heap.smp_allocator;
    var seen: KeySet = .empty;
    defer seen.deinit(gpa);
    var settled: KeySet = .empty;
    defer settled.deinit(gpa);
    var queue: std.ArrayList(Player) = .empty;
    defer queue.deinit(gpa);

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
            workers[t] = .{ .states = queue.items[from..to], .seen = &seen, .stay = stay };
            threads[t] = try std.Thread.spawn(.{}, Worker.run, .{ &workers[t], gpa });
        }
        for (threads[0..n_workers]) |t| t.join();
        level = end;
        for (workers[0..n_workers]) |*w| {
            defer w.found.deinit(gpa);
            defer w.mine.deinit(gpa);
            if (w.err) |e| return e;
            steps += w.steps;
            cover.setUnion(w.cover);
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
    return .{ .states = seen.count(), .steps = steps };
}

const robots = sim.robots;
const robot_home = [2]f32{ 40 * 16, 30 * 16 };
const RobotEvent = enum { none, hit, parried, landed, thrown, knocked };
const robot_busy_max = 400;
const robot_states = std.EnumArray(robots.Kind, usize).init(.{
    .grazer = 817,
    .crab = 3899,
    .collie = 2839,
    .banger = 6828,
    .tripod = 85957,
    .kite = 3965,
    .pigeonhole = 1357,
});
const grazer_exact_states = 92227;
const hitter_px = 30;

// the air the bodies stand in (Drift.zig): smoke halves the spot range, a nose in the player's
// scent tracks them; chaff only moves a lock's beam point, which the key drops, so it is no class
const Air = enum { clear, smoked, tracked };

const Scene = struct {
    air: Air = .clear,
    place: enum { inside, edge, out } = .inside,
    walled: bool = false,
    touching: bool = false,
    stray: enum { none, far, near } = .none,
    low: bool = false,
};
const Side = enum { front, back, flank };
const walled_ground: sim.world.Solid = @splat(true);
const edge_px = 55;
const out_px = 68;
const apart_px = 200;
const touch_px = 4;
const no_scenes = [_]Scene{.{}};
const grazer_scenes = [_]Scene{ .{}, .{ .place = .edge }, .{ .place = .out } };
const crab_scenes = blk: {
    var out: [8]Scene = undefined;
    for (&out, 0..) |*e, i| {
        e.* = .{ .walled = i & 1 != 0, .touching = i & 2 != 0, .low = i & 4 != 0 };
    }
    break :blk out;
};
const collie_scenes = blk: {
    var out: [6]Scene = undefined;
    for (&out, 0..) |*e, i| {
        e.* = .{ .stray = @fromBackingInt(@intCast(i % 3)), .low = i / 3 == 1 };
    }
    break :blk out;
};

fn scenes_of(k: robots.Kind) []const Scene {
    return switch (k) {
        .grazer => comptime aired(&grazer_scenes, .grazer),
        .crab => comptime aired(&crab_scenes, .crab),
        .collie => comptime aired(&collie_scenes, .collie),
        inline .banger, .tripod, .kite, .pigeonhole => |kind| comptime aired(&no_scenes, kind),
    };
}

// every scene in each air the kind can tell apart: smoke for all, scent only for a nose
fn aired(comptime base: []const Scene, comptime k: robots.Kind) []const Scene {
    const nose = robots.creatures.get(k).senses.nose;
    const airs: []const Air = if (nose) &.{ .clear, .smoked, .tracked } else &.{ .clear, .smoked };
    var out: [base.len * airs.len]Scene = undefined;
    for (airs, 0..) |air, j| for (base, 0..) |s, i| {
        out[j * base.len + i] = s;
        out[j * base.len + i].air = air;
    };
    const all = out;
    return &all;
}

fn air_of(a: Air) sim.Drift.Air {
    return switch (a) {
        .clear => .{},
        .smoked => .{ .smoked = true },
        .tracked => .{ .tracked = true },
    };
}

// the spot range in the scene's air, and whether a nose there tracks the player
fn seen_within(c: *const robots.Creature, a: Air) f32 {
    return if (a == .smoked) c.senses.spot / 2 else c.senses.spot;
}

fn tracks(c: *const robots.Creature, a: Air) bool {
    return a == .tracked and c.senses.nose;
}

fn start_of(k: robots.Kind) robots.Robots {
    const partner = [2]f32{ robot_home[0] + apart_px, robot_home[1] };
    const herded = [2]f32{ robot_home[0] + 40, robot_home[1] };
    return switch (k) {
        .crab => robots.Robots.init(&.{ robot_home, partner }, &.{ .crab, .grazer }),
        .collie => robots.Robots.init(&.{ robot_home, herded }, &.{ .collie, .grazer }),
        else => robots.Robots.init(&.{robot_home}, &.{k}),
    };
}

var last_hit: robots.Hit = .none;

const view = [2]f32{ 420, 240 };
const sleep_px = view[0] / 2 + robots.Band.padding_px;

const Bands = struct {
    all: [8]f32 = undefined,
    n: usize = 0,
    away: f32,
    far: f32,
};

fn bands(c: *const robots.Creature) Bands {
    const s = c.senses;
    const reset = sleep_px;
    var b: Bands = .{ .away = (s.give_up + reset) / 2, .far = reset * 2 };
    var near: f32 = 0;
    for (c.attacks) |a| {
        b.all[b.n] = (near + a.reach) / 2;
        b.n += 1;
        near = a.reach;
    }
    if (s.spot / 2 > near) {
        b.all[b.n] = (near + s.spot / 2) / 2;
        b.n += 1;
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
    legs: u8,
    leg_running: bool,
    spun: bool,
    reel: std.meta.Child(@FieldType(robots.Robots, "reels")),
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
        .legs = r.tripods.of(0).legs,
        .leg_running = r.tripods.of(0).leg_clock > 0,
        .spun = r.row(0).blast != null and r.blasters.spun[r.blasters.slot[0]],
        .reel = r.reels[0],
    };
}

const Blow = struct { damage: u8 = 0, poise: u8 = 0, side: Side = .front };

fn robot_target(r: *const robots.Robots, band: f32) [2]f32 {
    var n = r.*;
    n.pos[0] = robot_home;
    const mid = n.middle(0);
    return .{ mid[0] + band, mid[1] };
}

fn robot_tick(r: robots.Robots, at: [2]f32, ex: Scene) robots.Robots {
    var n = r;
    n.band = robots.Band.of_view(.{ at[0] - view[0] / 2, at[1] - view[1] / 2 }, view);
    n.pos[0] = robot_home;
    switch (ex.place) {
        .inside => {},
        .edge => n.pos[0][0] += edge_px,
        .out => n.pos[0][0] += out_px,
    }
    if (ex.low and (n.state[0] == .roll or n.state[0] == .fetch)) n.hp[0] = 1;
    n.air = @splat(air_of(ex.air));
    n.target_air = .{};
    if (n.n == 2) {
        const grazer = robots.creatures.get(.grazer);
        n.hp[1] = grazer.hp;
        n.poise[1] = grazer.poise;
        n.poise_rest[1] = 0;
        n.state[1] = .blind;
        n.timer[1] = 30;
        n.herd.reset(1);
        n.herd.set_stray(1, ex.stray != .none);
        if (r.kind[0] == .collie and ex.stray == .none) n.herd.release(1);
        const touch = (r.kind[0] == .crab and ex.touching) or
            (r.kind[0] == .collie and ex.stray == .near);
        n.pos[1] = if (touch)
            .{ robot_home[0] + touch_px, robot_home[1] + touch_px }
        else
            .{ robot_home[0] + apart_px, robot_home[1] };
    }
    _ = n.update(0, at, 0, if (ex.walled) &walled_ground else &empty);
    return n;
}

fn robot_sees(r: robots.Robots, at: [2]f32) bool {
    var n = r;
    n.pos[0] = robot_home;
    return n.sees(0, at);
}

fn robot_event(r: robots.Robots, at: [2]f32, ev: RobotEvent, blow: Blow) robots.Robots {
    var n = r;
    last_hit = .none;
    switch (ev) {
        .none => {},
        .hit => if (n.alive(0)) {
            const m = n.middle(0);
            const f = n.face[0];
            const way: [2]f32 = switch (blow.side) {
                .front => .{ f[0] * hitter_px, f[1] * hitter_px },
                .back => .{ -f[0] * hitter_px, -f[1] * hitter_px },
                .flank => .{ -f[1] * hitter_px, f[0] * hitter_px },
            };
            last_hit = n.hit(0, .{ m[0] + way[0], m[1] + way[1] }, blow.damage, blow.poise);
        },
        .parried => if (n.lunging(0) and n.strike(0).parry) n.parried(0, at),
        .landed => if (n.lunging(0)) n.landed(0),
        .thrown => if (n.row(0).decoy != null) {
            _ = robots.Decoy.catches(&n, 0, robots.Decoy.mouth(&n, 0, n.row(0).decoy.?), at);
        },
        .knocked => if (n.row(0).decoy) |d| if (n.state[0] == .windup) {
            _ = robots.Decoy.jam(&n, 0, d);
        },
    }
    return n;
}

fn robot_step(
    r: robots.Robots,
    band: f32,
    ev: RobotEvent,
    blow: Blow,
    ex: Scene,
) robots.Robots {
    const at = robot_target(&r, band);
    return robot_event(robot_tick(r, at, ex), at, ev, blow);
}

fn pinned(c: *const robots.Creature, r: robots.Robots) robots.Robots {
    var n = r;
    if (n.poise_rest[0] > 0) n.poise_rest[0] = c.rest;
    if (n.hp[0] > 0) n.hp[0] = c.hp;
    if (c.footing) |f| if (n.tripods.of(0).leg_clock > 0) {
        n.tripods.at(0).leg_clock = f.window;
    };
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
    if (c.lawn) |l| m = @max(m, l.brake, l.blind);
    if (c.freewheel) |f| m = @max(m, f.ticks, f.stun);
    if (c.shed) |d| m = @max(m, d.ticks, d.recover);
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
    if (band >= sleep_px) {
        const whole = b.state == .patrol and b.hp == c.hp and b.poise == c.poise;
        if (ev == .none and !whole) return robot_fail("a sleeper not at rest", a, band, ev, b);
        return;
    }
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
    const slept = band >= sleep_px;
    if (struck and !goes_on and !opening and !slept)
        return robot_fail("a lunge not followed by an opening", a, band, ev, b);
    if (b.state == .guard and a.state != .guard and (ev != .hit or a.rest == 0))
        return robot_fail("a guard without a chain", a, band, ev, b);
    if (a.state == .guard and b.state == .guard and ev == .hit and blow.side == .front and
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
    const turned_by_hit = ev == .hit and blow.side == .flank and turnable(c, a, band);
    if (b.state == .turn and a.state != .turn and !turned_by_hit and
        !(a.state == .vent and a.timer <= 1))
        return robot_fail("a turn without its whole vent", a, band, ev, b);
    if (c.beam) |m| try check_beam_step(m, a, seen, band, ev, b);
}

fn turnable(c: *const robots.Creature, a: RobotKey, band: f32) bool {
    const out_of_reach = band >= c.attacks[c.attacks.len - 1].reach;
    const near = band < sleep_px;
    if (!near) return false;
    return switch (a.state) {
        .chase, .patrol, .alert => true,
        .brace => out_of_reach,
        .hiss => a.timer > 1,
        .turn => a.timer <= 1,
        else => false,
    };
}

// met: the state the event meets, after this step's tick
const Step = struct {
    a: RobotKey,
    met: robots.State,
    ex: Scene,
    ev: RobotEvent,
    blow: Blow,
    band: f32,
};

fn special_fail(comptime what: []const u8, st: Step, hit: robots.Hit, b: RobotKey) Fail {
    const fmt = "specialty: " ++ what ++
        "\n  from {any}\n  band {d} event {s} hit {s}\n  {any}\n  to {any}\n";
    std.debug.print(fmt, .{ st.a, st.band, @tagName(st.ev), @tagName(hit), st.ex, b });
    return error.Invariant;
}

fn check_special_step(c: *const robots.Creature, st: Step, hit: robots.Hit, b: RobotKey) Fail!void {
    const a = st.a;
    const idle = st.ev == .none;
    const hits = st.ev == .hit;
    const near = st.band < sleep_px;
    const tracked = tracks(c, st.ex.air);
    // the target's distance: the band less how far the place moved the robot toward it
    const moved: f32 = switch (st.ex.place) {
        .inside => 0,
        .edge => edge_px,
        .out => out_px,
    };
    const apart = @abs(st.band - moved);
    if (idle and a.state == .patrol and b.state == .alert and apart >= seen_within(c, st.ex.air) and
        !tracked)
        return special_fail("spotted past its spot range in this air", st, hit, b);
    if (idle and near and tracked and a.state == .chase and b.state == .patrol)
        return special_fail("a nose in the scent that gives up the chase", st, hit, b);
    if (idle and near and tracked and st.ex.stray == .none and a.state == .patrol and
        b.state == .patrol)
        return special_fail("a nose in the scent that does not smell the player", st, hit, b);
    if (c.lawn) |l| {
        const lunging = a.state == .lunge or a.state == .again;
        const knocked = a.state == .stagger or a.state == .open or a.state == .flipped;
        if (idle and near and lunging and st.ex.place != .inside and
            !(b.state == .open and b.timer == l.brake))
            return special_fail("a lunge at the line that does not brake", st, hit, b);
        if (b.state == .blind and a.state != .blind and
            !((knocked and st.ex.place == .out and b.timer == l.blind) or !near))
            return special_fail("blind away from the line or its time wrong", st, hit, b);
        if (idle and near and knocked and st.ex.place == .out and b.state != .blind)
            return special_fail("knocked over the line but not blind", st, hit, b);
        if (a.state == .blind and near and !hits) {
            const done = a.timer <= 1;
            if (done and b.state != .patrol)
                return special_fail("blind past its time", st, hit, b);
            if (!done and !(b.state == .blind and b.timer == a.timer - 1))
                return special_fail("blind cut short", st, hit, b);
        }
    }
    if (c.decoy) |d| {
        const thrown_in = st.ev == .thrown and st.met == .windup;
        if (b.state == .file and a.state != .file and !(thrown_in and b.timer == d.file))
            return special_fail("filing without a throw into the open V", st, hit, b);
        if (thrown_in and b.state != .file) return special_fail("a throw into the V", st, hit, b);
        if (st.ev == .thrown and st.met != .windup and b.state == .file and a.state != .file)
            return special_fail("a catch with the V shut", st, hit, b);
        if (st.ev == .knocked and st.met == .windup and !(b.state == .open and b.timer == d.jam))
            return special_fail("a knocked machine in the V that does not jam", st, hit, b);
        if (a.state == .file and idle and near) {
            const done = a.timer <= 1;
            if (done and b.state != .chase) return special_fail("filing past its time", st, hit, b);
            if (!done and !(b.state == .file and b.timer == a.timer - 1))
                return special_fail("filing cut short", st, hit, b);
        }
    }
    if (c.freewheel) |f| {
        if (hit == .rolled and !(a.state == .guard and st.blow.side == .flank and
            b.state == .roll and b.timer == f.ticks))
            return special_fail("a roll not from a side hit on the tuck", st, hit, b);
        if (b.state == .roll and a.state != .roll and hit != .rolled)
            return special_fail("a roll without a side hit", st, hit, b);
        if (a.state == .roll and idle and near) {
            if (st.ex.walled or st.ex.touching) {
                const ends: robots.State = if (st.ex.low) .down else .open;
                if (b.state != ends or (ends == .open and b.timer != f.stun))
                    return special_fail("a roll that ignores a body or a wall", st, hit, b);
            } else if (a.timer > 1 and !(b.state == .roll and b.timer == a.timer - 1)) {
                return special_fail("a free roll that stops early", st, hit, b);
            } else if (a.timer <= 1 and b.state != .recover) {
                return special_fail("a roll that never runs out", st, hit, b);
            }
        }
    }
    if (c.shed) |d| {
        const loose = a.state == .patrol or a.state == .alert or a.state == .chase;
        if (b.state == .fetch and a.state != .fetch and !(loose and st.ex.stray != .none))
            return special_fail("a fetch without a stray", st, hit, b);
        if (loose and near and idle and st.ex.stray != .none and
            !(b.state == .fetch and b.timer == d.ticks))
            return special_fail("a stray the collie does not fetch", st, hit, b);
        if (a.state == .fetch and near and idle) {
            const ok = switch (st.ex.stray) {
                .none => b.state == .chase,
                .far => if (a.timer <= 1)
                    b.state == .chase
                else
                    b.state == .fetch and b.timer == a.timer - 1,
                .near => if (st.ex.low) b.state == .down else b.state == .recover and
                    b.timer == d.recover,
            };
            if (!ok) return special_fail("a fetch that ends wrong", st, hit, b);
        }
    }
    if (c.turnabout != null) {
        const braced = turnable(c, a, st.band);
        if (hit == .turned and !(braced and st.blow.side == .flank and b.state == .turn and
            b.spun and b.timer == c.blast.?.turn))
            return special_fail("a turn not from a side hit while braced", st, hit, b);
        if (braced and hits and st.blow.side == .flank and
            !(b.state == .turn or b.state == .flipped or b.state == .down))
            return special_fail("a side hit on a braced banger that does not turn it", st, hit, b);
        if (b.spun and (b.state == .hiss or b.state == .bang or b.state == .vent))
            return special_fail("a turn left over into the next blast", st, hit, b);
    }
    if (c.footing) |f| {
        if (b.legs >= f.legs or (b.legs > 0) != b.leg_running)
            return special_fail("legs out of their window", st, hit, b);
        if (hit == .slipped and !((b.legs == a.legs + 1 or b.legs == 1) and b.leg_running))
            return special_fail("a slip that does not count a leg", st, hit, b);
        if (hit == .toppled and !(a.legs + 1 == f.legs and b.state == .flipped and b.legs == 0))
            return special_fail("a topple without its legs", st, hit, b);
        if (b.legs > a.legs and hit != .slipped)
            return special_fail("a leg counted without a slip", st, hit, b);
        if (b.legs < a.legs and hit != .toppled and !a.leg_running and near)
            return special_fail("a leg forgiven before its window ran out", st, hit, b);
    }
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
        n = robot_step(n, away, .none, .{}, .{});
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
    ex: Scene,
    n: robots.Robots,
) Fail!void {
    var from = pinned(c, r);
    if (r.poise_rest[0] == 1) from.poise_rest[0] = 1;
    const at = robot_target(&r, band);
    var b = blow;
    b.damage = damage_class(c, robot_tick(r, at, ex).hp[0], blow.damage);
    const twin = pinned(c, robot_step(from, band, ev, b, ex));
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
    if (c.lawn == null) s.remove(.blind);
    if (c.freewheel == null) s.remove(.roll);
    if (c.shed == null) s.remove(.fetch);
    if (c.decoy == null) s.remove(.file);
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
    const start = start_of(k);
    try seen.put(gpa, robot_key(&start), {});
    try queue.append(gpa, start);
    const bnd = bands(c);
    const flanks = c.freewheel != null or c.turnabout != null;
    const sides: usize = if (flanks) 3 else if (c.back > 1 or c.guard != null) 2 else 1;
    const bar = @as(usize, c.poise) + 1;
    const damages: usize = if (walk == .main) 3 else @as(usize, c.hp) + 1;
    const blows = damages * bar * sides;
    const nights: usize = if (c.beam != null) 2 else 1;
    var head: usize = 0;
    while (head < queue.items.len) : (head += 1) {
        const r = queue.items[head];
        if (walk == .main) try check_robot_calms(c, r);
        var refills: [3]Refill = .{ .none, .none, .none };
        var n_refills: usize = 1;
        if (walk == .main and r.poise_rest[0] > 0) {
            refills[n_refills] = .rest;
            n_refills += 1;
        }
        if (walk == .main and r.tripods.of(0).leg_clock > 0) {
            refills[n_refills] = .legs;
            n_refills += 1;
        }
        const variants = refills[0..n_refills];
        for (bnd.all[0..bnd.n]) |band| for (variants) |refill| for (0..nights) |night| {
            for (scenes_of(k)) |ex| {
                var from = r;
                switch (refill) {
                    .none => {},
                    .rest => from.poise_rest[0] = 1,
                    .legs => from.tripods.at(0).leg_clock = 1,
                }
                from.quiet = night == 1;
                const at = robot_target(&r, band);
                const sighted = robot_sees(from, at);
                const ticked = robot_tick(from, at, ex);
                for (std.enums.values(RobotEvent)) |ev| for (0..if (ev == .hit) blows else 1) |x| {
                    const d: u8 = @intCast(x / sides / bar);
                    const blow: Blow = .{
                        .damage = if (walk == .main) ([3]u8{ 0, 1, c.hp })[d] else d,
                        .poise = @intCast(x / sides % bar),
                        .side = @fromBackingInt(@intCast(x % sides)),
                    };
                    const n = robot_event(ticked, at, ev, blow);
                    const hit = last_hit;
                    if (walk == .exact) try check_twin(c, r, band, ev, blow, ex, n);
                    const a = robot_key(&r);
                    try check_robot_step(c, a, sighted, band, ev, blow, robot_key(&n));
                    const stepped: Step = .{
                        .a = a,
                        .met = ticked.state[0],
                        .ex = ex,
                        .ev = ev,
                        .blow = blow,
                        .band = band,
                    };
                    try check_special_step(c, stepped, hit, robot_key(&n));
                    var kept = if (walk == .main) pinned(c, n) else n;
                    kept.quiet = false;
                    const gop = try seen.getOrPut(gpa, robot_key(&kept));
                    if (!gop.found_existing) try queue.append(gpa, kept);
                };
            }
        };
    }
    var states: std.EnumSet(robots.State) = .empty;
    var it = seen.keyIterator();
    while (it.next()) |s| states.insert(s.state);
    const want = reachable(c);
    if (!states.eql(want)) {
        var missing = want;
        missing.setIntersection(states.complement());
        var extra = states;
        extra.setIntersection(want.complement());
        std.debug.print("{t}: states never reached {any}, reached but unexpected {any}\n", .{
            k,
            missing.bits.mask,
            extra.bits.mask,
        });
        return error.Invariant;
    }
    return seen.count();
}

const Refill = enum { none, rest, legs };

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
    const start = start_of(k);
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
                robot_step(r, b.far, .none, .{}, .{})
            else
                robot_step(r, b.away, .hit, .{ .poise = @intCast(q) }, .{});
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
    // its own shard (build.zig heavy_walks)
    if (explore_options.heavy_apart) return error.SkipZigTest;
    var wrong = false;
    for (std.enums.values(robots.Kind)) |k| {
        const reached = try explore_robot(std.testing.allocator, k, .main);
        if (reached == robot_states.get(k)) continue;
        std.debug.print("{t}: {d} states\n", .{ k, reached });
        wrong = true;
    }
    try std.testing.expect(!wrong);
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

const LegPair = [2]u8;

fn legs_rule(f: robots.Footing, p: LegPair, hit: bool) LegPair {
    if (hit) {
        if (p[0] + 1 >= f.legs) return .{ 0, 0 };
        return .{ p[0] + 1, f.window };
    }
    if (p[1] == 0) return p;
    if (p[1] == 1) return .{ 0, 0 };
    return .{ p[0], p[1] - 1 };
}

fn explore_legs(gpa: std.mem.Allocator) !usize {
    const f = robots.creatures.get(.tripod).footing.?;
    var seen: std.AutoHashMapUnmanaged(LegPair, void) = .empty;
    defer seen.deinit(gpa);
    var queue: std.ArrayList(LegPair) = .empty;
    defer queue.deinit(gpa);
    try seen.put(gpa, .{ 0, 0 }, {});
    try queue.append(gpa, .{ 0, 0 });
    var head: usize = 0;
    while (head < queue.items.len) : (head += 1) {
        const from = queue.items[head];
        for ([_]bool{ false, true }) |hit| {
            var r = robots.Robots.init(&.{robot_home}, &.{.tripod});
            r.tripods.at(0).legs = from[0];
            r.tripods.at(0).leg_clock = from[1];
            if (hit) {
                r.walked[0] = true;
                _ = r.hit(0, .{ robot_home[0] + hitter_px, robot_home[1] }, 0, 0);
            } else robots.Moves.tick_legs(&r, 0);
            const to = LegPair{ r.tripods.of(0).legs, r.tripods.of(0).leg_clock };
            if (!std.meta.eql(to, legs_rule(f, from, hit))) {
                std.debug.print("legs: {any} hit {} gave {any}\n", .{ from, hit, to });
                return error.Invariant;
            }
            if ((to[0] > 0) != (to[1] > 0) or to[0] >= f.legs or to[1] > f.window)
                return error.Invariant;
            if ((try seen.getOrPut(gpa, to)).found_existing) continue;
            try queue.append(gpa, to);
        }
    }
    return queue.items.len;
}

test "tripod legs: every pair reached keeps the window, the topple and the forgiving" {
    const f = robots.creatures.get(.tripod).footing.?;
    try std.testing.expectEqual(@as(usize, 1 + f.window), try explore_legs(std.testing.allocator));
}

// the grip walked whole: its beats run lift, shake, fly once each in their exact ticks, and at
// every tick of it no input class moves the gripped player, starts a move, or opens it to harm
fn explore_grip() !usize {
    const Grip = sim.Game.Grip;
    var g: Grip = .{ .by = 0, .from = center, .dir = .{ 1, 0 } };
    var beats: [3]u8 = @splat(0);
    while (g.tick < Grip.total) : (g.tick += 1) {
        beats[@backingInt(g.beat())] += 1;
        if (g.tick > 0 and @backingInt(g.beat()) < @backingInt((Grip{
            .by = 0,
            .tick = g.tick - 1,
            .from = center,
            .dir = .{ 1, 0 },
        }).beat())) return error.Invariant;
        var p = Player.init(center);
        p.grip = g.height();
        for (0..input_count()) |k| {
            const in = input_at(k);
            const n = step(p, in);
            if (!std.meta.eql(n.pos, center) or n.mode != .idle) {
                std.debug.print("grip tick {}: input {} moved the player\n", .{ g.tick, k });
                return error.Invariant;
            }
            if (!n.invulnerable() or n.hop_lift() != g.height()) return error.Invariant;
        }
    }
    const want = [3]u8{ Grip.hoist_ticks, Grip.shake_ticks, Grip.fly_ticks };
    if (!std.meta.eql(beats, want)) return error.Invariant;
    return Grip.total;
}

test "grip: every tick of the pigeonhole's hold keeps the player still, untouchable, in order" {
    try std.testing.expectEqual(@as(usize, sim.Game.Grip.total), try explore_grip());
}

test {
    _ = @import("explore/cards.zig");
}
