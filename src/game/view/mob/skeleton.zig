//! the skeleton: a bare body with his arm, board and leg over it, the heap, his bones in the field

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const timing = @import("../timing.zig");
const key_bias = @import("../key_bias.zig");
const Loose = @import("../../entity/Loose.zig");
const Mobs = @import("../../entity/Mobs.zig");
const entity_mob_skeleton = @import("../../entity/mob/skeleton.zig");
const fight_mob_skeleton = @import("../../system/fight/mob/skeleton.zig");
const Game = @import("../../Game.zig");
const posed = @import("posed.zig");
const MobSeen = @import("Seen.zig");

const Pose = posed.PoseOf(.skeleton);
const LooseFrame = posed.LooseOf(.skeleton);
const Stance = posed.Stance(.skeleton);
const Part = entity_mob_skeleton.Part;

pub const eye = [3]f32{ 16, 30, 34 };
/// the poses his bars stand over
pub const on_feet = [_]Pose{.walk1};

const step_ticks = fight_mob_skeleton.step_ticks;
// the blade stays down so long
const holds_ticks = 12;
// px over the ground on his one leg, by the tick of a hop
const hops = [step_ticks]u8{ 0, 2, 3, 4, 5, 5, 4, 3, 2, 0, 0, 0 };

/// what he does, whichever frames show it: his body and each part are frames of their own
const Moves = struct { pose: Pose = .walk1, high: u8 = 0, dx: f32 = 0 };

pub fn stance(seen: MobSeen, i: usize) Stance {
    const mobs = seen.mobs;
    if (mobs.state[i] == .own) return heap(mobs, i);
    const now = moves(seen, i);
    // from before and behind his trunk keeps its shape but in the blow
    const upright = way_of(mobs, i) != .r and now.pose != .hit;
    const bobs = upright and now.pose == .walk2;
    return .{
        .pose = if (upright) .walk1 else now.pose,
        .high = now.high + @intFromBool(bobs),
        .dx = now.dx,
        .gone = !mobs.alive(i) and !whole(mobs, i),
    };
}

fn moves(seen: MobSeen, i: usize) Moves {
    const mobs = seen.mobs;
    const shiver: f32 = @floatFromInt(seen.tick / timing.shiver_ticks % 2);
    return switch (mobs.state[i]) {
        .patrol, .alert, .chase => walking(seen, i),
        .windup => .{ .pose = .wind, .dx = shiver },
        .lunge => .{ .pose = .hit },
        .recover => if (mobs.timer[i] + holds_ticks > mobs.strike(i).recover)
            .{ .pose = .hit }
        else
            walking(seen, i),
        .open, .stagger => .{ .dx = shiver },
        .own, .down => .{},
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
}

fn walking(seen: MobSeen, i: usize) Moves {
    if (!seen.mobs.walked[i]) return .{};
    if (!entity_mob_skeleton.has(seen.mobs, i, .leg))
        return .{ .high = hops[seen.tick % step_ticks] };
    return .{ .pose = if (seen.tick / step_ticks % 2 == 1) .walk2 else .walk1 };
}

// struck his last he stands until the lumps of him fly
fn whole(mobs: *const Mobs, i: usize) bool {
    return mobs.timer[i] == entity_mob_skeleton.row.death;
}

const folds = [_]LooseFrame{ .fold1, .fold2, .fold3 };
// his bars come down with him so far a fold
const sinks = [folds.len]i8{ 7, 16, 22 };
const fold_ticks = 5;

fn heap(mobs: *const Mobs, i: usize) Stance {
    const timer = mobs.timer[i];
    const at: usize = switch (entity_mob_skeleton.phase_of(mobs, i)) {
        .stands, .felled => 0,
        .heap => (entity_mob_skeleton.heap_ticks - timer) / fold_ticks,
        .rises => timer / fold_ticks,
    };
    const fold = @min(at, folds.len - 1);
    return .{ .pose = .walk1, .loose = folds[fold], .low = sinks[fold] };
}

const Way = enum { r, d, u };

fn way_of(mobs: *const Mobs, i: usize) Way {
    return switch (posed.drawn_way(mobs, i)) {
        .right, .left => .r,
        .down => .d,
        .up => .u,
    };
}

// a frame of a part, px aside and down of where it is drawn
const Worn = struct { frame: LooseFrame, x: f32 = 0, y: f32 = 0 };
const Poses = std.EnumArray(Pose, Worn);

fn layer(comptime part: Part, comptime way: Way) Poses {
    var out: Poses = undefined;
    for (std.enums.values(Pose)) |pose| {
        const lifts = part == .arm and pose == .walk2;
        const drawn: Pose = if (lifts) .walk1 else pose;
        const name = std.fmt.comptimePrint("{t}_{t}_{t}", .{ part, drawn, way });
        out.set(pose, .{ .frame = @field(LooseFrame, name), .y = if (lifts) -1 else 0 });
    }
    return out;
}

fn moved(frame: LooseFrame, walk2: [2]f32, wind: [2]f32, hit: [2]f32) Poses {
    return .init(.{
        .walk1 = .{ .frame = frame },
        .walk2 = .{ .frame = frame, .x = walk2[0], .y = walk2[1] },
        .wind = .{ .frame = frame, .x = wind[0], .y = wind[1] },
        .hit = .{ .frame = frame, .x = hit[0], .y = hit[1] },
    });
}

const Sides = std.EnumArray(Way, Poses);
const layers = std.EnumArray(Part, Sides).init(.{
    .leg = .init(.{ .r = layer(.leg, .r), .d = layer(.leg, .d), .u = layer(.leg, .u) }),
    .board = .init(.{
        .r = moved(.board_r, .{ 0, -1 }, .{ -1, -3 }, .{ -7, 2 }),
        .d = moved(.board_d, .{ 0, -1 }, .{ -2, 1 }, .{ 2, -3 }),
        .u = moved(.board_u, .{ 0, -1 }, .{ 2, 1 }, .{ -2, -3 }),
    }),
    .arm = .init(.{ .r = layer(.arm, .r), .d = layer(.arm, .d), .u = layer(.arm, .u) }),
});
// the order they are drawn over each other
const over = [_]Part{ .leg, .board, .arm };

/// the parts he still has
pub fn skins(seen: MobSeen, i: usize, out: *[posed.most_skins]layout.Sprite) usize {
    const mobs = seen.mobs;
    if (mobs.state[i] == .own or !mobs.alive(i) and !whole(mobs, i)) return 0;
    const now = moves(seen, i);
    const way = way_of(mobs, i);
    var n: usize = 0;
    for (over) |part| {
        if (!entity_mob_skeleton.has(mobs, i, part)) continue;
        out[n] = worn(mobs, i, now, layers.get(part).get(way).get(now.pose));
        n += 1;
    }
    return n;
}

fn worn(mobs: *const Mobs, i: usize, now: Moves, wears: Worn) layout.Sprite {
    const feet = posed.feet_at(mobs, i);
    const high = @as(f32, @floatFromInt(now.high)) - wears.y;
    const drawn = posed.loose(.skeleton, wears.frame, .{ feet[0] + wears.x, feet[1] }, high);
    const left = posed.drawn_way(mobs, i) == .left;
    var out = if (left) posed.mirrored(drawn, feet[0]) else drawn;
    out.x += now.dx;
    return out;
}

const eyes_r = moved(.eyes_r, .{ 0, -1 }, .{ -3, 0 }, .{ 7, 4 });
const eyes_d = moved(.eyes_d, .{ 0, -1 }, .{ 0, 0 }, .{ 0, 3 });

const sweeps = std.EnumArray(Way, LooseFrame).init(.{
    .r = .sweep_r,
    .d = .sweep_d,
    .u = .sweep_u,
});
const sweep_ticks = 4;

/// the falchion's sweep as it comes down; by night the red in his sockets
pub fn add(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    if (!mobs.alive(i) or mobs.state[i] == .own) return;
    const now = moves(seen, i);
    const way = way_of(mobs, i);
    const key = posed.feet_at(mobs, i)[1] + 2 * key_bias.lit;
    if (mobs.quiet) switch (way) {
        .r => sorted.add_keyed(cell.unlit(worn(mobs, i, now, eyes_r.get(now.pose))), key),
        .d => sorted.add_keyed(cell.unlit(worn(mobs, i, now, eyes_d.get(now.pose))), key),
        .u => {},
    };
    if (mobs.state[i] != .lunge or !entity_mob_skeleton.has(mobs, i, .arm)) return;
    if (entity_mob_skeleton.cut.active - mobs.timer[i] >= sweep_ticks) return;
    const sweep: Worn = .{ .frame = sweeps.get(way) };
    sorted.add_keyed(cell.unlit(worn(mobs, i, now, sweep)), key);
}

const Bone = struct { turns: [2]LooseFrame, dust: LooseFrame, from: f32 };
const bones = std.EnumArray(Part, Bone).init(.{
    .arm = .{
        .turns = .{ .arm_turn1, .arm_turn2 },
        .dust = .arm_dust,
        .from = 26,
    },
    .board = .{
        .turns = .{ .board_turn1, .board_turn2 },
        .dust = .board_dust,
        .from = 14,
    },
    .leg = .{
        .turns = .{ .leg_turn1, .leg_turn2 },
        .dust = .leg_dust,
        .from = 6,
    },
});
const bits = [fight_mob_skeleton.bits.len]LooseFrame{
    .bit1, .bit2, .bit3, .bit4, .bit5, .bit6, .bit7,
};
// px each lump of him was over the ground
const bits_from = [bits.len]f32{ 16, 8, 23, 16, 13, 22, 6 };
const flight_arc = 20;
const leap_arc = 10;
const bit_arc = 14;
const turn_ticks = 3;
const blinks_from = 60;

/// one of his things, `at` the px of ground it is over
pub fn add_loose(
    sorted: *Sorted,
    things: *const Loose,
    k: usize,
    kind: Loose.Skeleton,
    at: [2]f32,
) void {
    const age = things.age[k];
    if (kind == .bone_bit) return add_bit(sorted, age, things.look[k], at);
    const part: Part = @fromBackingInt(@as(u2, @intCast(things.look[k])));
    const bone = bones.getPtrConst(part);
    const spun = bone.turns[age / turn_ticks % bone.turns.len];
    const frame, const high = switch (kind) {
        .bone_flies => .{ spun, arc(age, Loose.life.get(.bone_flies), bone.from, flight_arc) },
        .bone_leaps => .{ spun, arc(age, Loose.life.get(.bone_leaps), 0, leap_arc) },
        .bone_creeps => if (fight_mob_skeleton.hitches(part, age))
            .{ bone.turns[0], 1 }
        else
            .{ bone.turns[0], 0 },
        .bone_dust => {
            const left = Loose.life.get(.bone_dust) - age;
            if (left < blinks_from and left / 4 % 2 == 0) return;
            return sorted.add_ground(cell.flat(posed.loose(.skeleton, bone.dust, at, 0)));
        },
        .bone_bit => unreachable,
    };
    const drawn = posed.loose(.skeleton, frame, at, high);
    // two turns, then the same two seen from behind: once round
    const back = kind != .bone_creeps and age / turn_ticks % 4 >= bone.turns.len;
    sorted.add_keyed(if (back) posed.mirrored(drawn, at[0]) else drawn, at[1]);
}

// px over the ground so long into a throw from `from` px up, `top` px over the straight way down
fn arc(age: u16, comptime whole_way: u16, from: f32, top: f32) f32 {
    const share = @min(1, @as(f32, @floatFromInt(age)) / whole_way);
    return from * (1 - share) + top * 4 * share * (1 - share);
}

const bounces = [_]f32{ 0, 1, 2, 2, 1, 1, 0 };

fn add_bit(sorted: *Sorted, age: u16, look: u8, at: [2]f32) void {
    const left = Loose.life.get(.bone_bit) - age;
    if (left < blinks_from and left / 4 % 2 == 0) return;
    const flight = fight_mob_skeleton.bit_flight;
    const lain = age -| flight;
    const hop = if (lain < bounces.len) bounces[lain] else 0;
    const high = if (age < flight) arc(age, flight, bits_from[look], bit_arc) else hop;
    const drawn = posed.loose(.skeleton, bits[look], at, high);
    const turned = age < flight and age / 5 % 2 == 1;
    sorted.add_keyed(if (turned) posed.mirrored(drawn, at[0]) else drawn, at[1]);
}

test "a part less is a layer less in every pose; a heap wears none" {
    const t = std.testing;
    var game = Game.init_plain();
    game.mobs = .init(&.{.{ 640, 480 }}, &.{.skeleton});
    const mobs = &game.mobs;
    const seen: MobSeen = .{
        .mobs = mobs,
        .statuses = &game.statuses,
        .tick = 0,
        .player = &game.player,
        .grip = null,
    };
    var out: [posed.most_skins]layout.Sprite = undefined;
    try t.expectEqual(entity_mob_skeleton.parts, skins(seen, 0, &out));
    for (std.enums.values(Part), 1..) |part, gone| {
        entity_mob_skeleton.trodden(mobs, 0, part);
        try t.expectEqual(entity_mob_skeleton.parts - gone, skins(seen, 0, &out));
    }
    mobs.rest(0);
    _ = mobs.hit(0, .{ 0, 0 }, entity_mob_skeleton.row.hp, 0);
    try t.expectEqual(0, skins(seen, 0, &out));
}
