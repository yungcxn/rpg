// the collie: its frames by what it does, and its sounds
const art = @import("../art.zig");
const Game = @import("../Game.zig");
const robots_mod = @import("../robots.zig");
const sfx = @import("../sfx.zig");
const common = @import("frames.zig");
const collie = @import("collie.zig");
const Dir = art.Dir;
const tile_px = art.tile_px;

const run_ticks = 4;
const gallop_ticks = 3;

comptime {
    const a = robots_mod.creatures.get(.collie).attacks;
    if (a.len != 2 or !a[0].parry or a[1].parry) {
        @compileError("Move no longer matches the collie row's attacks");
    }
}

pub const Move = enum(u8) { nip, drive };

pub const on_feet = blk: {
    const c = art.collie;
    var out: []const u32 = &.{};
    for ([_]art.Strips{ c.trot, c.crouch, c.nip, c.drive, c.hurt, c.whistle }) |m| {
        for ([_]Dir{ .down, .up, .right }) |d| for (0..m.get(d).frames) |f| {
            out = out ++ [_]u32{art.strip_cell(m.get(d), f)};
        };
    }

    break :blk out[0..out.len].*;
};

pub fn sprite(game: *const Game, i: usize) art.Sprite {
    const collie_art = art.collie;
    const robots = &game.robots;
    const dir = common.facing(robots.face[i]);
    const tick = game.tick;
    const move: Move = @fromBackingInt(@intCast(robots.pick[i]));
    const blink = (robots_mod.call_ticks -| robots.timer[i]) / common.call_blink_ticks % 2;
    const gallop = tick / gallop_ticks % 2;
    const anim: art.Strip, const frame: u32 = switch (robots.state[i]) {
        .patrol => .{ collie_art.trot.get(dir), tick / common.walk_ticks },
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
        .recover => .{ collie_art.nip.get(dir), @backingInt(collie_art.Nip.recover) },
        .stagger => .{ collie_art.hurt.get(dir), @backingInt(collie_art.Hurt.hit) },
        .open => .{ collie_art.hurt.get(dir), @backingInt(collie_art.Hurt.dazed) },
        .down => .{
            common.mirrored(collie_art.death, dir),
            common.death_frame(robots.row(i).death, robots.timer[i], collie_art.death.frames),
        },
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold => unreachable,
    };

    const x = robots.pos[i][0] + robots.row(i).size / 2 - collie_art.w * tile_px / 2;
    const cell = art.strip_cell(anim, frame);
    const at = robots.pos[i][1];
    return art.feet_up(art.sprite(x, at, cell, collie_art.w, 2), collie_art.feet_up);
}

pub fn sound(
    robots: *const robots_mod.Robots,
    i: usize,
    e: ?robots_mod.Event,
    tick: u32,
) ?sfx.Sfx {
    const move: Move = @fromBackingInt(@intCast(robots.pick[i]));
    const foot_ticks = 2 * run_ticks;
    const event = e orelse {
        if (robots.state[i] != .chase or tick % foot_ticks != 0) return null;
        return if (tick / foot_ticks % 2 == 0) .collie_trot else .collie_trot_b;
    };

    return switch (event) {
        .alert => .collie_whistle,
        .windup => if (move == .nip) .collie_tell else .collie_gather,
        .lunge => if (move == .nip) .collie_snap else .collie_gallop,
        .hiss, .bang, .vent, .ring, .plant, .burst, .lost, .cool, .fold, .wake => unreachable,
    };
}
