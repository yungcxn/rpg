//! the mobs' logic walked whole: every kind, scene and air, the bar, the tripod's legs

const std = @import("std");
const sim = @import("sim");
const walk_options = @import("walk_options");
const walks = @import("../walks.zig");

const mob_home = [2]f32{ 40 * 16, 30 * 16 };
const MobEvent = enum { none, hit, parried, landed, thrown, knocked };
const mob_busy_max = 400;
const mob_states = std.EnumArray(sim.mob_types.Kind, usize).init(.{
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

// the air the bodies stand in (Clouds.zig): smoke halves the spot range, a nose in the player's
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
const walled_ground: sim.grid.Tiles.Solid = @splat(true);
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

fn scenes_of(k: sim.mob_types.Kind) []const Scene {
    return switch (k) {
        .grazer => comptime aired(&grazer_scenes, .grazer),
        .crab => comptime aired(&crab_scenes, .crab),
        .collie => comptime aired(&collie_scenes, .collie),
        inline .banger, .tripod, .kite, .pigeonhole => |kind| comptime aired(&no_scenes, kind),
    };
}

// every scene in each air the kind can tell apart: smoke for all, scent only for a nose
fn aired(comptime base: []const Scene, comptime k: sim.mob_types.Kind) []const Scene {
    const nose = sim.mob_kinds.table.get(k).senses.nose;
    const airs: []const Air = if (nose) &.{ .clear, .smoked, .tracked } else &.{ .clear, .smoked };
    var out: [base.len * airs.len]Scene = undefined;
    for (airs, 0..) |air, j| for (base, 0..) |s, i| {
        out[j * base.len + i] = s;
        out[j * base.len + i].air = air;
    };
    const all = out;
    return &all;
}

fn air_of(a: Air) sim.Clouds.Air {
    return switch (a) {
        .clear => .{},
        .smoked => .{ .smoked = true },
        .tracked => .{ .tracked = true },
    };
}

// the spot range in the scene's air, and whether a nose there tracks the player
fn seen_within(c: *const sim.mob_kinds.KindRow, a: Air) f32 {
    return if (a == .smoked) c.senses.spot / 2 else c.senses.spot;
}

fn tracks(c: *const sim.mob_kinds.KindRow, a: Air) bool {
    return a == .tracked and c.senses.nose;
}

fn start_of(k: sim.mob_types.Kind) sim.Mobs {
    const partner = [2]f32{ mob_home[0] + apart_px, mob_home[1] };
    const herded = [2]f32{ mob_home[0] + 40, mob_home[1] };
    return switch (k) {
        .crab => sim.Mobs.init(&.{ mob_home, partner }, &.{ .crab, .grazer }),
        .collie => sim.Mobs.init(&.{ mob_home, herded }, &.{ .collie, .grazer }),
        else => sim.Mobs.init(&.{mob_home}, &.{k}),
    };
}

var last_hit: sim.mob_types.Hit = .none;

const view = [2]f32{ 420, 240 };
const sleep_px = view[0] / 2 + sim.Mobs.band_padding_px;

const Bands = struct {
    all: [8]f32 = undefined,
    n: usize = 0,
    away: f32,
    far: f32,
};

fn bands(c: *const sim.mob_kinds.KindRow) Bands {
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

// columns marked "not proven" are merged across states that differ in them: a known gap of the
// walk (open.json mob-walk-columns), not a proof
comptime {
    walks.covers(sim.Mobs, &.{
        "kind",  "state", "timer", "hp", "poise", "poise_rest", "pick", "tripods", "blasters",
        "reels",
    }, .{
        .n = "one mob walked, its partner reset each tick (start_of, mob_tick)",
        .home = "fixed by start_of",
        .pos = "reset to the scene's place each tick (mob_tick)",
        .band = "set from the view each tick (mob_tick)",
        .air = "set by the scene each tick (mob_tick)",
        .target_air = "set clear each tick (mob_tick)",
        .cover = "never set: the scene's ground goes in as the solid grid",
        .quiet = "never set: not proven for the night's quiet",
        .herd = "the partner's reset each tick (mob_tick); not proven for the leader's calls",
        .aim = "not proven: the lunge's way and a knock's push",
        .face = "not proven: the facing a blow's side reads",
        .bend = "not proven: the collie drive's curve",
        .fatigue = "not proven here: Fatigue.zig walks its plates whole on its own",
        .walked = "not proven: a tripod's step this tick",
        .bump = "not proven: the mob a roll last bumped",
        .drift = "not proven: the target's drift between bands",
        .was = "not proven: the target's last place",
    });
}

const MobKey = struct {
    kind: sim.mob_types.Kind,
    state: sim.mob_types.State,
    timer: u16,
    hp: u16,
    poise: u8,
    rest: u8,
    pick: u8,
    count: u8,
    lost: u8,
    legs: u8,
    leg_running: bool,
    spun: bool,
    reel: std.meta.Child(@FieldType(sim.Mobs, "reels")),
};

fn mob_key(r: *const sim.Mobs) MobKey {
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

const Blow = struct { damage: u16 = 0, poise: u8 = 0, side: Side = .front };

fn mob_target(r: *const sim.Mobs, band: f32) [2]f32 {
    var n = r.*;
    n.pos[0] = mob_home;
    const mid = n.middle(0);
    return .{ mid[0] + band, mid[1] };
}

fn mob_tick(r: sim.Mobs, at: [2]f32, ex: Scene) sim.Mobs {
    var n = r;
    const cam = [2]f32{ at[0] - view[0] / 2, at[1] - view[1] / 2 };
    n.band = sim.Band.of_view(cam, view, sim.Mobs.band_padding_px);
    n.pos[0] = mob_home;
    switch (ex.place) {
        .inside => {},
        .edge => n.pos[0][0] += edge_px,
        .out => n.pos[0][0] += out_px,
    }
    if (ex.low and (n.state[0] == .roll or n.state[0] == .fetch)) n.hp[0] = 1;
    n.air = @splat(air_of(ex.air));
    n.target_air = .{};
    if (n.n == 2) {
        const grazer = sim.mob_kinds.table.get(.grazer);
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
            .{ mob_home[0] + touch_px, mob_home[1] + touch_px }
        else
            .{ mob_home[0] + apart_px, mob_home[1] };
    }
    _ = n.update(0, at, 0, if (ex.walled) &walled_ground else &walks.empty);
    return n;
}

fn mob_sees(r: sim.Mobs, at: [2]f32) bool {
    var n = r;
    n.pos[0] = mob_home;
    return n.sees(0, at);
}

fn mob_event(r: sim.Mobs, at: [2]f32, ev: MobEvent, blow: Blow) sim.Mobs {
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
            _ = sim.decoy.catches(&n, 0, sim.decoy.mouth(&n, 0, n.row(0).decoy.?), at);
        },
        .knocked => if (n.row(0).decoy) |d| if (n.state[0] == .windup) {
            _ = sim.decoy.jam(&n, 0, d);
        },
    }
    return n;
}

fn mob_step(
    r: sim.Mobs,
    band: f32,
    ev: MobEvent,
    blow: Blow,
    ex: Scene,
) sim.Mobs {
    const at = mob_target(&r, band);
    return mob_event(mob_tick(r, at, ex), at, ev, blow);
}

fn pinned(c: *const sim.mob_kinds.KindRow, r: sim.Mobs) sim.Mobs {
    var n = r;
    if (n.poise_rest[0] > 0) n.poise_rest[0] = c.rest;
    if (n.hp[0] > 0) n.hp[0] = c.hp;
    if (c.footing) |f| if (n.tripods.of(0).leg_clock > 0) {
        n.tripods.at(0).leg_clock = f.window;
    };
    return n;
}

fn damage_class(c: *const sim.mob_kinds.KindRow, hp: u16, damage: u16) u16 {
    return if (damage >= hp) c.hp else @min(damage, 1);
}

fn mob_fail(
    comptime what: []const u8,
    a: MobKey,
    band: f32,
    ev: MobEvent,
    b: MobKey,
) walks.Fail {
    const fmt = "mob invariant: " ++ what ++ "\n  from {any}\n  band {d} event {s}\n  to {any}\n";
    std.debug.print(fmt, .{ a, band, @tagName(ev), b });
    return error.Invariant;
}

fn longest(c: *const sim.mob_kinds.KindRow) u16 {
    var m: u16 = @max(sim.Mobs.open_ticks, c.flip, c.death);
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

fn check_mob_step(
    c: *const sim.mob_kinds.KindRow,
    a: MobKey,
    seen: bool,
    band: f32,
    ev: MobEvent,
    blow: Blow,
    b: MobKey,
) walks.Fail!void {
    if (b.hp > c.hp) return mob_fail("hp over max", a, band, ev, b);
    if ((b.state == .down) != (b.hp == 0))
        return mob_fail("down and hp disagree", a, band, ev, b);
    if (b.poise == 0 or b.poise > c.poise)
        return mob_fail("poise out of its bar", a, band, ev, b);
    if ((b.poise < c.poise) != (b.rest > 0))
        return mob_fail("a chipped bar without its rest", a, band, ev, b);
    if (b.rest > c.rest) return mob_fail("a rest too long", a, band, ev, b);
    if (b.timer > longest(c)) return mob_fail("a timer past the longest wait", a, band, ev, b);
    if (band >= sleep_px) {
        const whole = b.state == .patrol and b.hp == c.hp and b.poise == c.poise;
        if (ev == .none and !whole) return mob_fail("a sleeper not at rest", a, band, ev, b);
        return;
    }
    const at = c.attack(b.pick);
    if (b.state == .windup and a.state != .windup and b.timer != at.windup)
        return mob_fail("a wind up cut short at its start", a, band, ev, b);
    const told = a.state == .windup and a.timer <= 1;
    if (b.state == .lunge and a.state != .lunge and !told)
        return mob_fail("a lunge without its full telegraph", a, band, ev, b);
    if (b.state == .gap and a.state != .gap and a.state != .lunge and !told)
        return mob_fail("a gap without a first snap", a, band, ev, b);
    if (b.state == .again and a.state != .again and !(a.state == .gap and a.timer <= 1))
        return mob_fail("a second snap without its whole gap", a, band, ev, b);
    const guards = b.pick >= c.attacks.len;
    if (b.state == .windup and a.state != .windup and !at.parry and guards and
        !(a.state == .guard and a.timer <= 1))
        return mob_fail("a roll only attack without its guard", a, band, ev, b);
    const struck = a.state == .lunge or a.state == .again;
    const goes_on = b.state == .lunge or b.state == .gap or b.state == .again;
    const opening = switch (b.state) {
        .recover, .open, .flipped, .stagger, .down, .patrol => true,
        .guard => ev == .hit,
        else => false,
    };
    const slept = band >= sleep_px;
    if (struck and !goes_on and !opening and !slept)
        return mob_fail("a lunge not followed by an opening", a, band, ev, b);
    if (b.state == .guard and a.state != .guard and (ev != .hit or a.rest == 0))
        return mob_fail("a guard without a chain", a, band, ev, b);
    if (a.state == .guard and b.state == .guard and ev == .hit and blow.side == .front and
        blow.poise < c.guard.?.holds and b.hp != a.hp)
        return mob_fail("a guard that lets a light through", a, band, ev, b);
    if (b.state == .flipped and a.state != .flipped and
        !(ev == .hit and b.poise == c.poise and b.rest == 0))
        return mob_fail("on its back without a break", a, band, ev, b);
    if (b.state == .hiss and a.state != .hiss and !(a.state == .brace and a.timer <= 1))
        return mob_fail("a hiss before its wait ran out", a, band, ev, b);
    if (b.state == .bang and a.state != .bang and !(a.state == .hiss and a.timer <= 1))
        return mob_fail("a bang without its whole hiss", a, band, ev, b);
    const off_brace = b.state == .flipped or b.state == .stagger or b.state == .down;
    if (a.state == .bang and b.state != .bang and b.state != .vent and !off_brace)
        return mob_fail("a bang not followed by its vent", a, band, ev, b);
    const turned_by_hit = ev == .hit and blow.side == .flank and turnable(c, a, band);
    if (b.state == .turn and a.state != .turn and !turned_by_hit and
        !(a.state == .vent and a.timer <= 1))
        return mob_fail("a turn without its whole vent", a, band, ev, b);
    if (c.beam) |m| try check_beam_step(m, a, seen, band, ev, b);
}

fn turnable(c: *const sim.mob_kinds.KindRow, a: MobKey, band: f32) bool {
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
    a: MobKey,
    met: sim.mob_types.State,
    ex: Scene,
    ev: MobEvent,
    blow: Blow,
    band: f32,
};

fn special_fail(comptime what: []const u8, st: Step, hit: sim.mob_types.Hit, b: MobKey) walks.Fail {
    const fmt = "specialty: " ++ what ++
        "\n  from {any}\n  band {d} event {s} hit {s}\n  {any}\n  to {any}\n";
    std.debug.print(fmt, .{ st.a, st.band, @tagName(st.ev), @tagName(hit), st.ex, b });
    return error.Invariant;
}

fn check_special_step(
    c: *const sim.mob_kinds.KindRow,
    st: Step,
    hit: sim.mob_types.Hit,
    b: MobKey,
) walks.Fail!void {
    const a = st.a;
    const idle = st.ev == .none;
    const hits = st.ev == .hit;
    const near = st.band < sleep_px;
    const tracked = tracks(c, st.ex.air);
    // the target's distance: the band less how far the place moved the mob toward it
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
            return special_fail("a knocked mob in the V that does not jam", st, hit, b);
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
                const ends: sim.mob_types.State = if (st.ex.low) .down else .open;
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
    m: sim.mob_kinds.Beam,
    a: MobKey,
    seen: bool,
    band: f32,
    ev: MobEvent,
    b: MobKey,
) walks.Fail!void {
    const in_count = a.state == .count and b.state == .count;
    if (b.count > a.count and !(a.state == .count and seen and b.count == a.count + 1))
        return mob_fail("a count that grows unseen or by leaps", a, band, ev, b);
    if (in_count and !seen and b.count > m.snow)
        return mob_fail("a count past the snow with the player unseen", a, band, ev, b);
    if (b.lost > m.grace or (b.lost > 0 and b.state != .count))
        return mob_fail("a lost count past its grace", a, band, ev, b);
    if (b.state == .count and a.state != .count and
        !(a.state == .plant and b.count == 0) and !(a.state == .chase and b.count == a.count))
        return mob_fail("a count without its plant", a, band, ev, b);
    if (b.state == .burst and a.state != .burst and !(a.state == .count and b.count == m.count))
        return mob_fail("a burst without its whole count", a, band, ev, b);
    const off = b.state == .stagger or b.state == .flipped or b.state == .down;
    if (a.state == .burst and b.state != .burst and b.state != .cool and !off)
        return mob_fail("a burst not followed by its cool", a, band, ev, b);
    const kept = switch (b.state) {
        .count, .burst, .windup, .lunge, .recover => true,
        .chase => a.state == .recover,
        else => false,
    };
    if (b.count > 0 and !kept) return mob_fail("a count kept outside its kick", a, band, ev, b);
    if (a.state == .chase and a.count > 0 and b.state != .count and b.count != 0)
        return mob_fail("a kick that keeps its count from it", a, band, ev, b);
}

fn check_mob_calms(c: *const sim.mob_kinds.KindRow, r: sim.Mobs) walks.Fail!void {
    const away = bands(c).away;
    const rest: sim.mob_types.State = if (c.blast != null) .brace else .patrol;
    var n = r;
    for (0..mob_busy_max) |_| {
        const calm = n.state[0] == rest or n.state[0] == .down;
        if (calm and n.poise[0] == c.poise) return;
        n = mob_step(n, away, .none, .{}, .{});
    }
    const what = "never calms with the player away";
    return mob_fail(what, mob_key(&r), away, .none, mob_key(&n));
}

fn check_twin(
    c: *const sim.mob_kinds.KindRow,
    r: sim.Mobs,
    band: f32,
    ev: MobEvent,
    blow: Blow,
    ex: Scene,
    n: sim.Mobs,
) walks.Fail!void {
    var from = pinned(c, r);
    if (r.poise_rest[0] == 1) from.poise_rest[0] = 1;
    const at = mob_target(&r, band);
    var b = blow;
    b.damage = damage_class(c, mob_tick(r, at, ex).hp[0], blow.damage);
    const twin = pinned(c, mob_step(from, band, ev, b, ex));
    const end = pinned(c, n);
    if (!std.meta.eql(mob_key(&twin), mob_key(&end)))
        return mob_fail("a step the main walk misses", mob_key(&r), band, ev, mob_key(&n));
}

fn reachable(c: *const sim.mob_kinds.KindRow) std.EnumSet(sim.mob_types.State) {
    var s: std.EnumSet(sim.mob_types.State) = .full;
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
        for ([_]sim.mob_types.State{ .brace, .hiss, .bang, .vent, .turn }) |b| s.remove(b);
    } else s.remove(.alert);
    const beams = [_]sim.mob_types.State{ .plant, .count, .burst, .cool, .fold };
    if (c.beam == null) for (beams) |b| s.remove(b);
    return s;
}

const Walk = enum { main, exact };

fn explore_mob(gpa: std.mem.Allocator, k: sim.mob_types.Kind, comptime walk: Walk) !usize {
    const c = sim.mob_kinds.table.getPtrConst(k);
    var seen: std.AutoHashMapUnmanaged(MobKey, void) = .empty;
    defer seen.deinit(gpa);
    var queue: std.ArrayList(sim.Mobs) = .empty;
    defer queue.deinit(gpa);
    const start = start_of(k);
    try seen.put(gpa, mob_key(&start), {});
    try queue.append(gpa, start);
    const bnd = bands(c);
    const flanks = c.freewheel != null or c.turnabout != null;
    const sides: usize = sides: {
        if (flanks) break :sides 3;
        if (c.back > 1 or c.guard != null) break :sides 2;
        break :sides 1;
    };
    const bar = @as(usize, c.poise) + 1;
    // the exact walk deals whole half hearts: the step reads hp only as 0 or more (verify.txt)
    const halves_max = c.hp / sim.player_health.half_heart;
    const damages: usize = if (walk == .main) 3 else @as(usize, halves_max) + 1;
    const blows = damages * bar * sides;
    const nights: usize = if (c.beam != null) 2 else 1;
    var head: usize = 0;
    while (head < queue.items.len) : (head += 1) {
        const r = queue.items[head];
        if (walk == .main) try check_mob_calms(c, r);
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
                const at = mob_target(&r, band);
                const sighted = mob_sees(from, at);
                const ticked = mob_tick(from, at, ex);
                for (std.enums.values(MobEvent)) |ev| for (0..if (ev == .hit) blows else 1) |x| {
                    const d: u16 = @intCast(x / sides / bar);
                    const halves = d * sim.player_health.half_heart;
                    const blow: Blow = .{
                        .damage = if (walk == .main) ([3]u16{ 0, 1, c.hp })[d] else halves,
                        .poise = @intCast(x / sides % bar),
                        .side = @fromBackingInt(@intCast(x % sides)),
                    };
                    const n = mob_event(ticked, at, ev, blow);
                    const hit = last_hit;
                    if (walk == .exact) try check_twin(c, r, band, ev, blow, ex, n);
                    const a = mob_key(&r);
                    try check_mob_step(c, a, sighted, band, ev, blow, mob_key(&n));
                    const stepped: Step = .{
                        .a = a,
                        .met = ticked.state[0],
                        .ex = ex,
                        .ev = ev,
                        .blow = blow,
                        .band = band,
                    };
                    try check_special_step(c, stepped, hit, mob_key(&n));
                    var kept = if (walk == .main) pinned(c, n) else n;
                    kept.quiet = false;
                    const gop = try seen.getOrPut(gpa, mob_key(&kept));
                    if (!gop.found_existing) try queue.append(gpa, kept);
                };
            }
        };
    }
    var states: std.EnumSet(sim.mob_types.State) = .empty;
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

fn bar_rule(c: *const sim.mob_kinds.KindRow, poise: u8, rest: u8, q: u8) [2]u8 {
    const p = if (rest == 1) c.poise else poise;
    if (q >= p) return .{ c.poise, 0 };
    if (q > 0) return .{ p - q, c.rest };
    return .{ p, rest -| 1 };
}

fn bar_fail(comptime what: []const u8, from: [2]u8, q: usize, to: [2]u8) walks.Fail {
    std.debug.print("bar: " ++ what ++ "\n  from {any} taking {d}\n  to {any}\n", .{ from, q, to });
    return error.Invariant;
}

fn explore_bar(gpa: std.mem.Allocator, k: sim.mob_types.Kind) !usize {
    const c = sim.mob_kinds.table.getPtrConst(k);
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
                mob_step(r, b.far, .none, .{}, .{})
            else
                mob_step(r, b.away, .hit, .{ .poise = @intCast(q) }, .{});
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

test "mob logic: every reachable state keeps the telegraph, the opening, and calms down" {
    // its own shard (build.zig heavy_walks)
    if (walk_options.skip_heavy) return error.SkipZigTest;
    var wrong = false;
    for (std.enums.values(sim.mob_types.Kind)) |k| {
        const reached = try explore_mob(std.testing.allocator, k, .main);
        if (reached == mob_states.get(k)) continue;
        std.debug.print("{t}: {d} states\n", .{ k, reached });
        wrong = true;
    }
    try std.testing.expect(!wrong);
}

test "mob bar: every pair reached keeps the rules, and every pinned class is reached" {
    for (std.enums.values(sim.mob_types.Kind)) |k| {
        const c = sim.mob_kinds.table.get(k);
        const pairs = 1 + (@as(usize, c.poise) - 1) * c.rest;
        try std.testing.expectEqual(pairs, try explore_bar(std.testing.allocator, k));
    }
}

test "mob abstraction: every concrete step of the grazer has its twin in the main walk" {
    const reached = try explore_mob(std.testing.allocator, .grazer, .exact);
    try std.testing.expectEqual(grazer_exact_states, reached);
}

const LegPair = [2]u8;

fn legs_rule(f: sim.mob_kinds.Footing, p: LegPair, hit: bool) LegPair {
    if (hit) {
        if (p[0] + 1 >= f.legs) return .{ 0, 0 };
        return .{ p[0] + 1, f.window };
    }
    if (p[1] == 0) return p;
    if (p[1] == 1) return .{ 0, 0 };
    return .{ p[0], p[1] - 1 };
}

fn explore_legs(gpa: std.mem.Allocator) !usize {
    const f = sim.mob_kinds.table.get(.tripod).footing.?;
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
            var r = sim.Mobs.init(&.{mob_home}, &.{.tripod});
            r.tripods.at(0).legs = from[0];
            r.tripods.at(0).leg_clock = from[1];
            if (hit) {
                r.walked[0] = true;
                _ = r.hit(0, .{ mob_home[0] + hitter_px, mob_home[1] }, 0, 0);
            } else sim.mob_specials.tick_legs(&r, 0);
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
    const f = sim.mob_kinds.table.get(.tripod).footing.?;
    try std.testing.expectEqual(@as(usize, 1 + f.window), try explore_legs(std.testing.allocator));
}
