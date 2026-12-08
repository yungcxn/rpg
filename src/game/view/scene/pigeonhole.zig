//! the pigeonhole as a sprite: its frames by what it does, the catch and the filing

const std = @import("std");
const art = @import("../../art/art.zig");
const Game = @import("../../Game.zig");
const common = @import("frames.zig");
const Carry = @import("../../Game/Carry.zig");
const tile_px = art.tile_px;

const catch_ticks = 6;
const shake_ticks = 2;

pub const on_feet = common.feet_cells(
    &.{art.pigeonhole.shut},
    &.{
        art.pigeonhole.roll,              body_rows(art.pigeonhole.spread),
        body_rows(art.pigeonhole.catch_), art.pigeonhole.file,
        art.pigeonhole.jam,
    },
);

// a strip's bottom `h` rows: the body's top is measured there, the tongs reaching over it are
// no body (the poise bar keeps its place)
fn body_rows(strips: art.Strips) art.Strips {
    var out = strips;
    for (std.enums.values(art.Dir)) |d| {
        var s = out.get(d);
        s.ty += s.h - art.pigeonhole.h;
        s.h = art.pigeonhole.h;
        out.set(d, s);
    }
    return out;
}

pub fn sprite(game: *const Game, i: usize) art.Sprite {
    const p = art.pigeonhole;
    const robots = &game.robots;
    const dir = art.facing(robots.face[i]);
    const tick = game.tick;
    const timer = robots.timer[i];
    const anim: art.Strip, const frame: u32 = switch (robots.state[i]) {
        .patrol, .alert, .chase => .{ p.roll.get(dir), tick / common.walk_ticks },
        .windup => .{ p.spread.get(dir), 0 },
        .lunge => .{ p.catch_.get(dir), 0 },
        .recover => gripping(game, i, dir),
        .file => filing(robots.row(i).decoy.?.file, timer, dir),
        .open, .stagger => .{ p.jam.get(dir), 0 },
        .down => .{ p.shut, 0 },
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch => unreachable,
    };
    const shaking = robots.state[i] == .open and tick / shake_ticks % 2 == 1;
    const nudge: f32 = if (shaking) 1 else 0;
    const tiles_w: f32 = @floatFromInt(anim.w);
    const tiles_h: f32 = @floatFromInt(anim.h);
    const x = robots.pos[i][0] + robots.row(i).size / 2 - tiles_w * tile_px / 2 + nudge;
    const y = robots.pos[i][1] + robots.row(i).size - tiles_h * tile_px;
    const cell = art.strip_cell(anim, frame);
    return art.feet_up(art.sprite(x, y, cell, anim.w, anim.h), p.feet_up);
}

// the catch's two frames, then the filing's five spread over the rest of the time
fn filing(ticks: u16, timer: u16, dir: art.Dir) struct { art.Strip, u32 } {
    const p = art.pigeonhole;
    const done: u32 = ticks - timer;
    if (done < 2 * catch_ticks) return .{ p.catch_.get(dir), done / catch_ticks };
    const frames = p.file.get(dir).frames;
    const step = (done - 2 * catch_ticks) * frames / (ticks - 2 * catch_ticks);
    return .{ p.file.get(dir), @min(step, frames - 1) };
}

const grip_shake_ticks = 3;
const release_ticks = 6;

// holding the player the tongs shudder with the body, open at the throw, then shut again
fn gripping(game: *const Game, i: usize, dir: art.Dir) struct { art.Strip, u32 } {
    const p = art.pigeonhole;
    const g = game.grip orelse return .{ p.catch_.get(dir), 1 };
    if (g.by != i) return .{ p.catch_.get(dir), 1 };
    return switch (g.beat()) {
        .lift => .{ p.catch_.get(dir), 1 },
        .shake => .{ p.catch_.get(dir), g.tick / grip_shake_ticks % 2 },
        .fly => if (g.tick - Carry.Grip.hoist_ticks - Carry.Grip.shake_ticks < release_ticks)
            .{ p.spread.get(dir), 0 }
        else
            .{ p.catch_.get(dir), 1 },
    };
}
