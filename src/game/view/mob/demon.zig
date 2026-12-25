//! the demon's poses by what he does, the flames on him, his ring, his fires and his ash

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const Sorted = @import("engine:Sorted.zig");
const timing = @import("../timing.zig");
const key_bias = @import("../key_bias.zig");
const Loose = @import("../../entity/Loose.zig");
const Mobs = @import("../../entity/Mobs.zig");
const entity_mob_demon = @import("../../entity/mob/demon.zig");
const fight_mob_demon = @import("../../system/fight/mob/demon.zig");
const mob_pack = @import("../../art/mob/pack.zig");
const posed = @import("posed.zig");
const MobSeen = @import("Seen.zig");

const Stance = posed.Stance(.demon);
const Pose = posed.PoseOf(.demon);
const LooseFrame = posed.LooseOf(.demon);
const flames_most = entity_mob_demon.flames_most;

pub const eye = [3]f32{ 16, 30, 28 };
/// the poses his bars stand over
pub const on_feet = [_]Pose{ .walk1, .walk2 };

const step_ticks = 14;
// his claw stays out so long, then he takes it back
const reached_ticks = 14;
// a wind up shakes over its last ticks: it comes
const shakes_ticks = 12;
// he goes cold standing, then falls into his squat; he shakes before he is up again
const stands_ticks = 18;
// px lower his brow is as he squats
const squat_low = 14;
const wakes_ticks = 40;
const rises_ticks = 10;

pub fn stance(seen: MobSeen, i: usize) Stance {
    const mobs = seen.mobs;
    const timer = mobs.timer[i];
    const strike = mobs.strike(i);
    const shiver: f32 = @floatFromInt(seen.tick / timing.shiver_ticks % 2);
    const hops = mobs.walked[i] and seen.tick / step_ticks % 2 == 1;
    const reaches = timer + reached_ticks > strike.recover;
    return switch (mobs.state[i]) {
        .patrol, .alert, .chase => .{ .pose = if (hops) .walk2 else .walk1 },
        .windup => .{ .pose = .wind, .dx = if (timer < shakes_ticks) shiver else 0 },
        .lunge, .open, .stagger => .{ .pose = .hit },
        .recover => .{ .pose = if (reaches) .hit else .walk1 },
        .own => switch (entity_mob_demon.phase_of(mobs, i)) {
            .bursts => bursting(timer, shiver),
            .spent => spent(timer, shiver),
            .fights, .cold => .{ .pose = .walk1 },
        },
        .down => .{ .pose = .walk1, .loose = ash(timer) },
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
}

fn bursting(timer: u16, shiver: f32) Stance {
    if (timer > entity_mob_demon.burst_after) return .{ .pose = .wind, .dx = shiver };
    const reaches = timer + reached_ticks > entity_mob_demon.burst_after;
    return .{ .pose = if (reaches) .hit else .walk1 };
}

fn spent(timer: u16, shiver: f32) Stance {
    const gone = entity_mob_demon.spent_ticks - timer;
    const squats = gone >= stands_ticks and timer >= rises_ticks;
    return .{
        .pose = .walk1,
        .loose = if (squats) .spent else .cold,
        .low = if (squats) squat_low else 0,
        .dx = if (timer < wakes_ticks) shiver else 0,
    };
}

// how far his end has come at each of his ash frames, the share of his melting
const melts = [_]struct { from: f32, frame: LooseFrame }{
    .{ .from = 0.05, .frame = .ash1 }, .{ .from = 0.16, .frame = .ash2 },
    .{ .from = 0.3, .frame = .ash3 },  .{ .from = 0.44, .frame = .ash4 },
    .{ .from = 0.58, .frame = .ash5 }, .{ .from = 0.72, .frame = .ash6 },
};
const heaps = [_]struct { from: f32, frame: LooseFrame }{
    .{ .from = 0.15, .frame = .heap1 }, .{ .from = 0.35, .frame = .heap2 },
    .{ .from = 0.6, .frame = .heap3 },
};
// nothing of his body is left from here on
const all_ash = 0.84;

fn melted(timer: u16) f32 {
    const gone: f32 = @floatFromInt(entity_mob_demon.row.death - timer);
    return @min(gone / fight_mob_demon.melt_ticks, 1);
}

fn at_share(steps: anytype, share: f32) ?LooseFrame {
    var out: ?LooseFrame = null;
    for (steps) |step| if (share >= step.from) {
        out = step.frame;
    };
    return out;
}

fn ash(timer: u16) LooseFrame {
    const share = melted(timer);
    if (share >= all_ash) return .heap3;
    return at_share(&melts, share) orelse .spent;
}

// px over the ground his skull hangs, until it lies in the heap
const skull_from = 14;
const skull_lies = 2;

fn skull_high(timer: u16) f32 {
    const gone: f32 = @floatFromInt(entity_mob_demon.row.death - timer);
    const share = @min(gone / fight_mob_demon.skull_lands, 1);
    return skull_from - (skull_from - skull_lies) * share * share * share;
}

/// what is drawn over and under him: his flames, the one in his hand, the ring that tells, his
/// colour going, his skull
pub fn add(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    if (!mobs.alive(i)) return add_end(sorted, seen, i);
    if (entity_mob_demon.does(mobs, i, .spent)) return add_chill(sorted, seen, i);
    const bursts = entity_mob_demon.does(mobs, i, .bursts);
    if (bursts and mobs.timer[i] > entity_mob_demon.burst_after) add_told(sorted, seen, i);
    add_sweep(sorted, seen, i);
    const winds = mobs.state[i] == .windup and mobs.strike(i).thrown;
    const lit: usize = seen.statuses.stacks(.mob(i), .burn);
    const on_him = lit -| @intFromBool(winds);
    const stood = stance(seen, i);
    const spots = spots_of.get(facing_of(mobs, i)).get(stood.pose);
    const feet = posed.feet_at(mobs, i) + @Vector(2, f32){ stood.dx, 0 };
    const fresh = seen.statuses.landed_ago(.mob(i), .burn) < catch_ticks;
    for (spots[0..on_him], 0..) |spot, k| {
        const flames = [_]LooseFrame{ .flame1, .flame2, .flame3 };
        const turning = flames[(seen.tick / flame_ticks + k) % flames.len];
        const frame: LooseFrame = if (fresh and k + 1 == lit) .lit else turning;
        lit_over(sorted, mobs, i, frame, feet, spot);
    }
    if (winds and lit > 0) add_held(sorted, seen, i, feet, spots[on_him]);
}

const flame_color = 0xff9038;
const flames_high = 30;
// px his light reaches with one flame, and more with each
const flames_radius = 20;
const flame_radius = 6;
const fire_radius = 26;
const blaze_radius = 24;
const flicker_ticks = 5;

/// what burns on him lights the ground under him by night
pub fn light(seen: MobSeen, i: usize) ?layout.Light {
    const lit = seen.statuses.stacks(.mob(i), .burn);
    if (lit == 0 or !seen.mobs.alive(i)) return null;
    const feet = posed.feet_at(seen.mobs, i);
    return .{
        .x = feet[0],
        .y = feet[1],
        .radius = flames_radius + flame_radius * @as(f32, @floatFromInt(lit)) - flickers(seen.tick),
        .color = flame_color,
        .height = flames_high,
    };
}

/// a flying fire's light, or the burning turf's, less and less as it goes out
pub fn light_of(things: *const Loose, k: usize, tick: u32, at: [2]f32) ?layout.Light {
    const age = things.age[k];
    return switch (things.kind[k]) {
        .fire => .{
            .x = at[0],
            .y = at[1],
            .radius = fire_radius - flickers(tick),
            .color = flame_color,
            .height = fight_mob_demon.high_of(@fromBackingInt(things.look[k]), age),
        },
        .blaze => {
            const left: f32 = @floatFromInt(Loose.life.get(.blaze) -| age);
            const share = @min(1, left / (Loose.life.get(.blaze) - fight_mob_demon.blaze_hot));
            return .{
                .x = at[0],
                .y = at[1],
                .radius = @max(1, blaze_radius * share - flickers(tick)),
                .color = flame_color,
                .height = 6,
            };
        },
        .stump, .chip, .tear, .rift, .hole, .glob, .pool, .rag, .bone => null,
        .trail, .cloud, .scorch, .arm, .furrow, .limb, .soul => null,
        .head, .head_lies, .head_hops, .head_sent, .head_rid, .noise => null,
    };
}

fn flickers(tick: u32) f32 {
    return @floatFromInt(tick / flicker_ticks % 3);
}

const flame_ticks = 6;
const catch_ticks = 10;
const over = 2 * key_bias.lit;

// a frame of fire on `spot` px from his feet, right way, up is negative
fn lit_over(
    sorted: *Sorted,
    mobs: *const Mobs,
    i: usize,
    frame: LooseFrame,
    feet: [2]f32,
    spot: [2]f32,
) void {
    const at = [2]f32{ feet[0] + spot[0], feet[1] };
    const drawn = posed.loose(.demon, frame, at, -spot[1]);
    const seen = if (posed.drawn_way(mobs, i) == .left) posed.mirrored(drawn, feet[0]) else drawn;
    sorted.add_keyed(cell.unlit(seen), feet[1] + over);
}

const Spots = std.EnumArray(Pose, [flames_most][2]f32);

// where his flames sit (draw.py spots): the wings' tips first, the brow last
const spots_of = std.EnumArray(mob_pack.Facing, Spots).init(.{
    .right = .init(.{
        .walk1 = .{ .{ -8, -40 }, .{ -25, -26 }, .{ -17, -36 }, .{ -28, -13 }, .{ 6, -32 } },
        .walk2 = .{ .{ -8, -43 }, .{ -27, -31 }, .{ -18, -40 }, .{ -31, -19 }, .{ 7, -34 } },
        .wind = .{ .{ -10, -46 }, .{ -37, -43 }, .{ -23, -50 }, .{ -44, -29 }, .{ 3, -33 } },
        .hit = .{ .{ -9, -37 }, .{ -34, -26 }, .{ -22, -35 }, .{ -38, -14 }, .{ 10, -31 } },
    }),
    .down = .init(.{
        .walk1 = .{ .{ 11, -40 }, .{ -11, -40 }, .{ 22, -24 }, .{ -22, -24 }, .{ 0, -33 } },
        .walk2 = .{ .{ 12, -44 }, .{ -12, -44 }, .{ 25, -29 }, .{ -25, -29 }, .{ 0, -35 } },
        .wind = .{ .{ 11, -46 }, .{ -11, -46 }, .{ 36, -40 }, .{ -36, -40 }, .{ 0, -34 } },
        .hit = .{ .{ 14, -39 }, .{ -14, -39 }, .{ 35, -28 }, .{ -35, -28 }, .{ 0, -31 } },
    }),
    .up = .init(.{
        .walk1 = .{ .{ 13, -34 }, .{ -13, -34 }, .{ 22, -24 }, .{ -22, -24 }, .{ 0, -36 } },
        .walk2 = .{ .{ 14, -38 }, .{ -14, -38 }, .{ 25, -29 }, .{ -25, -29 }, .{ 0, -38 } },
        .wind = .{ .{ 13, -40 }, .{ -13, -40 }, .{ 36, -40 }, .{ -36, -40 }, .{ 0, -37 } },
        .hit = .{ .{ 16, -33 }, .{ -16, -33 }, .{ 35, -28 }, .{ -35, -28 }, .{ 0, -34 } },
    }),
});

fn facing_of(mobs: *const Mobs, i: usize) mob_pack.Facing {
    return switch (posed.drawn_way(mobs, i)) {
        .right, .left => .right,
        .down => .down,
        .up => .up,
    };
}

// the hand he throws with, wound up (draw.py hand)
const hand = std.EnumArray(mob_pack.Facing, [2]f32).init(.{
    .right = .{ -13, -30 },
    .down = .{ 17, -34 },
    .up = .{ 17, -34 },
});
const runs_ticks = 12;

// the flame runs off its spot into his hand and swells there until he throws it
fn add_held(sorted: *Sorted, seen: MobSeen, i: usize, feet: [2]f32, spot: [2]f32) void {
    const mobs = seen.mobs;
    const whole = entity_mob_demon.throw.windup;
    const gone = whole - mobs.timer[i];
    const share = @min(1, @as(f32, @floatFromInt(gone)) / runs_ticks);
    const to = hand.get(facing_of(mobs, i));
    const at = [2]f32{
        spot[0] + (to[0] - spot[0]) * share,
        spot[1] + (to[1] - spot[1]) * share,
    };
    const swells = [_]LooseFrame{ .seed1, .seed2, orb_at(seen.tick) };
    lit_over(sorted, mobs, i, swells[@min(gone * swells.len / whole, 2)], feet, at);
}

fn orb_at(tick: u32) LooseFrame {
    const orbs = [_]LooseFrame{ .orb1, .orb2, .orb3 };
    return orbs[tick / 3 % orbs.len];
}

const smear_ticks = 3;
const torn_ticks = 3;
const still: @Vector(2, i32) = .{ 0, 0 };

// his claws' three rakes, still hot
fn add_sweep(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    const strike = mobs.strike(i);
    // a claw that lands goes back at once, a push off the blow in his aim
    const landed = mobs.state[i] == .recover and @reduce(.Or, mobs.aim[i] != still);
    if (mobs.state[i] != .lunge and !landed) return;
    const gone = (if (landed) strike.recover else strike.active) - mobs.timer[i];
    if (gone >= smear_ticks + torn_ticks) return;
    const torn = gone >= smear_ticks;
    const facing = facing_of(mobs, i);
    const sweep: LooseFrame = switch (facing) {
        .right => if (torn) .torn_r else .smear_r,
        .down => if (torn) .torn_d else .smear_d,
        .up => if (torn) .torn_u else .smear_u,
    };
    const aside: f32 = if (facing == .right) 0 else stored_aside;
    lit_over(sorted, mobs, i, sweep, posed.feet_at(mobs, i), .{ aside, 0 });
}

const hot_blink = 6;
const ring_grows = 7;

// five are too many: he glows through and the ring they will go off in opens round him
fn add_told(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    const feet = posed.feet_at(mobs, i);
    const hot = seen.tick / hot_blink % 2 == 0;
    if (hot) {
        var body = posed.sprite(.demon, mobs, i, stance(seen, i));
        var tinted: layout.Cell = @bitCast(body.cell);
        tinted.tint = @backingInt(palette.Tint.burn);
        body.cell = @bitCast(tinted);
        sorted.add_keyed(body, feet[1] + key_bias.lit);
    }
    const whole = entity_mob_demon.burst_told + entity_mob_demon.burst_after;
    const rings = [_]LooseFrame{ .ring1, .ring2, .ring3, .ring4 };
    const ring = rings[@min((whole - mobs.timer[i]) / ring_grows, rings.len - 1)];
    const tone: palette.Color = if (hot) .snow else .red;
    const half = posed.loose(.demon, ring, .{ feet[0] + stored_aside, feet[1] }, 0);
    for ([_]layout.Sprite{ half, posed.mirrored(half, feet[0]) }) |each| {
        sorted.add_ground(cell.unlit(cell.flat(cell.tinted(each, @backingInt(tone)))));
    }
}

// ground.py ASIDE: a frame all to one side lies so much nearer its feet on the sheet
const stored_aside = 12;
const chill_steps = 3;

// the cold goes down him a row of tiles at a time: his own colours over the rest of him
fn add_chill(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    const gone = entity_mob_demon.spent_ticks - mobs.timer[i];
    if (gone >= stands_ticks) return;
    const warm = below(posed.sprite(.demon, mobs, i, .{ .pose = .walk1 }), 1 +
        gone * chill_steps / stands_ticks) orelse return;
    sorted.add_keyed(warm, posed.feet_at(mobs, i)[1] + key_bias.lit);
}

// a still sprite without its upper `rows` of tiles, null when none is left
fn below(s: layout.Sprite, rows: usize) ?layout.Sprite {
    var out = s;
    var size: layout.Size = @bitCast(s.size);
    var from: layout.Cell = @bitCast(s.cell);
    if (rows >= size.h) return null;
    size.h -= @intCast(rows);
    from.ty += @intCast(rows);
    out.y += @floatFromInt(rows * layout.tile_px);
    out.size = @bitCast(size);
    out.cell = @bitCast(from);
    return out;
}

// the heap grows before what is left of him, his skull comes down last and lies in it
fn add_end(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    const timer = mobs.timer[i];
    const share = melted(timer);
    const feet = posed.feet_at(mobs, i);
    if (share < all_ash) if (at_share(&heaps, share)) |heap| {
        sorted.add_keyed(turned(mobs, i, heap, feet, 0), feet[1] + key_bias.lit);
    };
    if (at_share(&melts, share) == null) return;
    sorted.add_keyed(turned(mobs, i, .skull, feet, skull_high(timer)), feet[1] + over);
}

// a frame that lies as he faced
fn turned(
    mobs: *const Mobs,
    i: usize,
    frame: LooseFrame,
    feet: [2]f32,
    high: f32,
) layout.Sprite {
    const drawn = posed.loose(.demon, frame, feet, high);
    return if (posed.drawn_way(mobs, i) == .left) posed.mirrored(drawn, feet[0]) else drawn;
}

const blazes = [_][3]LooseFrame{
    .{ .blaze1_1, .blaze1_2, .blaze1_3 },
    .{ .blaze2_1, .blaze2_2, .blaze2_3 },
    .{ .blaze3_1, .blaze3_2, .blaze3_3 },
};
// the grass comes back through a scorch from here on
const greens_at = 190;

/// one of his things, `at` the px of ground it is over
pub fn add_loose(
    sorted: *Sorted,
    things: *const Loose,
    k: usize,
    kind: Loose.Demon,
    at: [2]f32,
) void {
    const age = things.age[k];
    switch (kind) {
        .fire => {
            const high = fight_mob_demon.high_of(@fromBackingInt(things.look[k]), age);
            const orb = posed.loose(.demon, orb_at(age), at, high);
            sorted.add_ground(cell.flat(posed.loose(.demon, .glow, at, 0)));
            sorted.add_keyed(cell.unlit(orb), at[1] + key_bias.shot);
        },
        .blaze => {
            const flicker = &blazes[size_at(age)];
            const tongues = flicker[(age / flame_ticks + k) % flicker.len];
            sorted.add_keyed(cell.unlit(posed.loose(.demon, tongues, at, 0)), at[1]);
        },
        .scorch => {
            const fresh = age < greens_at;
            const frame: LooseFrame = switch (things.look[k]) {
                @backingInt(fight_mob_demon.Scorched.burst) => if (fresh) .burst else .burst_old,
                else => if (fresh) .scorch else .scorch_old,
            };
            sorted.add_ground(cell.flat(posed.loose(.demon, frame, at, 0)));
        },
    }
}

// the turf's fire: it catches, stands, goes down as it stops hurting
fn size_at(age: u16) usize {
    if (age < 4) return 1;
    if (age < fight_mob_demon.blaze_hot - 12) return 0;
    return if (age < fight_mob_demon.blaze_hot) 1 else 2;
}

test "each way and pose has a spot for every flame, off to both sides or his wing's" {
    for (std.enums.values(mob_pack.Facing)) |facing| for (std.enums.values(Pose)) |pose| {
        const spots = spots_of.get(facing).get(pose);
        for (spots, 0..) |spot, k| for (spots[0..k]) |other| {
            try std.testing.expect(@abs(spot[0] - other[0]) + @abs(spot[1] - other[1]) > 4);
        };
    };
}

test "he runs out as ash, never back; his skull is down before he is gone and stays" {
    const t = std.testing;
    var timer: u16 = entity_mob_demon.row.death;
    var high = skull_high(timer);
    try t.expectEqual(LooseFrame.spent, ash(timer));
    var frame: usize = 0;
    while (timer > 0) {
        timer -= 1;
        try t.expect(skull_high(timer) <= high);
        high = skull_high(timer);
        const now = @backingInt(ash(timer));
        if (now != @backingInt(LooseFrame.heap3)) try t.expect(now >= frame);
        frame = now;
    }
    try t.expectEqual(skull_lies, high);
    try t.expectEqual(LooseFrame.heap3, ash(0));
}
