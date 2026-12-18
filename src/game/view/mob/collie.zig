//! the collie as a sprite: its frames by what it does
const EntityMobs = @import("../../entity/Mobs.zig");
const timing = @import("../timing.zig");
const entity_mob_collie = @import("../../entity/mob/collie.zig");
const art_mob_collie = @import("../../art/mob/collie.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const EntityMobHerd = @import("../../entity/mob/Herd.zig");
const art_mob_crab = @import("../../art/mob/crab.zig");
const Seen = @import("Seen.zig");

pub const eye = [3]f32{ 16, 25, 8 };
pub const tiles = [2]usize{ art_mob_crab.w, 2 };

const gallop_ticks = 3;

comptime {
    const attacks = entity_mob_collie.row.attacks;
    const nip_then_drive = attacks.len == 2 and attacks[0].parry and !attacks[1].parry;
    if (!nip_then_drive) @compileError("Move no longer matches the collie row's attacks");
}

pub const on_feet = timing.feet_cells(&.{}, &.{
    art_mob_collie.trot,
    art_mob_collie.crouch,
    art_mob_collie.nip,
    art_mob_collie.drive,
    art_mob_collie.hurt,
    art_mob_collie.whistle,
});

pub fn lamp_open(mobs: *const EntityMobs, i: usize) bool {
    return mobs.kind[i] == .collie and mobs.quiet and mobs.state[i] == .patrol;
}

pub fn sprite(seen: Seen, i: usize) engine_shader_layout.Sprite {
    const mobs = seen.mobs;
    const tick = seen.tick;
    const dir = EngineSheetStrip.facing(mobs.face[i]);
    const move: entity_mob_collie.Move = @fromBackingInt(@intCast(mobs.pick[i]));
    const blink = (EntityMobHerd.call_ticks -| mobs.timer[i]) / timing.call_blink_ticks % 2;
    const gallop = tick / gallop_ticks % 2;
    const anim: EngineSheetStrip, const frame: u32 = switch (mobs.state[i]) {
        .patrol => if (lamp_open(mobs, i) and !mobs.walked[i])
            .{ art_mob_collie.crouch.get(dir), 0 }
        else
            .{ art_mob_collie.trot.get(dir), tick / timing.walk_ticks },
        .chase => .{ art_mob_collie.trot.get(dir), tick / entity_mob_collie.run_ticks },
        .alert => .{
            art_mob_collie.whistle.get(dir),
            @backingInt(art_mob_collie.Whistle.lit) + blink,
        },
        .windup => switch (move) {
            .nip => .{ art_mob_collie.crouch.get(dir), tick / timing.shiver_ticks % 2 },
            .drive => .{ art_mob_collie.drive.get(dir), @backingInt(art_mob_collie.Drive.wind) },
        },
        .lunge => switch (move) {
            .nip => .{ art_mob_collie.nip.get(dir), @backingInt(art_mob_collie.Nip.dart) },
            .drive => .{
                art_mob_collie.drive.get(dir),
                @backingInt(art_mob_collie.Drive.gallop) + gallop,
            },
        },
        .fetch => .{
            art_mob_collie.drive.get(dir),
            @backingInt(art_mob_collie.Drive.gallop) + gallop,
        },
        .recover => .{ art_mob_collie.nip.get(dir), @backingInt(art_mob_collie.Nip.recover) },
        .stagger => .{ art_mob_collie.hurt.get(dir), @backingInt(art_mob_collie.Hurt.hit) },
        .open => .{ art_mob_collie.hurt.get(dir), @backingInt(art_mob_collie.Hurt.dazed) },
        .down => .{
            EngineSheetStrip.mirrored(art_mob_collie.death, dir),
            EngineSheetStrip.countdown_frame(
                mobs.row(i).death,
                mobs.timer[i],
                art_mob_collie.death.frames,
            ),
        },
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .file => unreachable,
    };

    const x =
        mobs.drawn_at(i)[0] + (mobs.size_px(i) - art_mob_crab.w * engine_shader_layout.tile_px) / 2;
    const cell = anim.cell(frame);
    const at = mobs.drawn_at(i)[1];
    return engine_sheet_cell.feet_up(
        engine_sheet_cell.sprite(x, at, cell, art_mob_crab.w, 2),
        art_mob_collie.feet_up,
    );
}
