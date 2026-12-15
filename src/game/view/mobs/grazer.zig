//! the grazer as a sprite: its frames by what it does, facing the player or its lunge
const timings = @import("../timings.zig");
const lamp = @import("lamp.zig");
const art_mobs = @import("../../art/mobs.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const Seen = @import("Seen.zig");

const grazer_center = 8;

pub const eye = [3]f32{ 8, 15, 8 };
pub const tiles = [2]usize{ art_mobs.w, 1 };
pub const on_feet = art_mobs.walk ++ [_]u32{
    art_mobs.alert,   art_mobs.windup[0], art_mobs.windup[1],
    art_mobs.recover, art_mobs.stagger,
};

pub fn sprite(seen: Seen, i: usize) engine_shaders_layout.Sprite {
    const mobs = seen.mobs;
    const tick = seen.tick;
    const pos = mobs.pos[i];
    const feet = seen.player.feet();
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
