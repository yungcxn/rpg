// rogue robots from the old world: they patrol near home, spot the player, chase, and
// telegraph an attack (the eye glows and a servo whines through its wind up; the aim follows
// for its `lock` ticks, then holds, so a roll or a step aside dodges it). after an attack
// they stand open for a moment. a hit takes hp by the move's damage (the row's hp of it puts
// one down) and chips its poise bar: a chipped robot goes on (a wind up, a lunge), a broken
// bar staggers it into the open state a parried lunge leaves (`open_ticks`, a riposte; a kind
// with `flip` lies on its back instead), and a bar left alone its `rest` ticks is whole again.
// a kind with a guard tucks on a chain's second hit (front hits under its hold clink off),
// then strikes back. down or left alone, they are back at home once the player is far away.
// struct of arrays with a kind each, the kind's numbers a comptime row (`creatures`),
// deterministic (wandering from a hash of the tick).
const std = @import("std");
const world_mod = @import("world.zig");

pub const max = 8;
pub const State = enum(u8) {
    patrol,
    alert,
    chase,
    windup,
    lunge,
    recover,
    stagger,
    open,
    down,
    // between an attack's two snaps, then the second
    gap,
    again,
    // tucked after a chain's second hit
    guard,
    // its bar broken: on its back, open to a riposte
    flipped,
};
pub const Kind = enum { grazer, crab };

// it starts `reach` px from the player (the guard's attack: when the guard ends) and winds up,
// the aim following for its first `lock` ticks; then it flies `active` ticks at `speed` px a
// tick, snaps again `gap` ticks later for `again` ticks if it has a second snap, and recovers.
// it hits with its body stretched `claw` px toward the aim: `harm` half hearts; a parry turns
// it aside unless it is roll only
pub const Attack = struct {
    reach: f32,
    windup: u16,
    lock: u16,
    active: u16,
    gap: u16 = 0,
    again: u16 = 0,
    recover: u16,
    speed: f32,
    harm: u8,
    claw: f32 = 0,
    parry: bool = true,
};

// px from the player: it spots them this close, gives up the chase this far
pub const Senses = struct { spot: f32, give_up: f32 };

// tucked `ticks`: a hit from the front taking less than `holds` poise clinks off; then `then`
pub const Guard = struct { ticks: u16, holds: u8, then: Attack };

// a kind: its hp, its poise bar and the quiet ticks before a chipped one is whole (a hit from
// behind takes `back` times its poise), the boxes in its `size` px square sprite box (it is
// hit with its body, walks on its base), its attacks (the first whose reach the player is
// in), its guard, its ticks on its back when the bar breaks (0: it stands open) and the ticks
// its death plays (the drawing's clock)
pub const Creature = struct {
    hp: u8,
    poise: u8,
    rest: u8,
    back: u8 = 1,
    senses: Senses,
    size: f32 = 16,
    body: [4]f32,
    base: [4]f32,
    attacks: []const Attack,
    guard: ?Guard = null,
    flip: u16 = 0,
    death: u16 = 0,

    // attack k: its own, past them the guard's
    pub fn attack(c: *const Creature, k: u8) *const Attack {
        if (k < c.attacks.len) return &c.attacks[k];
        return &c.guard.?.then;
    }
};

// an old lawn bot gone wild: one light hit chips its bar, the second (or a greatsword light,
// any heavy, the howl) breaks it, so a short chain still stuns
const grazer: Creature = .{
    .hp = 4,
    .poise = 2,
    .rest = 90,
    .senses = .{ .spot = 72, .give_up = 150 },
    .body = .{ 2, 3, 12, 13 },
    .base = .{ 3, 10, 10, 6 },
    .attacks = &.{.{
        .reach = 36,
        .windup = 26,
        .lock = 13,
        .active = 10,
        .recover = 34,
        .speed = 2.6,
        .harm = 2,
    }},
};

// a wreck crab (kb/creatures.txt A, it teaches poise and not to mash): a jab from range, up
// close a double clamp whose gap outlasts a roll (parry it); a chain's second hit tucks it
// (front lights clink off), then its shell spins (roll only); from behind a hit takes its bar
// twice; broken, it lies on its back. a 32 px box: the claw reaches past the shell
const crab_clamp: Attack = .{
    .reach = 20,
    .windup = 20,
    .lock = 14,
    .active = 4,
    .gap = 22,
    .again = 6,
    .recover = 30,
    .speed = 0.5,
    .harm = 2,
    .claw = 10,
};
const crab_jab: Attack = .{
    .reach = 32,
    .windup = 18,
    .lock = 12,
    .active = 6,
    .recover = 24,
    .speed = 1,
    .harm = 2,
    .claw = 14,
};
const crab_spin: Attack = .{
    .reach = 0,
    .windup = 14,
    .lock = 10,
    .active = 16,
    .recover = 24,
    .speed = 1.5,
    .harm = 2,
    .claw = 4,
    .parry = false,
};

pub const creatures = std.enums.EnumArray(Kind, Creature).init(.{
    .grazer = creature(.{}),
    .crab = creature(.{
        .hp = 10,
        .poise = 6,
        .back = 2,
        .size = 32,
        .body = .{ 6, 12, 20, 14 },
        .base = .{ 7, 19, 18, 8 },
        .attacks = &[_]Attack{ crab_clamp, crab_jab },
        .guard = Guard{ .ticks = 40, .holds = 4, .then = crab_spin },
        .flip = 75,
        .death = 30,
    }),
});

// px and ticks the same for every kind; speeds in px per tick
pub const reset_px = 320.0;
pub const patrol_radius = 36.0;
const patrol_speed = 0.35;
const chase_speed = 0.7;
const alert_ticks = 22;
const stagger_ticks = 14;
const stagger_push = 1.8;
pub const open_ticks = 60;
const parry_push = 1.2;
const push_fade = 0.82;
// a lunge that lands stops dead and rebounds at this share of its speed
const bounce = 0.5;
const wander_ticks = 150;

// the grazer with `deltas` (the fields that differ; senses field by field), checked for what
// the shared states, the bar and the explorer rely on
fn creature(comptime deltas: anytype) Creature {
    const c = over(Creature, grazer, deltas);
    if (c.hp == 0) @compileError("born down: hp 0");
    // a break refills the bar, a chip rests it: a bar is never empty, chipped while it rests
    if (c.poise == 0 or c.rest == 0) @compileError("a poise bar or a rest of 0");
    if (c.back == 0) @compileError("a back that takes no poise");
    const s = c.senses;
    var near: f32 = 0;
    for (c.attacks) |a| {
        if (!(near < a.reach)) @compileError("reaches out of order: 0 < reach < the next");
        near = a.reach;
        check(a);
    }
    if (!(c.attacks.len > 0 and near < s.spot and s.spot < s.give_up and s.give_up < reset_px))
        @compileError("ranges out of order: reach < spot < give up < reset");
    if (c.guard) |g| {
        if (g.ticks == 0 or g.holds == 0) @compileError("a guard that holds nothing");
        check(g.then);
    }
    for ([_][4]f32{ c.body, c.base }) |b| {
        if (b[2] <= 0 or b[3] <= 0 or b[0] < 0 or b[1] < 0 or
            b[0] + b[2] > c.size or b[1] + b[3] > c.size)
            @compileError("a box empty or outside the sprite");
    }
    return c;
}

// what the shared states rely on in an attack
fn check(comptime a: Attack) void {
    if (a.windup == 0 or a.lock > a.windup) @compileError("an attack without its telegraph");
    if (a.active == 0 or a.speed <= 0 or a.harm == 0) @compileError("an attack that never hurts");
    if ((a.gap == 0) != (a.again == 0)) @compileError("a second snap without its gap");
    if (a.recover == 0) @compileError("an attack without its opening");
}

// `from` with the fields `deltas` names, struct fields field by field
fn over(comptime T: type, comptime from: T, comptime deltas: anytype) T {
    var out = from;
    for (std.meta.fieldNames(@TypeOf(deltas))) |f| {
        const d = @field(deltas, f);
        const F = @FieldType(T, f);
        @field(out, f) = if (@typeInfo(F) == .@"struct") over(F, @field(from, f), d) else d;
    }
    return out;
}

// the attack for the player `dist` px away: the first whose reach they are in
fn pick_for(comptime c: Creature, dist: f32) ?u8 {
    inline for (c.attacks, 0..) |a, k| if (dist < a.reach) return k;
    return null;
}

// the states a chain's second hit tucks a guarded kind from (not in an attack, not open)
fn tucks(s: State) bool {
    return switch (s) {
        .patrol, .alert, .chase, .recover, .stagger => true,
        else => false,
    };
}

pub const Event = enum { alert, windup, lunge };
// what a hit did: nothing (already down), clinked off a guard, chipped the bar, broke it, put
// the robot down
pub const Hit = enum { none, clink, chip, broke, down };

pub const Robots = struct {
    n: usize = 0,
    kind: [max]Kind = @splat(.grazer),
    home: [max][2]f32 = undefined,
    // sprite box top left in world px
    pos: [max][2]f32 = undefined,
    state: [max]State = @splat(.patrol),
    timer: [max]u16 = @splat(0),
    hp: [max]u8 = @splat(grazer.hp),
    poise: [max]u8 = @splat(grazer.poise),
    // ticks until a chipped bar is whole again (0: whole)
    poise_rest: [max]u8 = @splat(0),
    // the attack it is in (Creature.attack)
    pick: [max]u8 = @splat(0),
    // the lunge direction, or the push of a stagger
    aim: [max][2]f32 = @splat(.{ 0, 0 }),
    // where it looks: the way it walks, the player, held through an attack and a guard; a hit
    // from the side it turns its back on takes the row's `back` times the poise
    face: [max][2]f32 = @splat(.{ 0, 1 }),

    pub fn init(homes: []const [2]f32, kinds: []const Kind) Robots {
        var r: Robots = .{ .n = @min(homes.len, max) };
        for (homes[0..r.n], kinds[0..r.n], 0..) |h, k, i| {
            r.home[i] = h;
            r.pos[i] = h;
            r.kind[i] = k;
            r.hp[i] = creatures.get(k).hp;
            r.poise[i] = creatures.get(k).poise;
        }
        return r;
    }

    // robot i's numbers
    pub fn row(r: *const Robots, i: usize) *const Creature {
        return creatures.getPtrConst(r.kind[i]);
    }

    // the attack robot i is in (or was in last)
    pub fn strike(r: *const Robots, i: usize) *const Attack {
        return r.row(i).attack(r.pick[i]);
    }

    pub fn body_of(r: *const Robots, i: usize) [4]f32 {
        const p = r.pos[i];
        const b = r.row(i).body;
        return .{ p[0] + b[0], p[1] + b[1], b[2], b[3] };
    }

    // the footprint that collides with the world
    pub fn base_of(r: *const Robots, i: usize) [4]f32 {
        const p = r.pos[i];
        const b = r.row(i).base;
        return .{ p[0] + b[0], p[1] + b[1], b[2], b[3] };
    }

    // what a lunging robot hurts with: its body stretched by the attack's claw toward the aim
    pub fn strike_box(r: *const Robots, i: usize) [4]f32 {
        const b = r.body_of(i);
        const d = scale(r.aim[i], r.strike(i).claw);
        const x = b[0] + @min(0, d[0]);
        const y = b[1] + @min(0, d[1]);
        return .{ x, y, b[2] + @abs(d[0]), b[3] + @abs(d[1]) };
    }

    pub fn middle(r: *const Robots, i: usize) [2]f32 {
        const b = r.body_of(i);
        return .{ b[0] + b[2] / 2, b[1] + b[3] / 2 };
    }

    pub fn alive(r: *const Robots, i: usize) bool {
        return r.state[i] != .down;
    }

    pub fn lunging(r: *const Robots, i: usize) bool {
        return r.state[i] == .lunge or r.state[i] == .again;
    }

    // open to a riposte: parried, or its bar broken
    pub fn open(r: *const Robots, i: usize) bool {
        return r.state[i] == .open or r.state[i] == .flipped;
    }

    // one tick of robot i against the player standing with its middle at `target`
    pub fn update(
        r: *Robots,
        i: usize,
        target: [2]f32,
        tick: u32,
        solid: *const world_mod.Solid,
    ) ?Event {
        switch (r.kind[i]) {
            inline else => |k| return r.act(creatures.get(k), i, target, tick, solid),
        }
    }

    // the states every kind shares, the kind's numbers constants
    fn act(
        r: *Robots,
        comptime c: Creature,
        i: usize,
        target: [2]f32,
        tick: u32,
        solid: *const world_mod.Solid,
    ) ?Event {
        const a = c.attack(r.pick[i]);
        const mid = r.middle(i);
        const to = [2]f32{ target[0] - mid[0], target[1] - mid[1] };
        const dist = @sqrt(to[0] * to[0] + to[1] * to[1]);
        const home_mid = [2]f32{ r.home[i][0] + c.size / 2, r.home[i][1] + c.size / 2 };
        const from_home = distance(home_mid, target);
        const calm = switch (r.state[i]) {
            .patrol, .down, .alert, .recover, .stagger, .open, .guard, .flipped => true,
            else => false,
        };
        if (from_home > reset_px and calm) {
            r.pos[i] = r.home[i];
            r.state[i] = .patrol;
            r.hp[i] = c.hp;
            r.poise[i] = c.poise;
            r.poise_rest[i] = 0;
            return null;
        }
        r.timer[i] -|= 1;
        if (r.poise_rest[i] > 0) {
            r.poise_rest[i] -= 1;
            if (r.poise_rest[i] == 0) r.poise[i] = c.poise;
        }
        switch (r.state[i]) {
            .down => {},
            .patrol => {
                const v = mix(tick / wander_ticks, @intCast(i));
                const angle = @as(f32, @floatFromInt(v % 628)) / 100;
                const goal = [2]f32{
                    r.home[i][0] + @cos(angle) * patrol_radius,
                    r.home[i][1] + @sin(angle) * patrol_radius,
                };
                r.step_toward(i, goal, patrol_speed, solid);
                if (dist < c.senses.spot) {
                    r.state[i] = .alert;
                    r.timer[i] = alert_ticks;
                    r.face[i] = unit(to);
                    return .alert;
                }
            },
            .alert => {
                r.face[i] = unit(to);
                if (r.timer[i] == 0) r.state[i] = .chase;
            },
            .chase => {
                r.face[i] = unit(to);
                if (dist > c.senses.give_up) {
                    r.state[i] = .patrol;
                } else if (pick_for(c, dist)) |k| {
                    r.pick[i] = k;
                    r.state[i] = .windup;
                    r.timer[i] = c.attacks[k].windup;
                    r.aim[i] = unit(to);
                    return .windup;
                } else {
                    r.move(i, scale(unit(to), chase_speed), solid);
                }
            },
            .windup => {
                if (r.timer[i] > a.windup - a.lock) {
                    r.aim[i] = unit(to);
                    r.face[i] = r.aim[i];
                }
                if (r.timer[i] == 0) {
                    r.state[i] = .lunge;
                    r.timer[i] = a.active;
                    return .lunge;
                }
            },
            .lunge, .again => {
                r.move(i, scale(r.aim[i], a.speed), solid);
                if (r.timer[i] == 0) {
                    if (r.state[i] == .lunge and a.gap > 0) {
                        r.state[i] = .gap;
                        r.timer[i] = a.gap;
                    } else {
                        r.state[i] = .recover;
                        r.timer[i] = a.recover;
                        r.aim[i] = .{ 0, 0 };
                    }
                }
            },
            .gap => if (r.timer[i] == 0) {
                r.state[i] = .again;
                r.timer[i] = a.again;
                return .lunge;
            },
            .recover, .stagger, .open, .flipped => {
                r.move(i, r.aim[i], solid);
                r.aim[i] = scale(r.aim[i], push_fade);
                if (r.timer[i] == 0) r.state[i] = .chase;
            },
            .guard => if (c.guard) |g| if (r.timer[i] == 0) {
                r.pick[i] = c.attacks.len;
                r.state[i] = .windup;
                r.timer[i] = g.then.windup;
                r.aim[i] = unit(to);
                return .windup;
            },
        }
        return null;
    }

    // the lunge met the player: it stops and rebounds, then stands open; a first snap of two
    // stops and the second still comes
    pub fn landed(r: *Robots, i: usize) void {
        const a = r.strike(i);
        if (r.state[i] == .lunge and a.gap > 0) {
            r.state[i] = .gap;
            r.timer[i] = a.gap;
            return;
        }
        r.state[i] = .recover;
        r.timer[i] = a.recover;
        r.aim[i] = scale(r.aim[i], -a.speed * bounce);
    }

    // the lunge was parried by a player at `from`: knocked back a little, open
    pub fn parried(r: *Robots, i: usize, from: [2]f32) void {
        const mid = r.middle(i);
        r.state[i] = .open;
        r.timer[i] = open_ticks;
        r.aim[i] = scale(unit(.{ mid[0] - from[0], mid[1] - from[1] }), parry_push);
    }

    // a hit taking `damage` hp and `poise` from a player at `from`. chipped, a robot goes on
    // (a calm one starts the chase; a guarded kind already chipped tucks, facing the hitter);
    // its bar broken, it is pushed back and stands open (or lies on its back), whole again; an
    // open robot hit is knocked out of it (a stagger). tucked, a front hit under the hold
    // clinks off
    pub fn hit(r: *Robots, i: usize, from: [2]f32, damage: u8, poise: u8) Hit {
        if (!r.alive(i)) return .none;
        const c = r.row(i);
        const mid = r.middle(i);
        const away = unit(.{ mid[0] - from[0], mid[1] - from[1] });
        const behind = away[0] * r.face[i][0] + away[1] * r.face[i][1] > 0;
        if (r.state[i] == .guard and !behind and poise < c.guard.?.holds) return .clink;
        r.hp[i] -|= damage;
        if (r.hp[i] == 0) {
            r.state[i] = .down;
            if (c.death > 0) r.timer[i] = c.death;
            return .down;
        }
        const taken = if (behind) poise *| c.back else poise;
        const chipped = r.poise[i] < c.poise;
        r.poise[i] -|= taken;
        const broke = r.poise[i] == 0;
        const was_open = r.open(i);
        if (broke) {
            r.poise[i] = c.poise;
            r.poise_rest[i] = 0;
        } else if (taken > 0) r.poise_rest[i] = c.rest;
        if (!broke and !was_open) {
            if (c.guard) |g| if (chipped and taken > 0 and tucks(r.state[i])) {
                r.state[i] = .guard;
                r.timer[i] = g.ticks;
                r.aim[i] = .{ 0, 0 };
                r.face[i] = .{ -away[0], -away[1] };
                return .chip;
            };
            if (r.state[i] == .patrol) r.state[i] = .chase;
            return .chip;
        }
        const opens = broke and !was_open;
        const flips = opens and c.flip > 0;
        r.state[i] = if (flips) .flipped else if (opens) .open else .stagger;
        r.timer[i] = if (flips) c.flip else if (opens) open_ticks else stagger_ticks;
        r.aim[i] = scale(away, stagger_push);
        return if (broke) .broke else .chip;
    }

    // walks toward `goal`, looking the way it goes
    fn step_toward(
        r: *Robots,
        i: usize,
        goal: [2]f32,
        speed: f32,
        solid: *const world_mod.Solid,
    ) void {
        const d = [2]f32{ goal[0] - r.pos[i][0], goal[1] - r.pos[i][1] };
        if (d[0] * d[0] + d[1] * d[1] < speed * speed) return;
        r.face[i] = unit(d);
        r.move(i, scale(r.face[i], speed), solid);
    }

    // moves one axis at a time, an axis that would put the base into a wall does not move
    fn move(r: *Robots, i: usize, v: [2]f32, solid: *const world_mod.Solid) void {
        inline for (0..2) |axis| {
            const before = r.pos[i][axis];
            r.pos[i][axis] += v[axis];
            if (world_mod.first_solid_in(solid, r.base_of(i)) != null) r.pos[i][axis] = before;
        }
    }
};

fn unit(v: [2]f32) [2]f32 {
    const len = @sqrt(v[0] * v[0] + v[1] * v[1]);
    if (len < 0.001) return .{ 0, 1 };
    return .{ v[0] / len, v[1] / len };
}

fn scale(v: [2]f32, k: f32) [2]f32 {
    return .{ v[0] * k, v[1] * k };
}

fn distance(a: [2]f32, b: [2]f32) f32 {
    return @sqrt((a[0] - b[0]) * (a[0] - b[0]) + (a[1] - b[1]) * (a[1] - b[1]));
}

fn mix(v0: u32, salt: u32) u32 {
    var v = v0 *% 0x9E3779B1 +% salt *% 0x85EBCA77;
    v = (v ^ v >> 15) *% 0x2C1B3C6D;
    return v ^ v >> 12;
}

const open_field: world_mod.Solid = @splat(false);
const lawn = creatures.get(.grazer).attacks[0];

test "a robot spots the player, beeps, chases, winds up, lunges, then stands open" {
    const t = std.testing;
    var r = Robots.init(&.{.{ 200, 200 }}, &.{.grazer});
    const player = [2]f32{ 260, 208 };
    var events: [3]?Event = .{ null, null, null };
    var seen: usize = 0;
    var tick: u32 = 0;
    while (tick < 400 and r.state[0] != .recover) : (tick += 1) {
        if (r.update(0, player, tick, &open_field)) |e| {
            if (seen < 3) events[seen] = e;
            seen += 1;
        }
    }
    try t.expectEqual(@as(?Event, .alert), events[0]);
    try t.expectEqual(@as(?Event, .windup), events[1]);
    try t.expectEqual(@as(?Event, .lunge), events[2]);
    try t.expectEqual(State.recover, r.state[0]);
}

test "a lunge that lands stops, rebounds a little and stands open" {
    const t = std.testing;
    var r = Robots.init(&.{.{ 200, 200 }}, &.{.grazer});
    r.state[0] = .lunge;
    r.timer[0] = lawn.active;
    r.aim[0] = .{ 1, 0 };
    _ = r.update(0, .{ 300, 208 }, 0, &open_field);
    const at = r.pos[0][0];
    r.landed(0);
    for (0..lawn.recover - 1) |k| _ = r.update(0, .{ 300, 208 }, @intCast(k), &open_field);
    try t.expectEqual(State.recover, r.state[0]);
    try t.expect(r.pos[0][0] < at - 1 and r.pos[0][0] > at - 8);
}

test "the wind up lasts its ticks before the lunge, the aim locks after its lock" {
    const t = std.testing;
    var r = Robots.init(&.{.{ 200, 200 }}, &.{.grazer});
    r.state[0] = .chase;
    _ = r.update(0, .{ 230, 208 }, 0, &open_field);
    try t.expectEqual(State.windup, r.state[0]);
    const locked_after = lawn.lock + 1;
    var tick: u32 = 1;
    while (tick < locked_after) : (tick += 1) _ = r.update(0, .{ 230, 208 }, tick, &open_field);
    const aim = r.aim[0];
    // the player steps aside late: the aim stays
    while (r.state[0] == .windup) : (tick += 1) _ = r.update(0, .{ 208, 240 }, tick, &open_field);
    try t.expectEqual(aim, r.aim[0]);
    try t.expectEqual(@as(u32, lawn.windup + 1), tick);
}

test "a chip keeps a wind up going, a broken bar staggers it open; four hits put it down" {
    const t = std.testing;
    var r = Robots.init(&.{.{ 200, 200 }}, &.{.grazer});
    r.state[0] = .windup;
    r.timer[0] = 9;
    try t.expectEqual(Hit.chip, r.hit(0, .{ 180, 208 }, 1, 1));
    try t.expect(r.state[0] == .windup and r.timer[0] == 9);
    try t.expectEqual(@as(u8, grazer.poise - 1), r.poise[0]);
    try t.expectEqual(Hit.broke, r.hit(0, .{ 180, 208 }, 1, 1));
    try t.expect(r.open(0) and r.timer[0] == open_ticks and r.aim[0][0] > 0);
    try t.expect(r.poise[0] == grazer.poise and r.poise_rest[0] == 0);
    // hit while open: knocked out of it
    try t.expectEqual(Hit.chip, r.hit(0, .{ 180, 208 }, 1, 1));
    try t.expectEqual(State.stagger, r.state[0]);
    try t.expectEqual(Hit.down, r.hit(0, .{ 180, 208 }, 1, 1));
    try t.expect(!r.alive(0));
    try t.expectEqual(Hit.none, r.hit(0, .{ 180, 208 }, 1, 1));
}

test "a chipped bar is whole again after a quiet while; a hit wakes a patrolling robot" {
    const t = std.testing;
    var r = Robots.init(&.{.{ 200, 200 }}, &.{.grazer});
    try t.expectEqual(Hit.chip, r.hit(0, .{ 180, 208 }, 0, 1));
    try t.expect(r.state[0] == .chase and r.poise_rest[0] == grazer.rest);
    // the player away (not so far that the robots reset)
    const away = [2]f32{ 420, 208 };
    for (0..grazer.rest - 1) |k| _ = r.update(0, away, @intCast(k), &open_field);
    try t.expectEqual(@as(u8, grazer.poise - 1), r.poise[0]);
    _ = r.update(0, away, grazer.rest, &open_field);
    try t.expect(r.poise[0] == grazer.poise and r.poise_rest[0] == 0);
    // a heavy breaks a whole bar at once
    try t.expectEqual(Hit.broke, r.hit(0, .{ 180, 208 }, 2, 4));
    try t.expect(r.open(0));
}

test "a parried robot stands open, then chases again; a riposte can take all its hp" {
    const t = std.testing;
    var r = Robots.init(&.{.{ 200, 200 }}, &.{.grazer});
    r.state[0] = .lunge;
    r.parried(0, .{ 180, 208 });
    try t.expect(r.open(0) and r.aim[0][0] > 0);
    for (0..open_ticks - 1) |k| _ = r.update(0, .{ 230, 208 }, @intCast(k), &open_field);
    try t.expect(r.open(0));
    _ = r.update(0, .{ 230, 208 }, open_ticks, &open_field);
    try t.expectEqual(State.chase, r.state[0]);
    r.parried(0, .{ 180, 208 });
    try t.expectEqual(Hit.down, r.hit(0, .{ 180, 208 }, grazer.hp, 0));
}

test "a downed robot is back at home, whole, once the player is far away" {
    const t = std.testing;
    var r = Robots.init(&.{.{ 200, 200 }}, &.{.grazer});
    r.pos[0] = .{ 260, 260 };
    r.state[0] = .down;
    r.hp[0] = 0;
    _ = r.update(0, .{ 210, 210 }, 0, &open_field);
    try t.expect(!r.alive(0));
    _ = r.update(0, .{ 900, 900 }, 1, &open_field);
    try t.expect(r.alive(0) and r.hp[0] == grazer.hp and r.poise[0] == grazer.poise);
    try t.expectEqual([2]f32{ 200, 200 }, r.pos[0]);
}

test "a creature row is the grazer with its deltas, senses field by field" {
    const t = std.testing;
    const big = comptime creature(.{ .hp = 10, .poise = 3, .senses = .{ .spot = 80 } });
    try t.expect(big.hp == 10 and big.poise == 3 and big.rest == grazer.rest);
    try t.expect(big.senses.spot == 80 and big.senses.give_up == grazer.senses.give_up);
    try t.expectEqual(grazer.attacks, big.attacks);
    try t.expectEqual(grazer.body, big.body);
    try t.expect(big.guard == null and big.flip == 0 and big.back == 1);
}

// crab: a lone one at (200, 200) facing right
const crab = creatures.get(.crab);
const crab_mid_x = 200 + crab.body[0] + crab.body[2] / 2;
const crab_mid_y = 200 + crab.body[1] + crab.body[3] / 2;
// hitters that far in front of it and behind it
const crab_front = [2]f32{ crab_mid_x + 20, crab_mid_y };
const crab_back = [2]f32{ crab_mid_x - 20, crab_mid_y };

fn lone_crab() Robots {
    var r = Robots.init(&.{.{ 200, 200 }}, &.{.crab});
    r.face[0] = .{ 1, 0 };
    return r;
}

// steps robot 0 against a player at `at` while it is in `s`: the ticks it stays
fn ticks_in(r: *Robots, s: State, at: [2]f32) u32 {
    var n: u32 = 0;
    while (r.state[0] == s and n < 1000) : (n += 1) _ = r.update(0, at, n, &open_field);
    return n;
}

test "a crab jabs from range: wind up 18 (the aim locked after 12), snap 6, recover 24" {
    const t = std.testing;
    var r = lone_crab();
    r.state[0] = .chase;
    const at = [2]f32{ crab_mid_x + 26, crab_mid_y };
    _ = r.update(0, at, 0, &open_field);
    try t.expect(r.state[0] == .windup and r.strike(0).lock == 12 and r.strike(0).parry);
    try t.expectEqual(@as(u32, 18), ticks_in(&r, .windup, at));
    try t.expectEqual(@as(u32, 6), ticks_in(&r, .lunge, at));
    try t.expectEqual(@as(u32, 24), ticks_in(&r, .recover, at));
    try t.expectEqual(State.chase, r.state[0]);
    // the claw reaches past the body toward the aim
    var s = lone_crab();
    s.pick[0] = 1;
    s.aim[0] = .{ 1, 0 };
    const b = s.strike_box(0);
    const reach = b[0] + b[2] - (s.body_of(0)[0] + s.body_of(0)[2]);
    try t.expectEqual(s.strike(0).claw, reach);
}

test "up close a crab clamps twice: wind up 20, snap 4, gap 22, snap 6, recover 30" {
    const t = std.testing;
    var r = lone_crab();
    r.state[0] = .chase;
    const at = [2]f32{ crab_mid_x + 12, crab_mid_y };
    _ = r.update(0, at, 0, &open_field);
    try t.expect(r.state[0] == .windup and r.strike(0).parry);
    try t.expectEqual(@as(u32, 20), ticks_in(&r, .windup, at));
    try t.expectEqual(@as(u32, 4), ticks_in(&r, .lunge, at));
    try t.expectEqual(State.gap, r.state[0]);
    try t.expectEqual(@as(u32, 22), ticks_in(&r, .gap, at));
    try t.expect(r.state[0] == .again and r.lunging(0));
    try t.expectEqual(@as(u32, 6), ticks_in(&r, .again, at));
    try t.expectEqual(@as(u32, 30), ticks_in(&r, .recover, at));
    // a first snap that lands stops there, the second still comes; that one lands: recover
    var s = lone_crab();
    s.state[0] = .chase;
    _ = s.update(0, at, 0, &open_field);
    _ = ticks_in(&s, .windup, at);
    s.landed(0);
    try t.expect(s.state[0] == .gap and s.timer[0] == 22);
    _ = ticks_in(&s, .gap, at);
    s.landed(0);
    try t.expect(s.state[0] == .recover and s.timer[0] == 30);
}

test "a crab's chain: the second hit tucks it, front lights clink off, a heavy goes through" {
    const t = std.testing;
    var r = lone_crab();
    r.state[0] = .chase;
    try t.expectEqual(Hit.chip, r.hit(0, crab_front, 1, 1));
    try t.expect(r.state[0] == .chase and r.poise[0] == 5);
    // the second from behind takes 2 and tucks it, turned to the hitter
    try t.expectEqual(Hit.chip, r.hit(0, crab_back, 1, 1));
    try t.expect(r.state[0] == .guard and r.timer[0] == 40 and r.poise[0] == 3);
    try t.expectEqual([2]f32{ -1, 0 }, r.face[0]);
    const hp = r.hp[0];
    try t.expectEqual(Hit.clink, r.hit(0, crab_back, 1, 1));
    try t.expectEqual(Hit.clink, r.hit(0, crab_back, 3, 3));
    try t.expect(r.hp[0] == hp and r.poise[0] == 3 and r.state[0] == .guard);
    // behind it now a light chips (twice its poise), it stays tucked; a heavy in front breaks
    try t.expectEqual(Hit.chip, r.hit(0, crab_front, 1, 1));
    try t.expect(r.state[0] == .guard and r.poise[0] == 1 and r.hp[0] == hp - 1);
    try t.expectEqual(Hit.broke, r.hit(0, crab_back, 2, 4));
    try t.expectEqual(State.flipped, r.state[0]);
}

test "a tucked crab waits 40 ticks, then its shell spins: wind up 14, spin 16, roll only" {
    const t = std.testing;
    var r = lone_crab();
    r.state[0] = .chase;
    _ = r.hit(0, crab_front, 1, 1);
    _ = r.hit(0, crab_front, 1, 1);
    try t.expectEqual(@as(u32, 40), ticks_in(&r, .guard, crab_front));
    try t.expect(r.state[0] == .windup and !r.strike(0).parry and r.strike(0).windup == 14);
    try t.expectEqual(@as(u32, 14), ticks_in(&r, .windup, crab_front));
    try t.expectEqual(@as(u32, 16), ticks_in(&r, .lunge, crab_front));
    try t.expectEqual(@as(u32, 24), ticks_in(&r, .recover, crab_front));
    // tucked in an attack it does not: a chip keeps the wind up going
    var s = lone_crab();
    _ = s.hit(0, crab_front, 1, 1);
    s.state[0] = .windup;
    s.timer[0] = 9;
    try t.expectEqual(Hit.chip, s.hit(0, crab_front, 1, 1));
    try t.expect(s.state[0] == .windup and s.timer[0] == 9);
}

test "a crab's bar: 6 from the front, 3 from behind; broken it lies on its back 75 ticks" {
    const t = std.testing;
    // a heavy (4) chips, the second breaks: the grazer's rules
    var r = lone_crab();
    try t.expectEqual(Hit.chip, r.hit(0, crab_front, 2, 4));
    try t.expectEqual(Hit.broke, r.hit(0, crab_front, 2, 4));
    try t.expect(r.state[0] == .flipped and r.open(0) and r.timer[0] == 75);
    try t.expect(r.poise[0] == 6 and r.poise_rest[0] == 0);
    try t.expectEqual(@as(u32, 75), ticks_in(&r, .flipped, crab_front));
    try t.expectEqual(State.chase, r.state[0]);
    // from behind a light takes 2: three break a whole bar (in a wind up it goes on)
    var s = lone_crab();
    s.state[0] = .windup;
    s.timer[0] = 20;
    try t.expectEqual(Hit.chip, s.hit(0, crab_back, 1, 1));
    try t.expectEqual(Hit.chip, s.hit(0, crab_back, 1, 1));
    try t.expect(s.state[0] == .windup and s.poise[0] == 2);
    try t.expectEqual(Hit.broke, s.hit(0, crab_back, 1, 1));
    try t.expectEqual(State.flipped, s.state[0]);
    // on its back a hit rights it (a stagger), as a hit knocks any robot out of open
    try t.expectEqual(Hit.chip, s.hit(0, crab_front, 1, 0));
    try t.expectEqual(State.stagger, s.state[0]);
}

test "a crab goes down with its death's ticks to play; back at home it is whole" {
    const t = std.testing;
    var r = lone_crab();
    try t.expectEqual(Hit.down, r.hit(0, crab_front, crab.hp, 0));
    try t.expect(!r.alive(0) and r.timer[0] == crab.death);
    _ = r.update(0, .{ 900, 900 }, 1, &open_field);
    try t.expect(r.alive(0) and r.hp[0] == crab.hp and r.poise[0] == crab.poise);
}
