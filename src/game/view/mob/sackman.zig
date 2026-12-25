//! the sack man's poses by what he does, his blade's sweep, the furrow, his parts and their ghosts

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const palette = @import("palette");
const particle_kind = @import("../../fx/particle/kind.zig");
const game_fx_particle = @import("../../fx/particle.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const trig = @import("engine:trig.zig");
const timing = @import("../timing.zig");
const key_bias = @import("../key_bias.zig");
const Loose = @import("../../entity/Loose.zig");
const Mobs = @import("../../entity/Mobs.zig");
const entity_mob_sackman = @import("../../entity/mob/sackman.zig");
const fight_mob_sackman = @import("../../system/fight/mob/sackman.zig");
const posed = @import("posed.zig");
const MobSeen = @import("Seen.zig");

const Pose = posed.PoseOf(.sackman);
const LooseFrame = posed.LooseOf(.sackman);
const Stance = posed.Stance(.sackman);
const End = fight_mob_sackman.End;

pub const eye = [3]f32{ 16, 30, 38 };
/// the poses his bars stand over
pub const on_feet = [_]Pose{ .walk1, .walk2 };

const step_ticks = 16;
const run_ticks = 8;
const sways_px = 5;
const sway_rate = 0.1;

pub fn stance(seen: MobSeen, i: usize) Stance {
    const mobs = seen.mobs;
    const steps = mobs.walked[i] and seen.tick / step_ticks % 2 == 1;
    const shiver: f32 = @floatFromInt(seen.tick / timing.shiver_ticks % 2);
    const spins = mobs.pick[i] == 0;
    const phase = entity_mob_sackman.phase_of(mobs, i);
    return switch (mobs.state[i]) {
        .patrol, .alert, .chase => .{ .pose = if (steps) .walk2 else .walk1 },
        // the cleaver up for the spin; low behind him before he runs
        .windup => .{ .pose = if (spins) .wind else .run1, .dx = shiver },
        .lunge => if (phase == .spins) spinning(mobs, i) else .{
            .pose = if (seen.tick / run_ticks % 2 == 0) .run1 else .run2,
            .high = if (seen.tick % run_ticks >= run_ticks / 2) 1 else 0,
        },
        .recover => if (phase == .reels)
            .{ .pose = .walk1, .loose = .reel, .dx = sway(mobs.timer[i]) }
        else
            .{ .pose = .walk1 },
        .open, .stagger => .{ .pose = .walk1, .loose = .reel },
        .own => hanging(mobs, i, shiver),
        .down => ending(End.gone(mobs, i)),
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
}

fn sway(timer: u16) f32 {
    return @floatCast(@round(sways_px * trig.sin(@as(f32, @floatFromInt(timer)) * sway_rate)));
}

fn spinning(mobs: *const Mobs, i: usize) Stance {
    const high: u8 = @intFromBool(entity_mob_sackman.spun(mobs, i) % 8 >= 4);
    const face = mobs.face[i];
    const between = face[0] != 0 and face[1] != 0;
    const quarter: LooseFrame = if (face[1] > 0) .spin_dr else .spin_ur;
    return .{ .pose = .spin, .loose = if (between) quarter else null, .high = high };
}

// he throws himself back from it, a jerk each pull; free of it he is on his feet
fn hanging(mobs: *const Mobs, i: usize, shiver: f32) Stance {
    if (mobs.timer[i] < entity_mob_sackman.free_ticks) return .{ .pose = .walk1 };
    return .{ .pose = .stuck, .dx = shiver };
}

fn ending(gone: u16) Stance {
    const left: LooseFrame = switch (gone) {
        0...End.purple - 1 => .reel,
        End.purple...End.arms - 1 => .rest1,
        End.arms...End.head - 1 => .rest2,
        End.head...End.belly - 1 => .rest3,
        else => .rest4,
    };
    const shiver: f32 = @floatFromInt(gone / timing.shiver_ticks % 2);
    const goes: f32 = @floatFromInt(fight_mob_sackman.legs_gone(gone));
    return .{
        .pose = .walk1,
        .loose = left,
        .dx = if (gone < End.belly) shiver else goes,
        .high = if (gone > End.belly and gone / 4 % 2 == 1) 1 else 0,
    };
}

/// the sweep's dots, or the flies round his head
pub const max_sprites = blk: {
    var most: usize = 0;
    for (rims) |rim| most += rim.dots;
    break :blk @max(most, flies);
};

// the sweep: rows of dots from the blade's tip in, each shorter than the one outside it
const Rim = struct { in: f32, dots: u8, color: palette.Color, shape: particle_kind.Shape };
const rims = [_]Rim{
    .{ .in = 0, .dots = 34, .color = .snow, .shape = .blob },
    .{ .in = 2.5, .dots = 24, .color = .snow, .shape = .blob },
    .{ .in = 5, .dots = 17, .color = .sky, .shape = .blob },
    .{ .in = 7.5, .dots = 9, .color = .blue, .shape = .blob },
};
const tip = 35;
const squash = 0.72;
const dot_gap = 0.072;
// px over the ground the blade goes round
const blade_high = 19;
// ticks a sweep takes to its whole length
const sweep_grows = 10;

pub fn add(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    switch (entity_mob_sackman.phase_of(mobs, i)) {
        .spins => if (mobs.state[i] == .lunge) add_sweep(sorted, mobs, i),
        .reels => add_flies(sorted, seen, i),
        .stalks => if (mobs.state[i] == .open or mobs.state[i] == .stagger)
            add_flies(sorted, seen, i),
        .runs, .stuck => {},
    }
}

fn add_sweep(sorted: *Sorted, mobs: *const Mobs, i: usize) void {
    const feet = posed.feet_at(mobs, i);
    const gone = entity_mob_sackman.spun(mobs, i);
    const from = entity_mob_sackman.eighth_of(mobs.aim[i]);
    const angle = entity_mob_sackman.turned_by(from, gone);
    const grown = @min(1, @as(f32, @floatFromInt(gone)) / sweep_grows);
    for (rims) |rim| {
        const dot = game_fx_particle.shape_cell(rim.shape, rim.color, true);
        const shown: usize = @intFromFloat(grown * @as(f32, @floatFromInt(rim.dots)));
        for (0..shown) |back| {
            const way = angle - dot_gap * @as(f32, @floatFromInt(back));
            const out: f32 = tip - rim.in;
            const x: f32 = @floatCast(feet[0] + trig.cos(way) * out);
            const ground: f32 = @floatCast(trig.sin(way) * out * squash);
            add_dot(sorted, dot, .{ x, feet[1] + ground - blade_high }, feet[1] + ground);
        }
    }
}

fn add_dot(sorted: *Sorted, dot: u32, at: [2]f32, key: f32) void {
    const origin = game_fx_particle.origin;
    const x = @round(at[0]) - origin[0];
    const drawn = cell.sprite(x, @round(at[1]) - origin[1], dot, 1, 1);
    sorted.add_keyed(cell.unlit(cell.flat(drawn)), key);
}

// they live in the sack; shaken awake they go round his head
const flies = 7;
const fly_round = 15;
const fly_high = 37;

fn add_flies(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const feet = posed.feet_at(seen.mobs, i);
    const tick: f32 = @floatFromInt(seen.tick);
    for (0..flies) |fly| {
        const of: f32 = @floatFromInt(fly);
        const angle = tick * 0.17 + of * std.math.tau / flies;
        const bob: f32 = @floatCast(trig.sin(tick * 0.31 + of) * 2);
        const beats = (seen.tick / 2 + fly) % 2 == 0;
        const dot = game_fx_particle.shape_cell(if (beats) .wide else .dot, .ink, false);
        const deep: f32 = @floatCast(trig.sin(angle) * 5);
        const x: f32 = @floatCast(feet[0] + trig.cos(angle) * fly_round);
        const bias = if (deep > 0) key_bias.sword_front else key_bias.sword_behind;
        add_dot(sorted, dot, .{ x, feet[1] - fly_high + deep + bob }, feet[1] + bias);
    }
}

const blinks_from = 60;
const limb_life = Loose.life.get(.limb);
const furrow_life = Loose.life.get(.furrow);

/// one of his things, `at` the px of ground it is over
pub fn add_loose(
    sorted: *Sorted,
    things: *const Loose,
    k: usize,
    kind: Loose.Sackman,
    at: [2]f32,
) void {
    const age = things.age[k];
    switch (kind) {
        .furrow => {
            const left = furrow_life - age;
            if (left < blinks_from and left / 4 % 2 == 0) return;
            const look: fight_mob_sackman.Furrow = @fromBackingInt(things.look[k]);
            const drawn = posed.loose(.sackman, switch (look) {
                .across => .furrow,
                .falling, .rising => .furrow_d,
                .down => .furrow_v,
            }, at, 0);
            const shown = if (look == .rising) posed.mirrored(drawn, at[0]) else drawn;
            sorted.add_ground(cell.flat(shown));
        },
        .limb => add_limb(sorted, age, things.look[k], at),
        .soul => add_soul(sorted, age, @fromBackingInt(things.look[k]), at),
    }
}

const Shown = struct { flies: LooseFrame, lies: LooseFrame, from: f32, arc: f32 };
const limbs = std.EnumArray(fight_mob_sackman.Limb, Shown).init(.{
    .purple = .{ .flies = .purple, .lies = .purple_lies, .from = 21, .arc = 9 },
    .green = .{ .flies = .green, .lies = .green_lies, .from = 17, .arc = 6 },
    .red = .{ .flies = .red, .lies = .red_lies, .from = 1, .arc = 14 },
    .head = .{ .flies = .head, .lies = .head_lies, .from = 26, .arc = 18 },
    .belly = .{ .flies = .belly, .lies = .belly, .from = 9, .arc = 3 },
    .legs = .{ .flies = .legs, .lies = .legs_lies, .from = 0, .arc = 0 },
});

fn add_limb(sorted: *Sorted, age: u16, look: u8, at: [2]f32) void {
    const left = limb_life - age;
    if (left < blinks_from and left / 4 % 2 == 0) return;
    const shown = limbs.get(@fromBackingInt(look / 2));
    const flight = fight_mob_sackman.limb_flight;
    const share = @min(1, @as(f32, @floatFromInt(age)) / flight);
    const high = shown.from * (1 - share * share) + shown.arc * 4 * share * (1 - share);
    const turned = share == 1 or age / 7 % 2 == 1;
    const drawn = posed.loose(.sackman, if (turned) shown.lies else shown.flies, at, high);
    sorted.add_keyed(if (look % 2 == 1) posed.mirrored(drawn, at[0]) else drawn, at[1]);
}

// up out of the heap, a look back, then home
const comes_up = 18;
const stays = 44;
const soul_lift = 0.028;
const thins_from = 26;

fn add_soul(sorted: *Sorted, age: u16, soul: fight_mob_sackman.Soul, at: [2]f32) void {
    const waits = fight_mob_sackman.soul_after * @as(u16, @backingInt(soul));
    if (age < waits) return;
    const here = age - waits;
    const goes: f32 = @floatFromInt(here -| stays);
    const lift = goes * goes * soul_lift;
    // gone every other tick, then two of three: it thins out
    if (goes > thins_from and here % 2 == 0) return;
    if (goes > 2 * thins_from) return;
    const frame: LooseFrame = switch (soul) {
        .big => .big,
        .dog => .dog,
        .braid => .braid,
        .thin => .thin,
    };
    const x: f32 = @floatCast(at[0] + @round(3 * trig.sin(goes * 0.06)));
    const drawn = posed.loose(.sackman, frame, .{ x, at[1] }, lift);
    const looks_back = soul == .dog and here < stays;
    const shown = if (looks_back) posed.mirrored(drawn, x) else drawn;
    const tall = @as(u32, @as(layout.Size, @bitCast(shown.size)).h) * layout.tile_px;
    const still = tall - tall * @min(here, comes_up) / comes_up;
    if (still == tall) return;
    sorted.add_keyed(cell.unlit(posed.sunk(shown, @intCast(still))), at[1] + key_bias.lit);
}
