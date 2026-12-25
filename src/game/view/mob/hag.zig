//! the hag's poses by what she does, the stone climbing her, her candle's light, her pieces

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const trig = @import("engine:trig.zig");
const Sorted = @import("engine:Sorted.zig");
const timing = @import("../timing.zig");
const key_bias = @import("../key_bias.zig");
const Loose = @import("../../entity/Loose.zig");
const entity_mob_hag = @import("../../entity/mob/hag.zig");
const fight_mob_hag = @import("../../system/fight/mob/hag.zig");
const mob_pack = @import("../../art/mob/pack.zig");
const posed = @import("posed.zig");
const MobSeen = @import("Seen.zig");

const Pose = posed.PoseOf(.hag);
const LooseFrame = posed.LooseOf(.hag);
const Stance = posed.Stance(.hag);

pub const eye = [3]f32{ 26, 30, 30 };
/// the poses her bars stand over
pub const on_feet = [_]Pose{ .walk1, .walk2 };

// her claw stays out so long
const holds_ticks = 16;

pub fn stance(seen: MobSeen, i: usize) Stance {
    const mobs = seen.mobs;
    const shiver: f32 = @floatFromInt(seen.tick / timing.shiver_ticks % 2);
    return switch (mobs.state[i]) {
        .patrol, .alert, .chase => .{ .pose = .walk1 },
        .own => .{ .pose = own: {
            if (entity_mob_hag.does(mobs, i, .raised)) break :own .wind;
            if (entity_mob_hag.does(mobs, i, .caught)) break :own .hit;
            const hops = entity_mob_hag.does(mobs, i, .creeps) and
                mobs.timer[i] < entity_mob_hag.hop_ticks;
            break :own if (hops and entity_mob_hag.stone(mobs, i) == 0) .walk2 else .walk1;
        } },
        // she draws breath low, then the claw is up
        .windup => if (entity_mob_hag.claw_up(mobs, i))
            .{ .pose = .wind, .dx = shiver }
        else
            .{ .pose = .walk2 },
        .lunge => .{ .pose = .hit },
        .recover => .{ .pose = recovers: {
            const held = mobs.timer[i] + holds_ticks > mobs.strike(i).recover;
            break :recovers if (held) .hit else .walk1;
        } },
        .open, .stagger => .{ .pose = .walk1, .dx = shiver },
        .down => .{ .pose = .hit, .gone = true },
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
}

const Halves = std.EnumArray(mob_pack.Facing, std.EnumArray(Pose, [2]LooseFrame));
// her stone by way and pose: the lower half, then the upper
const halves = blk: {
    var out: Halves = undefined;
    for (std.enums.values(mob_pack.Facing), .{ "r", "d", "u" }) |facing, way| {
        for (std.enums.values(Pose)) |pose| {
            // caught in a step she stands
            const held: Pose = if (pose == .walk2) .walk1 else pose;
            const tail = @tagName(held) ++ "_" ++ way;
            out.getPtr(facing).set(pose, .{
                @field(LooseFrame, "low_" ++ tail),
                @field(LooseFrame, "top_" ++ tail),
            });
        }
    }
    break :blk out;
};
const half_stone = entity_mob_hag.whole_stone / 3;

/// the stone over her as far as it has climbed
pub fn skins(seen: MobSeen, i: usize, out: *[posed.most_skins]layout.Sprite) usize {
    const mobs = seen.mobs;
    const stone = entity_mob_hag.stone(mobs, i);
    if (stone == 0) return 0;
    const way = posed.drawn_way(mobs, i);
    const pose = stance(seen, i).pose;
    const feet = posed.feet_at(mobs, i);
    const shown: usize = if (stone > half_stone) 2 else 1;
    for (halves.get(posed.facing_of(way)).get(pose)[0..shown], out[0..shown]) |half, *slot| {
        const drawn = posed.loose(.hag, half, feet, 0);
        slot.* = if (way == .left) posed.mirrored(drawn, feet[0]) else drawn;
    }
    return shown;
}

// the wick, px beside her feet as she faces right and px over them
const Wick = struct { x: f32, high: f32 };
const Wicks = std.EnumArray(mob_pack.Facing, std.EnumArray(Pose, Wick));
const wicks = Wicks.init(.{
    .right = .init(.{
        .walk1 = .{ .x = 16, .high = 23 },
        .walk2 = .{ .x = 17, .high = 24 },
        .wind = .{ .x = 11, .high = 21 },
        .hit = .{ .x = 12, .high = 46 },
    }),
    .down = .init(.{
        .walk1 = .{ .x = 0, .high = 14 },
        .walk2 = .{ .x = 0, .high = 15 },
        .wind = .{ .x = 0, .high = 15 },
        .hit = .{ .x = 0, .high = 11 },
    }),
    .up = .init(.{
        .walk1 = .{ .x = -14, .high = 28 },
        .walk2 = .{ .x = -14, .high = 29 },
        .wind = .{ .x = -14, .high = 29 },
        .hit = .{ .x = -14, .high = 25 },
    }),
});

// null: out, in a flicker or in stone
fn wick_of(seen: MobSeen, i: usize) ?Wick {
    const mobs = seen.mobs;
    const out = !mobs.alive(i) or entity_mob_hag.stone(mobs, i) > 0 or
        entity_mob_hag.does(mobs, i, .creeps) or entity_mob_hag.does(mobs, i, .sleeps);
    if (out) return null;
    const way = posed.drawn_way(mobs, i);
    var wick = wicks.get(posed.facing_of(way)).get(stance(seen, i).pose);
    if (way == .left) wick.x = -wick.x;
    return wick;
}

const candle_radius = 46;
const candle_color = 0xffb060;
// it flares as her claw goes up: the claw is seen by it
const flare = 14;
const stone_radius = 34;
const stone_color = 0xa0c0ff;
const stone_high = 30;

/// her candle by night, in stone the pale of the sky on her
pub fn light(seen: MobSeen, i: usize) ?layout.Light {
    const feet = posed.feet_at(seen.mobs, i);
    if (entity_mob_hag.stone(seen.mobs, i) > 0) return .{
        .x = feet[0],
        .y = feet[1],
        .radius = stone_radius,
        .color = stone_color,
        .height = stone_high,
    };
    const wick = wick_of(seen, i) orelse return null;
    const more: f32 = if (entity_mob_hag.claw_up(seen.mobs, i)) flare else 0;
    return .{
        .x = feet[0] + wick.x,
        .y = feet[1],
        .radius = candle_radius + more - @as(f32, @floatFromInt(seen.tick / 5 % 3)),
        .color = candle_color,
        .height = wick.high,
    };
}

const pools = [_]LooseFrame{ .pool1, .pool2 };
const tongues = [_]LooseFrame{ .tongue1, .tongue2, .tongue3, .tongue2 };
const smear_ticks = 5;

fn pool_of(tick: u32) LooseFrame {
    return pools[(tick / 3 * 5 + tick / 7) % pools.len];
}

/// her light on the turf, the flame, what her nails leave in the air
pub fn add(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    const feet = posed.feet_at(mobs, i);
    const way = posed.drawn_way(mobs, i);
    if (wick_of(seen, i)) |wick| {
        const down: f32 = switch (way) {
            .down => 6,
            .up => -3,
            .right, .left => 1,
        };
        const spot = [2]f32{ feet[0] + wick.x * 0.7, feet[1] + down };
        const pool = posed.loose(.hag, pool_of(seen.tick), spot, 0);
        sorted.add_ground(cell.flat(cell.unlit(pool)));
        const tongue = tongues[seen.tick / 3 % tongues.len];
        const flame = posed.loose(.hag, tongue, .{ feet[0] + wick.x, feet[1] }, wick.high);
        sorted.add_keyed(cell.unlit(flame), feet[1] + key_bias.lit);
    }
    if (mobs.state[i] != .lunge) return;
    if (mobs.strike(i).active - mobs.timer[i] >= smear_ticks) return;
    const drawn = posed.loose(.hag, switch (way) {
        .right, .left => .claws_r,
        .down => .claws_d,
        .up => .claws_u,
    }, feet, 0);
    const shown = if (way == .left) posed.mirrored(drawn, feet[0]) else drawn;
    const bias = if (way == .up) key_bias.sword_behind else key_bias.lit;
    sorted.add_keyed(cell.unlit(shown), feet[1] + bias);
}

const shards = [_]LooseFrame{
    .shard1, .shard2, .shard3, .shard4, .shard5, .shard6, .shard7,
};
const blinks_from = 90;
const shard_from = 12;
const shard_arc = 12;
const veil_from = 46;
const stub_from = 30;
const stub_low = 40;

fn shown_still(left: u16) bool {
    return left >= blinks_from or left / 4 % 2 == 1;
}

/// one of her things, `at` the px of ground it is over
pub fn add_loose(
    sorted: *Sorted,
    things: *const Loose,
    k: usize,
    kind: Loose.Hag,
    at: [2]f32,
) void {
    const age = things.age[k];
    const gone: f32 = @floatFromInt(age);
    const left = Loose.life.get(things.kind[k]) - age;
    switch (kind) {
        .shard => {
            if (!shown_still(left)) return;
            const share = @min(1, gone / fight_mob_hag.shard_flight);
            const high = shard_from * (1 - share * share) + shard_arc * 4 * share * (1 - share);
            const drawn = posed.loose(.hag, shards[things.look[k] % shards.len], at, high);
            const turned = share < 1 and age / 5 % 2 == 1;
            sorted.add_keyed(if (turned) posed.mirrored(drawn, at[0]) else drawn, at[1]);
        },
        .veil => {
            if (!shown_still(left)) return;
            const share = @min(1, gone / fight_mob_hag.veil_flight);
            const sway: f32 = @floatCast(trig.sin(@as(f64, gone) * 0.15));
            const leans: LooseFrame = if (sway < 0) .veil1 else .veil3;
            const falls: LooseFrame = if (@abs(sway) > 0.4) leans else .veil2;
            const frame = if (share == 1) .veil4 else falls;
            const x = at[0] + sway * 11 * (1 - share);
            const drawn = posed.loose(.hag, frame, .{ x, at[1] + 3 }, veil_from * (1 - share));
            sorted.add_keyed(drawn, at[1] + key_bias.lit);
        },
        .stub => {
            const share = @min(1, gone / fight_mob_hag.stub_flight);
            const lies = share == 1;
            if (left > stub_low or left % 4 < 2) {
                const pool = posed.loose(.hag, if (lies) .pool1 else .pool2, at, 0);
                sorted.add_ground(cell.flat(cell.unlit(pool)));
            }
            const frame: LooseFrame = if (lies) .stub_lies else .stub;
            const high = stub_from * (1 - share * share);
            sorted.add_keyed(posed.loose(.hag, frame, at, high), at[1] + key_bias.lit);
            const tongue = tongues[age / 3 % tongues.len];
            const flame = posed.loose(.hag, tongue, .{ at[0] + 3, at[1] }, high + 2);
            sorted.add_keyed(cell.unlit(flame), at[1] + key_bias.lit);
        },
    }
}

/// the candle in the grass by night, less as it goes out
pub fn stub_light(things: *const Loose, k: usize, tick: u32, at: [2]f32) ?layout.Light {
    const left: f32 = @floatFromInt(Loose.life.get(.stub) - things.age[k]);
    return .{
        .x = at[0],
        .y = at[1],
        .radius = 12 + @min(24, left / 3) - @as(f32, @floatFromInt(tick / 5 % 3)),
        .color = candle_color,
        .height = 6,
    };
}
