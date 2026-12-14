//! the player's move logic walked whole: every reachable state checked

// every state reachable from the start under every input class, each one checked; a finite
// abstraction of Player (position, the drawing clock and fields the logic never reads in a
// state left out, counters clamped where the logic stops telling them apart), so a pass is
// a proof for the logic, not a sample
const std = @import("std");
const sim = @import("sim");
const walk_options = @import("walk_options");
const walks = @import("../walks.zig");

// the player walk passed 2^20 with the moon sword (2026-12-08): every class walked whole
const max_states = 1 << 21;

comptime {
    walks.covers(sim.Player, &.{
        "mode",         "mode_ticks", "move",       "buffered", "buffer_age",
        "buffer_waits", "hold",       "hold_heavy", "landed",   "charge_from",
        "since_roll",   "niche",      "form",       "morph_to", "weapon",
        "arms",         "since_run",  "rolling",
    }, .{
        .pos = "every step starts at walks.center (step_held): the logic is position free",
        .prev_pos = "every step starts at walks.center (step_held)",
        .dir = "every step faces down; the four sticks of `dirs` stand for every stick",
        .roll_vel = "the roll's motion: position only",
        .last_px = "last tick's travel, read only as a carried attack's speed: position only",
        .entry_px = "a carried attack's wind up speed: position only",
        .knock = "the walk hurts nothing: no knock ever starts",
        .ledge_hop = "the walk's open ground has no ledge",
        .grip = "the walk has no mob to grip the player",
        .scariness = "the wolf's cells: drawing only",
        .trail = "the dash trail: drawing only (check_forms bounds its length)",
        .trail_len = "the dash trail: drawing only (check_forms bounds it)",
        .events = "this tick's outputs, cleared by every update",
    });
}

const Key = struct {
    mode: sim.Player.Mode,
    mode_ticks: u32,
    move: sim.combat.Move,
    buffered: sim.combat.Press,
    buffer_age: u8,
    buffer_waits: bool,
    hold: bool,
    hold_heavy: bool,
    landed: bool,
    charge_from: sim.combat.Move,
    since_roll: u16,
    since_run: u16,
    roll_ticks: u16,
    running: u16,
    form: sim.Form.FormId,
    morph_to: sim.Form.FormId,
    weapon: sim.combat.Weapon,
    arm: sim.cyborg.Arm,
    released: u3,
    momentum: u2,
    stuck: u16,
};

fn key(p: *const sim.Player) Key {
    const attack = p.mode == .attack;
    return .{
        .mode = p.mode,
        .mode_ticks = if (free(p.mode)) 0 else p.mode_ticks,
        .move = if (attack) p.move else .light1,
        .buffered = p.buffered,
        .buffer_age = if (p.buffered == .none) 0 else @min(
            p.buffer_age,
            sim.combat.buffer_ticks + 1,
        ),
        .buffer_waits = p.buffered != .none and p.buffer_waits,
        .hold = attack and p.hold,
        .hold_heavy = attack and p.hold and p.hold_heavy,
        .landed = attack and p.landed,
        .charge_from = if (attack and p.move == .charge) p.charge_from else .light1,
        .since_roll = @min(p.since_roll, sim.combat.roll_attack_grace + 1),
        // an attack or a roll starts the count over past the grace; a morph outlasts it
        .since_run = if (free(p.mode)) @min(p.since_run, sim.combat.sprint_roll_grace + 1) else 0,
        // the roll's speed and stamina are position and the game's: only its length is logic
        .roll_ticks = if (p.mode == .roll) p.rolling.ticks else 0,
        .running = if (p.mode == .run) @min(p.niche.running, sim.combat.sprint_min) else 0,
        .form = p.form,
        .morph_to = if (p.mode == .morph) p.morph_to else .human,
        // the dash trail is read by drawing only; the hand's class is read only in the human
        // form (a form fights with its own, `fighter`, and swaps its own or nothing); a change
        // back ends idle, a state the hand's swaps reach with any class
        .weapon = if (p.form == .human) p.weapon else .hedgecutter,
        // read only in the cyborg form (fighter, the hold, the swap: all through `Form.arms`);
        // a change into it ends idle, a state its swaps reach with any arm
        .arm = if (p.form == .cyborg) p.arms.held else .saber,
        // read only by the pick of a waiting light press of a class that releases
        .released = if (p.buffered == .light and p.releases()) p.arms.release_level else 0,
        // a momentum class's lights in a row hasten its lights (spec); a new move outside an
        // attack starts the row over
        .momentum = if (attack) p.niche.momentum else 0,
        // a sticking blade's ticks in its mob (stuck_in), reset by every new move
        .stuck = if (attack) p.niche.stuck else 0,
    };
}

fn free(m: sim.Player.Mode) bool {
    return m == .idle or m == .walk or m == .run;
}

// the stick as the branch rows read it, against a player always facing down (`step` turns
// it back: the facing is read only through `Player.stick`, and a diagonal counts by its part
// along the facing, so these four stand for every stick): none, forward, back, side
const dirs = [_][2]i2{ .{ 0, 0 }, .{ 0, 1 }, .{ 0, -1 }, .{ 1, 0 } };
const presses = std.enums.values(sim.combat.Press);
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

fn input_at(i: usize) sim.Player.Input {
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
        .morph = extra != .none and extra != .swap,
        .ring = switch (extra) {
            .morph_wolf => .wolf,
            .morph_cyborg => .cyborg,
            .morph_leopard => .leopard,
            else => null,
        },
    };
}

fn step(p: sim.Player, in: sim.Player.Input) sim.Player {
    return step_held(p, in, p.arms.charge);
}

// a step from `p` with the hold at `held` ticks
fn step_held(p: sim.Player, in: sim.Player.Input, held: u16) sim.Player {
    var n = p;
    n.arms.charge = held;
    n.dir = .down;
    n.pos = walks.center;
    n.prev_pos = walks.center;
    n.update(in, &walks.empty);
    // the charge is read only as the level a release goes off at: the walk pins it to none
    // and lets every release go off at any level the arm reaches, from any state
    // (`releases_at`), a superset of the real holds; the hold itself is walked whole alone
    n.arms.charge = 0;
    return n;
}

// the charges a state is stepped from: none, and for a class that releases, a hold at each
// level the arm reaches (let go: that level goes off)
fn releases_at(
    p: sim.Player,
    in: sim.Player.Input,
    out: *[sim.cyborg.charge_levels + 1]u16,
) []const u16 {
    out[0] = 0;
    if (!p.releases() or in.attack_held) return out[0..1];
    const cap = p.arms.levels.get(p.arms.held);
    for (sim.cyborg.charge_at[0..cap], 1..) |at, k| out[k] = at;
    return out[0 .. @as(usize, cap) + 1];
}

// inputs a state never reads are walked once: run, swap and morph only matter where a free
// stance can start (every tick of a free state, the last tick of a move, a roll's end), a
// landed blade only inside a move
fn relevant(p: sim.Player, in: sim.Player.Input) bool {
    const attack = p.mode == .attack;
    const midway = (attack and (p.move == .charge or p.mode_ticks + 1 < p.spec().total())) or
        p.mode == .morph;
    if (midway and (in.run or in.swap or in.morph)) return false;
    return attack or !in.landed;
}

fn fail(comptime what: []const u8, p: sim.Player, in: sim.Player.Input, n: sim.Player) walks.Fail {
    std.debug.print("invariant: " ++ what ++ "\n  from {any}\n  input {any}\n  to {any}\n", .{
        key(&p), in, key(&n),
    });
    return error.Invariant;
}

fn check_step(p: sim.Player, in: sim.Player.Input, n: sim.Player) walks.Fail!void {
    const unstarted_spend = n.events.started == null and n.events.spend != 0;
    if (unstarted_spend) return fail("spend without a start", p, in, n);
    if (n.events.spend < 0) return fail("negative spend", p, in, n);
    if (in.tired and n.events.spend > 0) return fail("stamina spent on an empty bar", p, in, n);
    if (n.buffered != .none and n.buffer_age > sim.combat.buffer_ticks)
        return fail("a press older than the buffer waits", p, in, n);
    if (n.mode == .attack) {
        const s = n.spec();
        const limit = if (n.move == .charge) sim.combat.charge_max else s.total();
        if (n.mode_ticks >= limit) return fail("a move past its end", p, in, n);
        if (n.move == .parry and !n.shape().can_parry)
            return fail("a form parries that cannot", p, in, n);
    }
    if (n.mode == .roll and n.mode_ticks >= n.rolling.ticks)
        return fail("a roll past its end", p, in, n);
    try check_forms(p, in, n);
    if (n.events.started) |m| {
        const s = sim.combat.spec(n.fighter(), m);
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
fn check_forms(p: sim.Player, in: sim.Player.Input, n: sim.Player) walks.Fail!void {
    if (n.form != p.form and !(p.mode == .morph and n.events.morphed and n.form == p.morph_to))
        return fail("a form changed outside the end of a change", p, in, n);
    if (n.events.morphing) {
        if (p.mode == .morph) return fail("a change turned mid change", p, in, n);
        const want: ?sim.Form.FormId = if (p.form == .human) in.ring else .human;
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
        const from = sim.combat.spec(n.fighter(), n.charge_from);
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
    if (n.trail_len > sim.Player.trail_ticks) return fail(
        "a trail longer than its buffer",
        p,
        in,
        n,
    );
}

// the cyborg's arms: a class that releases starts only its levels' moves, none past the
// arm's level, and no other class starts one; a swap lands on an owned arm; a hold never
// counts past its arm's top
fn check_arms(p: sim.Player, in: sim.Player.Input, n: sim.Player) walks.Fail!void {
    if (n.events.started) |m| {
        const level = sim.cyborg.level_of_move(m);
        if (n.releases()) {
            if (level == null) return fail("a class that releases started a plain move", p, in, n);
            if (level.? > n.arms.levels.get(n.arms.held))
                return fail("a release past its arm's level", p, in, n);
        } else if (level != null) return fail("a release from a class that holds none", p, in, n);
    }
    if (n.events.swapped and n.shape().arms and n.arms.levels.get(n.arms.held) == 0)
        return fail("a swap onto an arm not owned", p, in, n);
}

const weapons = std.enums.values(sim.combat.Weapon);
const moves = std.enums.values(sim.combat.Move);
const Cover = std.StaticBitSet(weapons.len * moves.len * sim.branches.max_per_move);

fn cover_index(w: sim.combat.Weapon, m: sim.combat.Move, row: usize) usize {
    return (@as(
        usize,
        @backingInt(w),
    ) * moves.len + @backingInt(m)) * sim.branches.max_per_move + row;
}

fn rows_total() usize {
    var n: usize = 0;
    for (weapons) |w| for (moves) |m| {
        n += sim.branches.of(w, m).len;
    };
    return n;
}

// a press inside a move starts the first row that fits it (the stick, the tick, the landed
// blow), whenever the start is not denied or a riposte; a branch move starts by no other
// way; each row fires by its own press, which `cover` records
fn check_branch(p: sim.Player, in: sim.Player.Input, n: sim.Player, cover: *Cover) walks.Fail!void {
    const branch_start = if (n.events.started) |m|
        std.mem.indexOfScalar(sim.combat.Move, &sim.branches.targets, m) != null
    else
        false;
    const inside = p.mode == .attack and p.move != .charge;
    if (!inside) {
        if (branch_start) return fail("a branch move outside a move", p, in, n);
        return;
    }
    const waiting = p.buffer_waits or p.buffer_age < sim.combat.buffer_ticks;
    const press = press: {
        if (in.press != .none) break :press in.press;
        if (waiting) break :press p.buffered;
        break :press .none;
    };
    const landed = p.landed or in.landed;
    const w = p.fighter();
    const row = for (sim.branches.of(w, p.move), 0..) |b, i| {
        if (sim.branches.fits(b, press, p.stick(in), p.mode_ticks, landed)) break i;
    } else null;
    const started = n.events.started;
    if (row == null) {
        if (branch_start) return fail("a branch move with no row that fits", p, in, n);
        return;
    }
    const b = sim.branches.of(w, p.move)[row.?];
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

comptime {
    const shortest_morph = @min(sim.Player.morph_in_ticks, sim.Player.morph_out_ticks);
    if (shortest_morph <= sim.combat.sprint_roll_grace)
        @compileError("the key drops since_run in a morph: a morph must outlast the grace");
}

const longest_roll: u32 = sim.combat.sprinted(sim.combat.heavy_roll).ticks;
const busy_max = sim.combat.charge_max + 200 + sim.Player.morph_in_ticks + longest_roll;

const KeySet = std.AutoHashMapUnmanaged(Key, void);

fn check_settles(gpa: std.mem.Allocator, settled: *KeySet, p: sim.Player) !void {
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

fn check_free_press(p: sim.Player) walks.Fail!void {
    if (!free(p.mode)) return;
    for (presses) |press| {
        const no_parry = p.casts() or !p.shape().can_parry;
        if (press == .none or (press == .parry and no_parry)) continue;
        const no_spell = sim.combat.classes.get(p.fighter()).spell == null;
        if (press == .spell and no_spell) continue;
        if (press != .roll and !p.armed()) continue;
        // the attack keys of a class that releases charge it: the release starts the move
        if (p.releases() and (press == .light or press == .heavy)) continue;
        const in: sim.Player.Input = .{ .press = press, .mana = sim.player_health.start_vessel };
        const n = step(p, in);
        if (n.events.started == null and n.mode != .roll)
            return fail("a press from a free stance dropped", p, in, n);
    }
    if (!p.releases()) return;
    for (1..@as(usize, p.arms.levels.get(p.arms.held)) + 1) |level| {
        var held = p;
        held.arms.charge = sim.cyborg.charge_at[level - 1];
        const in: sim.Player.Input = .{ .mana = sim.player_health.start_vessel };
        const n = step(held, in);
        if (n.events.started != sim.cyborg.release(@intCast(level)))
            return fail("a release from a free stance not its level's move", held, in, n);
    }
}

const Worker = struct {
    states: []const sim.Player,
    seen: *const KeySet,
    hands: Hands,
    found: std.ArrayList(sim.Player) = .empty,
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
                var in = input_at(i);
                in.cycle = w.hands.cycle;
                if (!relevant(p, in)) continue;
                if ((in.swap and !w.hands.swaps) or (in.morph and !w.hands.morphs)) continue;
                var holds: [sim.cyborg.charge_levels + 1]u16 = undefined;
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
    if (walk_options.skip_heavy) return error.SkipZigTest;
    var cover: Cover = Cover.empty;
    var start = sim.Player.init(walks.center);
    start.arms.levels = sim.cyborg.full;
    // the bag's classes in hands of three, each hand walked with its swaps; the first also
    // morphs (a change back ends idle, a state every hand's swaps reach)
    const bag_classes = std.enums.values(sim.combat.Weapon)[0..sim.combat.in_hand];
    const slots = sim.combat.right_slots;
    comptime std.debug.assert(bag_classes.len % slots == 0);
    var states: usize = 0;
    var steps: usize = 0;
    var first: usize = 0;
    while (first < bag_classes.len) : (first += slots) {
        var hand: sim.combat.Cycle = .{ .slots = @splat(null) };
        for (bag_classes[first..][0..slots], &hand.slots) |w, *slot| slot.* = w;
        var p = start;
        p.weapon = bag_classes[first];
        const hands: Hands = .{ .cycle = hand, .swaps = true, .morphs = first == 0 };
        const own = try walk_from(p, hands, &cover);
        std.debug.print("{t} hand walk: {d} states, {d} transitions\n", .{
            p.weapon, own.states, own.steps,
        });
        states += own.states;
        steps += own.steps;
    }
    try std.testing.expect(states > 100_000 and steps > 100_000_000);
    // the cyborg with no arm owned (none drawn yet in the game: systems/forms/cyborg.zig)
    var bare = start;
    bare.form = .cyborg;
    bare.arms.levels = .initFill(0);
    const unarmed = try walk_from(bare, .{}, &cover);
    std.debug.print("unarmed cyborg walk: {d} states, {d} transitions\n", .{
        unarmed.states, unarmed.steps,
    });
    // the saber's lower levels: the first walk holds every arm at its top
    for (1..sim.cyborg.saber_levels) |level| {
        var p = start;
        p.form = .cyborg;
        p.arms.levels.set(.saber, @intCast(level));
        const own = try walk_from(p, .{}, &cover);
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
    for ([_]sim.cyborg.Arm{
        .cannon,
        .punch,
    }) |arm| for (1..sim.cyborg.charge_levels + 1) |cap_n| {
        const cap: u3 = @intCast(cap_n);
        const top = sim.cyborg.charge_top(cap);
        for ([_]sim.Player.Mode{ .idle, .roll, .attack, .morph }) |mode| for (0..top + 1) |c| {
            var p = sim.Player.init(walks.center);
            p.form = .cyborg;
            p.arms.held = arm;
            p.arms.levels = sim.cyborg.full;
            p.arms.levels.set(arm, cap);
            p.mode = mode;
            p.move = sim.cyborg.release(1);
            p.morph_to = .human;
            p.arms.charge = @intCast(c);
            const level = sim.cyborg.level_of(p.arms.charge, cap);
            if (c > 0) try t.expect(level >= 1 and level <= cap);
            if (c + 1 <= top) try t.expect(
                sim.cyborg.level_of(@intCast(c + 1), cap) >= level,
            );
            var held = p;
            held.update(.{ .attack_held = true }, &walks.empty);
            states += 2;
            if (mode == .morph) {
                try t.expectEqual(@as(u16, 0), held.arms.charge);
            } else {
                try t.expectEqual(@min(p.arms.charge + 1, top), held.arms.charge);
                try t.expect(held.events.started == null or mode != .idle);
            }
            var let_go = p;
            let_go.update(.{}, &walks.empty);
            try t.expectEqual(@as(u16, 0), let_go.arms.charge);
            if (c == 0 or mode == .morph) {
                try t.expect(let_go.buffered == .none and let_go.events.started == null);
            } else if (mode == .idle) {
                try t.expectEqual(
                    @as(?sim.combat.Move, sim.cyborg.release(level)),
                    let_go.events.started,
                );
            } else {
                try t.expect(let_go.buffered == .light and let_go.arms.release_level == level);
            }
        };
        // a class that holds nothing drops the count
        var saber = sim.Player.init(walks.center);
        saber.form = .cyborg;
        saber.arms.held = .saber;
        saber.arms.charge = top;
        saber.update(.{ .attack_held = true }, &walks.empty);
        try t.expectEqual(@as(u16, 0), saber.arms.charge);
    };
    std.debug.print("hold walk: {d} states\n", .{states});
}

const Walked = struct { states: usize, steps: usize };

// what a walk's swaps go round, and whether it swaps and morphs at all
const Hands = struct { cycle: sim.combat.Cycle = .{}, swaps: bool = false, morphs: bool = false };

fn walk_from(start: sim.Player, hands: Hands, cover: *Cover) !Walked {
    const gpa = std.heap.smp_allocator;
    var seen: KeySet = .empty;
    defer seen.deinit(gpa);
    var settled: KeySet = .empty;
    defer settled.deinit(gpa);
    var queue: std.ArrayList(sim.Player) = .empty;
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
            workers[t] = .{ .states = queue.items[from..to], .seen = &seen, .hands = hands };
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
            var by_mode = std.EnumArray(sim.Player.Mode, usize).initFill(0);
            var it = seen.keyIterator();
            while (it.next()) |k| by_mode.getPtr(k.mode).* += 1;
            std.debug.print("state space over {d}: {any}\n", .{ max_states, by_mode.values });
            return error.StateSpaceTooBig;
        }
    }
    return .{ .states = seen.count(), .steps = steps };
}

// the grip walked whole: its beats run lift, shake, fly once each in their exact ticks, and at
// every tick of it no input class moves the gripped player, starts a move, or opens it to harm
fn explore_grip() !usize {
    const Grip = sim.Grip;
    var g: Grip = .{ .by = 0, .from = walks.center, .dir = .{ 1, 0 } };
    var beats: [3]u8 = @splat(0);
    while (g.tick < Grip.total) : (g.tick += 1) {
        beats[@backingInt(g.beat())] += 1;
        if (g.tick > 0 and @backingInt(g.beat()) < @backingInt((Grip{
            .by = 0,
            .tick = g.tick - 1,
            .from = walks.center,
            .dir = .{ 1, 0 },
        }).beat())) return error.Invariant;
        var p = sim.Player.init(walks.center);
        p.grip = g.height();
        for (0..input_count()) |k| {
            const in = input_at(k);
            const n = step(p, in);
            if (!std.meta.eql(n.pos, walks.center) or n.mode != .idle) {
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
    try std.testing.expectEqual(@as(usize, sim.Grip.total), try explore_grip());
}
