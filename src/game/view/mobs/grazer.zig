//! the grazer as a sprite: its frames by what it does, facing the player or its lunge
const Game = @import("../../Game.zig");
const timings = @import("../timings.zig");
const view_mobs = @import("../mobs.zig");
const art_mobs = @import("../../art/mobs.zig");
const engine = @import("engine");

const grazer_center = 8;

pub fn sprite(game: *const Game, i: usize) engine.layout.Sprite {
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
    const step = game.tick / timings.walk_ticks % art_mobs.walk.len;
    const shiver = game.tick / timings.shiver_ticks % art_mobs.windup.len;
    var cell: engine.layout.Cell = @bitCast(switch (mobs.state[i]) {
        .patrol, .chase => if (view_mobs.called_lit(mobs, i))
            art_mobs.windup[0]
        else if (mobs.quiet and !mobs.walked[i])
            art_mobs.walk[0]
        else
            art_mobs.walk[step],
        .alert => art_mobs.alert,
        .blind => if (view_mobs.lamp_lost_dark(game.tick)) art_mobs.alert_dark else art_mobs.alert,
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
    return engine.cell.sprite(
        pos[0] - (width - 1) * engine.layout.tile_px / 2,
        pos[1],
        @bitCast(cell),
        width,
        1,
    );
}
