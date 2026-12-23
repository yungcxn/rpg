//! the grazer as a sprite: its frames by what it does, facing the player or its lunge
const fixed = @import("engine:fixed.zig");
const timing = @import("../timing.zig");
const lamp = @import("lamp.zig");
const art_mob = @import("../../art/mob.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const MobSeen = @import("Seen.zig");

const grazer_center = 8;

pub const eye = [3]f32{ 8, 15, 8 };
pub const tiles = [2]usize{ art_mob.w, 1 };
pub const on_feet = art_mob.walk ++ [_]u32{
    art_mob.alert,   art_mob.windup[0], art_mob.windup[1],
    art_mob.recover, art_mob.stagger,
};

pub fn sprite(seen: MobSeen, i: usize) layout.Sprite {
    const mobs = seen.mobs;
    const tick = seen.tick;
    const pos = mobs.drawn_at(i);
    const feet = fixed.to_float(fixed.middle(seen.player.feet()));
    const lunge_left = mobs.aim[i][0] < 0;
    const turning = tick / mobs.row(i).lawn.?.turn_ticks % 2 == 0;
    const left = switch (mobs.state[i]) {
        .lunge => lunge_left,
        .blind => turning,
        else => feet[0] < pos[0] + grazer_center,
    };
    const step = tick / timing.walk_ticks % art_mob.walk.len;
    const shiver = tick / timing.shiver_ticks % art_mob.windup.len;
    var sheet_cell: layout.Cell = @bitCast(switch (mobs.state[i]) {
        .patrol, .chase => sheet_cell: {
            if (lamp.called_lit(mobs, i)) break :sheet_cell art_mob.windup[0];
            if (mobs.quiet and !mobs.walked[i]) break :sheet_cell art_mob.walk[0];
            break :sheet_cell art_mob.walk[step];
        },
        .alert => art_mob.alert,
        .blind => if (lamp.lost_dark(tick)) art_mob.alert_dark else art_mob.alert,
        .windup => art_mob.windup[shiver],
        .lunge => art_mob.lunge,
        .recover => art_mob.recover,
        .stagger, .open => art_mob.stagger,
        .down => art_mob.wreck,
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .roll, .fetch, .file, .own => unreachable,
    });

    sheet_cell.flip = left;
    const width = art_mob.w;
    return cell.sprite(
        pos[0] - (width - 1) * layout.tile_px / 2,
        pos[1],
        @bitCast(sheet_cell),
        width,
        1,
    );
}
