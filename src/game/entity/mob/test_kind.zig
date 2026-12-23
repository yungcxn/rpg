//! tests: every mob kind's timings, tick by tick

const std = @import("std");
const Mobs = @import("../Mobs.zig");
const world_grid = @import("../../world/grid.zig");
const fixed = @import("engine:fixed.zig");

const mob_kind = @import("kind.zig");
const entity_mob = @import("../mob.zig");
const Herd = @import("Herd.zig");
const grazer = mob_kind.table.get(.grazer);

const open_field: world_grid.Tiles.Solid = .empty;
const lawn = mob_kind.table.get(.grazer).attacks[0];

test "a mob spots the player, beeps, chases, winds up, lunges, then stands open" {
    const t = std.testing;
    var mobs = Mobs.init(&.{.{ 200, 200 }}, &.{.grazer});
    const player = fixed.from_px(.{ 260, 208 });
    var events: [3]?entity_mob.Event = .{ null, null, null };
    var seen: usize = 0;
    var tick: u32 = 0;
    while (tick < 400 and mobs.state[0] != .recover) : (tick += 1) {
        if (mobs.update(0, player, tick, &open_field, &open_field)) |e| {
            if (seen < 3) events[seen] = e;
            seen += 1;
        }
    }
    try t.expectEqual(@as(?entity_mob.Event, .alert), events[0]);
    try t.expectEqual(@as(?entity_mob.Event, .windup), events[1]);
    try t.expectEqual(@as(?entity_mob.Event, .lunge), events[2]);
    try t.expectEqual(entity_mob.State.recover, mobs.state[0]);
}

test "a lunge that lands stops, rebounds a little and stands open" {
    const t = std.testing;
    var mobs = Mobs.init(&.{.{ 200, 200 }}, &.{.grazer});
    mobs.state[0] = .lunge;
    mobs.timer[0] = lawn.active;
    mobs.aim[0] = .{ fixed.one, 0 };
    _ = mobs.update(0, fixed.from_px(.{ 300, 208 }), 0, &open_field, &open_field);
    const at = mobs.pos[0][0];
    mobs.landed(0);
    for (0..lawn.recover - 1) |k| _ = mobs.update(
        0,
        fixed.from_px(.{ 300, 208 }),
        @intCast(k),
        &open_field,
        &open_field,
    );
    try t.expectEqual(entity_mob.State.recover, mobs.state[0]);
    const back = at - mobs.pos[0][0];
    try t.expect(back > fixed.one and back < fixed.sub(8));
}

test "a chip keeps a wind up going, a broken bar staggers it open; hot, the next hit downs it" {
    const t = std.testing;
    var mobs = Mobs.init(&.{.{ 200, 200 }}, &.{.grazer});
    mobs.state[0] = .windup;
    mobs.timer[0] = 9;
    try t.expectEqual(entity_mob.Hit.chip, mobs.hit(0, fixed.from_px(.{ 180, 208 }), 10, 1));
    try t.expect(mobs.state[0] == .windup and mobs.timer[0] == 9);
    try t.expectEqual(@as(u8, grazer.poise - 1), mobs.poise[0]);
    try t.expectEqual(entity_mob.Hit.broke, mobs.hit(0, fixed.from_px(.{ 180, 208 }), 10, 1));
    try t.expect(mobs.open(0));
    try t.expect(mobs.timer[0] == Mobs.open_ticks);
    try t.expect(mobs.aim[0][0] > 0);
    try t.expect(mobs.poise[0] == grazer.poise and mobs.poise_rest[0] == 0);
    try t.expectEqual(entity_mob.Hit.chip, mobs.hit(0, fixed.from_px(.{ 180, 208 }), 10, 1));
    try t.expectEqual(entity_mob.State.stagger, mobs.state[0]);
    mobs.shield[0].heat();
    try t.expectEqual(entity_mob.Hit.down, mobs.hit(0, fixed.from_px(.{ 180, 208 }), 10, 1));
    try t.expect(!mobs.alive(0));
    try t.expectEqual(entity_mob.Hit.none, mobs.hit(0, fixed.from_px(.{ 180, 208 }), 10, 1));
}

test "a chipped bar is whole again after a quiet while; a hit wakes a patrolling mob" {
    const t = std.testing;
    var mobs = Mobs.init(&.{.{ 200, 200 }}, &.{.grazer});
    try t.expectEqual(entity_mob.Hit.chip, mobs.hit(0, fixed.from_px(.{ 180, 208 }), 0, 1));
    try t.expect(mobs.state[0] == .chase and mobs.poise_rest[0] == grazer.rest);
    const away = fixed.from_px(.{ 420, 208 });
    for (0..grazer.rest - 1) |k| _ = mobs.update(0, away, @intCast(k), &open_field, &open_field);
    try t.expectEqual(@as(u8, grazer.poise - 1), mobs.poise[0]);
    _ = mobs.update(0, away, grazer.rest, &open_field, &open_field);
    try t.expect(mobs.poise[0] == grazer.poise and mobs.poise_rest[0] == 0);
    try t.expectEqual(entity_mob.Hit.broke, mobs.hit(0, fixed.from_px(.{ 180, 208 }), 20, 4));
    try t.expect(mobs.open(0));
}

test "a parried mob stands open, then chases again; hot, a riposte ends it" {
    const t = std.testing;
    var mobs = Mobs.init(&.{.{ 200, 200 }}, &.{.grazer});
    mobs.state[0] = .lunge;
    mobs.parried(0, fixed.from_px(.{ 180, 208 }));
    try t.expect(mobs.open(0) and mobs.aim[0][0] > 0);
    for (0..Mobs.open_ticks - 1) |k| _ = mobs.update(
        0,
        fixed.from_px(.{ 230, 208 }),
        @intCast(k),
        &open_field,
        &open_field,
    );
    try t.expect(mobs.open(0));
    const after = fixed.from_px(.{ 230, 208 });
    _ = mobs.update(0, after, Mobs.open_ticks, &open_field, &open_field);
    try t.expectEqual(entity_mob.State.chase, mobs.state[0]);
    mobs.parried(0, fixed.from_px(.{ 180, 208 }));
    mobs.shield[0].heat();
    try t.expectEqual(entity_mob.Hit.down, mobs.hit(0, fixed.from_px(.{ 180, 208 }), grazer.hp, 0));
}

test "a downed mob is back at home, whole, once the player is far away" {
    const t = std.testing;
    var mobs = Mobs.init(&.{.{ 200, 200 }}, &.{.grazer});
    mobs.pos[0] = fixed.from_px(.{ 260, 260 });
    mobs.state[0] = .down;
    mobs.hp[0] = 0;
    _ = mobs.update(0, fixed.from_px(.{ 210, 210 }), 0, &open_field, &open_field);
    try t.expect(!mobs.alive(0));
    mobs.awake_band = .{ .lo = .{ 800, 800 }, .hi = .{ 1000, 1000 } };
    _ = mobs.update(0, fixed.from_px(.{ 900, 900 }), 1, &open_field, &open_field);
    try t.expect(mobs.alive(0));
    try t.expect(mobs.hp[0] == grazer.hp);
    try t.expect(mobs.poise[0] == grazer.poise);
    try t.expectEqual(fixed.from_px(.{ 200, 200 }), mobs.pos[0]);
}

test "a kind_row row is the grazer with its deltas, senses field by field" {
    const t = std.testing;
    const spot = comptime fixed.sub(80);
    const big = comptime mob_kind.kind_row(.{ .hp = 10, .poise = 3, .senses = .{ .spot = spot } });
    try t.expect(big.hp == 10);
    try t.expect(big.poise == 3);
    try t.expect(big.rest == grazer.rest);
    try t.expect(big.senses.spot == spot and big.senses.give_up == grazer.senses.give_up);
    try t.expectEqual(grazer.attacks, big.attacks);
    try t.expectEqual(grazer.body, big.body);
    try t.expect(big.guard == null);
    try t.expect(big.flip == 0);
    try t.expect(big.back == 1);
}

const crab = mob_kind.table.get(.crab);
const crab_side = @Vector(2, i32){ fixed.sub(20), 0 };
const crab_front = crab_middle() + crab_side;
const crab_back = crab_middle() - crab_side;

fn crab_middle() @Vector(2, i32) {
    const corner = fixed.from_px(.{ 200 + crab.body[0], 200 + crab.body[1] });
    const size = fixed.from_px(.{ crab.body[2], crab.body[3] });
    return corner + size / @Vector(2, i32){ 2, 2 };
}

fn lone_crab() Mobs {
    var mobs = Mobs.init(&.{.{ 200, 200 }}, &.{.crab});
    mobs.face[0] = .{ fixed.one, 0 };
    return mobs;
}

fn ticks_in(mobs: *Mobs, state: entity_mob.State, at: @Vector(2, i32)) u32 {
    var ticks: u32 = 0;
    while (mobs.state[0] == state and ticks < 1000) : (ticks += 1) {
        _ = mobs.update(0, at, ticks, &open_field, &open_field);
    }
    return ticks;
}

// every attack of every kind, the guard's too, on its row's own ticks: the wind up (its aim
// following until the lock, then held), the blow, the gap and the second blow, the recover;
// a blow landed goes on to the gap or the recover at once
test "every kind's attacks keep their row's wind up, lock, blow, gap, second blow and recover" {
    const t = std.testing;
    for (std.enums.values(entity_mob.Kind)) |kind_of_mob| {
        const row = mob_kind.table.getPtrConst(kind_of_mob);
        for (0..row.attacks.len + @intFromBool(row.guard != null)) |k| {
            const attack = row.attack(@intCast(k));
            for ([_]bool{ false, true }) |lands| {
                errdefer std.debug.print("{t} attack {d} lands {}\n", .{ kind_of_mob, k, lands });
                var mobs = Mobs.init(&.{.{ 200, 200 }}, &.{kind_of_mob});
                mobs.pick[0] = @intCast(k);
                mobs.state[0] = .windup;
                mobs.timer[0] = attack.windup;
                const mid = mobs.middle(0);
                const ahead = mid + @Vector(2, i32){ fixed.sub(30), 0 };
                var ticks: u32 = 0;
                while (ticks < attack.lock) : (ticks += 1) {
                    _ = mobs.update(0, ahead, ticks, &open_field, &open_field);
                }
                const aim = mobs.aim[0];
                const below = mid + @Vector(2, i32){ 0, fixed.sub(30) };
                while (mobs.state[0] == .windup and ticks < 1000) : (ticks += 1) {
                    try t.expectEqual(aim, mobs.aim[0]);
                    _ = mobs.update(0, below, ticks, &open_field, &open_field);
                }
                try t.expectEqual(@as(u32, attack.windup), ticks);
                try t.expectEqual(entity_mob.State.lunge, mobs.state[0]);
                if (lands) {
                    mobs.landed(0);
                    if (attack.gap > 0) {
                        try t.expect(mobs.state[0] == .gap and mobs.timer[0] == attack.gap);
                        _ = ticks_in(&mobs, .gap, below);
                        try t.expectEqual(@as(u32, attack.again), ticks_in(&mobs, .again, below));
                        mobs.state[0] = .again;
                        mobs.landed(0);
                    }
                    try t.expect(mobs.state[0] == .recover and mobs.timer[0] == attack.recover);
                    continue;
                }
                try t.expectEqual(@as(u32, attack.active), ticks_in(&mobs, .lunge, below));
                if (attack.gap > 0) {
                    try t.expectEqual(@as(u32, attack.gap), ticks_in(&mobs, .gap, below));
                    try t.expectEqual(@as(u32, attack.again), ticks_in(&mobs, .again, below));
                }
                try t.expectEqual(@as(u32, attack.recover), ticks_in(&mobs, .recover, below));
            }
        }
    }
}

test "a crab's claw reaches its row's claw past its body" {
    const t = std.testing;
    var clawing = lone_crab();
    clawing.pick[0] = 1;
    clawing.aim[0] = .{ fixed.one, 0 };
    const box = clawing.strike_box(0);
    const reach = box[0] + box[2] - (clawing.body_of(0)[0] + clawing.body_of(0)[2]);
    try t.expectEqual(clawing.strike(0).claw, reach * fixed.one);
}

test "a crab's chain: the second hit tucks it, front lights clink off, a heavy goes through" {
    const t = std.testing;
    var mobs = lone_crab();
    mobs.state[0] = .chase;
    try t.expectEqual(entity_mob.Hit.chip, mobs.hit(0, crab_front, 10, 1));
    try t.expect(mobs.state[0] == .chase and mobs.poise[0] == 5);
    try t.expectEqual(entity_mob.Hit.chip, mobs.hit(0, crab_back, 10, 1));
    try t.expect(mobs.state[0] == .guard);
    try t.expect(mobs.timer[0] == crab.guard.?.ticks);
    try t.expect(mobs.poise[0] == 3);
    try t.expectEqual(@Vector(2, i32){ -fixed.one, 0 }, mobs.face[0]);
    const hp = mobs.hp[0];
    try t.expectEqual(entity_mob.Hit.clink, mobs.hit(0, crab_back, 10, 1));
    try t.expectEqual(entity_mob.Hit.clink, mobs.hit(0, crab_back, 30, 3));
    try t.expect(mobs.hp[0] == hp);
    try t.expect(mobs.poise[0] == 3);
    try t.expect(mobs.state[0] == .guard);
    try t.expectEqual(entity_mob.Hit.chip, mobs.hit(0, crab_front, 10, 1));
    try t.expect(mobs.state[0] == .guard);
    try t.expect(mobs.poise[0] == 1);
    try t.expect(mobs.hp[0] == hp - 10);
    try t.expectEqual(entity_mob.Hit.broke, mobs.hit(0, crab_back, 20, 4));
    try t.expectEqual(entity_mob.State.flipped, mobs.state[0]);
}

test "a tucked crab waits out its guard, then its shell spins, never parried" {
    const t = std.testing;
    var mobs = lone_crab();
    mobs.state[0] = .chase;
    _ = mobs.hit(0, crab_front, 10, 1);
    _ = mobs.hit(0, crab_front, 10, 1);
    try t.expectEqual(@as(u32, crab.guard.?.ticks), ticks_in(&mobs, .guard, crab_front));
    try t.expect(mobs.state[0] == .windup and !mobs.strike(0).parry);
    var second = lone_crab();
    _ = second.hit(0, crab_front, 10, 1);
    second.state[0] = .windup;
    second.timer[0] = 9;
    try t.expectEqual(entity_mob.Hit.chip, second.hit(0, crab_front, 10, 1));
    try t.expect(second.state[0] == .windup and second.timer[0] == 9);
}

test "a crab's bar: whole from the front, cut by its back from behind; broken it lies flipped" {
    const t = std.testing;
    var mobs = lone_crab();
    try t.expectEqual(entity_mob.Hit.chip, mobs.hit(0, crab_front, 20, 4));
    try t.expectEqual(entity_mob.Hit.broke, mobs.hit(0, crab_front, 20, 4));
    try t.expect(mobs.state[0] == .flipped);
    try t.expect(mobs.open(0));
    try t.expect(mobs.timer[0] == crab.flip);
    try t.expect(mobs.poise[0] == crab.poise and mobs.poise_rest[0] == 0);
    try t.expectEqual(@as(u32, crab.flip), ticks_in(&mobs, .flipped, crab_front));
    try t.expectEqual(entity_mob.State.chase, mobs.state[0]);
    var s = lone_crab();
    s.state[0] = .windup;
    s.timer[0] = 20;
    try t.expectEqual(entity_mob.Hit.chip, s.hit(0, crab_back, 10, 1));
    try t.expectEqual(entity_mob.Hit.chip, s.hit(0, crab_back, 10, 1));
    try t.expect(s.state[0] == .windup and s.poise[0] == 2);
    try t.expectEqual(entity_mob.Hit.broke, s.hit(0, crab_back, 10, 1));
    try t.expectEqual(entity_mob.State.flipped, s.state[0]);
    try t.expectEqual(entity_mob.Hit.chip, s.hit(0, crab_front, 10, 0));
    try t.expectEqual(entity_mob.State.stagger, s.state[0]);
}

test "a crab goes down with its death's ticks to play; back at home it is whole" {
    const t = std.testing;
    var mobs = lone_crab();
    mobs.shield[0].heat();
    try t.expectEqual(entity_mob.Hit.down, mobs.hit(0, crab_front, crab.hp, 0));
    try t.expect(!mobs.alive(0) and mobs.timer[0] == crab.death);
    mobs.awake_band = .{ .lo = .{ 800, 800 }, .hi = .{ 1000, 1000 } };
    _ = mobs.update(0, fixed.from_px(.{ 900, 900 }), 1, &open_field, &open_field);
    try t.expect(mobs.alive(0));
    try t.expect(mobs.hp[0] == crab.hp);
    try t.expect(mobs.poise[0] == crab.poise);
}

const collie = mob_kind.table.get(.collie);

fn lone_collie(px_away: i32) struct { Mobs, @Vector(2, i32) } {
    var mobs = Mobs.init(&.{.{ 200, 200 }}, &.{.collie});
    mobs.state[0] = .chase;
    return .{ mobs, mobs.middle(0) + fixed.from_px(.{ px_away, 0 }) };
}

test "a lone collie nips up close, a dart its speed long, and drives from further" {
    const t = std.testing;
    var mobs, const near = lone_collie(30);
    _ = mobs.update(0, near, 0, &open_field, &open_field);
    try t.expect(mobs.state[0] == .windup and mobs.pick[0] == 0);
    _ = ticks_in(&mobs, .windup, near);
    const at = mobs.pos[0][0];
    const nip = collie.attacks[0];
    _ = ticks_in(&mobs, .lunge, near);
    try t.expectEqual(nip.speed * @as(i32, nip.active), mobs.pos[0][0] - at);
    var far_collie, const far = lone_collie(56);
    _ = far_collie.update(0, far, 0, &open_field, &open_field);
    try t.expect(far_collie.state[0] == .windup and far_collie.pick[0] == 1);
}

const herd_homes = [_][2]i32{
    .{ 200, 200 }, .{ 260, 200 }, .{ 250, 250 }, .{ 170, 260 }, .{ 520, 200 },
};
const herd_kinds = [_]entity_mob.Kind{ .collie, .grazer, .grazer, .grazer, .grazer };

fn with_herd() Mobs {
    return Mobs.init(&herd_homes, &herd_kinds);
}

test "grazers near a collie's home join its herd and wander around it" {
    const t = std.testing;
    var mobs = with_herd();
    for (1..4) |j| try t.expectEqual(@as(?usize, 0), mobs.herd.leader(&mobs, j));
    try t.expectEqual(@as(?usize, null), mobs.herd.leader(&mobs, 4));
    const player = fixed.from_px(.{ 216, 440 });
    var far: i32 = 0;
    for (0..3000) |k| {
        for (0..mobs.n) |i| _ = mobs.update(i, player, @intCast(k), &open_field, &open_field);
        if (k < 600) continue;
        for (1..4) |j| far = @max(far, fixed.distance(mobs.middle(j), mobs.middle(0)));
    }
    try t.expect(far < fixed.sub(48));
    for (0..mobs.n) |i| try t.expectEqual(entity_mob.State.patrol, mobs.state[i]);
}

fn herd_fight(mobs: *Mobs, player: @Vector(2, i32), ticks: u32) ![2]u32 {
    const t = std.testing;
    var calls: u32 = 0;
    var strikes: u32 = 0;
    for (0..ticks) |k| {
        var was: [entity_mob.max]entity_mob.State = undefined;
        var called: [entity_mob.max]u8 = undefined;
        for (0..mobs.n) |i| {
            was[i] = mobs.state[i];
            called[i] = mobs.herd.call_of(i);
        }
        for (0..mobs.n) |i| _ = mobs.update(i, player, @intCast(k), &open_field, &open_field);
        var attacking: u32 = 0;
        for (0..4) |i| {
            const state = mobs.state[i];
            attacking += @intFromBool(state == .windup or state == .lunge);
            if (mobs.herd.call_of(i) > called[i]) calls += 1;
            if (state != .windup or was[i] == .windup) continue;
            if (i > 0) {
                try t.expectEqual(@as(u8, 1), called[i]);
                continue;
            }
            strikes += 1;
            const spot = mobs.herd.spot(mobs, 0, player).?;
            const mid = mobs.middle(0);
            const to_me = fixed.unit(mid - player);
            const to_spot = fixed.unit(spot - player);
            const most = fixed.sub(0.9) * fixed.one;
            try t.expect(fixed.dot(to_me, to_spot) > most);
        }
        try t.expect(attacking <= 1);
    }
    return .{ calls, strikes };
}

test "the collie whistles one grazer in at a time and attacks from behind the player" {
    const t = std.testing;
    var mobs = with_herd();
    const player = fixed.from_px(.{ 236, 186 });
    _ = mobs.update(0, player, 0, &open_field, &open_field);
    try t.expect(mobs.state[0] == .alert and mobs.timer[0] == Herd.call_ticks);
    var blinking: u32 = 0;
    for (1..4) |j| blinking += @intFromBool(mobs.herd.call_of(j) == Herd.call_ticks + 1);
    try t.expectEqual(@as(u32, 1), blinking);
    const calls, const strikes = try herd_fight(&mobs, player, 3000);
    try t.expect(calls >= 4 and strikes >= 4);
}

test "a member hit wakes its collie; a downed collie's herd scatters, then each goes alone" {
    const t = std.testing;
    var mobs = with_herd();
    const mid = mobs.middle(1);
    const beside_one = mid + @Vector(2, i32){ fixed.sub(20), 0 };
    try t.expectEqual(entity_mob.Hit.chip, mobs.hit(1, beside_one, 10, 1));
    try t.expectEqual(entity_mob.State.alert, mobs.state[0]);
    try t.expectEqual(@as(u8, Herd.call_ticks + 1), mobs.herd.call_of(1));
    mobs.shield[0].heat();
    try t.expectEqual(entity_mob.Hit.down, mobs.hit(0, fixed.from_px(.{ 180, 210 }), collie.hp, 0));
    const before = fixed.distance(mobs.middle(2), mobs.middle(0));
    for (1..4) |j| try t.expect(
        mobs.state[j] == .patrol and mobs.herd.scatter_of(j) == Herd.scatter_ticks,
    );
    try t.expect(mobs.herd.call_of(1) == 0 and mobs.herd.leader(&mobs, 1) == null);
    const player = fixed.from_px(.{ 216, 440 });
    for (0..Herd.scatter_ticks) |k| {
        for (0..mobs.n) |i| _ = mobs.update(i, player, @intCast(k), &open_field, &open_field);
    }
    const after = fixed.distance(mobs.middle(2), mobs.middle(0));
    try t.expect(after > before + fixed.sub(100));
    for (1..4) |j| try t.expectEqual(@as(u8, 0), mobs.herd.scatter_of(j));
    const near = mobs.middle(2) + @Vector(2, i32){ fixed.sub(40), 0 };
    _ = mobs.update(2, near, Herd.scatter_ticks, &open_field, &open_field);
    try t.expectEqual(entity_mob.State.alert, mobs.state[2]);
}

test "a sleeping collie stays home and whole while a member in the band wanders" {
    const t = std.testing;
    var mobs = with_herd();
    mobs.awake_band = .{ .lo = .{ 240, 150 }, .hi = .{ 320, 300 } };
    try t.expect(mobs.asleep(0));
    try t.expect(mobs.asleep(3));
    try t.expect(mobs.asleep(4));
    try t.expect(!mobs.asleep(1) and !mobs.asleep(2));
    const player = fixed.from_px(.{ 216, 440 });
    var moved = false;
    for (0..120) |k| {
        for (0..mobs.n) |i| _ = mobs.update(i, player, @intCast(k), &open_field, &open_field);
        try t.expectEqual(fixed.from_px(herd_homes[0]), mobs.pos[0]);
        try t.expectEqual(entity_mob.State.patrol, mobs.state[0]);
        for ([_]usize{ 3, 4 }) |i| {
            try t.expectEqual(fixed.from_px(herd_homes[i]), mobs.pos[i]);
        }
        moved = moved or @reduce(.Or, mobs.pos[1] != fixed.from_px(herd_homes[1]));
    }
    try t.expect(moved);
    const mid = mobs.middle(1);
    const beside_it = mid + @Vector(2, i32){ fixed.sub(20), 0 };
    if (!mobs.asleep(1)) try t.expectEqual(entity_mob.Hit.chip, mobs.hit(1, beside_it, 10, 1));
    _ = mobs.update(0, player, 120, &open_field, &open_field);
    try t.expectEqual(entity_mob.State.patrol, mobs.state[0]);
    try t.expectEqual(fixed.from_px(herd_homes[0]), mobs.pos[0]);
    try t.expectEqual(collie.hp, mobs.hp[0]);
}

const banger = mob_kind.table.get(.banger);
const bang_of = banger.blast.?;
const banger_mid = fixed.from_px(.{
    200 + banger.body[0] + @divTrunc(banger.body[2], 2),
    200 + banger.body[1] + 10,
});
const banger_away = banger_mid + fixed.from_px(.{ 200, 0 });
const banger_front = banger_mid + fixed.from_px(.{ 0, 30 });

fn lone_banger() Mobs {
    var mobs = Mobs.init(&.{.{ 200, 200 }}, &.{.banger});
    _ = mobs.update(0, banger_away, 0, &open_field, &open_field);
    return mobs;
}

test "a banger braces, hisses, bangs, vents and turns a quarter clockwise, on its blast's ticks" {
    const t = std.testing;
    var mobs = lone_banger();
    try t.expect(mobs.state[0] == .brace and mobs.timer[0] >= bang_of.wait);
    try t.expect(mobs.timer[0] <= bang_of.wait + bang_of.jitter);
    try t.expectEqual(@Vector(2, i32){ 0, fixed.one }, mobs.face[0]);
    const wait = mobs.timer[0];
    try t.expectEqual(@as(u32, wait), ticks_in(&mobs, .brace, banger_away));
    try t.expectEqual(@as(u32, bang_of.hiss), ticks_in(&mobs, .hiss, banger_away));
    try t.expectEqual(@as(u32, bang_of.active), ticks_in(&mobs, .bang, banger_away));
    try t.expectEqual(@as(u32, bang_of.vent), ticks_in(&mobs, .vent, banger_away));
    try t.expectEqual(@as(u32, bang_of.turn), ticks_in(&mobs, .turn, banger_away));
    try t.expect(mobs.state[0] == .brace);
    try t.expect(mobs.blasters.cone(0)[0] == -fixed.one);
    try t.expect(mobs.face[0][0] == -fixed.one);
    const ways = [_]@Vector(2, i32){ .{ 0, -1 }, .{ 1, 0 }, .{ 0, 1 } };
    for (ways) |way| {
        const next = way * @Vector(2, i32){ fixed.one, fixed.one };
        while (mobs.state[0] != .turn) _ = mobs.update(0, banger_away, 0, &open_field, &open_field);
        _ = ticks_in(&mobs, .turn, banger_away);
        try t.expect(mobs.blasters.cone(0)[0] == next[0] and mobs.blasters.cone(0)[1] == next[1]);
    }
}

test "the bang's events: the hiss, the bang, the vent; quiet (the night) it holds its fire" {
    const t = std.testing;
    var mobs = lone_banger();
    mobs.timer[0] = 1;
    try t.expectEqual(
        @as(?entity_mob.Event, .hiss),
        mobs.update(0, banger_away, 0, &open_field, &open_field),
    );
    mobs.timer[0] = 1;
    try t.expectEqual(
        @as(?entity_mob.Event, .bang),
        mobs.update(0, banger_away, 0, &open_field, &open_field),
    );
    mobs.timer[0] = 1;
    try t.expectEqual(
        @as(?entity_mob.Event, .vent),
        mobs.update(0, banger_away, 0, &open_field, &open_field),
    );
    var second = lone_banger();
    second.quiet = true;
    for (0..1000) |k| _ = second.update(0, banger_away, @intCast(k), &open_field, &open_field);
    try t.expect(second.state[0] == .brace and second.timer[0] == 0);
    second.quiet = false;
    try t.expectEqual(
        @as(?entity_mob.Event, .hiss),
        second.update(0, banger_away, 0, &open_field, &open_field),
    );
}

test "the bang's cone: 90 degrees wide, 72 px deep along its braced face" {
    const t = std.testing;
    var mobs = lone_banger();
    const mid = mobs.middle(0);
    try t.expect(mobs.in_blast(0, mid + fixed.from_px(.{ 0, 70 })));
    try t.expect(!mobs.in_blast(0, mid + fixed.from_px(.{ 0, 74 })));
    try t.expect(mobs.in_blast(0, mid + fixed.from_px(.{ 30, 31 })));
    try t.expect(!mobs.in_blast(0, mid + fixed.from_px(.{ 31, 29 })));
    try t.expect(!mobs.in_blast(0, mid + fixed.from_px(.{ 0, -20 })));
    mobs.blasters.set_quarter(0, 1);
    try t.expect(mobs.in_blast(0, mid + fixed.from_px(.{ -40, 0 })));
    try t.expect(!mobs.in_blast(0, mid + fixed.from_px(.{ 0, 40 })));
    try t.expect(mobs.in_ring(0, mid + fixed.from_px(.{ 47, 0 })));
    try t.expect(!mobs.in_ring(0, mid + fixed.from_px(.{ 49, 0 })));
    const plain = Mobs.init(&.{.{ 200, 200 }}, &.{.grazer});
    try t.expect(!plain.in_blast(0, plain.middle(0)));
    try t.expect(!plain.in_ring(0, plain.middle(0)));
}

test "up close a braced banger pivots and kicks, then braces again where it stood" {
    const t = std.testing;
    var mobs = lone_banger();
    const mid = mobs.middle(0);
    const at = mid - fixed.from_px(.{ 14, 0 });
    try t.expectEqual(
        @as(?entity_mob.Event, .windup),
        mobs.update(0, at, 0, &open_field, &open_field),
    );
    try t.expect(mobs.strike(0).parry and mobs.face[0][0] < 0);
    for ([_]entity_mob.State{ .windup, .lunge, .recover }) |state| _ = ticks_in(&mobs, state, at);
    for (0..60) |k| {
        if (mobs.state[0] == .brace) break;
        _ = mobs.update(0, banger_away, @intCast(k), &open_field, &open_field);
    }
    try t.expect(mobs.state[0] == .brace and mobs.face[0][1] == fixed.one);
    try t.expectEqual(fixed.from_px(.{ 200, 200 }), mobs.pos[0]);
    mobs.state[0] = .lunge;
    mobs.parried(0, at);
    try t.expect(mobs.open(0));
}

test "a banger's bar: braced a light chips one, venting it takes more; broken it lies toppled" {
    const t = std.testing;
    var mobs = lone_banger();
    try t.expectEqual(entity_mob.Hit.chip, mobs.hit(0, banger_front, 10, 1));
    try t.expect(mobs.state[0] == .brace and mobs.poise[0] == banger.poise - 1);
    var second = lone_banger();
    second.state[0] = .vent;
    second.timer[0] = 30;
    try t.expectEqual(entity_mob.Hit.chip, second.hit(0, banger_front, 10, 1));
    try t.expect(second.state[0] == .vent and second.poise[0] == 4);
    try t.expectEqual(entity_mob.Hit.broke, second.hit(0, banger_front, 10, 1));
    try t.expect(second.state[0] == .flipped and second.timer[0] == banger.flip);
}

test "a banger's death hisses its death's ticks, then rings once; far away it is whole again" {
    const t = std.testing;
    var mobs = lone_banger();
    mobs.shield[0].heat();
    try t.expectEqual(entity_mob.Hit.down, mobs.hit(0, banger_away, banger.hp, 0));
    var rings: u32 = 0;
    var ticks: u32 = 0;
    for (0..200) |k| {
        if (mobs.update(0, banger_away, @intCast(k), &open_field, &open_field) == .ring) {
            rings += 1;
            ticks = @intCast(k + 1);
        }
    }
    try t.expect(rings == 1);
    try t.expect(ticks == banger.death);
    try t.expect(!mobs.alive(0));
    mobs.awake_band = .{ .lo = .{ 800, 800 }, .hi = .{ 1000, 1000 } };
    _ = mobs.update(0, fixed.from_px(.{ 900, 900 }), 1, &open_field, &open_field);
    try t.expect(mobs.alive(0) and mobs.hp[0] == banger.hp);
}

const tripod_of = mob_kind.table.get(.tripod).beam.?;

fn lone_tripod() Mobs {
    return Mobs.init(&.{.{ 200, 200 }}, &.{.tripod});
}

fn beside(mobs: *const Mobs, px_away: i32) @Vector(2, i32) {
    return mobs.feet(0) + fixed.from_px(.{ px_away, 0 });
}

fn counting(count: u8, px_away: i32) Mobs {
    var mobs = lone_tripod();
    mobs.state[0] = .count;
    mobs.tripods.at(0).count = count;
    mobs.tripods.at(0).beam = beside(&mobs, px_away);
    return mobs;
}

test "a tripod spots, plants, counts its seen ticks, bursts, cools and plants again" {
    const t = std.testing;
    var mobs = lone_tripod();
    const at = beside(&mobs, @divExact(tripod_of.prefer, fixed.one));
    try t.expectEqual(
        @as(?entity_mob.Event, .alert),
        mobs.update(0, at, 0, &open_field, &open_field),
    );
    _ = ticks_in(&mobs, .alert, at);
    try t.expectEqual(entity_mob.State.plant, mobs.state[0]);
    try t.expectEqual(@as(u32, tripod_of.plant), ticks_in(&mobs, .plant, at));
    try t.expectEqual(@as(u32, tripod_of.count), ticks_in(&mobs, .count, at));
    try t.expect(mobs.state[0] == .burst and mobs.tripods.of(0).count == tripod_of.count);
    try t.expectEqual(@as(u32, tripod_of.active), ticks_in(&mobs, .burst, at));
    try t.expect(mobs.state[0] == .cool and mobs.tripods.of(0).count == 0);
    try t.expectEqual(@as(u32, tripod_of.cool), ticks_in(&mobs, .cool, at));
    try t.expectEqual(entity_mob.State.plant, mobs.state[0]);
}

test "unseen, a tripod's count drops to the snow and holds its grace; the next tick loses it" {
    const t = std.testing;
    var mobs = counting(140, 60);
    const gone = beside(&mobs, @divExact(tripod_of.range, fixed.one) + 10);
    for (0..tripod_of.grace) |k| {
        try t.expectEqual(
            @as(?entity_mob.Event, null),
            mobs.update(0, gone, @intCast(k), &open_field, &open_field),
        );
        try t.expect(mobs.state[0] == .count and mobs.tripods.of(0).count == tripod_of.snow);
    }
    try t.expectEqual(
        @as(?entity_mob.Event, .lost),
        mobs.update(0, gone, 9, &open_field, &open_field),
    );
    try t.expect(mobs.state[0] == .chase);
    try t.expect(mobs.tripods.of(0).count == 0);
    try t.expect(mobs.tripods.of(0).lost == 0);
    var second = counting(140, 60);
    _ = second.update(0, gone, 0, &open_field, &open_field);
    _ = second.update(0, beside(&second, 60), 1, &open_field, &open_field);
    try t.expect(second.tripods.of(0).count == tripod_of.snow + 1);
    try t.expect(second.tripods.of(0).lost == 0);
}

test "a tripod's kick pauses the count; after it the count goes on" {
    const t = std.testing;
    var mobs = counting(100, 10);
    const close = beside(&mobs, 10);
    try t.expectEqual(
        @as(?entity_mob.Event, .windup),
        mobs.update(0, close, 0, &open_field, &open_field),
    );
    try t.expectEqual(@as(u8, 100), mobs.tripods.of(0).count);
    const stand = beside(&mobs, 60);
    for (
        [_]entity_mob.State{ .windup, .lunge, .recover },
    ) |state| _ = ticks_in(&mobs, state, stand);
    try t.expect(mobs.state[0] == .chase and mobs.tripods.of(0).count == 100);
    _ = mobs.update(0, beside(&mobs, 60), 0, &open_field, &open_field);
    try t.expect(mobs.state[0] == .count and mobs.tripods.of(0).count == 100);
    _ = mobs.update(0, beside(&mobs, 60), 0, &open_field, &open_field);
    try t.expectEqual(@as(u8, 101), mobs.tripods.of(0).count);
}

test "a broken bar or a death drops a tripod's count; one beam counts at a time" {
    const t = std.testing;
    var mobs = counting(100, 60);
    const tripod = mob_kind.table.get(.tripod);
    try t.expectEqual(entity_mob.Hit.broke, mobs.hit(0, beside(&mobs, 60), 0, tripod.poise));
    try t.expect(mobs.state[0] != .count and mobs.tripods.of(0).count == 0);
    var second = counting(100, 60);
    second.shield[0].heat();
    try t.expectEqual(entity_mob.Hit.down, second.hit(0, beside(&second, 60), tripod.hp, 0));
    try t.expectEqual(@as(u8, 0), second.tripods.of(0).count);
    var two = Mobs.init(&.{ .{ 200, 200 }, .{ 200, 260 } }, &.{ .tripod, .tripod });
    two.state = @splat(.count);
    const at = beside(&two, 60);
    for (0..20) |k| for (0..2) |i| {
        _ = two.update(i, at, @intCast(k), &open_field, &open_field);
    };
    try t.expect(two.tripods.of(0).count == 20 and two.tripods.of(1).count == 0);
}

test "in the quiet a tripod walks home and folds; the player within 32 px or the day wakes it" {
    const t = std.testing;
    var mobs = lone_tripod();
    mobs.quiet = true;
    const far = beside(&mobs, @divExact(tripod_of.prefer, fixed.one));
    var folded = false;
    for (0..400) |k| folded = folded or mobs.update(
        0,
        far,
        @intCast(k),
        &open_field,
        &open_field,
    ) == .fold;
    try t.expect(folded and mobs.state[0] == .fold);
    try t.expectEqual(mobs.home[0], mobs.pos[0]);
    for (0..100) |k| _ = mobs.update(0, far, @intCast(k), &open_field, &open_field);
    try t.expectEqual(entity_mob.State.fold, mobs.state[0]);
    try t.expectEqual(
        @as(?entity_mob.Event, .wake),
        mobs.update(0, beside(&mobs, 20), 0, &open_field, &open_field),
    );
    try t.expectEqual(entity_mob.State.alert, mobs.state[0]);
    var day = lone_tripod();
    day.state[0] = .fold;
    try t.expectEqual(
        @as(?entity_mob.Event, .wake),
        day.update(0, far, 0, &open_field, &open_field),
    );
    try t.expectEqual(entity_mob.State.patrol, day.state[0]);
}
