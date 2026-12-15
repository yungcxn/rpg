//! the grazer as a sprite: its frames by what it does, facing the player or its lunge
const timings = @import("../timings.zig");
const lamp = @import("lamp.zig");
const art_mobs = @import("../../art/mobs.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const EntitiesMobs = @import("../../entities/Mobs.zig");
const Player = @import("../../Player.zig");

const grazer_center = 8;

pub fn sprite(
    mobs: *const EntitiesMobs,
    player: *const Player,
    tick: u32,
    i: usize,
) engine_shaders_layout.Sprite {
    const pos = mobs.pos[i];
    const feet = player.feet();
    const lunge_left = mobs.aim[i][0] < 0;
    const turning = tick / mobs.row(i).lawn.?.turn_ticks % 2 == 0;
    const left = switch (mobs.state[i]) {
        .lunge => lunge_left,
        .blind => turning,
        else => feet[0] + feet[2] / 2 < pos[0] + grazer_center,
    };
    const step = tick / timings.walk_ticks % art_mobs.walk.len;
    const shiver = tick / timings.shiver_ticks % art_mobs.windup.len;
    var cell: engine_shaders_layout.Cell = @bitCast(switch (mobs.state[i]) {
        .patrol, .chase => cell: {
            if (lamp.called_lit(mobs, i)) break :cell art_mobs.windup[0];
            if (mobs.quiet and !mobs.walked[i]) break :cell art_mobs.walk[0];
            break :cell art_mobs.walk[step];
        },
        .alert => art_mobs.alert,
        .blind => if (lamp.lost_dark(tick)) art_mobs.alert_dark else art_mobs.alert,
        .windup => art_mobs.windup[shiver],
        .lunge => art_mobs.lunge,
        .recover => art_mobs.recover,
        .stagger, .open => art_mobs.stagger,
        .down => art_mobs.wreck,
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .roll, .fetch, .file => unreachable,
    });

    cell.flip = left;
    const width = art_mobs.w;
    return engine_sheet_cell.sprite(
        pos[0] - (width - 1) * engine_shaders_layout.tile_px / 2,
        pos[1],
        @bitCast(cell),
        width,
        1,
    );
}
