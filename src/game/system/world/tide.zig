//! the tide where he walks: deep water closes tiles, light water slows, the flood drowns him

const std = @import("std");
const Scene = @import("../Scene.zig");
const Player = @import("../../Player.zig");
const Drowning = @import("../../player/Drowning.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Wet = @import("../../overworld/Wet.zig");
const health = @import("../../player/health.zig");
const hp = @import("../../fight/hp.zig");
const game_overworld = @import("../../overworld.zig");
const world_grid = @import("../../world/grid.zig");
const elsewhere = @import("elsewhere.zig");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");

/// steps of water over the ground (layout.Floor): from here on it slows him, and takes him; where
/// the light water is drawn dark (engine shader/water.zig)
const slow_from = 10;
pub const deep_from = 30;

const chest_up = 10;
// px, the dark's ring closed whole
const closed_ring = 1;
const reeling = @Vector(2, i32){ 0, fixed.sub(0.3) };
const splash_drops = 30;
// the middle of a px, so no part of a step shows
const on_px = @Vector(2, i32){ 0, fixed.sub(0.5) };

pub fn slows(scene: Scene) bool {
    const at = fixed.px(scene.player.feet_middle());
    if (game_overworld.grids.shallow.isSet(game_overworld.tile_index(at))) return true;
    return scene.wetness.depth(at) > slow_from * Wet.step;
}

/// closes the tiles now under deep water, opens those that came out of it. `line`: every tile
/// lower than it is closed
pub fn close(solid: *world_grid.Tiles.Solid, line: *u8, sea: i32) void {
    const now: u8 = @intCast(std.math.clamp(
        @divFloor(sea, Wet.step) - deep_from,
        0,
        layout.Floor.land - 1,
    ));
    if (now == line.*) return;
    const low = @min(now, line.*);
    const high = @max(now, line.*);
    const closes = now > line.*;
    line.* = now;

    const lanes = 64;
    const heights = &game_overworld.grids.high;
    const walls = &game_overworld.grids.solid;
    const full = heights.len / lanes * lanes;
    var first: usize = 0;
    while (first < heights.len) : (first += lanes) {
        const some: @Vector(lanes, u8) = if (first < full)
            heights[first..][0..lanes].*
        else // past the last tile: dry
            heights[full..].* ++ @as([full + lanes - heights.len]u8, @splat(layout.Floor.land));
        const from_low: u64 = @bitCast(some >= @as(@Vector(lanes, u8), @splat(low)));
        const to_high: u64 = @bitCast(some < @as(@Vector(lanes, u8), @splat(high)));
        var changed = from_low & to_high;
        while (changed != 0) : (changed &= changed - 1) {
            const tile = first + @ctz(changed);
            solid.setValue(tile, closes or walls.isSet(tile));
        }
    }
}

/// notes the dry ground he stands on, where it is open to both sides (never half on a rail)
pub fn remember(scene: Scene, dry: *usize) void {
    const tile = game_overworld.tile_index(fixed.px(scene.player.feet_middle()));
    for ([_]usize{ tile -| 1, tile, tile + 1 }) |at| {
        const is_dry = game_overworld.grids.high[at] == layout.Floor.land;
        if (!is_dry or scene.solid.isSet(at)) return;
    }
    dry.* = tile;
}

/// holds him while the flood has him; true on the tick he stands on the `dry` tile again
pub fn drown(scene: Scene, drowning: *?Drowning, dry: usize, input: *Player.Input) bool {
    const player = scene.player;
    if (drowning.* == null) {
        if (!is_caught(scene)) return false;
        drowning.* = .{ .at = fixed.from_px(fixed.px(player.pos)) + on_px };
        player.set_mode(.idle);
        player.buffered = .none;
        // nothing hits him under water, nor as he comes to
        scene.vitals.hurt_cool = Drowning.whole_ticks + health.hurt_ticks;
        scene.cue(.hurt, scene.kit().hurt, 0);
        scene.sounds.insert(.splash);
    }
    const now = &drowning.*.?;
    if (now.is_over()) {
        drowning.* = null;
        return false;
    }
    input.* = .{ .wade = true };
    if (now.goes_under()) {
        const waterline = player.feet_middle() - fixed.from_px(.{ 0, layout.max_dip });
        scene.parts.burst(.drop, waterline, 1, splash_drops, 1.0, 1.9);
        scene.sounds.insert(.splash);
    }
    const cuts = now.cuts();
    if (cuts) {
        const ground = Mobs.tile_mid(.{
            @intCast(dry % world_grid.w),
            @intCast(dry / world_grid.w),
        });
        elsewhere.put(scene, player.pos + ground - player.feet_middle());
        // a little life, never the last of it
        const left = scene.vitals.health -| hp.half_heart;
        scene.vitals.health = @max(left, @min(scene.vitals.health, 1));
    } else if (now.ticks < Drowning.comes_up) {
        // the body reels, the reeling moves him nowhere
        player.place(now.at - reeling);
        player.knock = reeling;
    }
    if (now.strength()) |strength| {
        const at = fixed.to_float(player.feet_middle());
        scene.juice.focus.hold(.hollow, .{ at[0], at[1] - chest_up }, strength);
        scene.juice.focus.clear = closed_ring;
    }
    now.ticks += 1;
    return cuts;
}

fn is_caught(scene: Scene) bool {
    const player = scene.player;
    if (player.mode == .morph or player.grip != null or player.ledge_hop != null) return false;
    const at = fixed.px(player.feet_middle());
    const tile = game_overworld.tile_index(at);
    if (!scene.solid.isSet(tile) or game_overworld.grids.solid.isSet(tile)) return false;
    return scene.wetness.depth(at) > deep_from * Wet.step;
}

test {
    _ = @import("test_tide.zig");
}
