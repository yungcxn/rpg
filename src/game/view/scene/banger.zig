//! the banger as a sprite: its frames by what it does, its lamp and flash, and its sound

const art = @import("../../art/art.zig");
const Game = @import("../../Game.zig");
const robots_mod = @import("../../machines/robots.zig");
const sfx = @import("../../audio/sfx.zig");
const common = @import("frames.zig");
const Dir = art.Dir;
const tile_px = art.tile_px;

pub const snow_ticks = 20;
pub const snow_color = 0xd8e8ff;

pub const flash_radius = 36;
pub const flash_color = 0xfff0c0;

const shiver_ticks = 4;
const kick_ticks = 8;
const flicker_ticks = 4;

pub const on_feet = common.feet_cells(
    &.{ art.banger.turn_down_right, art.banger.turn_right_up },
    &.{ art.banger.walk, art.banger.hiss, art.banger.bang, art.banger.shove, art.banger.hurt },
);

pub fn sprite(game: *const Game, i: usize) art.Sprite {
    const banger_art = art.banger;
    const robots = &game.robots;
    const dir = art.facing(robots.face[i]);
    const tick = game.tick;
    const timer = robots.timer[i];
    const braced = @backingInt(banger_art.Hiss.braced);
    const vent = @backingInt(banger_art.Bang.vent);
    const hissing = robots.state[i] == .hiss;
    const snow = hissing and timer <= snow_ticks;
    const anim: art.Strip, const frame: u32 = switch (robots.state[i]) {
        .patrol, .alert, .chase => .{ banger_art.walk.get(dir), tick / common.walk_ticks },
        .brace => if (robots.quiet)
            .{ banger_art.bang.get(dir), vent }
        else
            .{ banger_art.hiss.get(dir), braced },
        .hiss => .{
            banger_art.hiss.get(dir),
            if (snow) @backingInt(banger_art.Hiss.snow) else braced,
        },
        .bang => .{ banger_art.bang.get(dir), @backingInt(banger_art.Bang.bang) },
        .vent => .{ banger_art.bang.get(dir), vent },
        .turn => turn(robots.row(i).blast.?.turn, timer, dir),
        .windup => .{ banger_art.shove.get(dir), @backingInt(banger_art.Shove.cock) },
        .lunge => .{ banger_art.shove.get(dir), @backingInt(banger_art.Shove.kick) },
        .recover => .{ banger_art.hiss.get(dir), braced },
        .stagger => .{ banger_art.hurt.get(dir), 0 },
        .open, .flipped => .{ common.mirrored(banger_art.topple, dir), tick / kick_ticks },
        .down => .{
            common.mirrored(banger_art.death, dir),
            if (timer > 0) tick / flicker_ticks % 2 else banger_art.death.frames - 1,
        },
        .gap, .again, .guard, .plant, .count, .burst, .cool, .fold => unreachable,
        .blind, .roll, .fetch, .file => unreachable,
    };

    const pos = robots.pos[i];
    const shiver = hissing and !snow and tick / shiver_ticks % 2 == 1;
    const nudge: f32 = if (shiver) 1 else 0;
    const x = pos[0] + robots.row(i).size / 2 - banger_art.w * tile_px / 2 + nudge;
    const cell = art.strip_cell(anim, frame);
    return art.feet_up(art.sprite(x, pos[1], cell, banger_art.w, 2), banger_art.feet_up);
}

fn turn(ticks: u16, timer: u16, dir: Dir) struct { art.Strip, u32 } {
    const banger_art = art.banger;
    const step = @min(turn_frames, @as(u32, ticks - timer) * (turn_frames + 1) / ticks);
    if (step == 0) return .{ banger_art.hiss.get(dir), @backingInt(banger_art.Hiss.braced) };
    const frame = step - 1;
    return switch (dir) {
        .down => .{ common.mirrored(banger_art.turn_down_right, .left), frame },
        .left => .{ common.mirrored(banger_art.turn_right_up, .left), frame },
        .up => .{ banger_art.turn_right_up, turn_frames - 1 - frame },
        .right => .{ banger_art.turn_down_right, turn_frames - 1 - frame },
    };
}

const turn_frames = 3;
