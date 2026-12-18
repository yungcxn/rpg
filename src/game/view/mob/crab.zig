//! the crab as a sprite: its frames by what it does

const std = @import("std");
const timing = @import("../timing.zig");
const entity_mob_crab = @import("../../entity/mob/crab.zig");
const art_mob_crab = @import("../../art/mob/crab.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const Seen = @import("Seen.zig");

const idle_ticks = 30;
const spin_ticks = 2;
const sway_ticks = 15;
pub const kick_ticks = 8;
pub const eye = [3]f32{ 16, 25, 15 };
pub const tiles = [2]usize{ art_mob_crab.w, 2 };

comptime {
    const row = entity_mob_crab.row;
    const attacks = row.attacks;
    const clamp_then_jab = attacks.len == 2 and attacks[0].again != 0 and attacks[1].again == 0;
    if (!clamp_then_jab or row.guard.?.then.parry) {
        @compileError("Move no longer matches the crab row's attacks");
    }
}

const guard_frame = std.EnumArray(EngineSheetStrip.Dir, u32).init(.{
    .down = 0,
    .up = 2,
    .right = 1,
    .left = 3,
});

pub const on_feet = timing.feet_cells(&.{art_mob_crab.spin}, &.{
    art_mob_crab.walk,
    art_mob_crab.idle,
    art_mob_crab.jab,
    art_mob_crab.clamp,
    art_mob_crab.hurt,
});

pub fn sprite(seen: Seen, i: usize) engine_shader_layout.Sprite {
    const mobs = seen.mobs;
    const tick = seen.tick;
    const dir = EngineSheetStrip.facing(mobs.face[i]);
    const move: entity_mob_crab.Move = @fromBackingInt(@intCast(mobs.pick[i]));
    const shiver = tick / timing.shiver_ticks % 2;
    const anim: EngineSheetStrip, const frame: u32 = switch (mobs.state[i]) {
        .patrol => .{ art_mob_crab.walk.get(dir), tick / timing.walk_ticks },
        .chase => .{ art_mob_crab.walk.get(dir), tick / entity_mob_crab.chase_ticks },
        .alert => .{ art_mob_crab.idle.get(dir), tick / idle_ticks },
        .windup => switch (move) {
            .clamp => .{ art_mob_crab.clamp.get(dir), @backingInt(art_mob_crab.Clamp.wind) },
            .jab => .{ art_mob_crab.jab.get(dir), @backingInt(art_mob_crab.Jab.wind) + shiver },
            .spin => .{ art_mob_crab.spin, guard_frame.get(dir) },
        },
        .lunge, .again => switch (move) {
            .clamp => .{ art_mob_crab.clamp.get(dir), @backingInt(art_mob_crab.Clamp.snap) },
            .jab => .{ art_mob_crab.jab.get(dir), @backingInt(art_mob_crab.Jab.snap) },
            .spin => .{ art_mob_crab.spin, tick / spin_ticks },
        },
        .gap => .{ art_mob_crab.clamp.get(dir), @backingInt(art_mob_crab.Clamp.gap) },
        .recover => switch (move) {
            .clamp => .{ art_mob_crab.clamp.get(dir), @backingInt(art_mob_crab.Clamp.recover) },
            .jab, .spin => .{ art_mob_crab.jab.get(dir), @backingInt(art_mob_crab.Jab.recover) },
        },
        .stagger => .{ art_mob_crab.hurt.get(dir), @backingInt(art_mob_crab.Hurt.hit) },
        .open => .{
            art_mob_crab.hurt.get(dir),
            @backingInt(art_mob_crab.Hurt.dazed) + tick / sway_ticks % 2,
        },
        .guard => .{ art_mob_crab.spin, guard_frame.get(dir) },
        .roll => .{ art_mob_crab.spin, tick / spin_ticks },
        .flipped => .{ EngineSheetStrip.mirrored(art_mob_crab.back, dir), tick / kick_ticks },
        .down => .{
            EngineSheetStrip.mirrored(art_mob_crab.death, dir),
            EngineSheetStrip.countdown_frame(
                mobs.row(i).death,
                mobs.timer[i],
                art_mob_crab.death.frames,
            ),
        },
        .brace, .hiss, .bang, .vent, .turn, .plant, .count, .burst, .cool, .fold => unreachable,
        .blind, .fetch, .file => unreachable,
    };

    const pos = mobs.drawn_at(i);
    const spin_tell = mobs.state[i] == .windup and move == .spin;
    const side: f32 = if (shiver == 0) -spin_shiver_px else spin_shiver_px;
    const dx: f32 = if (spin_tell) side else 0;
    const x =
        pos[0] + mobs.size_px(i) / 2 - art_mob_crab.w * engine_shader_layout.tile_px / 2 + dx;
    const cell = anim.cell(frame);
    return engine_sheet_cell.feet_up(
        engine_sheet_cell.sprite(x, pos[1], cell, art_mob_crab.w, 2),
        art_mob_crab.feet_up,
    );
}

const spin_shiver_px = 1;
