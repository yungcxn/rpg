//! the wolves' poses by what each does, the leader's scar over his body, the rings of his call

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Sorted = @import("engine:Sorted.zig");
const timing = @import("../timing.zig");
const key_bias = @import("../key_bias.zig");
const Mobs = @import("../../entity/Mobs.zig");
const entity_mob_wolves = @import("../../entity/mob/wolves.zig");
const fight_mob_wolves = @import("../../system/fight/mob/wolves.zig");
const posed = @import("posed.zig");
const MobSeen = @import("Seen.zig");

const Pose = posed.PoseOf(.wolves);
const LooseFrame = posed.LooseOf(.wolves);
const Stance = posed.Stance(.wolves);

pub const eye = [3]f32{ 16, 28, 16 };
/// the poses its bars stand over
pub const on_feet = [_]Pose{ .walk1, .walk2 };

const step_ticks = 8;
const gallop_ticks = 6;
// the last ticks of a wind up it shivers
const shivers_for = 13;
const landed_ticks = 8;
const bite_ticks = 6;
const bite_dx = 5;
const leap_arc = 14;
const gallop_high = [2]u8{ 0, 3 };
const fall_high = [fight_mob_wolves.falls_ticks]u8{ 5, 6, 7, 7, 6, 5, 4, 3, 2, 1 };
const tumble_high = [14]u8{ 4, 7, 9, 10, 11, 11, 11, 10, 9, 8, 6, 4, 2, 0 };

pub fn stance(seen: MobSeen, i: usize) Stance {
    const mobs = seen.mobs;
    const timer = mobs.timer[i];
    const steps = mobs.walked[i] and seen.tick / step_ticks % 2 == 1;
    const walks: Pose = if (steps) .walk2 else .walk1;
    const shiver: f32 = @floatFromInt(seen.tick / timing.shiver_ticks % 2);
    return switch (mobs.state[i]) {
        .patrol, .alert, .chase => .{ .pose = walks },
        .windup => .{ .pose = .wind, .dx = if (timer <= shivers_for) shiver else 0 },
        .lunge => .{ .pose = .hit, .high = if (entity_mob_wolves.leaps(mobs, i))
            arced(entity_mob_wolves.leap.active - timer)
        else
            0 },
        .recover => .{
            .pose = if (timer + landed_ticks > mobs.strike(i).recover) .wind else walks,
        },
        .open, .stagger => .{ .pose = .wind, .dx = shiver },
        .own => moves(seen, i, walks, shiver),
        .down => falls(entity_mob_wolves.row.death - timer),
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
}

const arc = blk: {
    var out: [entity_mob_wolves.leap.active + 1]u8 = undefined;
    for (&out, 0..) |*high, gone| {
        const share = @as(f32, @floatFromInt(gone)) / entity_mob_wolves.leap.active;
        high.* = @intFromFloat(@round(4 * leap_arc * share * (1 - share)));
    }
    break :blk out;
};

fn arced(gone: u16) u8 {
    return arc[@min(gone, arc.len - 1)];
}

fn moves(seen: MobSeen, i: usize, walks: Pose, shiver: f32) Stance {
    const mobs = seen.mobs;
    const timer = mobs.timer[i];
    return switch (entity_mob_wolves.phase_of(mobs, i)) {
        .prowls, .watches => .{ .pose = walks },
        .calls => .{ .pose = .call },
        .tumbles => thrown: {
            const gone = entity_mob_wolves.tumble_ticks - timer;
            if (gone >= tumble_high.len) break :thrown .{ .pose = .wind };
            break :thrown .{ .pose = .roll, .high = tumble_high[gone] };
        },
        .reels => reels(mobs, i, entity_mob_wolves.reel_ticks - timer, shiver),
        .flees => gallops: {
            const stride = seen.tick / gallop_ticks % 2;
            const pose: Pose = if (stride == 0) .walk1 else .hit;
            break :gallops .{ .pose = pose, .high = gallop_high[stride] };
        },
    };
}

// low and shaking, then once at the one that flew into him
fn reels(mobs: *const Mobs, i: usize, gone: u16, shiver: f32) Stance {
    if (gone < entity_mob_wolves.bites_after) return .{ .pose = .wind, .dx = shiver };
    if (gone >= entity_mob_wolves.bites_after + bite_ticks) return .{ .pose = .walk1 };
    const way: f32 = switch (posed.drawn_way(mobs, i)) {
        .right => 1,
        .left => -1,
        .down, .up => 0,
    };
    return .{ .pose = .hit, .dx = way * bite_dx };
}

fn falls(gone: u16) Stance {
    if (gone >= fall_high.len) return .{ .pose = .dead };
    return .{ .pose = .hit, .high = fall_high[gone] };
}

/// the scar the pack's leader wears, by pose and way (right, down, up)
fn scar_of(pose: Pose, way: SheetStrip.Dir) ?LooseFrame {
    const ways: [3]LooseFrame = switch (pose) {
        .walk1 => .{ .scar_walk1_r, .scar_walk1_d, .scar_walk1_u },
        .walk2 => .{ .scar_walk2_r, .scar_walk2_d, .scar_walk2_u },
        .wind => .{ .scar_wind_r, .scar_wind_d, .scar_wind_u },
        .hit => .{ .scar_hit_r, .scar_hit_d, .scar_hit_u },
        .call => .{ .scar_call_r, .scar_call_d, .scar_call_u },
        .dead => @splat(.scar_dead_r),
        // he throws them, none throws him
        .roll => return null,
    };
    return switch (way) {
        .right, .left => ways[0],
        .down => ways[1],
        .up => ways[2],
    };
}

/// the eyes of a wolf from the side and from before, the leader's red
fn eyes_of(pose: Pose, way: SheetStrip.Dir, red: bool) ?LooseFrame {
    const plain: [2]LooseFrame, const his: [2]LooseFrame = switch (pose) {
        .walk1 => .{ .{ .eyes_walk1_r, .eyes_walk1_d }, .{ .red_walk1_r, .red_walk1_d } },
        .walk2 => .{ .{ .eyes_walk2_r, .eyes_walk2_d }, .{ .red_walk2_r, .red_walk2_d } },
        .wind => .{ .{ .eyes_wind_r, .eyes_wind_d }, .{ .red_wind_r, .red_wind_d } },
        .hit => .{ .{ .eyes_hit_r, .eyes_hit_d }, .{ .red_hit_r, .red_hit_d } },
        // thrown back or up the eyes are shut
        .call, .dead, .roll => return null,
    };
    const drawn = if (red) his else plain;
    return switch (way) {
        .right, .left => drawn[0],
        .down => drawn[1],
        .up => null,
    };
}

/// the leader's scar, moved and tinted with him; the eyes of each, which no night puts out
pub fn skins(seen: MobSeen, i: usize, out: *[posed.most_skins]layout.Sprite) usize {
    const mobs = seen.mobs;
    const leads = entity_mob_wolves.leads(mobs, i);
    const stood = stance(seen, i);
    const way = posed.drawn_way(mobs, i);
    const feet = posed.feet_at(mobs, i);
    const scar = if (leads) scar_of(stood.pose, way) else null;
    const eyes = if (mobs.alive(i)) eyes_of(stood.pose, way, leads) else null;
    var n: usize = 0;
    for ([_]?LooseFrame{ scar, eyes }) |worn| {
        var drawn = posed.loose(.wolves, worn orelse continue, feet, @floatFromInt(stood.high));
        if (way == .left) drawn = posed.mirrored(drawn, feet[0]);
        drawn.x += stood.dx;
        out[n] = if (worn == eyes) cell.unlit(drawn) else drawn;
        n += 1;
    }
    return n;
}

const rings = [_]LooseFrame{ .ring1, .ring2, .ring3, .ring4, .ring5 };
const ring_ticks = 2;
const muzzle_out = 12;
const muzzle_high = 27;

/// the rings off his muzzle as he calls
pub fn add(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    if (!entity_mob_wolves.does(mobs, i, .calls)) return;
    const gone = entity_mob_wolves.call_ticks - mobs.timer[i];
    const feet = posed.feet_at(mobs, i);
    const out: f32 = switch (posed.drawn_way(mobs, i)) {
        .right => muzzle_out,
        .left => -muzzle_out,
        .down, .up => 0,
    };
    const ring = rings[gone / ring_ticks % rings.len];
    const drawn = posed.loose(.wolves, ring, .{ feet[0] + out, feet[1] }, muzzle_high);
    sorted.add_keyed(cell.unlit(drawn), feet[1] + key_bias.lit);
}

test "the scar lies on the leader alone, the eyes on all who live" {
    const t = std.testing;
    const Game = @import("../../Game.zig");
    var game = Game.init_plain();
    const home = [2]i32{ 640, 480 };
    game.mobs = .init(&.{ home, home }, &.{ .wolves, .wolves });
    const seen: MobSeen = .{
        .mobs = &game.mobs,
        .statuses = &game.statuses,
        .tick = 0,
        .player = &game.player,
        .grip = null,
    };
    var out: [posed.most_skins]layout.Sprite = undefined;
    for ([_]@TypeOf(game.mobs.state[0]){ .chase, .windup, .recover, .down }) |state| {
        for (0..2) |i| game.mobs.state[i] = state;
        const seeing = @intFromBool(state != .down);
        try t.expectEqual(1 + @as(usize, seeing), skins(seen, 0, &out));
        try t.expectEqual(seeing, skins(seen, 1, &out));
    }
    try t.expectEqual(null, scar_of(.roll, .right));
}
