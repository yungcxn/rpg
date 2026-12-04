// the crab: its frames by what it does, and its sounds
const std = @import("std");
const art = @import("../art.zig");
const Game = @import("../Game.zig");
const robots_mod = @import("../robots.zig");
const sfx = @import("../sfx.zig");
const common = @import("frames.zig");
const crab = @import("crab.zig");
const Dir = art.Dir;
const tile_px = art.tile_px;

const idle_ticks = 30;
const chase_ticks = 6;
const spin_ticks = 2;
const sway_ticks = 15;
pub const kick_ticks = 8;

comptime {
    const row = robots_mod.creatures.get(.crab);
    const a = row.attacks;
    if (a.len != 2 or a[0].again == 0 or a[1].again != 0 or row.guard.?.then.parry) {
        @compileError("Move no longer matches the crab row's attacks");
    }
}

const Move = enum(u8) { clamp, jab, spin };

const guard_frame = std.EnumArray(Dir, u32).init(.{
    .down = 0,
    .up = 2,
    .right = 1,
    .left = 3,
});

pub const on_feet = blk: {
    const c = art.crab;
    var out: []const u32 = &.{};
    for (0..c.spin.frames) |f| out = out ++ [_]u32{art.strip_cell(c.spin, f)};

    for ([_]art.Strips{ c.walk, c.idle, c.jab, c.clamp, c.hurt }) |m| {
        for ([_]Dir{ .down, .up, .right }) |d| for (0..m.get(d).frames) |f| {
            out = out ++ [_]u32{art.strip_cell(m.get(d), f)};
        };
    }

    break :blk out[0..out.len].*;
};

pub fn sprite(game: *const Game, i: usize) art.Sprite {
    const crab_art = art.crab;
    const robots = &game.robots;
    const dir = common.facing(robots.face[i]);
    const tick = game.tick;
    const move: Move = @fromBackingInt(@intCast(robots.pick[i]));
    const shiver = tick / common.shiver_ticks % 2;
    const anim: art.Strip, const frame: u32 = switch (robots.state[i]) {
        .patrol => .{ crab_art.walk.get(dir), tick / common.walk_ticks },
        .chase => .{ crab_art.walk.get(dir), tick / chase_ticks },
        .alert => .{ crab_art.idle.get(dir), tick / idle_ticks },
        .windup => switch (move) {
            .clamp => .{ crab_art.clamp.get(dir), @backingInt(crab_art.Clamp.wind) },
            .jab => .{ crab_art.jab.get(dir), @backingInt(crab_art.Jab.wind) + shiver },
            .spin => .{ crab_art.spin, guard_frame.get(dir) },
        },
        .lunge, .again => switch (move) {
            .clamp => .{ crab_art.clamp.get(dir), @backingInt(crab_art.Clamp.snap) },
            .jab => .{ crab_art.jab.get(dir), @backingInt(crab_art.Jab.snap) },
            .spin => .{ crab_art.spin, tick / spin_ticks },
        },
        .gap => .{ crab_art.clamp.get(dir), @backingInt(crab_art.Clamp.gap) },
        .recover => switch (move) {
            .clamp => .{ crab_art.clamp.get(dir), @backingInt(crab_art.Clamp.recover) },
            .jab, .spin => .{ crab_art.jab.get(dir), @backingInt(crab_art.Jab.recover) },
        },
        .stagger => .{ crab_art.hurt.get(dir), @backingInt(crab_art.Hurt.hit) },
        .open => .{
            crab_art.hurt.get(dir),
            @backingInt(crab_art.Hurt.dazed) + tick / sway_ticks % 2,
        },
        .guard => .{ crab_art.spin, guard_frame.get(dir) },
        .flipped => .{ common.mirrored(crab_art.back, dir), tick / kick_ticks },
        .down => .{
            common.mirrored(crab_art.death, dir),
            common.death_frame(robots.row(i).death, robots.timer[i], crab_art.death.frames),
        },
        .brace, .hiss, .bang, .vent, .turn, .plant, .count, .burst, .cool, .fold => unreachable,
    };

    const pos = robots.pos[i];
    const spin_tell = robots.state[i] == .windup and move == .spin;
    const side: f32 = if (shiver == 0) -spin_shiver_px else spin_shiver_px;
    const dx: f32 = if (spin_tell) side else 0;
    const x = pos[0] + robots.row(i).size / 2 - crab_art.w * tile_px / 2 + dx;
    const cell = art.strip_cell(anim, frame);
    return art.feet_up(art.sprite(x, pos[1], cell, crab_art.w, 2), crab_art.feet_up);
}

pub fn sound(
    robots: *const robots_mod.Robots,
    i: usize,
    e: ?robots_mod.Event,
    tick: u32,
) ?sfx.Sfx {
    const move: Move = @fromBackingInt(@intCast(robots.pick[i]));
    const event = e orelse {
        if (robots.state[i] != .chase or tick % chase_ticks != 0) return null;
        return if (tick / chase_ticks % 2 == 0) .crab_skitter else .crab_skitter_b;
    };

    return switch (event) {
        .alert => Game.robot_sounds.get(.alert),
        .windup => if (move == .spin) .crab_whirr else Game.robot_sounds.get(.windup),
        .lunge => switch (move) {
            .clamp => if (robots.state[i] == .again) .crab_clack_b else .crab_clack,
            .jab => Game.robot_sounds.get(.lunge),
            .spin => null,
        },
        .hiss, .bang, .vent, .ring, .plant, .burst, .lost, .cool, .fold, .wake => unreachable,
    };
}

const spin_shiver_px = 1;
