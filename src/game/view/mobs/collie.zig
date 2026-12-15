//! the collie as a sprite: its frames by what it does
const EntitiesMobs = @import("../../entities/Mobs.zig");
const timings = @import("../timings.zig");
const entities_mobs_cues = @import("../../entities/mobs/cues.zig");
const art_mobs_collie = @import("../../art/mobs/collie.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const entities_mobs_kinds = @import("../../entities/mobs/kinds.zig");
const EntitiesMobsHerd = @import("../../entities/mobs/Herd.zig");
const art_mobs_crab = @import("../../art/mobs/crab.zig");

const gallop_ticks = 3;

comptime {
    const attacks = entities_mobs_kinds.table.get(.collie).attacks;
    const nip_then_drive = attacks.len == 2 and attacks[0].parry and !attacks[1].parry;
    if (!nip_then_drive) @compileError("Move no longer matches the collie row's attacks");
}

pub const on_feet = timings.feet_cells(&.{}, &.{
    art_mobs_collie.trot,
    art_mobs_collie.crouch,
    art_mobs_collie.nip,
    art_mobs_collie.drive,
    art_mobs_collie.hurt,
    art_mobs_collie.whistle,
});

pub fn lamp_open(mobs: *const EntitiesMobs, i: usize) bool {
    return mobs.kind[i] == .collie and mobs.quiet and mobs.state[i] == .patrol;
}

pub fn sprite(mobs: *const EntitiesMobs, tick: u32, i: usize) engine_shaders_layout.Sprite {
    const dir = EngineSheetStrip.facing(mobs.face[i]);
    const move: entities_mobs_kinds.CollieMove = @fromBackingInt(@intCast(mobs.pick[i]));
    const blink = (EntitiesMobsHerd.call_ticks -| mobs.timer[i]) / timings.call_blink_ticks % 2;
    const gallop = tick / gallop_ticks % 2;
    const anim: EngineSheetStrip, const frame: u32 = switch (mobs.state[i]) {
        .patrol => if (lamp_open(mobs, i) and !mobs.walked[i])
            .{ art_mobs_collie.crouch.get(dir), 0 }
        else
            .{ art_mobs_collie.trot.get(dir), tick / timings.walk_ticks },
        .chase => .{ art_mobs_collie.trot.get(dir), tick / entities_mobs_cues.collie_run_ticks },
        .alert => .{
            art_mobs_collie.whistle.get(dir),
            @backingInt(art_mobs_collie.Whistle.lit) + blink,
        },
        .windup => switch (move) {
            .nip => .{ art_mobs_collie.crouch.get(dir), tick / timings.shiver_ticks % 2 },
            .drive => .{ art_mobs_collie.drive.get(dir), @backingInt(art_mobs_collie.Drive.wind) },
        },
        .lunge => switch (move) {
            .nip => .{ art_mobs_collie.nip.get(dir), @backingInt(art_mobs_collie.Nip.dart) },
            .drive => .{
                art_mobs_collie.drive.get(dir),
                @backingInt(art_mobs_collie.Drive.gallop) + gallop,
            },
        },
        .fetch => .{
            art_mobs_collie.drive.get(dir),
            @backingInt(art_mobs_collie.Drive.gallop) + gallop,
        },
        .recover => .{ art_mobs_collie.nip.get(dir), @backingInt(art_mobs_collie.Nip.recover) },
        .stagger => .{ art_mobs_collie.hurt.get(dir), @backingInt(art_mobs_collie.Hurt.hit) },
        .open => .{ art_mobs_collie.hurt.get(dir), @backingInt(art_mobs_collie.Hurt.dazed) },
        .down => .{
            timings.mirrored(art_mobs_collie.death, dir),
            timings.death_frame(mobs.row(i).death, mobs.timer[i], art_mobs_collie.death.frames),
        },
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .file => unreachable,
    };

    const x =
        mobs.pos[i][0] + mobs.row(i).size / 2 - art_mobs_crab.w * engine_shaders_layout.tile_px / 2;
    const cell = anim.cell(frame);
    const at = mobs.pos[i][1];
    return engine_sheet_cell.feet_up(
        engine_sheet_cell.sprite(x, at, cell, art_mobs_crab.w, 2),
        art_mobs_collie.feet_up,
    );
}
