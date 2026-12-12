//! tests: every mob kind's timings, tick by tick

const std = @import("std");
const Mobs = @import("../Mobs.zig");
const grid = @import("../../world/overworld/grid.zig");
const engine = @import("engine");

const kinds = @import("kinds.zig");
const types = @import("types.zig");
const Herd = @import("Herd.zig");
const grazer = kinds.table.get(.grazer);

const open_field: grid.Tiles.Solid = @splat(false);
const lawn = kinds.table.get(.grazer).attacks[0];

test "a mob spots the player, beeps, chases, winds up, lunges, then stands open" {
    const t = std.testing;
    var r = Mobs.init(&.{.{ 200, 200 }}, &.{.grazer});
    const player = @Vector(2, f32){ 260, 208 };
    var events: [3]?types.Event = .{ null, null, null };
    var seen: usize = 0;
    var tick: u32 = 0;
    while (tick < 400 and r.state[0] != .recover) : (tick += 1) {
        if (r.update(0, player, tick, &open_field)) |e| {
            if (seen < 3) events[seen] = e;
            seen += 1;
        }
    }
    try t.expectEqual(@as(?types.Event, .alert), events[0]);
    try t.expectEqual(@as(?types.Event, .windup), events[1]);
    try t.expectEqual(@as(?types.Event, .lunge), events[2]);
    try t.expectEqual(types.State.recover, r.state[0]);
}

test "a lunge that lands stops, rebounds a little and stands open" {
    const t = std.testing;
    var r = Mobs.init(&.{.{ 200, 200 }}, &.{.grazer});
    r.state[0] = .lunge;
    r.timer[0] = lawn.active;
    r.aim[0] = .{ 1, 0 };
    _ = r.update(0, .{ 300, 208 }, 0, &open_field);
    const at = r.pos[0][0];
    r.landed(0);
    for (0..lawn.recover - 1) |k| _ = r.update(0, .{ 300, 208 }, @intCast(k), &open_field);
    try t.expectEqual(types.State.recover, r.state[0]);
    try t.expect(r.pos[0][0] < at - 1 and r.pos[0][0] > at - 8);
}

test "the wind up lasts its ticks before the lunge, the aim locks after its lock" {
    const t = std.testing;
    var r = Mobs.init(&.{.{ 200, 200 }}, &.{.grazer});
    r.state[0] = .chase;
    _ = r.update(0, .{ 230, 208 }, 0, &open_field);
    try t.expectEqual(types.State.windup, r.state[0]);
    const locked_after = lawn.lock + 1;
    var tick: u32 = 1;
    while (tick < locked_after) : (tick += 1) _ = r.update(0, .{ 230, 208 }, tick, &open_field);
    const aim = r.aim[0];
    while (r.state[0] == .windup) : (tick += 1) _ = r.update(0, .{ 208, 240 }, tick, &open_field);
    try t.expectEqual(aim, r.aim[0]);
    try t.expectEqual(@as(u32, lawn.windup + 1), tick);
}

test "a chip keeps a wind up going, a broken bar staggers it open; four hits put it down" {
    const t = std.testing;
    var r = Mobs.init(&.{.{ 200, 200 }}, &.{.grazer});
    r.state[0] = .windup;
    r.timer[0] = 9;
    try t.expectEqual(types.Hit.chip, r.hit(0, .{ 180, 208 }, 1, 1));
    try t.expect(r.state[0] == .windup and r.timer[0] == 9);
    try t.expectEqual(@as(u8, grazer.poise - 1), r.poise[0]);
    try t.expectEqual(types.Hit.broke, r.hit(0, .{ 180, 208 }, 1, 1));
    try t.expect(r.open(0) and r.timer[0] == Mobs.open_ticks and r.aim[0][0] > 0);
    try t.expect(r.poise[0] == grazer.poise and r.poise_rest[0] == 0);
    try t.expectEqual(types.Hit.chip, r.hit(0, .{ 180, 208 }, 1, 1));
    try t.expectEqual(types.State.stagger, r.state[0]);
    try t.expectEqual(types.Hit.down, r.hit(0, .{ 180, 208 }, 1, 1));
    try t.expect(!r.alive(0));
    try t.expectEqual(types.Hit.none, r.hit(0, .{ 180, 208 }, 1, 1));
}

test "a chipped bar is whole again after a quiet while; a hit wakes a patrolling mob" {
    const t = std.testing;
    var r = Mobs.init(&.{.{ 200, 200 }}, &.{.grazer});
    try t.expectEqual(types.Hit.chip, r.hit(0, .{ 180, 208 }, 0, 1));
    try t.expect(r.state[0] == .chase and r.poise_rest[0] == grazer.rest);
    const away = @Vector(2, f32){ 420, 208 };
    for (0..grazer.rest - 1) |k| _ = r.update(0, away, @intCast(k), &open_field);
    try t.expectEqual(@as(u8, grazer.poise - 1), r.poise[0]);
    _ = r.update(0, away, grazer.rest, &open_field);
    try t.expect(r.poise[0] == grazer.poise and r.poise_rest[0] == 0);
    try t.expectEqual(types.Hit.broke, r.hit(0, .{ 180, 208 }, 2, 4));
    try t.expect(r.open(0));
}

test "a parried mob stands open, then chases again; a riposte can take all its hp" {
    const t = std.testing;
    var r = Mobs.init(&.{.{ 200, 200 }}, &.{.grazer});
    r.state[0] = .lunge;
    r.parried(0, .{ 180, 208 });
    try t.expect(r.open(0) and r.aim[0][0] > 0);
    for (0..Mobs.open_ticks - 1) |k| _ = r.update(0, .{ 230, 208 }, @intCast(k), &open_field);
    try t.expect(r.open(0));
    _ = r.update(0, .{ 230, 208 }, Mobs.open_ticks, &open_field);
    try t.expectEqual(types.State.chase, r.state[0]);
    r.parried(0, .{ 180, 208 });
    try t.expectEqual(types.Hit.down, r.hit(0, .{ 180, 208 }, grazer.hp, 0));
}

test "a downed mob is back at home, whole, once the player is far away" {
    const t = std.testing;
    var r = Mobs.init(&.{.{ 200, 200 }}, &.{.grazer});
    r.pos[0] = .{ 260, 260 };
    r.state[0] = .down;
    r.hp[0] = 0;
    _ = r.update(0, .{ 210, 210 }, 0, &open_field);
    try t.expect(!r.alive(0));
    r.band = .{ .lo = .{ 800, 800 }, .hi = .{ 1000, 1000 } };
    _ = r.update(0, .{ 900, 900 }, 1, &open_field);
    try t.expect(r.alive(0) and r.hp[0] == grazer.hp and r.poise[0] == grazer.poise);
    try t.expectEqual(@Vector(2, f32){ 200, 200 }, r.pos[0]);
}

test "a kind_row row is the grazer with its deltas, senses field by field" {
    const t = std.testing;
    const big = comptime kinds.kind_row(.{ .hp = 10, .poise = 3, .senses = .{ .spot = 80 } });
    try t.expect(big.hp == 10 and big.poise == 3 and big.rest == grazer.rest);
    try t.expect(big.senses.spot == 80 and big.senses.give_up == grazer.senses.give_up);
    try t.expectEqual(grazer.attacks, big.attacks);
    try t.expectEqual(grazer.body, big.body);
    try t.expect(big.guard == null and big.flip == 0 and big.back == 1);
}

const crab = kinds.table.get(.crab);
const crab_mid_x = 200 + crab.body[0] + crab.body[2] / 2;
const crab_mid_y = 200 + crab.body[1] + crab.body[3] / 2;
const crab_front = @Vector(2, f32){ crab_mid_x + 20, crab_mid_y };
const crab_back = @Vector(2, f32){ crab_mid_x - 20, crab_mid_y };

fn lone_crab() Mobs {
    var r = Mobs.init(&.{.{ 200, 200 }}, &.{.crab});
    r.face[0] = .{ 1, 0 };
    return r;
}

fn ticks_in(r: *Mobs, s: types.State, at: @Vector(2, f32)) u32 {
    var n: u32 = 0;
    while (r.state[0] == s and n < 1000) : (n += 1) _ = r.update(0, at, n, &open_field);
    return n;
}

// FIXME: about ten tests here restate the rows' tuning numbers in their names and asserts (wind
// up 18, snap 6, gap 22, hiss 60, kick 16, 5, 24 ...), so a retune edits the row and the test
// twice: one table driven test over every kind's attacks, checking the state machine follows
// the row's own windup, lock, active, gap and recover, keeps each number in one place
test "a crab jabs from range: wind up 18 (the aim locked after 12), snap 6, recover 24" {
    const t = std.testing;
    var r = lone_crab();
    r.state[0] = .chase;
    const at = @Vector(2, f32){ crab_mid_x + 26, crab_mid_y };
    _ = r.update(0, at, 0, &open_field);
    try t.expect(r.state[0] == .windup and r.strike(0).lock == 12 and r.strike(0).parry);
    try t.expectEqual(@as(u32, 18), ticks_in(&r, .windup, at));
    try t.expectEqual(@as(u32, 6), ticks_in(&r, .lunge, at));
    try t.expectEqual(@as(u32, 24), ticks_in(&r, .recover, at));
    try t.expectEqual(types.State.chase, r.state[0]);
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
    const at = @Vector(2, f32){ crab_mid_x + 12, crab_mid_y };
    _ = r.update(0, at, 0, &open_field);
    try t.expect(r.state[0] == .windup and r.strike(0).parry);
    try t.expectEqual(@as(u32, 20), ticks_in(&r, .windup, at));
    try t.expectEqual(@as(u32, 4), ticks_in(&r, .lunge, at));
    try t.expectEqual(types.State.gap, r.state[0]);
    try t.expectEqual(@as(u32, 22), ticks_in(&r, .gap, at));
    try t.expect(r.state[0] == .again and r.lunging(0));
    try t.expectEqual(@as(u32, 6), ticks_in(&r, .again, at));
    try t.expectEqual(@as(u32, 30), ticks_in(&r, .recover, at));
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
    try t.expectEqual(types.Hit.chip, r.hit(0, crab_front, 1, 1));
    try t.expect(r.state[0] == .chase and r.poise[0] == 5);
    try t.expectEqual(types.Hit.chip, r.hit(0, crab_back, 1, 1));
    try t.expect(r.state[0] == .guard and r.timer[0] == 40 and r.poise[0] == 3);
    try t.expectEqual(@Vector(2, f32){ -1, 0 }, r.face[0]);
    const hp = r.hp[0];
    try t.expectEqual(types.Hit.clink, r.hit(0, crab_back, 1, 1));
    try t.expectEqual(types.Hit.clink, r.hit(0, crab_back, 3, 3));
    try t.expect(r.hp[0] == hp and r.poise[0] == 3 and r.state[0] == .guard);
    try t.expectEqual(types.Hit.chip, r.hit(0, crab_front, 1, 1));
    try t.expect(r.state[0] == .guard and r.poise[0] == 1 and r.hp[0] == hp - 1);
    try t.expectEqual(types.Hit.broke, r.hit(0, crab_back, 2, 4));
    try t.expectEqual(types.State.flipped, r.state[0]);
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
    var s = lone_crab();
    _ = s.hit(0, crab_front, 1, 1);
    s.state[0] = .windup;
    s.timer[0] = 9;
    try t.expectEqual(types.Hit.chip, s.hit(0, crab_front, 1, 1));
    try t.expect(s.state[0] == .windup and s.timer[0] == 9);
}

test "a crab's bar: 6 from the front, 3 from behind; broken it lies on its back 75 ticks" {
    const t = std.testing;
    var r = lone_crab();
    try t.expectEqual(types.Hit.chip, r.hit(0, crab_front, 2, 4));
    try t.expectEqual(types.Hit.broke, r.hit(0, crab_front, 2, 4));
    try t.expect(r.state[0] == .flipped and r.open(0) and r.timer[0] == 75);
    try t.expect(r.poise[0] == 6 and r.poise_rest[0] == 0);
    try t.expectEqual(@as(u32, 75), ticks_in(&r, .flipped, crab_front));
    try t.expectEqual(types.State.chase, r.state[0]);
    var s = lone_crab();
    s.state[0] = .windup;
    s.timer[0] = 20;
    try t.expectEqual(types.Hit.chip, s.hit(0, crab_back, 1, 1));
    try t.expectEqual(types.Hit.chip, s.hit(0, crab_back, 1, 1));
    try t.expect(s.state[0] == .windup and s.poise[0] == 2);
    try t.expectEqual(types.Hit.broke, s.hit(0, crab_back, 1, 1));
    try t.expectEqual(types.State.flipped, s.state[0]);
    try t.expectEqual(types.Hit.chip, s.hit(0, crab_front, 1, 0));
    try t.expectEqual(types.State.stagger, s.state[0]);
}

test "a crab goes down with its death's ticks to play; back at home it is whole" {
    const t = std.testing;
    var r = lone_crab();
    try t.expectEqual(types.Hit.down, r.hit(0, crab_front, crab.hp, 0));
    try t.expect(!r.alive(0) and r.timer[0] == crab.death);
    r.band = .{ .lo = .{ 800, 800 }, .hi = .{ 1000, 1000 } };
    _ = r.update(0, .{ 900, 900 }, 1, &open_field);
    try t.expect(r.alive(0) and r.hp[0] == crab.hp and r.poise[0] == crab.poise);
}

const collie = kinds.table.get(.collie);

fn lone_collie(at: f32) struct { Mobs, @Vector(2, f32) } {
    var r = Mobs.init(&.{.{ 200, 200 }}, &.{.collie});
    r.state[0] = .chase;
    const m = r.middle(0);
    return .{ r, .{ m[0] + at, m[1] } };
}

test "a lone collie nips up close (wind up 18, dart 6, recover 20), drives from further" {
    const t = std.testing;
    var r, const near = lone_collie(30);
    _ = r.update(0, near, 0, &open_field);
    try t.expect(r.state[0] == .windup and r.strike(0).parry and r.strike(0).harm == 1);
    try t.expectEqual(@as(u32, 18), ticks_in(&r, .windup, near));
    const at = r.pos[0][0];
    try t.expectEqual(@as(u32, 6), ticks_in(&r, .lunge, near));
    try t.expectEqual(@as(f32, 24), r.pos[0][0] - at);
    try t.expectEqual(@as(u32, 20), ticks_in(&r, .recover, near));
    var s, const far = lone_collie(56);
    _ = s.update(0, far, 0, &open_field);
    try t.expect(s.state[0] == .windup and !s.strike(0).parry and s.strike(0).harm == 2);
    try t.expectEqual(@as(u32, 24), ticks_in(&s, .windup, far));
    try t.expectEqual(@as(u32, 20), ticks_in(&s, .lunge, far));
    try t.expectEqual(@as(u32, 30), ticks_in(&s, .recover, far));
}

const herd_homes = [_][2]f32{
    .{ 200, 200 }, .{ 260, 200 }, .{ 250, 250 }, .{ 170, 260 }, .{ 520, 200 },
};
const herd_kinds = [_]types.Kind{ .collie, .grazer, .grazer, .grazer, .grazer };

fn with_herd() Mobs {
    return Mobs.init(&herd_homes, &herd_kinds);
}

test "grazers near a collie's home join its herd and wander around it" {
    const t = std.testing;
    var r = with_herd();
    for (1..4) |j| try t.expectEqual(@as(?usize, 0), r.herd.leader(&r, j));
    try t.expectEqual(@as(?usize, null), r.herd.leader(&r, 4));
    const player = @Vector(2, f32){ 216, 440 };
    var far: f32 = 0;
    for (0..3000) |k| {
        for (0..r.n) |i| _ = r.update(i, player, @intCast(k), &open_field);
        if (k < 600) continue;
        for (1..4) |j| far = @max(far, engine.vecmath.distance(r.middle(j), r.middle(0)));
    }
    try t.expect(far < 48);
    for (0..r.n) |i| try t.expectEqual(types.State.patrol, r.state[i]);
}

fn herd_fight(r: *Mobs, player: @Vector(2, f32), ticks: u32) ![2]u32 {
    const t = std.testing;
    var calls: u32 = 0;
    var strikes: u32 = 0;
    for (0..ticks) |k| {
        var was: [types.max]types.State = undefined;
        var called: [types.max]u8 = undefined;
        for (0..r.n) |i| {
            was[i] = r.state[i];
            called[i] = r.herd.call_of(i);
        }
        for (0..r.n) |i| _ = r.update(i, player, @intCast(k), &open_field);
        var attacking: u32 = 0;
        for (0..4) |i| {
            const s = r.state[i];
            attacking += @intFromBool(s == .windup or s == .lunge);
            if (r.herd.call_of(i) > called[i]) calls += 1;
            if (s != .windup or was[i] == .windup) continue;
            if (i > 0) {
                try t.expectEqual(@as(u8, 1), called[i]);
                continue;
            }
            strikes += 1;
            const spot = r.herd.spot(r, 0, player).?;
            const m = r.middle(0);
            const to_me = engine.vecmath.unit(m - player);
            const to_spot = engine.vecmath.unit(spot - player);
            try t.expect(@reduce(.Add, to_me * to_spot) > 0.9);
        }
        try t.expect(attacking <= 1);
    }
    return .{ calls, strikes };
}

test "the collie whistles one grazer in at a time and attacks from behind the player" {
    const t = std.testing;
    var r = with_herd();
    const player = @Vector(2, f32){ 236, 186 };
    _ = r.update(0, player, 0, &open_field);
    try t.expect(r.state[0] == .alert and r.timer[0] == Herd.call_ticks);
    var blinking: u32 = 0;
    for (1..4) |j| blinking += @intFromBool(r.herd.call_of(j) == Herd.call_ticks + 1);
    try t.expectEqual(@as(u32, 1), blinking);
    const calls, const strikes = try herd_fight(&r, player, 3000);
    try t.expect(calls >= 4 and strikes >= 4);
}

test "a member hit wakes its collie; a downed collie's herd scatters, then each goes alone" {
    const t = std.testing;
    var r = with_herd();
    const m = r.middle(1);
    try t.expectEqual(types.Hit.chip, r.hit(1, .{ m[0] + 20, m[1] }, 1, 1));
    try t.expectEqual(types.State.alert, r.state[0]);
    try t.expectEqual(@as(u8, Herd.call_ticks + 1), r.herd.call_of(1));
    try t.expectEqual(types.Hit.down, r.hit(0, .{ 180, 210 }, collie.hp, 0));
    const before = engine.vecmath.distance(r.middle(2), r.middle(0));
    for (1..4) |j| try t.expect(
        r.state[j] == .patrol and r.herd.scatter_of(j) == Herd.scatter_ticks,
    );
    try t.expect(r.herd.call_of(1) == 0 and r.herd.leader(&r, 1) == null);
    const player = @Vector(2, f32){ 216, 440 };
    for (0..Herd.scatter_ticks) |k| {
        for (0..r.n) |i| _ = r.update(i, player, @intCast(k), &open_field);
    }
    try t.expect(engine.vecmath.distance(r.middle(2), r.middle(0)) > before + 100);
    for (1..4) |j| try t.expectEqual(@as(u8, 0), r.herd.scatter_of(j));
    const near = @Vector(2, f32){ r.middle(2)[0] + 40, r.middle(2)[1] };
    _ = r.update(2, near, Herd.scatter_ticks, &open_field);
    try t.expectEqual(types.State.alert, r.state[2]);
}

test "a sleeping collie stays home and whole while a member in the band wanders" {
    const t = std.testing;
    var r = with_herd();
    r.band = .{ .lo = .{ 240, 150 }, .hi = .{ 320, 300 } };
    try t.expect(r.asleep(0) and r.asleep(3) and r.asleep(4));
    try t.expect(!r.asleep(1) and !r.asleep(2));
    const player = @Vector(2, f32){ 216, 440 };
    var moved = false;
    for (0..120) |k| {
        for (0..r.n) |i| _ = r.update(i, player, @intCast(k), &open_field);
        try t.expectEqual(herd_homes[0], r.pos[0]);
        try t.expectEqual(types.State.patrol, r.state[0]);
        for ([_]usize{ 3, 4 }) |i| try t.expectEqual(herd_homes[i], r.pos[i]);
        moved = moved or r.pos[1][0] != herd_homes[1][0] or r.pos[1][1] != herd_homes[1][1];
    }
    try t.expect(moved);
    const m = r.middle(1);
    if (!r.asleep(1)) try t.expectEqual(types.Hit.chip, r.hit(1, .{ m[0] + 20, m[1] }, 1, 1));
    _ = r.update(0, player, 120, &open_field);
    try t.expectEqual(types.State.patrol, r.state[0]);
    try t.expectEqual(herd_homes[0], r.pos[0]);
    try t.expectEqual(collie.hp, r.hp[0]);
}

const banger = kinds.table.get(.banger);
const bang_of = banger.blast.?;
const banger_mid: @Vector(2, f32) = .{
    200 + banger.body[0] + banger.body[2] / 2,
    200 + banger.body[1] + 10,
};
const banger_away = @Vector(2, f32){ banger_mid[0] + 200, banger_mid[1] };
const banger_front = @Vector(2, f32){ banger_mid[0], banger_mid[1] + 30 };

fn lone_banger() Mobs {
    var r = Mobs.init(&.{.{ 200, 200 }}, &.{.banger});
    _ = r.update(0, banger_away, 0, &open_field);
    return r;
}

test "a banger braces, hisses 60, bangs 6, vents 40, turns a quarter clockwise in 20" {
    const t = std.testing;
    var r = lone_banger();
    try t.expect(r.state[0] == .brace and r.timer[0] >= bang_of.wait);
    try t.expect(r.timer[0] <= bang_of.wait + bang_of.jitter);
    try t.expectEqual(@Vector(2, f32){ 0, 1 }, r.face[0]);
    const wait = r.timer[0];
    try t.expectEqual(@as(u32, wait), ticks_in(&r, .brace, banger_away));
    try t.expectEqual(@as(u32, 60), ticks_in(&r, .hiss, banger_away));
    try t.expectEqual(@as(u32, 6), ticks_in(&r, .bang, banger_away));
    try t.expectEqual(@as(u32, 40), ticks_in(&r, .vent, banger_away));
    try t.expectEqual(@as(u32, 20), ticks_in(&r, .turn, banger_away));
    try t.expect(r.state[0] == .brace and r.blasters.cone(0)[0] == -1 and r.face[0][0] == -1);
    for ([_]@Vector(2, f32){ .{ 0, -1 }, .{ 1, 0 }, .{ 0, 1 } }) |next| {
        while (r.state[0] != .turn) _ = r.update(0, banger_away, 0, &open_field);
        _ = ticks_in(&r, .turn, banger_away);
        try t.expect(r.blasters.cone(0)[0] == next[0] and r.blasters.cone(0)[1] == next[1]);
    }
}

test "the bang's events: the hiss, the bang, the vent; quiet (the night) it holds its fire" {
    const t = std.testing;
    var r = lone_banger();
    r.timer[0] = 1;
    try t.expectEqual(@as(?types.Event, .hiss), r.update(0, banger_away, 0, &open_field));
    r.timer[0] = 1;
    try t.expectEqual(@as(?types.Event, .bang), r.update(0, banger_away, 0, &open_field));
    r.timer[0] = 1;
    try t.expectEqual(@as(?types.Event, .vent), r.update(0, banger_away, 0, &open_field));
    var q = lone_banger();
    q.quiet = true;
    for (0..1000) |k| _ = q.update(0, banger_away, @intCast(k), &open_field);
    try t.expect(q.state[0] == .brace and q.timer[0] == 0);
    q.quiet = false;
    try t.expectEqual(@as(?types.Event, .hiss), q.update(0, banger_away, 0, &open_field));
}

test "the bang's cone: 90 degrees wide, 72 px deep along its braced face" {
    const t = std.testing;
    var r = lone_banger();
    const m = r.middle(0);
    try t.expect(r.in_blast(0, .{ m[0], m[1] + 70 }));
    try t.expect(!r.in_blast(0, .{ m[0], m[1] + 74 }));
    try t.expect(r.in_blast(0, .{ m[0] + 30, m[1] + 31 }));
    try t.expect(!r.in_blast(0, .{ m[0] + 31, m[1] + 29 }));
    try t.expect(!r.in_blast(0, .{ m[0], m[1] - 20 }));
    r.blasters.set_quarter(0, 1);
    try t.expect(r.in_blast(0, .{ m[0] - 40, m[1] }) and !r.in_blast(0, .{ m[0], m[1] + 40 }));
    try t.expect(r.in_ring(0, .{ m[0] + 47, m[1] }) and !r.in_ring(0, .{ m[0] + 49, m[1] }));
    const g = Mobs.init(&.{.{ 200, 200 }}, &.{.grazer});
    try t.expect(!g.in_blast(0, g.middle(0)) and !g.in_ring(0, g.middle(0)));
}

test "up close a braced banger pivots and kicks: wind up 16, kick 5, recover 22, back braced" {
    const t = std.testing;
    var r = lone_banger();
    const m = r.middle(0);
    const at = @Vector(2, f32){ m[0] - 14, m[1] };
    try t.expectEqual(@as(?types.Event, .windup), r.update(0, at, 0, &open_field));
    try t.expect(r.strike(0).parry and r.face[0][0] < 0);
    try t.expectEqual(@as(u32, 16), ticks_in(&r, .windup, at));
    try t.expectEqual(@as(u32, 5), ticks_in(&r, .lunge, at));
    try t.expectEqual(@as(u32, 22), ticks_in(&r, .recover, at));
    for (0..60) |k| {
        if (r.state[0] == .brace) break;
        _ = r.update(0, banger_away, @intCast(k), &open_field);
    }
    try t.expect(r.state[0] == .brace and r.face[0][1] == 1);
    try t.expectEqual(@Vector(2, f32){ 200, 200 }, r.pos[0]);
    r.state[0] = .lunge;
    r.parried(0, at);
    try t.expect(r.open(0));
}

test "a banger's bar: 8 braced, venting a light takes 4; broken it lies toppled 60 ticks" {
    const t = std.testing;
    var r = lone_banger();
    try t.expectEqual(types.Hit.chip, r.hit(0, banger_front, 1, 1));
    try t.expect(r.state[0] == .brace and r.poise[0] == 7);
    var s = lone_banger();
    s.state[0] = .vent;
    s.timer[0] = 30;
    try t.expectEqual(types.Hit.chip, s.hit(0, banger_front, 1, 1));
    try t.expect(s.state[0] == .vent and s.poise[0] == 4);
    try t.expectEqual(types.Hit.broke, s.hit(0, banger_front, 1, 1));
    try t.expect(s.state[0] == .flipped and s.timer[0] == 60);
}

test "a banger's death hisses 60 ticks, then rings once; far away it is whole again" {
    const t = std.testing;
    var r = lone_banger();
    try t.expectEqual(types.Hit.down, r.hit(0, banger_away, banger.hp, 0));
    var rings: u32 = 0;
    var ticks: u32 = 0;
    for (0..200) |k| {
        if (r.update(0, banger_away, @intCast(k), &open_field) == .ring) {
            rings += 1;
            ticks = @intCast(k + 1);
        }
    }
    try t.expect(rings == 1 and ticks == banger.death and !r.alive(0));
    r.band = .{ .lo = .{ 800, 800 }, .hi = .{ 1000, 1000 } };
    _ = r.update(0, .{ 900, 900 }, 1, &open_field);
    try t.expect(r.alive(0) and r.hp[0] == banger.hp);
}

const tripod_of = kinds.table.get(.tripod).beam.?;

fn lone_tripod() Mobs {
    return Mobs.init(&.{.{ 200, 200 }}, &.{.tripod});
}

fn beside(r: *const Mobs, dx: f32) @Vector(2, f32) {
    const f = r.feet(0);
    return .{ f[0] + dx, f[1] };
}

fn counting(n: u8, dx: f32) Mobs {
    var r = lone_tripod();
    r.state[0] = .count;
    r.tripods.at(0).count = n;
    r.tripods.at(0).beam = beside(&r, dx);
    return r;
}

test "a tripod spots, plants 8, counts 150 seen ticks, bursts 6, cools 90, plants again" {
    const t = std.testing;
    var r = lone_tripod();
    const at = beside(&r, tripod_of.prefer);
    try t.expectEqual(@as(?types.Event, .alert), r.update(0, at, 0, &open_field));
    _ = ticks_in(&r, .alert, at);
    try t.expectEqual(types.State.plant, r.state[0]);
    try t.expectEqual(@as(u32, tripod_of.plant), ticks_in(&r, .plant, at));
    try t.expectEqual(@as(u32, tripod_of.count), ticks_in(&r, .count, at));
    try t.expect(r.state[0] == .burst and r.tripods.of(0).count == tripod_of.count);
    try t.expectEqual(@as(u32, tripod_of.active), ticks_in(&r, .burst, at));
    try t.expect(r.state[0] == .cool and r.tripods.of(0).count == 0);
    try t.expectEqual(@as(u32, tripod_of.cool), ticks_in(&r, .cool, at));
    try t.expectEqual(types.State.plant, r.state[0]);
}

test "unseen, a tripod's count drops to the snow and holds 8 ticks; the 9th loses it" {
    const t = std.testing;
    var r = counting(140, 60);
    const gone = beside(&r, tripod_of.range + 10);
    for (0..tripod_of.grace) |k| {
        try t.expectEqual(@as(?types.Event, null), r.update(0, gone, @intCast(k), &open_field));
        try t.expect(r.state[0] == .count and r.tripods.of(0).count == tripod_of.snow);
    }
    try t.expectEqual(@as(?types.Event, .lost), r.update(0, gone, 9, &open_field));
    try t.expect(r.state[0] == .chase and r.tripods.of(0).count == 0 and r.tripods.of(0).lost == 0);
    var s = counting(140, 60);
    _ = s.update(0, gone, 0, &open_field);
    _ = s.update(0, beside(&s, 60), 1, &open_field);
    try t.expect(s.tripods.of(0).count == tripod_of.snow + 1 and s.tripods.of(0).lost == 0);
}

test "a tripod's kick (16, 5, 24) pauses the count; after it the count goes on" {
    const t = std.testing;
    const kick = kinds.table.get(.tripod).attacks[0];
    var r = counting(100, 10);
    const close = beside(&r, 10);
    try t.expectEqual(@as(?types.Event, .windup), r.update(0, close, 0, &open_field));
    try t.expectEqual(@as(u8, 100), r.tripods.of(0).count);
    const stand = beside(&r, 60);
    try t.expectEqual(@as(u32, kick.windup), ticks_in(&r, .windup, stand));
    try t.expectEqual(@as(u32, kick.active), ticks_in(&r, .lunge, stand));
    try t.expectEqual(@as(u32, kick.recover), ticks_in(&r, .recover, stand));
    try t.expect(r.state[0] == .chase and r.tripods.of(0).count == 100);
    _ = r.update(0, beside(&r, 60), 0, &open_field);
    try t.expect(r.state[0] == .count and r.tripods.of(0).count == 100);
    _ = r.update(0, beside(&r, 60), 0, &open_field);
    try t.expectEqual(@as(u8, 101), r.tripods.of(0).count);
}

test "a broken bar or a death drops a tripod's count; one beam counts at a time" {
    const t = std.testing;
    var r = counting(100, 60);
    try t.expectEqual(types.Hit.broke, r.hit(0, beside(&r, 60), 0, kinds.table.get(.tripod).poise));
    try t.expect(r.state[0] != .count and r.tripods.of(0).count == 0);
    var d = counting(100, 60);
    try t.expectEqual(types.Hit.down, d.hit(0, beside(&d, 60), kinds.table.get(.tripod).hp, 0));
    try t.expectEqual(@as(u8, 0), d.tripods.of(0).count);
    var two = Mobs.init(&.{ .{ 200, 200 }, .{ 200, 260 } }, &.{ .tripod, .tripod });
    two.state = @splat(.count);
    const at = beside(&two, 60);
    for (0..20) |k| for (0..2) |i| {
        _ = two.update(i, at, @intCast(k), &open_field);
    };
    try t.expect(two.tripods.of(0).count == 20 and two.tripods.of(1).count == 0);
}

test "in the quiet a tripod walks home and folds; the player within 32 px or the day wakes it" {
    const t = std.testing;
    var r = lone_tripod();
    r.quiet = true;
    const far = beside(&r, tripod_of.prefer);
    var folded = false;
    for (0..400) |k| folded = folded or r.update(0, far, @intCast(k), &open_field) == .fold;
    try t.expect(folded and r.state[0] == .fold);
    try t.expectEqual(r.home[0], r.pos[0]);
    for (0..100) |k| _ = r.update(0, far, @intCast(k), &open_field);
    try t.expectEqual(types.State.fold, r.state[0]);
    try t.expectEqual(@as(?types.Event, .wake), r.update(0, beside(&r, 20), 0, &open_field));
    try t.expectEqual(types.State.alert, r.state[0]);
    var day = lone_tripod();
    day.state[0] = .fold;
    try t.expectEqual(@as(?types.Event, .wake), day.update(0, far, 0, &open_field));
    try t.expectEqual(types.State.patrol, day.state[0]);
}
