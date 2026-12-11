//! the pigeonhole as a sprite: its frames by what it does, the catch and the filing

const std = @import("std");
const Game = @import("../../Game.zig");
const timings = @import("../timings.zig");
const Grip = @import("../../Game/fight/Grip.zig");
const art_pigeonhole = @import("../../art/mobs/pigeonhole.zig");
const engine = @import("engine");
const tile_px = engine.frame.tile_px;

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
    for (std.enums.values(engine.Strip.Dir)) |d| {
        var s = out.get(d);
        s.ty += s.h - art_pigeonhole.h;
        s.h = art_pigeonhole.h;
        out.set(d, s);
    }
    return out;
}

pub fn sprite(game: *const Game, i: usize) engine.frame.Sprite {
    const p = art_pigeonhole;
    const mobs = &game.mobs;
    const dir = engine.Strip.facing(mobs.face[i]);
    const tick = game.tick;
    const timer = mobs.timer[i];
    const anim: engine.Strip, const frame: u32 = switch (mobs.state[i]) {
        .patrol, .alert, .chase => .{ p.roll.get(dir), tick / timings.walk_ticks },
        .windup => .{ p.spread.get(dir), 0 },
        .lunge => .{ p.catch_.get(dir), 0 },
        .recover => gripping(game, i, dir),
        .file => filing(mobs.row(i).decoy.?.file, timer, dir),
        .open, .stagger => .{ p.jam.get(dir), 0 },
        .down => .{ p.shut, 0 },
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch => unreachable,
    };
    const shaking = mobs.state[i] == .open and tick / shake_ticks % 2 == 1;
    const nudge: f32 = if (shaking) 1 else 0;
    const tiles_w: f32 = @floatFromInt(anim.w);
    const tiles_h: f32 = @floatFromInt(anim.h);
    const x = mobs.pos[i][0] + mobs.row(i).size / 2 - tiles_w * tile_px / 2 + nudge;
    const y = mobs.pos[i][1] + mobs.row(i).size - tiles_h * tile_px;
    const cell = anim.cell(frame);
    return engine.cell.feet_up(engine.cell.sprite(x, y, cell, anim.w, anim.h), p.feet_up);
}

// the catch's two frames, then the filing's five spread over the rest of the time
fn filing(ticks: u16, timer: u16, dir: engine.Strip.Dir) struct { engine.Strip, u32 } {
    const p = art_pigeonhole;
    const done: u32 = ticks - timer;
    if (done < 2 * catch_ticks) return .{ p.catch_.get(dir), done / catch_ticks };
    const frames = p.file.get(dir).frames;
    const step = (done - 2 * catch_ticks) * frames / (ticks - 2 * catch_ticks);
    return .{ p.file.get(dir), @min(step, frames - 1) };
}

const grip_shake_ticks = 3;
const release_ticks = 6;

// holding the player the tongs shudder with the body, open at the throw, then shut again
fn gripping(game: *const Game, i: usize, dir: engine.Strip.Dir) struct { engine.Strip, u32 } {
    const p = art_pigeonhole;
    const g = game.grip orelse return .{ p.catch_.get(dir), 1 };
    if (g.by != i) return .{ p.catch_.get(dir), 1 };
    return switch (g.beat()) {
        .lift => .{ p.catch_.get(dir), 1 },
        .shake => .{ p.catch_.get(dir), g.tick / grip_shake_ticks % 2 },
        .fly => if (g.tick - Grip.hoist_ticks - Grip.shake_ticks < release_ticks)
            .{ p.spread.get(dir), 0 }
        else
            .{ p.catch_.get(dir), 1 },
    };
}
