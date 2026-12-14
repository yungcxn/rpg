//! the pigeonhole as a sprite: its frames by what it does, the catch and the filing

const std = @import("std");
const Game = @import("../../Game.zig");
const timings = @import("../timings.zig");
const Grip = @import("../../systems/fight/Grip.zig");
const art_pigeonhole = @import("../../art/mobs/pigeonhole.zig");
const engine = @import("engine");

const catch_ticks = 6;
const shake_ticks = 2;

pub const on_feet = timings.feet_cells(
    &.{art_pigeonhole.shut},
    &.{
        art_pigeonhole.roll,              body_rows(art_pigeonhole.spread),
        body_rows(art_pigeonhole.catch_), art_pigeonhole.file,
        art_pigeonhole.jam,
    },
);

// a strip's bottom `h` rows: the body's top is measured there, the tongs reaching over it are
// no body (the poise bar keeps its place)
fn body_rows(strips: engine.Strip.Strips) engine.Strip.Strips {
    var out = strips;
    for (std.enums.values(engine.Strip.Dir)) |dir| {
        var strip = out.get(dir);
        strip.ty += strip.h - art_pigeonhole.h;
        strip.h = art_pigeonhole.h;
        out.set(dir, strip);
    }
    return out;
}

pub fn sprite(game: *const Game, i: usize) engine.layout.Sprite {
    const mobs = &game.mobs;
    const dir = engine.Strip.facing(mobs.face[i]);
    const tick = game.tick;
    const timer = mobs.timer[i];
    const anim: engine.Strip, const frame: u32 = switch (mobs.state[i]) {
        .patrol, .alert, .chase => .{ art_pigeonhole.roll.get(dir), tick / timings.walk_ticks },
        .windup => .{ art_pigeonhole.spread.get(dir), 0 },
        .lunge => .{ art_pigeonhole.catch_.get(dir), 0 },
        .recover => gripping(game, i, dir),
        .file => filing(mobs.row(i).decoy.?.file, timer, dir),
        .open, .stagger => .{ art_pigeonhole.jam.get(dir), 0 },
        .down => .{ art_pigeonhole.shut, 0 },
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch => unreachable,
    };
    const shaking = mobs.state[i] == .open and tick / shake_ticks % 2 == 1;
    const nudge: f32 = if (shaking) 1 else 0;
    const tiles_w: f32 = @floatFromInt(anim.w);
    const tiles_h: f32 = @floatFromInt(anim.h);
    const x = mobs.pos[i][0] + mobs.row(i).size / 2 - tiles_w * engine.layout.tile_px / 2 + nudge;
    const y = mobs.pos[i][1] + mobs.row(i).size - tiles_h * engine.layout.tile_px;
    const cell = anim.cell(frame);
    const sprite_up = engine.cell.sprite(x, y, cell, anim.w, anim.h);
    return engine.cell.feet_up(sprite_up, art_pigeonhole.feet_up);
}

// the catch's two frames, then the filing's five spread over the rest of the time
fn filing(ticks: u16, timer: u16, dir: engine.Strip.Dir) struct { engine.Strip, u32 } {
    const done: u32 = ticks - timer;
    if (done < 2 * catch_ticks) return .{ art_pigeonhole.catch_.get(dir), done / catch_ticks };
    const frames = art_pigeonhole.file.get(dir).frames;
    const step = (done - 2 * catch_ticks) * frames / (ticks - 2 * catch_ticks);
    return .{ art_pigeonhole.file.get(dir), @min(step, frames - 1) };
}

const grip_shake_ticks = 3;
const release_ticks = 6;

// holding the player the tongs shudder with the body, open at the throw, then shut again
fn gripping(game: *const Game, i: usize, dir: engine.Strip.Dir) struct { engine.Strip, u32 } {
    const grip = game.grip orelse return .{ art_pigeonhole.catch_.get(dir), 1 };
    if (grip.by != i) return .{ art_pigeonhole.catch_.get(dir), 1 };
    return switch (grip.beat()) {
        .lift => .{ art_pigeonhole.catch_.get(dir), 1 },
        .shake => .{ art_pigeonhole.catch_.get(dir), grip.tick / grip_shake_ticks % 2 },
        .fly => if (grip.tick - Grip.hoist_ticks - Grip.shake_ticks < release_ticks)
            .{ art_pigeonhole.spread.get(dir), 0 }
        else
            .{ art_pigeonhole.catch_.get(dir), 1 },
    };
}
