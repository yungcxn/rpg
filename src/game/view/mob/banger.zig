//! the banger as a sprite: its frames by what it does, its lamp and flash
const timing = @import("../timing.zig");
const art_mob_banger = @import("../../art/mob/banger.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const art_mob_crab = @import("../../art/mob/crab.zig");
const Seen = @import("Seen.zig");

pub const eye = [3]f32{ 16, 29, 22 };
pub const tiles = [2]usize{ art_mob_crab.w, 2 };

pub const snow_ticks = 20;
pub const snow_color = 0xd8e8ff;

pub const flash_radius = 36;
pub const flash_color = 0xfff0c0;

const shiver_ticks = 4;
const kick_ticks = 8;
const flicker_ticks = 4;

pub const on_feet = timing.feet_cells(
    &.{ art_mob_banger.turn_down_right, art_mob_banger.turn_right_up },
    &.{
        art_mob_banger.walk,
        art_mob_banger.hiss,
        art_mob_banger.bang,
        art_mob_banger.shove,
        art_mob_banger.hurt,
    },
);

pub fn sprite(seen: Seen, i: usize) engine_shader_layout.Sprite {
    const mobs = seen.mobs;
    const tick = seen.tick;
    const dir = EngineSheetStrip.facing(mobs.face[i]);
    const timer = mobs.timer[i];
    const braced = @backingInt(art_mob_banger.Hiss.braced);
    const vent = @backingInt(art_mob_banger.Bang.vent);
    const hissing = mobs.state[i] == .hiss;
    const snow = hissing and timer <= snow_ticks;
    const anim: EngineSheetStrip, const frame: u32 = switch (mobs.state[i]) {
        .patrol, .alert, .chase => .{ art_mob_banger.walk.get(dir), tick / timing.walk_ticks },
        .brace => if (mobs.quiet)
            .{ art_mob_banger.bang.get(dir), vent }
        else
            .{ art_mob_banger.hiss.get(dir), braced },
        .hiss => .{
            art_mob_banger.hiss.get(dir),
            if (snow) @backingInt(art_mob_banger.Hiss.snow) else braced,
        },
        .bang => .{ art_mob_banger.bang.get(dir), @backingInt(art_mob_banger.Bang.bang) },
        .vent => .{ art_mob_banger.bang.get(dir), vent },
        .turn => turn(mobs.row(i).blast.?.turn, timer, dir),
        .windup => .{ art_mob_banger.shove.get(dir), @backingInt(art_mob_banger.Shove.cock) },
        .lunge => .{ art_mob_banger.shove.get(dir), @backingInt(art_mob_banger.Shove.kick) },
        .recover => .{ art_mob_banger.hiss.get(dir), braced },
        .stagger => .{ art_mob_banger.hurt.get(dir), 0 },
        .open, .flipped => .{
            EngineSheetStrip.mirrored(art_mob_banger.topple, dir),
            tick / kick_ticks,
        },
        .down => .{
            EngineSheetStrip.mirrored(art_mob_banger.death, dir),
            if (timer > 0) tick / flicker_ticks % 2 else art_mob_banger.death.frames - 1,
        },
        .gap, .again, .guard, .plant, .count, .burst, .cool, .fold => unreachable,
        .blind, .roll, .fetch, .file => unreachable,
    };

    const pos = mobs.drawn_at(i);
    const shiver = hissing and !snow and tick / shiver_ticks % 2 == 1;
    const nudge: f32 = if (shiver) 1 else 0;
    const x =
        pos[0] + mobs.size_px(i) / 2 - art_mob_crab.w * engine_shader_layout.tile_px / 2 + nudge;
    const cell = anim.cell(frame);
    return engine_sheet_cell.feet_up(
        engine_sheet_cell.sprite(x, pos[1], cell, art_mob_crab.w, 2),
        art_mob_banger.feet_up,
    );
}

fn turn(ticks: u16, timer: u16, dir: EngineSheetStrip.Dir) struct { EngineSheetStrip, u32 } {
    const step = @min(turn_frames, @as(u32, ticks - timer) * (turn_frames + 1) / ticks);
    if (step == 0) return .{
        art_mob_banger.hiss.get(dir),
        @backingInt(art_mob_banger.Hiss.braced),
    };
    const frame = step - 1;
    return switch (dir) {
        .down => .{ EngineSheetStrip.mirrored(art_mob_banger.turn_down_right, .left), frame },
        .left => .{ EngineSheetStrip.mirrored(art_mob_banger.turn_right_up, .left), frame },
        .up => .{ art_mob_banger.turn_right_up, turn_frames - 1 - frame },
        .right => .{ art_mob_banger.turn_down_right, turn_frames - 1 - frame },
    };
}

const turn_frames = 3;
