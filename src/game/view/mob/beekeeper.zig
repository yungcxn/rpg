//! the beekeeper's poses by what he does, the bees of his swarm each on its round, comb and honey

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const trig = @import("engine:trig.zig");
const fixed = @import("engine:fixed.zig");
const Sorted = @import("engine:Sorted.zig");
const timing = @import("../timing.zig");
const key_bias = @import("../key_bias.zig");
const Loose = @import("../../entity/Loose.zig");
const entity_mob_beekeeper = @import("../../entity/mob/beekeeper.zig");
const fight_mob_beekeeper = @import("../../system/fight/mob/beekeeper.zig");
const posed = @import("posed.zig");
const MobSeen = @import("Seen.zig");

const Pose = posed.PoseOf(.beekeeper);
const LooseFrame = posed.LooseOf(.beekeeper);
const Stance = posed.Stance(.beekeeper);
const End = fight_mob_beekeeper.End;

pub const eye = [3]f32{ 16, 30, 34 };
/// the poses his bars stand over
pub const on_feet = [_]Pose{ .walk1, .walk2 };

const step_ticks = 16;
// his hand stays out after them so long
const holds_ticks = 10;

pub fn stance(seen: MobSeen, i: usize) Stance {
    const mobs = seen.mobs;
    const steps = mobs.walked[i] and seen.tick / step_ticks % 2 == 1;
    const walks: Pose = if (steps) .walk2 else .walk1;
    const shiver: f32 = @floatFromInt(seen.tick / timing.shiver_ticks % 2);
    return switch (mobs.state[i]) {
        .patrol, .alert, .chase, .own => .{ .pose = walks },
        .windup => .{ .pose = .wind, .dx = shiver },
        .lunge => .{ .pose = .hit },
        .recover => .{ .pose = holds: {
            const held = mobs.timer[i] + holds_ticks > entity_mob_beekeeper.throw.recover;
            break :holds if (held) .hit else walks;
        } },
        .open, .stagger => .{ .pose = walks, .dx = shiver },
        .down => ending(End.gone(mobs.timer[i]), shiver),
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
}

const bounces = [_]u8{ 0, 1, 2, 2, 1, 1 };

fn ending(gone: u16, shiver: f32) Stance {
    if (gone >= End.lies) {
        const since = gone - End.lies;
        const high = if (since < bounces.len) bounces[since] else 0;
        return .{ .pose = .open, .loose = .lies, .high = high };
    }
    if (gone >= End.falls) return .{ .pose = .open, .loose = .falls2 };
    if (gone >= End.tips) return .{ .pose = .open, .loose = .falls1 };
    if (gone < End.feels) return .{ .pose = .open, .dx = shiver };
    // his hand goes up after them
    return .{ .pose = if (gone < End.stands) .openhit else .open };
}

const Eyes = std.EnumArray(Pose, [2]LooseFrame);

// by pose and way (right, down)
const eyes = Eyes.init(.{
    .walk1 = .{ .eyes_walk1_r, .eyes_walk1_d },
    .walk2 = .{ .eyes_walk2_r, .eyes_walk2_d },
    .wind = .{ .eyes_wind_r, .eyes_wind_d },
    .hit = .{ .eyes_hit_r, .eyes_hit_d },
    .open = .{ .eyes_open_r, .eyes_open_d },
    .openhit = .{ .eyes_hit_r, .eyes_hit_d },
});

/// by night the dots in his sockets
pub fn skins(seen: MobSeen, i: usize, out: *[posed.most_skins]layout.Sprite) usize {
    const mobs = seen.mobs;
    if (!mobs.quiet or !mobs.alive(i)) return 0;
    const stood = stance(seen, i);
    const way = posed.drawn_way(mobs, i);
    const lit = switch (way) {
        .right, .left => eyes.get(stood.pose)[0],
        .down => eyes.get(stood.pose)[1],
        .up => return 0,
    };
    const feet = posed.feet_at(mobs, i);
    var drawn = posed.loose(.beekeeper, lit, feet, 0);
    if (way == .left) drawn = posed.mirrored(drawn, feet[0]);
    drawn.x += stood.dx;
    out[0] = cell.unlit(drawn);
    return 1;
}

const bees = 40;
const swarms_most = 3;
/// the most sprites his swarms take of the sorted list
pub const max_sprites = bees * swarms_most;

// how a swarm holds together: its rounds' share of their width, px over the ground, up and down
const Flock = struct {
    spread: f64,
    high: f64,
    wave: f64,

    fn between(from: Flock, to: Flock, share: f64) Flock {
        return .{
            .spread = from.spread + (to.spread - from.spread) * share,
            .high = from.high + (to.high - from.high) * share,
            .wave = from.wave + (to.wave - from.wave) * share,
        };
    }
};

const seated: Flock = .{ .spread = 0.8, .high = 26, .wave = 13 };
const swollen: Flock = .{ .spread = 1.3, .high = 24, .wave = 15 };
const hunting: Flock = .{ .spread = 0.62, .high = 13, .wave = 8 };
const lost: Flock = .{ .spread = 1.05, .high = 15, .wave = 10 };
const homing: Flock = .{ .spread = 0.62, .high = 24, .wave = 9 };
const leaving: Flock = .{ .spread = 2.4, .high = 210, .wave = 16 };
const gathers_ticks = 14;

// one bee's round about the swarm's middle
const Bee = struct {
    x: f64,
    y: f64,
    high: f64,

    fn at(which: usize, tick: u32, flock: Flock, across: f64) Bee {
        const of: f64 = @floatFromInt(which);
        const pace = 0.085 + @as(f64, @floatFromInt(which % 3)) * 0.025;
        const way: f64 = if (which % 4 == 0) -1 else 1;
        const angle = @as(f64, @floatFromInt(tick)) * pace * way + of * 2.4;
        const round = 9 + @as(f64, @floatFromInt(which % 6)) * 2.5;
        return .{
            .x = trig.cos(angle) * round * flock.spread * 1.2,
            .y = trig.sin(angle) * across,
            .high = @max(2, flock.high + trig.sin(angle * 1.3 + of) * flock.wave),
        };
    }
};

const plain = [2]LooseFrame{ .bee1, .bee2 };
const Heading = enum { r, rd, d, ru, u };
// the streak behind a bee by the swarm's cracks, one to three, and its way
const streaks = blk: {
    var out: [3]std.EnumArray(Heading, [2]LooseFrame) = undefined;
    for (&out, 1..) |*level, k| for (std.enums.values(Heading)) |heading| {
        var pair: [2]LooseFrame = undefined;
        for (&pair, 1..) |*frame, wing| frame.* = @field(
            LooseFrame,
            std.fmt.comptimePrint("fast{d}_{t}{d}", .{ k, heading, wing }),
        );
        level.set(heading, pair);
    };
    break :blk out;
};

fn heading_of(step: @Vector(2, i32)) Heading {
    const across = @abs(step[0]);
    const down = @abs(step[1]);
    if (2 * down < across) return .r;
    if (2 * across < down) return if (step[1] > 0) .d else .u;
    return if (step[1] > 0) .rd else .ru;
}

fn add_bee(sorted: *Sorted, frame: LooseFrame, mirror: bool, at: [2]f32, bee: Bee, key: f32) void {
    const x = at[0] + @as(f32, @floatCast(bee.x));
    const y = at[1] + @as(f32, @floatCast(bee.y));
    const drawn = posed.loose(.beekeeper, frame, .{ x, y }, @floatCast(bee.high));
    sorted.add_keyed(cell.unlit(if (mirror) posed.mirrored(drawn, x) else drawn), key);
}

/// his swarm on him, half behind him; under him the honey once he lies
pub fn add(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    const feet = posed.feet_at(mobs, i);
    if (!mobs.alive(i)) return add_pool(sorted, seen, i, feet);
    if (entity_mob_beekeeper.bare(mobs, i)) return;
    const left: f64 = @floatFromInt(entity_mob_beekeeper.roused(mobs, i));
    const swells = if (left == 0) 0 else 1 - left / entity_mob_beekeeper.roused_ticks;
    const flock = seated.between(swollen, swells);
    for ([_]bool{ true, false }) |behind| for (0..bees) |which| {
        const bee: Bee = .at(which, seen.tick, flock, 1);
        if ((bee.y < 0) != behind) continue;
        const key = feet[1] + if (behind) key_bias.sword_behind else key_bias.lit;
        const wing = (seen.tick / 2 + which) % 2;
        const spot: Bee = .{ .x = bee.x, .y = 0, .high = bee.high };
        add_bee(sorted, plain[wing], which % 2 == 1, feet, spot, key);
    };
}

const pools = [_]LooseFrame{ .pool1, .pool2, .pool3 };
const pool_ticks = 9;
const pool_ahead = 18;

fn add_pool(sorted: *Sorted, seen: MobSeen, i: usize, feet: [2]f32) void {
    const gone = End.gone(seen.mobs.timer[i]);
    if (gone < End.lies) return;
    const grown = @min((gone - End.lies) / pool_ticks, pools.len - 1);
    const left = posed.drawn_way(seen.mobs, i) == .left;
    const x = feet[0] + @as(f32, if (left) -pool_ahead else pool_ahead);
    sorted.add_ground(cell.flat(posed.loose(.beekeeper, pools[grown], .{ x, feet[1] + 1 }, 0)));
}

const shades = [_]LooseFrame{ .shade1, .shade2 };
const waxes = [fight_mob_beekeeper.wax_looks]LooseFrame{
    .wax1, .wax2, .wax3, .wax4, .wax5, .wax6,
};
const blinks_from = 90;
const comb_from = 24;
const comb_arc = 9;

/// one of his things, `at` the px of ground it is over
pub fn add_loose(
    sorted: *Sorted,
    things: *const Loose,
    k: usize,
    kind: Loose.Beekeeper,
    at: [2]f32,
) void {
    const age = things.age[k];
    const flock = switch (kind) {
        .swarm => hunting,
        .swarm_lost => lost,
        .swarm_home => homing,
        .swarm_gone => return add_swarm(sorted, things, k, at, hunting.between(
            leaving,
            @as(f64, @floatFromInt(age)) / Loose.life.get(.swarm_gone),
        )),
        .comb => return add_lump(sorted, age, Loose.life.get(.comb), .lump, at),
        .wax => {
            return add_lump(sorted, age, Loose.life.get(.wax), waxes[things.look[k]], at);
        },
    };
    const before = switch (kind) {
        .swarm => seated,
        .swarm_lost => hunting,
        .swarm_home => lost,
        .swarm_gone, .comb, .wax => unreachable,
    };
    const share = @min(1, @as(f64, @floatFromInt(age)) / gathers_ticks);
    const shade = posed.loose(.beekeeper, shades[age / 4 % 2], at, 0);
    sorted.add_ground(cell.flat(shade));
    add_swarm(sorted, things, k, at, before.between(flock, share));
}

const deep = 4;
// its bees trail so many ticks behind its middle
const trails = 5;
const trail_ticks = 2.2;

fn add_swarm(
    sorted: *Sorted,
    things: *const Loose,
    k: usize,
    at: [2]f32,
    flock: Flock,
) void {
    const step = things.step[k];
    const level = if (things.kind[k] == .swarm) fight_mob_beekeeper.quick(things.look[k]) else 0;
    const frames = if (level == 0) plain else streaks[level - 1].get(heading_of(step));
    const goes = [2]f64{ fixed_px(step[0]), fixed_px(step[1]) };
    const age = things.age[k];
    for (0..bees) |which| {
        var bee: Bee = .at(which, age, flock, deep);
        const late = @as(f64, @floatFromInt(which % trails)) * trail_ticks;
        const behind = @min(late, @as(f64, @floatFromInt(age)));
        bee.x -= goes[0] * behind;
        bee.y -= goes[1] * behind;
        const mirror = if (level == 0) which % 2 == 1 else step[0] < 0;
        add_bee(sorted, frames[(age / 2 + which) % 2], mirror, at, bee, at[1] + deep);
    }
}

fn fixed_px(amount: i32) f64 {
    return @as(f64, @floatFromInt(amount)) / fixed.one;
}

fn add_lump(sorted: *Sorted, age: u16, life: u16, frame: LooseFrame, at: [2]f32) void {
    const left = life - age;
    if (left < blinks_from and left / 4 % 2 == 0) return;
    const share = @min(1, @as(f32, @floatFromInt(age)) / fight_mob_beekeeper.lump_flight);
    const high = comb_from * (1 - share * share) + comb_arc * 4 * share * (1 - share);
    const drawn = posed.loose(.beekeeper, frame, at, high);
    const turned = share < 1 and age / 5 % 2 == 1;
    sorted.add_keyed(if (turned) posed.mirrored(drawn, at[0]) else drawn, at[1]);
}
