//! the way through a hollow giant: he walks in, the dark closes, he walks out of its other end

const std = @import("std");
const Scene = @import("../Scene.zig");
const Player = @import("../../Player.zig");
const Passing = @import("../../player/Passing.zig");
const Mobs = @import("../../entity/Mobs.zig");
const hollows = @import("../../overworld/hollows.zig");
const game_overworld = @import("../../overworld.zig");
const world_grid = @import("../../world/grid.zig");
const fixed = @import("engine:fixed.zig");

const chest_up = 10;
// px, the dark's ring closed whole
const closed_ring = 1;

/// takes over his steps while he passes; true on the tick he stands at the other end
pub fn step(scene: Scene, passing: *?Passing, input: *Player.Input) bool {
    const player = scene.player;
    if (passing.* == null) {
        const from = goes_in(player, input.*) orelse return false;
        passing.* = .{ .from = from };
    }
    const now = &passing.*.?;
    if (now.is_over()) {
        passing.* = null;
        return false;
    }
    const cuts = now.cuts();
    if (cuts) come_out(scene, hollows.other(now.from));
    const end = hollows.ends[if (now.is_through()) hollows.other(now.from) else now.from];
    const inward = end.way.inward();
    walk(input, if (now.is_through()) -inward else inward);
    if (now.strength()) |strength| {
        const at = fixed.to_float(player.feet_middle());
        scene.juice.focus.hold(.hollow, .{ at[0], at[1] - chest_up }, strength);
        scene.juice.focus.clear = closed_ring;
    }
    now.ticks += 1;
    return cuts;
}

// his own legs carry him, the hands rest
fn walk(input: *Player.Input, y: i2) void {
    input.* = .{
        .y = y,
        .run = input.run,
        .wade = input.wade,
        .tired = input.tired,
        .pace = input.pace,
        .acts = input.acts,
    };
}

fn goes_in(player: *const Player, input: Player.Input) ?u8 {
    const is_free = switch (player.mode) {
        .idle, .walk, .run, .roll => player.ledge_hop == null and player.grip == null,
        .attack, .morph, .swap => false,
    };
    if (!is_free or input.y == 0) return null;
    const tile = game_overworld.tile_index(fixed.px(player.feet_middle()));
    const end = hollows.inside(tile % world_grid.w, tile / world_grid.w) orelse return null;
    return if (input.y == hollows.ends[end].way.inward()) @intCast(end) else null;
}

fn come_out(scene: Scene, end: usize) void {
    const player = scene.player;
    const from = hollows.ends[hollows.other(end)];
    const middle = Mobs.tile_mid(hollows.threshold(end));
    const feet = player.feet_middle();
    // the two floors lie in one column
    std.debug.assert(from.x == hollows.ends[end].x);
    player.set_mode(.idle);
    player.trail_len = 0;
    player.place(player.pos + @Vector(2, i32){ 0, middle[1] - feet[1] });
    scene.statuses.carried(.player);
    scene.mobs.target_was = null;
    // a rewind never runs through the wood
    scene.worn.home.forget();
    scene.lamp.* = .{};
}

test {
    _ = @import("test_hollow.zig");
}
