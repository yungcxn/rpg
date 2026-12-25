//! the gunslinger's poses by what he does, the lit pipes in his coat, his shots, what he leaves

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const trig = @import("engine:trig.zig");
const timing = @import("../timing.zig");
const key_bias = @import("../key_bias.zig");
const Loose = @import("../../entity/Loose.zig");
const Mobs = @import("../../entity/Mobs.zig");
const entity_mob_gunslinger = @import("../../entity/mob/gunslinger.zig");
const fight_mob_gunslinger = @import("../../system/fight/mob/gunslinger.zig");
const posed = @import("posed.zig");
const pipes = @import("gunslinger/pipes.zig");
const MobSeen = @import("Seen.zig");

const Pose = posed.PoseOf(.gunslinger);
const LooseFrame = posed.LooseOf(.gunslinger);
const Stance = posed.Stance(.gunslinger);
const End = fight_mob_gunslinger.End;

pub const eye = [3]f32{ 16, 30, 26 };
/// the poses his bars stand over
pub const on_feet = [_]Pose{ .walk1, .walk2 };

const step_ticks = 9;
const kick_ticks = 6;
const kicks_long = 10;
// his arm shakes this long before the first of a pair
const steadies_ticks = 8;

pub fn stance(seen: MobSeen, i: usize) Stance {
    const mobs = seen.mobs;
    const shiver: f32 = @floatFromInt(seen.tick / timing.shiver_ticks % 2);
    const steps = mobs.walked[i] and seen.tick / step_ticks % 2 == 1;
    const walks: Pose = if (steps) .walk2 else .walk1;
    const attack = mobs.strike(i);
    return switch (mobs.state[i]) {
        .patrol, .alert, .chase => .{ .pose = walks },
        .windup => .{ .pose = .aim1, .dx = if (mobs.timer[i] < steadies_ticks) shiver else 0 },
        .lunge => .{ .pose = .aim1 },
        .gap => .{ .pose = if (attack.gap - mobs.timer[i] < kick_ticks) .kick1 else .aim2 },
        .again => .{ .pose = .aim2 },
        .recover => .{ .pose = if (attack.recover -| mobs.timer[i] < kicks_long)
            .kick2
        else
            .walk1 },
        .open, .stagger => .{ .pose = .hit, .dx = shiver },
        .own => moves(seen, i, walks, shiver),
        .down => ending(End.gone(mobs.timer[i]), shiver),
        .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
}

const reel_high = [_]u8{ 2, 3, 3, 2, 1 };

fn moves(seen: MobSeen, i: usize, walks: Pose, shiver: f32) Stance {
    const mobs = seen.mobs;
    const left = mobs.timer[i];
    return switch (entity_mob_gunslinger.phase_of(mobs, i)) {
        .stalks, .fired, .paces => .{ .pose = walks },
        .dry => dry: {
            const gone = entity_mob_gunslinger.dry_ticks - left;
            const second = mobs.own.of(i).clock == 1;
            if (flashes(mobs, i)) break :dry .{ .pose = if (second) .aim2 else .aim1 };
            if (gone < entity_mob_gunslinger.kick_ticks)
                break :dry .{ .pose = if (second) .kick2 else .kick1 };
            break :dry .{ .pose = if (left > entity_mob_gunslinger.dry_ticks / 3)
                .aim1
            else
                .aim2, .dx = shiver };
        },
        .loads => .{ .pose = .open },
        .jolted => .{ .pose = .hit, .dx = shiver },
        .reels => reels: {
            const gone = entity_mob_gunslinger.reel_ticks -| left;
            break :reels .{
                .pose = if (left > entity_mob_gunslinger.reel_ticks / 3) .hit else .walk1,
                .high = if (gone < reel_high.len) reel_high[gone] else 0,
            };
        },
    };
}

const jumps = [End.off.len]Pose{ .hit, .open, .hit, .kick1, .hit };
const jump_ticks = 4;
const coat_high = 13;
const coat_up = 13;

fn ending(gone: u16, shiver: f32) Stance {
    if (gone >= End.falls) return .{ .pose = .walk1, .loose = .heap };
    if (gone >= End.bursts) {
        const up: i32 = @as(i32, gone) - End.bursts;
        const down = @max(0, up - coat_up);
        const high = if (up < coat_up) up else @max(0, coat_high - @divTrunc(down * down, 8));
        return .{ .pose = .walk1, .loose = .coat, .high = @intCast(high) };
    }
    const shot = End.last(gone) orelse return .{ .pose = .hit };
    if (shot.which == End.off.len - 1 and shot.ago > jump_ticks) return .{ .pose = .walk1 };
    if (shot.ago < jump_ticks) return .{ .pose = jumps[shot.which], .high = 2 };
    return .{ .pose = if (shot.which % 2 == 0) .open else .aim2, .dx = shiver };
}

/// the pipes still lit, over the dark ones he is drawn with
pub fn skins(seen: MobSeen, i: usize, out: *[posed.most_skins]layout.Sprite) usize {
    const mobs = seen.mobs;
    const stood = stance(seen, i);
    if (stood.loose != null) return 0;
    const way = posed.drawn_way(mobs, i);
    const feet = posed.feet_at(mobs, i);
    var n: usize = 0;
    for (0..pipes.rows) |row| {
        const lit = lit_of(seen, i, row) orelse continue;
        const has = pipes.of(posed.facing_of(way), stood.pose, row, lit);
        const x = feet[0] + @as(f32, @floatFromInt(has.off[0]));
        const high: f32 = @floatFromInt(@as(i32, stood.high) - has.off[1]);
        var drawn = posed.loose(.gunslinger, has.frame, .{ x, feet[1] }, high);
        if (way == .left) drawn = posed.mirrored(drawn, feet[0]);
        drawn.x += stood.dx;
        out[n] = cell.unlit(drawn);
        n += 1;
    }
    return n;
}

const flicker_ticks = 5;

fn lit_of(seen: MobSeen, i: usize, row: usize) ?pipes.Lit {
    const first = burns(seen, i, 2 * row);
    const second = burns(seen, i, 2 * row + 1);
    if (first and second) return .both;
    if (first) return .first;
    return if (second) .second else null;
}

fn burns(seen: MobSeen, i: usize, which: usize) bool {
    const mobs = seen.mobs;
    if (!mobs.alive(i)) {
        const shot = End.last(End.gone(mobs.timer[i])) orelse return true;
        return which > shot.which;
    }
    // once his coat is past mending they stutter
    if (mobs.shield[i].hot() and (seen.tick / flicker_ticks + which) % 7 == 0) return false;
    return entity_mob_gunslinger.is_lit(mobs, i, which);
}

const flash_ticks = 4;

// fire stands before the gun he shot with
fn flashes(mobs: *const Mobs, i: usize) bool {
    if (mobs.lunging(i)) return true;
    const since = entity_mob_gunslinger.dry_ticks -| mobs.timer[i];
    return entity_mob_gunslinger.does(mobs, i, .dry) and since < flash_ticks;
}

const flash_turns = 12;

/// the flash of the gun he shot with
pub fn add(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    if (!flashes(mobs, i)) return;
    const mouth = fight_mob_gunslinger.mouth_of(
        posed.drawn_way(mobs, i),
        entity_mob_gunslinger.gun_of(mobs, i),
    );
    const feet = posed.feet_at(mobs, i);
    const at = [2]f32{ feet[0] + @as(f32, @floatFromInt(mouth[0])), feet[1] };
    const turn = (@as(usize, fight_mob_gunslinger.turn_of(mobs.face[i])) + 1) / 2 % flash_turns;
    const drawn = turned(.flash1, turn, flash_turns, at, @floatFromInt(mouth[1]));
    sorted.add_keyed(cell.unlit(drawn), at[1] + 2 * key_bias.lit);
}

// one of a row of frames drawn from straight up over right to straight down, else mirrored
fn turned(
    comptime first: LooseFrame,
    turn: usize,
    comptime around: usize,
    at: [2]f32,
    high: f32,
) layout.Sprite {
    const quarter = around / 4;
    const from_up = (turn + quarter) % around;
    const mirrors = from_up > around / 2;
    const which = if (mirrors) around - from_up else from_up;
    const frame = std.enums.values(LooseFrame)[@backingInt(first) + which];
    const drawn = posed.loose(.gunslinger, frame, at, high);
    return if (mirrors) posed.mirrored(drawn, at[0]) else drawn;
}

const flash_color = 0xffc060;
const flash_radius = 46;
const pipe_color = 0xa8c8ff;
const pipe_radius = 14;
const shot_radius = 13;
const light_high = 22;

/// a shot lights the ground by night, else his pipes do, less and less
pub fn light(seen: MobSeen, i: usize) ?layout.Light {
    const mobs = seen.mobs;
    const feet = posed.feet_at(mobs, i);
    const dying = !mobs.alive(i);
    if (dying and mobs.timer[i] == 0) return null;
    const goes_off = dying and if (End.last(End.gone(mobs.timer[i]))) |shot|
        shot.ago < flash_ticks
    else
        false;
    const flash = goes_off or flashes(mobs, i);
    const lit: f32 = if (dying) 0 else @floatFromInt(entity_mob_gunslinger.lit(mobs, i));
    if (!flash and lit == 0) return null;
    return .{
        .x = feet[0],
        .y = feet[1],
        .radius = if (flash) flash_radius else pipe_radius + lit,
        .color = if (flash) flash_color else pipe_color,
        .height = light_high,
    };
}

/// a flying shot's own light
pub fn light_of(kind: Loose.Gunslinger, at: [2]f32) ?layout.Light {
    return switch (kind) {
        .slug, .slug_sent => .{
            .x = at[0],
            .y = at[1],
            .radius = shot_radius,
            .color = flash_color,
            .height = 10,
        },
        .hat, .eye, .iron => null,
    };
}

const sway_px = 15;
const sway_turn = 0.22;
const sway_until = 44;
const aslant_past = 0.45;
const blinks_from = 38;
const out_from = 52;

/// one of his things, `at` the px of ground it is over
pub fn add_loose(
    sorted: *Sorted,
    things: *const Loose,
    k: usize,
    kind: Loose.Gunslinger,
    at: [2]f32,
) void {
    const age = things.age[k];
    const high = fight_mob_gunslinger.high_of(things, k, kind);
    const drawn = switch (kind) {
        .slug, .slug_sent => cell.unlit(turned(
            .shot1,
            fight_mob_gunslinger.shot_of(things, k).turn,
            fight_mob_gunslinger.turns,
            at,
            high,
        )),
        .hat => return add_hat(sorted, age, at, high),
        .eye => eye: {
            const dead = age >= out_from or age >= blinks_from and age / 4 % 3 == 0;
            break :eye posed.loose(.gunslinger, if (dead) .eye_out else .eye, at, high);
        },
        .iron => posed.loose(.gunslinger, .gun, at, high),
    };
    sorted.add_keyed(drawn, at[1] + key_bias.lit);
}

// down like a leaf, onto the heap
fn add_hat(sorted: *Sorted, age: u16, at: [2]f32, high: f32) void {
    const left: f32 = @floatFromInt(sway_until -| age);
    const swing: f32 = @floatCast(trig.sin(@as(f64, @floatFromInt(age)) * sway_turn));
    const slack = left / sway_until;
    const x = at[0] + sway_px * swing * slack;
    const tilts = @abs(swing) > aslant_past and age < sway_until;
    const frame: LooseFrame = if (tilts) .hat_aslant else .hat;
    const drawn = posed.loose(.gunslinger, frame, .{ x, at[1] }, high);
    const shown = if (tilts and swing < 0) posed.mirrored(drawn, x) else drawn;
    sorted.add_keyed(shown, at[1] + 2 * key_bias.lit);
}
