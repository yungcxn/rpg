//! the collie as a sprite: its frames by what it does
const Mobs = @import("../../entities/Mobs.zig");
const timings = @import("../timings.zig");
const mob_cues = @import("../../entities/mobs/cues.zig");
const art_collie = @import("../../art/mobs/collie.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const mob_kinds = @import("../../entities/mobs/kinds.zig");
const Herd = @import("../../entities/mobs/Herd.zig");
const art_crab = @import("../../art/mobs/crab.zig");

const gallop_ticks = 3;

comptime {
    const attacks = mob_kinds.table.get(.collie).attacks;
    const nip_then_drive = attacks.len == 2 and attacks[0].parry and !attacks[1].parry;
    if (!nip_then_drive) @compileError("Move no longer matches the collie row's attacks");
}

pub const on_feet = timings.feet_cells(&.{}, &.{
    art_collie.trot,    art_collie.crouch, art_collie.nip, art_collie.drive, art_collie.hurt,
    art_collie.whistle,
});

pub fn lamp_open(mobs: *const Mobs, i: usize) bool {
    return mobs.kind[i] == .collie and mobs.quiet and mobs.state[i] == .patrol;
}

pub fn sprite(mobs: *const Mobs, tick: u32, i: usize) engine_shaders_layout.Sprite {
    const dir = EngineSheetStrip.facing(mobs.face[i]);
    const move: mob_kinds.CollieMove = @fromBackingInt(@intCast(mobs.pick[i]));
    const blink = (Herd.call_ticks -| mobs.timer[i]) / timings.call_blink_ticks % 2;
    const gallop = tick / gallop_ticks % 2;
    const anim: EngineSheetStrip, const frame: u32 = switch (mobs.state[i]) {
        .patrol => if (lamp_open(mobs, i) and !mobs.walked[i])
            .{ art_collie.crouch.get(dir), 0 }
        else
            .{ art_collie.trot.get(dir), tick / timings.walk_ticks },
        .chase => .{ art_collie.trot.get(dir), tick / mob_cues.collie_run_ticks },
        .alert => .{ art_collie.whistle.get(dir), @backingInt(art_collie.Whistle.lit) + blink },
        .windup => switch (move) {
            .nip => .{ art_collie.crouch.get(dir), tick / timings.shiver_ticks % 2 },
            .drive => .{ art_collie.drive.get(dir), @backingInt(art_collie.Drive.wind) },
        },
        .lunge => switch (move) {
            .nip => .{ art_collie.nip.get(dir), @backingInt(art_collie.Nip.dart) },
            .drive => .{ art_collie.drive.get(dir), @backingInt(art_collie.Drive.gallop) + gallop },
        },
        .fetch => .{ art_collie.drive.get(dir), @backingInt(art_collie.Drive.gallop) + gallop },
        .recover => .{ art_collie.nip.get(dir), @backingInt(art_collie.Nip.recover) },
        .stagger => .{ art_collie.hurt.get(dir), @backingInt(art_collie.Hurt.hit) },
        .open => .{ art_collie.hurt.get(dir), @backingInt(art_collie.Hurt.dazed) },
        .down => .{
            timings.mirrored(art_collie.death, dir),
            timings.death_frame(mobs.row(i).death, mobs.timer[i], art_collie.death.frames),
        },
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .file => unreachable,
    };

    const x =
        mobs.pos[i][0] + mobs.row(i).size / 2 - art_crab.w * engine_shaders_layout.tile_px / 2;
    const cell = anim.cell(frame);
    const at = mobs.pos[i][1];
    return engine_sheet_cell.feet_up(
        engine_sheet_cell.sprite(x, at, cell, art_crab.w, 2),
        art_collie.feet_up,
    );
}
