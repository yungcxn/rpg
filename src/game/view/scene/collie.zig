//! the collie as a sprite: its frames by what it does, and its sounds
// FIXME: stale since the sounds moved to machines/robots/sounds.zig: collie, crab and banger say
// "and its sounds" in their headers, import sfx unused, and collie and crab import themselves;
// and the CollieMove and CrabMove enums (what robots.pick means) live in that sounds file,
// where the machine rows should own them

const art = @import("../../art/art.zig");
const Game = @import("../../Game.zig");
const robots_mod = @import("../../machines/robots.zig");
const sfx = @import("../../audio/sfx.zig");
const common = @import("frames.zig");
const sounds = @import("../../machines/robots/sounds.zig");
const collie = @import("collie.zig");
const Dir = art.Dir;
const tile_px = art.tile_px;

const run_ticks = sounds.collie_run_ticks;
const gallop_ticks = 3;

comptime {
    const a = robots_mod.creatures.get(.collie).attacks;
    if (a.len != 2 or !a[0].parry or a[1].parry) {
        @compileError("Move no longer matches the collie row's attacks");
    }
}

pub const Move = sounds.CollieMove;

pub const on_feet = common.feet_cells(&.{}, &.{
    art.collie.trot,    art.collie.crouch, art.collie.nip, art.collie.drive, art.collie.hurt,
    art.collie.whistle,
});

pub fn lamp_open(robots: *const robots_mod.Robots, i: usize) bool {
    return robots.kind[i] == .collie and robots.quiet and robots.state[i] == .patrol;
}

pub fn sprite(game: *const Game, i: usize) art.Sprite {
    const collie_art = art.collie;
    const robots = &game.robots;
    const dir = art.facing(robots.face[i]);
    const tick = game.tick;
    const move: Move = @fromBackingInt(@intCast(robots.pick[i]));
    const blink = (robots_mod.call_ticks -| robots.timer[i]) / common.call_blink_ticks % 2;
    const gallop = tick / gallop_ticks % 2;
    const anim: art.Strip, const frame: u32 = switch (robots.state[i]) {
        .patrol => if (lamp_open(robots, i) and !robots.walked[i])
            .{ collie_art.crouch.get(dir), 0 }
        else
            .{ collie_art.trot.get(dir), tick / common.walk_ticks },
        .chase => .{ collie_art.trot.get(dir), tick / run_ticks },
        .alert => .{ collie_art.whistle.get(dir), @backingInt(collie_art.Whistle.lit) + blink },
        .windup => switch (move) {
            .nip => .{ collie_art.crouch.get(dir), tick / common.shiver_ticks % 2 },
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
            common.mirrored(collie_art.death, dir),
            common.death_frame(robots.row(i).death, robots.timer[i], collie_art.death.frames),
        },
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .file => unreachable,
    };

    const x = robots.pos[i][0] + robots.row(i).size / 2 - collie_art.w * tile_px / 2;
    const cell = art.strip_cell(anim, frame);
    const at = robots.pos[i][1];
    return art.feet_up(art.sprite(x, at, cell, collie_art.w, 2), collie_art.feet_up);
}
