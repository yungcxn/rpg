//! the crab as a sprite: its frames by what it does

const std = @import("std");
const Game = @import("../../Game.zig");
const Mobs = @import("../../entities/Mobs.zig");
const timings = @import("../timings.zig");
const sounds = @import("../../entities/mobs/cues.zig");
const Dir = engine.Strip.Dir;
const tile_px = engine.frame.tile_px;

const idle_ticks = 30;
const chase_ticks = sounds.crab_chase_ticks;
const spin_ticks = 2;
const sway_ticks = 15;
pub const kick_ticks = 8;

comptime {
    const row = Mobs.kinds.get(.crab);
    const a = row.attacks;
    if (a.len != 2 or a[0].again == 0 or a[1].again != 0 or row.guard.?.then.parry) {
        @compileError("Move no longer matches the crab row's attacks");
    }
}

const Move = @import("../../entities/mobs/kinds.zig").CrabMove;
const art_crab = @import("../../art/mobs/crab.zig");
const engine = @import("engine");

const guard_frame = std.EnumArray(Dir, u32).init(.{
    .down = 0,
    .up = 2,
    .right = 1,
    .left = 3,
});

pub const on_feet = timings.feet_cells(&.{art_crab.spin}, &.{
    art_crab.walk, art_crab.idle, art_crab.jab, art_crab.clamp, art_crab.hurt,
});

pub fn sprite(game: *const Game, i: usize) engine.frame.Sprite {
    const crab_art = art_crab;
    const mobs = &game.mobs;
    const dir = engine.Strip.facing(mobs.face[i]);
    const tick = game.tick;
    const move: Move = @fromBackingInt(@intCast(mobs.pick[i]));
    const shiver = tick / timings.shiver_ticks % 2;
    const anim: engine.Strip, const frame: u32 = switch (mobs.state[i]) {
        .patrol => .{ crab_art.walk.get(dir), tick / timings.walk_ticks },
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
        .roll => .{ crab_art.spin, tick / spin_ticks },
        .flipped => .{ timings.mirrored(crab_art.back, dir), tick / kick_ticks },
        .down => .{
            timings.mirrored(crab_art.death, dir),
            timings.death_frame(mobs.row(i).death, mobs.timer[i], crab_art.death.frames),
        },
        .brace, .hiss, .bang, .vent, .turn, .plant, .count, .burst, .cool, .fold => unreachable,
        .blind, .fetch, .file => unreachable,
    };

    const pos = mobs.pos[i];
    const spin_tell = mobs.state[i] == .windup and move == .spin;
    const side: f32 = if (shiver == 0) -spin_shiver_px else spin_shiver_px;
    const dx: f32 = if (spin_tell) side else 0;
    const x = pos[0] + mobs.row(i).size / 2 - crab_art.w * tile_px / 2 + dx;
    const cell = anim.cell(frame);
    return engine.cell.feet_up(
        engine.cell.sprite(x, pos[1], cell, crab_art.w, 2),
        crab_art.feet_up,
    );
}

const spin_shiver_px = 1;
