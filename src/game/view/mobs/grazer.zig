//! the grazer as a sprite: its frames by what it does, facing the player or its lunge

const art = @import("../../art/art.zig");
const Game = @import("../../Game.zig");
const timings = @import("../timings.zig");
const shared = @import("../mobs.zig");

const tile_px = art.tile_px;
const grazer_center = 8;

pub fn sprite(game: *const Game, i: usize) art.Sprite {
    const mobs = &game.mobs;
    const pos = mobs.pos[i];
    const me = game.player.feet();
    const lunge_left = mobs.aim[i][0] < 0;
    const turning = game.tick / mobs.row(i).lawn.?.turn_ticks % 2 == 0;
    const left = if (mobs.state[i] == .lunge)
        lunge_left
    else if (mobs.state[i] == .blind)
        turning
    else
        me[0] + me[2] / 2 < pos[0] + grazer_center;
    const step = game.tick / timings.walk_ticks % art.mob.walk.len;
    const shiver = game.tick / timings.shiver_ticks % art.mob.windup.len;
    var cell: art.Cell = @bitCast(switch (mobs.state[i]) {
        .patrol, .chase => if (shared.called_lit(mobs, i))
            art.mob.windup[0]
        else if (mobs.quiet and !mobs.walked[i])
            art.mob.walk[0]
        else
            art.mob.walk[step],
        .alert => art.mob.alert,
        .blind => if (shared.lamp_lost_dark(game.tick)) art.mob.alert_dark else art.mob.alert,
        .windup => art.mob.windup[shiver],
        .lunge => art.mob.lunge,
        .recover => art.mob.recover,
        .stagger, .open => art.mob.stagger,
        .down => art.mob.wreck,
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .roll, .fetch, .file => unreachable,
    });

    cell.flip = left;
    const width = art.mob.w;
    return art.sprite(pos[0] - (width - 1) * tile_px / 2, pos[1], @bitCast(cell), width, 1);
}
