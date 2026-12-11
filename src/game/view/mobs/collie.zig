//! the collie as a sprite: its frames by what it does
const Game = @import("../../Game.zig");
const Mobs = @import("../../entities/Mobs.zig");
const timings = @import("../timings.zig");
const sounds = @import("../../entities/mobs/cues.zig");
const tile_px = engine.frame.tile_px;

const run_ticks = sounds.collie_run_ticks;
const gallop_ticks = 3;

comptime {
    const a = Mobs.kinds.get(.collie).attacks;
    if (a.len != 2 or !a[0].parry or a[1].parry) {
        @compileError("Move no longer matches the collie row's attacks");
    }
}

pub const Move = @import("../../entities/mobs/kinds.zig").CollieMove;
const art_collie = @import("../../art/mobs/collie.zig");
const engine = @import("engine");

pub const on_feet = timings.feet_cells(&.{}, &.{
    art_collie.trot,    art_collie.crouch, art_collie.nip, art_collie.drive, art_collie.hurt,
    art_collie.whistle,
});

pub fn lamp_open(mobs: *const Mobs, i: usize) bool {
    return mobs.kind[i] == .collie and mobs.quiet and mobs.state[i] == .patrol;
}

pub fn sprite(game: *const Game, i: usize) engine.frame.Sprite {
    const collie_art = art_collie;
    const mobs = &game.mobs;
    const dir = engine.Strip.facing(mobs.face[i]);
    const tick = game.tick;
    const move: Move = @fromBackingInt(@intCast(mobs.pick[i]));
    const blink = (Mobs.call_ticks -| mobs.timer[i]) / timings.call_blink_ticks % 2;
    const gallop = tick / gallop_ticks % 2;
    const anim: engine.Strip, const frame: u32 = switch (mobs.state[i]) {
        .patrol => if (lamp_open(mobs, i) and !mobs.walked[i])
            .{ collie_art.crouch.get(dir), 0 }
        else
            .{ collie_art.trot.get(dir), tick / timings.walk_ticks },
        .chase => .{ collie_art.trot.get(dir), tick / run_ticks },
        .alert => .{ collie_art.whistle.get(dir), @backingInt(collie_art.Whistle.lit) + blink },
        .windup => switch (move) {
            .nip => .{ collie_art.crouch.get(dir), tick / timings.shiver_ticks % 2 },
            .drive => .{ collie_art.drive.get(dir), @backingInt(collie_art.Drive.wind) },
        },
        .lunge => switch (move) {
            .nip => .{ collie_art.nip.get(dir), @backingInt(collie_art.Nip.dart) },
            .drive => .{ collie_art.drive.get(dir), @backingInt(collie_art.Drive.gallop) + gallop },
        },
        .fetch => .{ collie_art.drive.get(dir), @backingInt(collie_art.Drive.gallop) + gallop },
        .recover => .{ collie_art.nip.get(dir), @backingInt(collie_art.Nip.recover) },
        .stagger => .{ collie_art.hurt.get(dir), @backingInt(collie_art.Hurt.hit) },
        .open => .{ collie_art.hurt.get(dir), @backingInt(collie_art.Hurt.dazed) },
        .down => .{
            timings.mirrored(collie_art.death, dir),
            timings.death_frame(mobs.row(i).death, mobs.timer[i], collie_art.death.frames),
        },
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .file => unreachable,
    };

    const x = mobs.pos[i][0] + mobs.row(i).size / 2 - collie_art.w * tile_px / 2;
    const cell = anim.cell(frame);
    const at = mobs.pos[i][1];
    return engine.cell.feet_up(
        engine.cell.sprite(x, at, cell, collie_art.w, 2),
        collie_art.feet_up,
    );
}
