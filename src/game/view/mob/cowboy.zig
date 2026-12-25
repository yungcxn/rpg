//! the zombie cowboy: how he sits, his rope whirled, thrown, slack and taut; his bike without him

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const trig = @import("engine:trig.zig");
const vecmath = @import("engine:vecmath.zig");
const Sorted = @import("engine:Sorted.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Loose = @import("../../entity/Loose.zig");
const Mobs = @import("../../entity/Mobs.zig");
const entity_mob_cowboy = @import("../../entity/mob/cowboy.zig");
const fight_mob_cowboy = @import("../../system/fight/mob/cowboy.zig");
const posed = @import("posed.zig");
const MobSeen = @import("Seen.zig");

const Pose = posed.PoseOf(.cowboy);
const LooseFrame = posed.LooseOf(.cowboy);
const Stance = posed.Stance(.cowboy);

pub const eye = [3]f32{ 16, 30, 34 };
/// the poses his bars stand over
pub const on_feet = [_]Pose{.walk1};

const roll_ticks = 3;
const shakes = [_]f32{ 1, -1 };
// px up in the air out of the saddle, a bounce at the end
const thrown_high = [entity_mob_cowboy.thrown_ticks + 1]u8{
    24, 25, 26, 27, 27, 27, 26, 25, 23, 20, 17, 13, 8, 3, 0, 2, 3, 3, 2, 1, 0,
};
const off_ticks = 14;

pub fn stance(seen: MobSeen, i: usize) Stance {
    const mobs = seen.mobs;
    if (!mobs.alive(i)) return .{
        .pose = .call,
        .gone = mobs.timer[i] + 1 < entity_mob_cowboy.row.death,
    };
    const left = mobs.timer[i];
    const rolling: Pose = if (seen.tick / roll_ticks % 2 == 0) .walk1 else .walk2;
    const shake = shakes[seen.tick / 2 % 2];
    const hums: u8 = @intFromBool(seen.tick % 4 < 2);
    if (mobs.state[i] != .own) {
        const runs = mobs.state[i] == .alert or mobs.walked[i];
        return .{ .pose = if (runs) rolling else .walk1, .dx = if (reels(mobs, i)) shake else 0 };
    }
    return switch (entity_mob_cowboy.phase_of(mobs, i)) {
        .rides, .rams => .{ .pose = leans(mobs, i) orelse rolling },
        .revs => .{
            .pose = if (mobs.strike(i).thrown) .swing else rolling,
            .high = hums,
        },
        .swings => .{ .pose = .swing, .high = hums },
        .flies => .{ .pose = if (sideways(mobs, i)) .throw else .tow, .high = hums },
        .slack, .taut => .{ .pose = .tow, .high = hums },
        .reels => .{
            .pose = if (left > entity_mob_cowboy.reel_ticks - off_ticks) .off else rolling,
            .dx = if (left % 8 < 4) shake else 0,
        },
        .skids => .{ .pose = .walk1, .dx = if (left > 14) shake else 0 },
        .thrown => .{
            .pose = .fall,
            .high = thrown_high[entity_mob_cowboy.thrown_ticks -| left],
            .low = low,
        },
        .calls => .{ .pose = .call, .low = knee },
        .crawls => .{
            .pose = if (left / entity_mob_cowboy.hand_ticks % 2 == 0) .crawl1 else .crawl2,
            .low = low,
        },
        .met => .{ .pose = .call, .low = knee },
    };
}

// his bars come down with him, lying and on a knee
const low = 26;
const knee = 9;

fn reels(mobs: *const Mobs, i: usize) bool {
    return mobs.state[i] == .stagger or mobs.state[i] == .open;
}

fn sideways(mobs: *const Mobs, i: usize) bool {
    return switch (posed.drawn_way(mobs, i)) {
        .left, .right => true,
        .down, .up => false,
    };
}

// half way between the side and the way down or up he is drawn so
fn leans(mobs: *const Mobs, i: usize) ?Pose {
    if (!sideways(mobs, i)) return null;
    const way = mobs.face[i];
    if (2 * @abs(way[1]) < @abs(way[0])) return null;
    return if (way[1] > 0) .turnd else .turnu;
}

// a rope's length in dots at most, two px each
const rope_dots = 64;
const hoop_dots = 28;
const coils = 3;
const coil_dots = 12;
/// one dragged on the rope and one that whirls
pub const max_sprites = 2 * (rope_dots + hoop_dots + coils * coil_dots);

const turns = 64;
const round = blk: {
    @setEvalBranchQuota(100_000);
    var out: [turns][2]f32 = undefined;
    for (&out, 0..) |*way, k| {
        const angle = @as(f64, k) * std.math.tau / turns;
        way.* = .{ @floatCast(trig.cos(angle)), @floatCast(trig.sin(angle)) };
    }
    break :blk out;
};
// one over so many dots
const shares = blk: {
    var out: [rope_dots + 1]f32 = undefined;
    for (&out, 0..) |*share, n| share.* = 1.0 / @as(f32, @max(1, n));
    break :blk out;
};

const Rope = struct { sag: f32 = 0, hum: f32 = 0, lit: bool = false, key: f32 };

fn dot(sorted: *Sorted, frame: LooseFrame, at: [2]f32, key: f32) void {
    // unlit: his rope is what you read him by, at night too
    sorted.add_keyed(cell.unlit(posed.loose(.cowboy, frame, at, 0)), key);
}

// two strands twisted from `from` to `to`, screen px
fn cord(sorted: *Sorted, from: [2]f32, to: [2]f32, rope: Rope) void {
    const way = @Vector(2, f32){ to[0] - from[0], to[1] - from[1] };
    const n: usize = @intFromFloat(@min(rope_dots, @floor((vecmath.len(way) + rope.sag) / 2) + 1));
    const share = shares[n];
    const flat = @abs(way[0]) > @abs(way[1]);
    for (0..n) |k| {
        const along = @as(f32, @floatFromInt(k)) * share;
        // half a turn of the round from end to end: a bow
        const bow = round[@intFromFloat(along * turns / 2)][1];
        const aside = bow * rope.hum;
        const at = [2]f32{
            from[0] + way[0] * along + (if (flat) 0 else aside),
            from[1] + way[1] * along + bow * rope.sag + (if (flat) aside else 0),
        };
        const strand: LooseFrame = if (k % 2 == 0) .twine1 else .twine2;
        const lit = rope.lit or rope.hum != 0 and k % 2 == 0;
        dot(sorted, if (lit) .twine_lit else strand, at, rope.key);
    }
}

fn hoop(sorted: *Sorted, at: [2]f32, wide: f32, high: f32, spin: usize, key: f32) void {
    for (0..hoop_dots) |k| {
        const way = round[k * turns / hoop_dots];
        const bright = (k + spin) % (hoop_dots / 2) < 3;
        const strand: LooseFrame = if ((k + spin) % 4 < 2) .twine1 else .twine2;
        const spot = [2]f32{ at[0] + way[0] * wide, at[1] + way[1] * high };
        dot(sorted, if (bright) .twine_lit else strand, spot, key);
    }
}

const swing_hands = std.EnumArray(SheetStrip.Dir, [2]f32).init(.{
    .right = .{ -16, 47 },
    .left = .{ 16, 47 },
    .down = .{ -13, 47 },
    .up = .{ 13, 47 },
});

fn hand_of(seen: MobSeen, i: usize, pulls: bool) [2]f32 {
    const mobs = seen.mobs;
    const feet = posed.feet_at(mobs, i);
    const dir = posed.drawn_way(mobs, i);
    const hum: f32 = if (seen.tick % 4 < 2) 1 else 0;
    if (!pulls) {
        const hand = swing_hands.get(dir);
        return .{ feet[0] + hand[0], feet[1] - hand[1] - hum };
    }
    const hand = fight_mob_cowboy.tow_hands.get(dir);
    return .{
        feet[0] + @as(f32, @floatFromInt(hand[0])),
        feet[1] - @as(f32, @floatFromInt(hand[1])) - hum,
    };
}

const whirl_wide = 12;
const whirl_grows = 14;

/// his rope, wherever it is; the beams over the turf before he comes
pub fn add(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    if (!mobs.alive(i)) return;
    const phase = entity_mob_cowboy.phase_of(mobs, i);
    if (phase == .revs) beams(sorted, posed.feet_at(mobs, i), mobs.face[i], ramp(mobs, i));
    if (fight_mob_cowboy.whirls(mobs, i)) return whirl(sorted, seen, i, phase);
    const feet = posed.feet_at(mobs, i);
    const me = fixed.px_float(seen.player.feet_middle());
    const key = @max(feet[1], me[1]) + 2;
    switch (phase) {
        .flies => {
            const gone: usize = entity_mob_cowboy.fly_ticks -| mobs.timer[i];
            const along = @as(f32, @floatFromInt(gone)) * shares[entity_mob_cowboy.fly_ticks];
            const hand = hand_of(seen, i, !sideways(mobs, i));
            const spot = fixed.px_float(mobs.own.of(i).place);
            const bow = round[gone * (turns / 2) / entity_mob_cowboy.fly_ticks][1];
            const high = 22 + 15 * bow;
            const at = [2]f32{
                hand[0] + (spot[0] - hand[0]) * along,
                hand[1] + (spot[1] - high - hand[1]) * along,
            };
            hoop(sorted, at, 12 - 3 * along, 4, seen.tick / 2, key);
            cord(sorted, hand, at, .{ .sag = 5, .key = key });
        },
        .slack, .taut => {
            const taut = phase == .taut;
            const wound = entity_mob_cowboy.tangled(mobs, i);
            const at = [2]f32{ me[0], me[1] - fight_mob_cowboy.waist };
            const hand = hand_of(seen, i, true);
            const fresh = entity_mob_cowboy.tow_ticks(mobs, i) - @min(
                mobs.timer[i],
                entity_mob_cowboy.tow_ticks(mobs, i),
            );
            const hum: f32 = if (seen.tick % 4 < 2) 1 else -1;
            const side = std.math.clamp(hand[0] - at[0], -6, 6);
            const strums: f32 = if (fresh < 8) 2 * hum else hum;
            cord(sorted, hand, .{ at[0] + side, at[1] }, .{
                .sag = if (taut) 0 else slack_sag(mobs, i, me, feet),
                .hum = if (!taut or wound) 0 else strums,
                .lit = taut and fresh < 6,
                .key = key,
            });
            const rows: usize = if (wound) coils else 1;
            for (0..rows) |row| {
                const over = 3 * @as(f32, @floatFromInt(row));
                coil(sorted, .{ at[0], at[1] - over }, wound and row == seen.tick / 3 % coils, key);
            }
        },
        .rides, .revs, .rams, .swings, .reels, .skids, .thrown, .calls, .crawls, .met => {},
    }
}

// how far the rope hangs: the less the farther he is
fn slack_sag(mobs: *const Mobs, i: usize, me: [2]f32, feet: [2]f32) f32 {
    const off = vecmath.len(@Vector(2, f32){ feet[0] - me[0], feet[1] - me[1] });
    const rope: f32 = @floatFromInt(entity_mob_cowboy.rope_px(mobs, i));
    return std.math.clamp((rope - off) * 0.4, 3, 18);
}

// the loop about the player, its near half
fn coil(sorted: *Sorted, at: [2]f32, lit: bool, key: f32) void {
    for (0..coil_dots) |k| {
        const way = round[k * (turns / 2) / (coil_dots - 1) % turns];
        const strand: LooseFrame = if (k % 2 == 0) .twine1 else .twine2;
        const shown = if (lit) .twine_lit else strand;
        dot(sorted, shown, .{ at[0] + way[0] * 6, at[1] + way[1] * 2 }, key);
    }
}

fn whirl(sorted: *Sorted, seen: MobSeen, i: usize, phase: entity_mob_cowboy.Phase) void {
    const mobs = seen.mobs;
    const feet = posed.feet_at(mobs, i);
    const hand = hand_of(seen, i, false);
    const up: u16 = if (phase == .revs) entity_mob_cowboy.told(mobs, i) -| mobs.timer[i] else 60;
    const wide = whirl_wide * shares[whirl_grows] * @as(f32, @floatFromInt(@min(up, whirl_grows)));
    const at = [2]f32{ feet[0] + (hand[0] - feet[0]) * 0.35, hand[1] - 9 };
    const key = feet[1] + 2;
    const way = round[seen.tick * 7 % turns];
    hoop(sorted, at, wide, wide * 0.32, turns - seen.tick % turns, key);
    cord(sorted, hand, .{ at[0] + way[0] * wide, at[1] + way[1] * wide * 0.32 }, .{ .key = key });
}

// how far the beams are out, of `beam_steps`
fn ramp(mobs: *const Mobs, i: usize) usize {
    return @min(beam_steps, (entity_mob_cowboy.told(mobs, i) -| mobs.timer[i]) / 2 + 2);
}

const beam_steps = 11;
const beam_step = 5;
const beam_from = 20;

// two beams over the turf the way he will come
fn beams(sorted: *Sorted, feet: [2]f32, face: @Vector(2, i32), out: usize) void {
    const way = fixed.to_float(face);
    for (0..out) |k| {
        const far = beam_from + beam_step * @as(f32, @floatFromInt(k));
        const apart = 4 + 0.16 * far;
        const frame: LooseFrame = switch (k) {
            0...3 => .beam1,
            4...7 => .beam2,
            else => .beam3,
        };
        // it frays at its end
        if (k + 2 > out and k % 2 == 1) continue;
        for ([_]f32{ -apart, apart }) |side| {
            const at = [2]f32{
                feet[0] + way[0] * far - way[1] * side,
                feet[1] + (way[1] * far + way[0] * side * 0.6),
            };
            sorted.add_ground(cell.flat(cell.unlit(posed.loose(.cowboy, frame, at, 0))));
        }
    }
}

const lamp_color = 0xffe0a0;
const eyes_color = 0xff9a50;
const eyes_radius = 30;

/// his bike's lamp by night; off it the coals in his skull
pub fn light(seen: MobSeen, i: usize) ?layout.Light {
    const mobs = seen.mobs;
    if (!mobs.alive(i)) return null;
    const feet = posed.feet_at(mobs, i);
    if (entity_mob_cowboy.grounded(entity_mob_cowboy.phase_of(mobs, i)))
        return eyes(feet, @floatFromInt(seen.tick / 5 % 3));
    const way = fixed.to_float(mobs.face[i]);
    return beam_light(.{ feet[0] + way[0] * 14, feet[1] + way[1] * 12 });
}

fn beam_light(at: [2]f32) layout.Light {
    return .{ .x = at[0], .y = at[1], .radius = 52, .color = lamp_color, .height = 14 };
}

fn eyes(at: [2]f32, less: f32) layout.Light {
    const radius = eyes_radius - less;
    return .{ .x = at[0], .y = at[1], .radius = radius, .color = eyes_color, .height = 18 };
}

/// ticks after his end its eyes and lamp go out
pub const dies_at = 40;
const coals_die_at = 150;

/// the coals of his skull go out last, less and less
pub fn coals(things: *const Loose, k: usize, at: [2]f32) ?layout.Light {
    const age = things.age[k];
    if (age >= coals_die_at) return null;
    return eyes(.{ at[0], at[1] + 5 }, @floatFromInt(age / 10));
}

/// the light of the bike without him
pub fn lamp(things: *const Loose, k: usize, at: [2]f32) ?layout.Light {
    const ahead: f32 = if (things.look[k] == 1) -26 else 26;
    return beam_light(.{ at[0] + ahead, at[1] });
}

const lasso_blinks = 58;

/// one of his things over the spot `at`
pub fn add_loose(
    sorted: *Sorted,
    things: *const Loose,
    k: usize,
    comptime kind: Loose.Cowboy,
    at: [2]f32,
) void {
    const age = things.age[k];
    switch (kind) {
        .bike_runs, .bike_comes, .bike_waits, .bike_sent, .bike_lies => {
            bike(sorted, things, k, kind, at);
        },
        .lasso => {
            if (age > lasso_blinks and age % 4 < 2) return;
            sorted.add_ground(cell.flat(posed.loose(.cowboy, .lasso, at, 0)));
        },
        .rut => {
            if (age > Loose.life.get(.rut) - 16 and age % 4 < 2) return;
            const ways = fight_mob_cowboy.rut_ways;
            const ruts = [ways]LooseFrame{ .rut1, .rut2, .rut3, .rut4, .rut5 };
            const look = things.look[k];
            const mark = cell.flat(posed.loose(.cowboy, ruts[look % ways], at, 0));
            sorted.add_ground(if (look < ways) mark else posed.mirrored(mark, at[0]));
        },
        .ride_bit => {
            const frames = [_]LooseFrame{ .trunk, .leg, .rib };
            const high = arc(age, fight_mob_cowboy.bit_ticks, 16, 20);
            const drawn = posed.loose(.cowboy, frames[things.look[k] % frames.len], at, high);
            sorted.add(if (things.step[k][0] < 0) posed.mirrored(drawn, at[0]) else drawn);
        },
        .skull_rolls => {
            const flight = fight_mob_cowboy.skull_ticks;
            const spins = [_]LooseFrame{ .skull, .skull2, .skull3, .skull4 };
            const still = age >= flight;
            const frame = if (still) spins[0] else spins[age / 4 % spins.len];
            const high = arc(age, 16, 30, 10) + arc(age -| 16, 12, 0, 9);
            const drawn = posed.loose(.cowboy, frame, .{ at[0], at[1] + 5 }, high);
            sorted.add(if (things.look[k] == 1) posed.mirrored(drawn, at[0]) else drawn);
            // the hat sails after it and finds it
            const sails = 44;
            const hat_high = if (age >= sails) 9 else 9 + arc(age, sails, 31, 26);
            const gone = @as(f32, @floatFromInt(@min(age, sails))) * shares[sails];
            const swing = 12 * round[@as(usize, age) * 2 % turns][1] * (1 - gone);
            const hat = posed.loose(.cowboy, .hat, .{ at[0] + swing, at[1] + 5 }, hat_high);
            sorted.add_keyed(hat, at[1] + 6);
        },
    }
}

// px up `age` ticks into a flight of `ticks` from `from` px, `top` px over the straight way down
fn arc(age: usize, comptime ticks: usize, from: f32, top: f32) f32 {
    if (age >= ticks) return 0;
    const gone = @as(f32, @floatFromInt(age)) * comptime (1.0 / @as(f32, ticks));
    return from * (1 - gone) + top * 4 * gone * (1 - gone);
}

fn bike(
    sorted: *Sorted,
    things: *const Loose,
    k: usize,
    comptime kind: Loose.Cowboy,
    at: [2]f32,
) void {
    const age = things.age[k];
    const up = things.look[k] == 2;
    const rears = kind == .bike_sent and age < fight_mob_cowboy.rears;
    const dead = kind == .bike_lies and age >= dies_at;
    const aside: LooseFrame = if (rears) .bike_rears else .bike_r;
    const still: LooseFrame = if (dead) .bike_dark else aside;
    const frame: LooseFrame = if (up) .bike_u else still;
    const hums: f32 = if (kind != .bike_lies and age % 4 < 2) 1 else 0;
    const drawn = posed.loose(.cowboy, frame, at, hums);
    const left = things.look[k] == 1;
    sorted.add(if (left) posed.mirrored(drawn, at[0]) else drawn);
    if (kind == .bike_comes) {
        const step = things.step[k];
        beams(sorted, at, fixed.unit_or(step, .{ fixed.one, 0 }), beam_steps);
    }
    // his arm still has the horn
    if (kind == .bike_lies and !up) {
        const arm = posed.loose(.cowboy, .arm, .{ at[0] + 21, at[1] + 1 }, 14);
        sorted.add_keyed(if (left) posed.mirrored(arm, at[0]) else arm, at[1] + 1);
    }
}
