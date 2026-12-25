//! word gets round: who sees the werewolf in his last body fell a foe is stiff with fear

// who stood as the last tick ended, nobody while he is not that wolf
stood: Mobs.Set = .empty,

const fixed = @import("engine:fixed.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Status = @import("../../../entity/Status.zig");
const Scene = @import("../../Scene.zig");
const player_form_wolf = @import("../../../player/form/wolf.zig");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const game_overworld = @import("../../../overworld.zig");
const world_grid = @import("../../../world/grid.zig");

const Word = @This();

const cover = &game_overworld.grids.cover;

/// a foe falls this near to him or it is not his doing, and is seen from so far
const his = fixed.sub(180);
const seen_from = fixed.sub(110);

/// after the mobs' turn and every blow of the tick
pub fn step(self: *Word, scene: Scene) void {
    const mobs = scene.mobs;
    const player = scene.player;
    var stands: Mobs.Set = .empty;
    if (player.form == .wolf and player_form_wolf.body_level(player) == wolf_pack.levels) {
        for (0..mobs.n) |i| if (mobs.alive(i)) stands.set(i);
    } else self.stood = .empty;
    var fell = self.stood.differenceWith(stands).iterator(.{});
    self.stood = stands;
    while (fell.next()) |i| {
        const near = i < mobs.n and fixed.within(mobs.feet(i), player.feet_middle(), his);
        if (near and !mobs.drowned(i)) spreads(scene, i);
    }
}

fn spreads(scene: Scene, dead: usize) void {
    const mobs = scene.mobs;
    const at = mobs.feet(dead);
    for (0..mobs.n) |i| {
        if (!mobs.alive(i) or mobs.asleep(i) or mobs.aloft(i)) continue;
        if (!fixed.within(mobs.feet(i), at, seen_from)) continue;
        if (!world_grid.Sight.clear(cover, fixed.px(mobs.feet(i)), fixed.px(at))) continue;
        scene.statuses.shock(.mob(i), Status.max_for(mobs.kind[i], .fearshock), 1);
    }
}

test {
    _ = @import("test_word.zig");
}
