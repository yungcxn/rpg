// rogue robots from the old world: they patrol near home, spot the player, chase, and
// telegraph an attack (the eye glows and a servo whines through its wind up; the aim follows
// for its `lock` ticks, then holds, so a roll or a step aside dodges it). after a lunge they
// stand open for a moment. a hit takes hp by the move's damage (the row's hp of it puts one
// down) and chips its poise bar: a chipped robot goes on (a wind up, a lunge), a broken bar
// staggers it into the open state a parried lunge leaves (`open_ticks`, a riposte), and a
// bar left alone its `rest` ticks is whole again. down or left alone, they are back at home
// once the player is far away. struct of arrays with a kind each, the kind's numbers a
// comptime row (`creatures`), deterministic (wandering from a hash of the tick).
const std = @import("std");
const world_mod = @import("world.zig");

pub const max = 8;
pub const State = enum(u8) { patrol, alert, chase, windup, lunge, recover, stagger, open, down };
pub const Kind = enum { grazer };

// it starts `reach` px from the player and winds up, the aim following for its first `lock`
// ticks; then it flies `active` ticks at `speed` px a tick and recovers. met: `harm` half hearts
pub const Attack = struct {
    reach: f32,
    windup: u16,
    lock: u16,
    active: u16,
    recover: u16,
    speed: f32,
    harm: u8,
};

// px from the player: it spots them this close, gives up the chase this far
pub const Senses = struct { spot: f32, give_up: f32 };

// a kind: its hp, its poise bar and the quiet ticks before a chipped one is whole, the boxes
// in its 16x16 sprite (it hits and is hit with its body, walks on its base), its attack
pub const Creature = struct {
    hp: u8,
    poise: u8,
    rest: u8,
    senses: Senses,
    body: [4]f32,
    base: [4]f32,
    attack: Attack,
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
    .attack = .{
        .reach = 36,
        .windup = 26,
        .lock = 13,
        .active = 10,
        .recover = 34,
        .speed = 2.6,
        .harm = 2,
    },
};

pub const creatures = std.enums.EnumArray(Kind, Creature).init(.{
    .grazer = creature(.{}),
});

// px and ticks the same for every kind; speeds in px per tick
pub const reset_px = 320.0;
const patrol_radius = 36.0;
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
const sprite_px = 16;

// the grazer with `deltas` (the fields that differ; senses and attack field by field),
// checked for what the shared states, the bar and the explorer rely on
fn creature(comptime deltas: anytype) Creature {
    const c = over(Creature, grazer, deltas);
    const a = c.attack;
    if (c.hp == 0) @compileError("born down: hp 0");
    // a break refills the bar, a chip rests it: a bar is never empty, chipped while it rests
    if (c.poise == 0 or c.rest == 0) @compileError("a poise bar or a rest of 0");
    const s = c.senses;
    if (!(0 < a.reach and a.reach < s.spot and s.spot < s.give_up and s.give_up < reset_px))
        @compileError("ranges out of order: reach < spot < give up < reset");
    if (a.windup == 0 or a.lock > a.windup) @compileError("an attack without its telegraph");
    if (a.active == 0 or a.speed <= 0 or a.harm == 0) @compileError("an attack that never hurts");
    if (a.recover == 0) @compileError("an attack without its opening");
    for ([_][4]f32{ c.body, c.base }) |b| {
        if (b[2] <= 0 or b[3] <= 0 or b[0] < 0 or b[1] < 0 or
            b[0] + b[2] > sprite_px or b[1] + b[3] > sprite_px)
            @compileError("a box empty or outside the sprite");
    }
    return c;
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

pub const Event = enum { alert, windup, lunge };
// what a hit did: nothing (already down), chipped the bar, broke it, put the robot down
pub const Hit = enum { none, chip, broke, down };

pub const Robots = struct {
    n: usize = 0,
    kind: [max]Kind = @splat(.grazer),
    home: [max][2]f32 = undefined,
    // sprite top left in world px
    pos: [max][2]f32 = undefined,
    state: [max]State = @splat(.patrol),
    timer: [max]u16 = @splat(0),
    hp: [max]u8 = @splat(grazer.hp),
    poise: [max]u8 = @splat(grazer.poise),
    // ticks until a chipped bar is whole again (0: whole)
    poise_rest: [max]u8 = @splat(0),
    // the lunge direction, or the push of a stagger
    aim: [max][2]f32 = @splat(.{ 0, 0 }),

    pub fn init(homes: []const [2]f32) Robots {
        var r: Robots = .{ .n = @min(homes.len, max) };
        for (homes[0..r.n], 0..) |h, i| {
            r.home[i] = h;
            r.pos[i] = h;
        }
        return r;
    }

    // robot i's numbers
    pub fn row(r: *const Robots, i: usize) *const Creature {
        return creatures.getPtrConst(r.kind[i]);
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

    pub fn middle(r: *const Robots, i: usize) [2]f32 {
        const b = r.body_of(i);
        return .{ b[0] + b[2] / 2, b[1] + b[3] / 2 };
    }

    pub fn alive(r: *const Robots, i: usize) bool {
        return r.state[i] != .down;
    }

    pub fn lunging(r: *const Robots, i: usize) bool {
        return r.state[i] == .lunge;
    }

    pub fn open(r: *const Robots, i: usize) bool {
        return r.state[i] == .open;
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
        const a = c.attack;
        const mid = r.middle(i);
        const to = [2]f32{ target[0] - mid[0], target[1] - mid[1] };
        const dist = @sqrt(to[0] * to[0] + to[1] * to[1]);
        const home_mid = [2]f32{ r.home[i][0] + sprite_px / 2, r.home[i][1] + sprite_px / 2 };
        const from_home = distance(home_mid, target);
        const calm = switch (r.state[i]) {
            .patrol, .down, .alert, .recover, .stagger, .open => true,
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
                    return .alert;
                }
            },
            .alert => if (r.timer[i] == 0) {
                r.state[i] = .chase;
            },
            .chase => {
                if (dist > c.senses.give_up) {
                    r.state[i] = .patrol;
                } else if (dist < a.reach) {
                    r.state[i] = .windup;
                    r.timer[i] = a.windup;
                    r.aim[i] = unit(to);
                    return .windup;
                } else {
                    r.move(i, scale(unit(to), chase_speed), solid);
                }
            },
            .windup => {
                if (r.timer[i] > a.windup - a.lock) r.aim[i] = unit(to);
                if (r.timer[i] == 0) {
                    r.state[i] = .lunge;
                    r.timer[i] = a.active;
                    return .lunge;
                }
            },
            .lunge => {
                r.move(i, scale(r.aim[i], a.speed), solid);
                if (r.timer[i] == 0) {
                    r.state[i] = .recover;
                    r.timer[i] = a.recover;
                    r.aim[i] = .{ 0, 0 };
                }
            },
            .recover => {
                r.move(i, r.aim[i], solid);
                r.aim[i] = scale(r.aim[i], push_fade);
                if (r.timer[i] == 0) r.state[i] = .chase;
            },
            .stagger, .open => {
                r.move(i, r.aim[i], solid);
                r.aim[i] = scale(r.aim[i], push_fade);
                if (r.timer[i] == 0) r.state[i] = .chase;
            },
        }
        return null;
    }

    // the lunge met the player: it stops and rebounds, then stands open
    pub fn landed(r: *Robots, i: usize) void {
        const a = r.row(i).attack;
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
    // (a calm one starts the chase); its bar broken, it is pushed back and stands open, whole
    // again; an open robot hit is knocked out of it (a stagger)
    pub fn hit(r: *Robots, i: usize, from: [2]f32, damage: u8, poise: u8) Hit {
        if (!r.alive(i)) return .none;
        r.hp[i] -|= damage;
        if (r.hp[i] == 0) {
            r.state[i] = .down;
            return .down;
        }
        r.poise[i] -|= poise;
        const broke = r.poise[i] == 0;
        const was_open = r.open(i);
        if (broke) {
            r.poise[i] = r.row(i).poise;
            r.poise_rest[i] = 0;
        } else if (poise > 0) r.poise_rest[i] = r.row(i).rest;
        if (!broke and !was_open) {
            if (r.state[i] == .patrol) r.state[i] = .chase;
            return .chip;
        }
        const mid = r.middle(i);
        const opens = broke and !was_open;
        r.state[i] = if (opens) .open else .stagger;
        r.timer[i] = if (opens) open_ticks else stagger_ticks;
        r.aim[i] = scale(unit(.{ mid[0] - from[0], mid[1] - from[1] }), stagger_push);
        return if (broke) .broke else .chip;
    }

    fn step_toward(
        r: *Robots,
        i: usize,
        goal: [2]f32,
        speed: f32,
        solid: *const world_mod.Solid,
    ) void {
        const d = [2]f32{ goal[0] - r.pos[i][0], goal[1] - r.pos[i][1] };
        if (d[0] * d[0] + d[1] * d[1] < speed * speed) return;
        r.move(i, scale(unit(d), speed), solid);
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

test "a robot spots the player, beeps, chases, winds up, lunges, then stands open" {
    const t = std.testing;
    var r = Robots.init(&.{.{ 200, 200 }});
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
    var r = Robots.init(&.{.{ 200, 200 }});
    r.state[0] = .lunge;
    r.timer[0] = grazer.attack.active;
    r.aim[0] = .{ 1, 0 };
    _ = r.update(0, .{ 300, 208 }, 0, &open_field);
    const at = r.pos[0][0];
    r.landed(0);
    for (0..grazer.attack.recover - 1) |k| _ = r.update(0, .{ 300, 208 }, @intCast(k), &open_field);
    try t.expectEqual(State.recover, r.state[0]);
    try t.expect(r.pos[0][0] < at - 1 and r.pos[0][0] > at - 8);
}

test "the wind up lasts its ticks before the lunge, the aim locks after its lock" {
    const t = std.testing;
    var r = Robots.init(&.{.{ 200, 200 }});
    r.state[0] = .chase;
    _ = r.update(0, .{ 230, 208 }, 0, &open_field);
    try t.expectEqual(State.windup, r.state[0]);
    const locked_after = grazer.attack.lock + 1;
    var tick: u32 = 1;
    while (tick < locked_after) : (tick += 1) _ = r.update(0, .{ 230, 208 }, tick, &open_field);
    const aim = r.aim[0];
    // the player steps aside late: the aim stays
    while (r.state[0] == .windup) : (tick += 1) _ = r.update(0, .{ 208, 240 }, tick, &open_field);
    try t.expectEqual(aim, r.aim[0]);
    try t.expectEqual(@as(u32, grazer.attack.windup + 1), tick);
}

test "a chip keeps a wind up going, a broken bar staggers it open; four hits put it down" {
    const t = std.testing;
    var r = Robots.init(&.{.{ 200, 200 }});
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
    var r = Robots.init(&.{.{ 200, 200 }});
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
    var r = Robots.init(&.{.{ 200, 200 }});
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
    var r = Robots.init(&.{.{ 200, 200 }});
    r.pos[0] = .{ 260, 260 };
    r.state[0] = .down;
    r.hp[0] = 0;
    _ = r.update(0, .{ 210, 210 }, 0, &open_field);
    try t.expect(!r.alive(0));
    _ = r.update(0, .{ 900, 900 }, 1, &open_field);
    try t.expect(r.alive(0) and r.hp[0] == grazer.hp and r.poise[0] == grazer.poise);
    try t.expectEqual([2]f32{ 200, 200 }, r.pos[0]);
}

test "a creature row is the grazer with its deltas, senses and attack field by field" {
    const t = std.testing;
    const deltas = .{ .hp = 10, .poise = 3, .attack = .{ .windup = 18, .lock = 12 } };
    const big = comptime creature(deltas);
    try t.expect(big.hp == 10 and big.poise == 3 and big.rest == grazer.rest);
    try t.expect(big.attack.windup == 18 and big.attack.lock == 12);
    try t.expectEqual(grazer.attack.recover, big.attack.recover);
    try t.expectEqual(grazer.senses, big.senses);
    try t.expectEqual(grazer.body, big.body);
}
