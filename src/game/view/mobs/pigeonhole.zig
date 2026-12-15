//! the pigeonhole as a sprite: its frames by what it does, the catch and the filing

const std = @import("std");
const timings = @import("../timings.zig");
const PlayerGrip = @import("../../player/Grip.zig");
const art_mobs_pigeonhole = @import("../../art/mobs/pigeonhole.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const Seen = @import("Seen.zig");

const catch_ticks = 6;
const shake_ticks = 2;

pub const eye = [3]f32{ 16, 28, 33 };
pub const tiles = [2]usize{ art_mobs_pigeonhole.w, art_mobs_pigeonhole.h };
pub const on_feet = timings.feet_cells(
    &.{art_mobs_pigeonhole.shut},
    &.{
        art_mobs_pigeonhole.roll,              body_rows(art_mobs_pigeonhole.spread),
        body_rows(art_mobs_pigeonhole.catch_), art_mobs_pigeonhole.file,
        art_mobs_pigeonhole.jam,
    },
);

// a strip's bottom `h` rows: the body's top is measured there, the tongs reaching over it are
// no body (the poise bar keeps its place)
fn body_rows(strips: EngineSheetStrip.Strips) EngineSheetStrip.Strips {
    var out = strips;
    for (std.enums.values(EngineSheetStrip.Dir)) |dir| {
        var strip = out.get(dir);
        strip.ty += strip.h - art_mobs_pigeonhole.h;
        strip.h = art_mobs_pigeonhole.h;
        out.set(dir, strip);
    }
    return out;
}

pub fn sprite(seen: Seen, i: usize) engine_shaders_layout.Sprite {
    const mobs = seen.mobs;
    const tick = seen.tick;
    const dir = EngineSheetStrip.facing(mobs.face[i]);
    const timer = mobs.timer[i];
    const anim: EngineSheetStrip, const frame: u32 = switch (mobs.state[i]) {
        .patrol, .alert, .chase => .{
            art_mobs_pigeonhole.roll.get(dir),
            tick / timings.walk_ticks,
        },
        .windup => .{ art_mobs_pigeonhole.spread.get(dir), 0 },
        .lunge => .{ art_mobs_pigeonhole.catch_.get(dir), 0 },
        .recover => gripping(seen.grip, i, dir),
        .file => filing(mobs.row(i).decoy.?.file, timer, dir),
        .open, .stagger => .{ art_mobs_pigeonhole.jam.get(dir), 0 },
        .down => .{ art_mobs_pigeonhole.shut, 0 },
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch => unreachable,
    };
    const shaking = mobs.state[i] == .open and tick / shake_ticks % 2 == 1;
    const nudge: f32 = if (shaking) 1 else 0;
    const tiles_w: f32 = @floatFromInt(anim.w);
    const tiles_h: f32 = @floatFromInt(anim.h);
    const x =
        mobs.pos[i][0] + mobs.row(i).size / 2 - tiles_w * engine_shaders_layout.tile_px / 2 + nudge;
    const y = mobs.pos[i][1] + mobs.row(i).size - tiles_h * engine_shaders_layout.tile_px;
    const cell = anim.cell(frame);
    const sprite_up = engine_sheet_cell.sprite(x, y, cell, anim.w, anim.h);
    return engine_sheet_cell.feet_up(sprite_up, art_mobs_pigeonhole.feet_up);
}

// the catch's two frames, then the filing's five spread over the rest of the time
fn filing(ticks: u16, timer: u16, dir: EngineSheetStrip.Dir) struct { EngineSheetStrip, u32 } {
    const done: u32 = ticks - timer;
    if (done < 2 * catch_ticks) return .{ art_mobs_pigeonhole.catch_.get(dir), done / catch_ticks };
    const frames = art_mobs_pigeonhole.file.get(dir).frames;
    const step = (done - 2 * catch_ticks) * frames / (ticks - 2 * catch_ticks);
    return .{ art_mobs_pigeonhole.file.get(dir), @min(step, frames - 1) };
}

const grip_shake_ticks = 3;
const release_ticks = 6;

// holding the player the tongs shudder with the body, open at the throw, then shut again
fn gripping(
    held: ?PlayerGrip,
    i: usize,
    dir: EngineSheetStrip.Dir,
) struct { EngineSheetStrip, u32 } {
    const grip = held orelse return .{ art_mobs_pigeonhole.catch_.get(dir), 1 };
    if (grip.by != i) return .{ art_mobs_pigeonhole.catch_.get(dir), 1 };
    return switch (grip.beat()) {
        .lift => .{ art_mobs_pigeonhole.catch_.get(dir), 1 },
        .shake => .{ art_mobs_pigeonhole.catch_.get(dir), grip.tick / grip_shake_ticks % 2 },
        .fly => if (grip.tick - PlayerGrip.hoist_ticks - PlayerGrip.shake_ticks < release_ticks)
            .{ art_mobs_pigeonhole.spread.get(dir), 0 }
        else
            .{ art_mobs_pigeonhole.catch_.get(dir), 1 },
    };
}
