//! the gargoyle's poses by what he does, the statues he sits in whole and hollow, what is left

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const cull = @import("engine:cull.zig");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const timing = @import("../timing.zig");
const key_bias = @import("../key_bias.zig");
const Loose = @import("../../entity/Loose.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Progress = @import("../../entity/Progress.zig");
const entity_mob_gargoyle = @import("../../entity/mob/gargoyle.zig");
const fight_mob_gargoyle = @import("../../system/fight/mob/gargoyle.zig");
const statue = @import("../../system/fight/statue.zig");
const posed = @import("posed.zig");
const MobSeen = @import("Seen.zig");

const Pose = posed.PoseOf(.gargoyle);
const LooseFrame = posed.LooseOf(.gargoyle);
const Stance = posed.Stance(.gargoyle);
const End = fight_mob_gargoyle.End;
const levels = entity_mob_gargoyle.levels;

pub const eye = [3]f32{ 16, 30, 24 };
/// the poses his bars stand over
pub const on_feet = [_]Pose{ .walk1_1, .walk2_1, .walk1_3 };

const step_ticks = 14;
const run_ticks = 6;
// his claw stays down so long
const holds_ticks = 12;

const Act = enum { walk1, walk2, wind, hit, dust1, dust2, dust3, dust4 };

// a level's frames, by what he does
const bodies = blk: {
    @setEvalBranchQuota(100_000);
    var out: [levels]std.EnumArray(Act, Pose) = undefined;
    for (&out, 1..) |*level, k| for (std.enums.values(Act)) |does| {
        level.set(does, @field(Pose, std.fmt.comptimePrint("{t}_{d}", .{ does, k })));
    };
    break :blk out;
};

pub fn stance(seen: MobSeen, i: usize) Stance {
    const mobs = seen.mobs;
    const body = &bodies[entity_mob_gargoyle.level_of(mobs, i) - 1];
    const steps = mobs.walked[i] and seen.tick / step_ticks % 2 == 1;
    const shiver: f32 = @floatFromInt(seen.tick / timing.shiver_ticks % 2);
    return switch (mobs.state[i]) {
        .patrol, .alert, .chase => .{ .pose = body.get(if (steps) .walk2 else .walk1) },
        .windup => .{ .pose = body.get(.wind), .dx = shiver },
        .lunge => .{ .pose = body.get(.hit) },
        .recover => .{ .pose = recovers: {
            const holds = mobs.timer[i] + holds_ticks > mobs.strike(i).recover;
            break :recovers body.get(if (holds) .hit else .walk1);
        } },
        .open, .stagger => .{ .pose = body.get(.walk1), .dx = shiver },
        .own => own_stance(seen, i, body),
        .down => ending(End.gone(mobs.timer[i]), entity_mob_gargoyle.level_of(mobs, i), shiver),
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
}

fn own_stance(seen: MobSeen, i: usize, body: *const std.EnumArray(Act, Pose)) Stance {
    const timer = seen.mobs.timer[i];
    return switch (entity_mob_gargoyle.phase_of(seen.mobs, i)) {
        // the statue is drawn for him
        .stone, .wakes => .{ .pose = body.get(.walk1), .gone = true },
        .slips => .{
            .pose = body.get(.walk2),
            .high = hop(timer, entity_mob_gargoyle.slips_ticks, 5),
        },
        .enters => .{
            .pose = body.get(.walk2),
            .high = hop(timer, entity_mob_gargoyle.enters_ticks, 4),
        },
        .homes => .{
            .pose = body.get(if (seen.tick / run_ticks % 2 == 0) .walk1 else .walk2),
            .high = if (seen.tick % run_ticks >= run_ticks / 2) 1 else 0,
        },
        .fails, .stalks => .{ .pose = body.get(.walk1) },
    };
}

fn hop(timer: u16, ticks: u16, high: f32) u8 {
    const share = @as(f32, @floatFromInt(timer)) / @as(f32, @floatFromInt(ticks));
    return @intFromFloat(@round(4 * high * share * (1 - share)));
}

const climbs = blk: {
    var out: [levels][2]LooseFrame = undefined;
    for (&out, 1..) |*level, k| for (level, 1..) |*one, high| {
        one.* = @field(LooseFrame, std.fmt.comptimePrint("climb{d}_{d}", .{ high, k }));
    };
    break :blk out;
};

// px his eyes are off the statue's in a pose: as he steps, as his claw is down from the side and
// from the front
const stepped = [2]f32{ 0, 1 };
const reached = [2][2]f32{ .{ 4, 2 }, .{ 0, 3 } };

/// what is over him: his eyes, lit, and the chalk that will not hold
pub fn skins(seen: MobSeen, i: usize, out: *[posed.most_skins]layout.Sprite) usize {
    const n = chalk(seen, i, out);
    out[n] = eyes_of(seen, i) orelse return n;
    return n + 1;
}

fn eyes_of(seen: MobSeen, i: usize) ?layout.Sprite {
    const mobs = seen.mobs;
    const way = posed.drawn_way(mobs, i);
    if (!mobs.alive(i) or way == .up) return null;
    const shown = stance(seen, i);
    const level = entity_mob_gargoyle.level_of(mobs, i);
    const body = &bodies[level - 1];
    const side = way != .down;
    const raised = shown.pose == body.get(.wind);
    var off: [2]f32 = .{ 0, 0 };
    if (shown.pose == body.get(.walk2)) off = stepped;
    if (shown.pose == body.get(.hit)) off = reached[@intFromBool(!side)];
    const eyes = frames[level - 1][@intFromBool(raised)][@intFromBool(side)].eyes;
    const feet = posed.feet_at(mobs, i);
    const left = way == .left;
    const x = feet[0] + shown.dx + if (left) -off[0] else off[0];
    const drawn = posed.loose(.gargoyle, eyes, .{ x, feet[1] + off[1] }, @floatFromInt(shown.high));
    return cell.unlit(if (left) posed.mirrored(drawn, x) else drawn);
}

// to his knees, to his hips, off
fn chalk(seen: MobSeen, i: usize, out: *[posed.most_skins]layout.Sprite) usize {
    const mobs = seen.mobs;
    const fails = mobs.state[i] == .own and entity_mob_gargoyle.phase_of(mobs, i) == .fails;
    if (!fails) return 0;
    const tried = fight_mob_gargoyle.try_ticks - 1 - mobs.timer[i] % fight_mob_gargoyle.try_ticks;
    if (tried < 4) return 0;
    const level = entity_mob_gargoyle.level_of(mobs, i);
    const frame = climbs[level - 1][@intFromBool(tried >= 12)];
    const feet = posed.feet_at(mobs, i);
    const drawn = posed.loose(.gargoyle, frame, feet, 0);
    out[0] = if (mobs.face[i][0] < 0) posed.mirrored(drawn, feet[0]) else drawn;
    return 1;
}

fn ending(gone: u16, level: u8, shiver: f32) Stance {
    const body = &bodies[level - 1];
    if (gone < 8) return .{ .pose = body.get(.wind), .dx = shiver };
    const stone = frames[level - 1][1][1].whole;
    const down = (gone -| End.set) / End.dust_ticks;
    if (down == 0) return .{ .pose = body.get(.wind), .loose = stone };
    const dusts = [End.dusts - 1]Act{ .dust1, .dust2, .dust3, .dust4 };
    if (down > dusts.len) return .{ .pose = body.get(.dust4), .gone = true };
    return .{ .pose = body.get(dusts[down - 1]) };
}

const smear_ticks = 5;

/// what his claws leave in the air
pub fn add(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    if (mobs.state[i] != .lunge) return;
    if (mobs.strike(i).active - mobs.timer[i] >= smear_ticks) return;
    const feet = posed.feet_at(mobs, i);
    const way = posed.drawn_way(mobs, i);
    const drawn = posed.loose(.gargoyle, switch (way) {
        .right, .left => .claws_r,
        .down => .claws_d,
        .up => .claws_u,
    }, feet, 0);
    const shown = if (way == .left) posed.mirrored(drawn, feet[0]) else drawn;
    const bias = if (way == .up) key_bias.sword_behind else key_bias.lit;
    sorted.add_keyed(cell.unlit(shown), feet[1] + bias);
}

// `hole`: what a statue nobody sits in has in its chest
const Frames = struct { whole: LooseFrame, hole: LooseFrame, eyes: LooseFrame };
// by level, claw down or up, seen from the front or the side
const frames = blk: {
    @setEvalBranchQuota(100_000);
    var out: [levels][2][2]Frames = undefined;
    for (&out, 1..) |*level, k| for (level, .{ "low", "up" }) |*stand, name| {
        for (stand, .{ "d", "r" }) |*one, way| {
            const tail = std.fmt.comptimePrint("_{s}_{s}_{d}", .{ name, way, k });
            one.* = .{
                .whole = @field(LooseFrame, "whole" ++ tail),
                .hole = @field(LooseFrame, "hole" ++ tail),
                .eyes = @field(LooseFrame, "eyes" ++ tail),
            };
        }
    };
    break :blk out;
};
const rubbles = [_]LooseFrame{ .rubble1, .rubble2 };

/// a statue and the eyes in it
pub const max_sprites = 2 * statue.statues.len;

pub fn add_statues(
    sorted: *Sorted,
    mobs: *const Mobs,
    progress: *const Progress,
    tick: u32,
    cam: [2]f32,
    view: [2]f32,
) void {
    for (statue.statues) |k| {
        const at = fixed.px_float(statue.feet_of(k));
        if (!cull.near(at[0], at[1], layout.cast_reach[1], cam, view)) continue;
        const i = statue.owner_of(mobs, k) orelse continue;
        add_statue(sorted, mobs, i, k, progress.gone.isSet(k), tick, at);
    }
}

fn add_statue(
    sorted: *Sorted,
    mobs: *const Mobs,
    i: usize,
    k: usize,
    broken: bool,
    tick: u32,
    at: [2]f32,
) void {
    const look = statue.look_of(k);
    if (broken) {
        const rubble = posed.loose(.gargoyle, rubbles[k % rubbles.len], at, 0);
        return sorted.add_ground(cell.flat(rubble));
    }
    const has_him = statue.has_him(mobs, i, k);
    const wakes = has_him and entity_mob_gargoyle.phase_of(mobs, i) == .wakes;
    const level = entity_mob_gargoyle.level_of(mobs, i);
    const shown = &frames[level - 1][@intFromBool(look.raised)][@intFromBool(look.way != .down)];
    const x = at[0] + @as(f32, if (wakes and tick / 2 % 2 == 0) 1 else 0);
    const left = look.way == .left;
    add_part(sorted, shown.whole, .{ x, at[1] }, left, at[1]);
    const over = at[1] + key_bias.lit;
    if (!has_him) return add_part(sorted, shown.hole, .{ x, at[1] }, left, over);
    if (!wakes and statue.looks_out(tick, k) == null) return;
    const eyes = cell.unlit(posed.loose(.gargoyle, shown.eyes, .{ x, at[1] }, 0));
    sorted.add_keyed(if (left) posed.mirrored(eyes, x) else eyes, over);
}

fn add_part(sorted: *Sorted, frame: LooseFrame, at: [2]f32, left: bool, key: f32) void {
    const drawn = posed.loose(.gargoyle, frame, at, 0);
    sorted.add_keyed(if (left) posed.mirrored(drawn, at[0]) else drawn, key);
}

const pieces = [_]LooseFrame{
    .piece1, .piece2, .piece3, .piece4, .piece5, .piece6, .piece7,
};
const blinks_from = 90;
const piece_from = 12;
const piece_arc = 12;

/// a statue's piece, `at` the px of ground it is over
pub fn add_loose(
    sorted: *Sorted,
    things: *const Loose,
    k: usize,
    kind: Loose.Gargoyle,
    at: [2]f32,
) void {
    const age = things.age[k];
    const left = Loose.life.get(things.kind[k]) - age;
    switch (kind) {
        .husk_bit => {
            if (left < blinks_from and left / 4 % 2 == 0) return;
            const gone: f32 = @floatFromInt(age);
            const share = @min(1, gone / statue.piece_flight);
            const high = piece_from * (1 - share * share) + piece_arc * 4 * share * (1 - share);
            const drawn = posed.loose(.gargoyle, pieces[things.look[k] % pieces.len], at, high);
            const turned = share < 1 and age / 5 % 2 == 1;
            sorted.add_keyed(if (turned) posed.mirrored(drawn, at[0]) else drawn, at[1]);
        },
    }
}
