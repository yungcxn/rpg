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
const struggle_ticks = 8;
const struggle_drops = 4;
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
    const closes = now > line.*;
    const moved = game_overworld.grids.tidal.between(@min(now, line.*), @max(now, line.*));
    line.* = now;
    for (moved) |tile| solid.setValue(tile, closes);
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
    input.* = .{ .wade = true, .drops_load = true };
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
    return takes(scene, player.feet_middle());
}

// the flood closed the tile round these feet and stands deep over them
fn takes(scene: Scene, feet: @Vector(2, i32)) bool {
    const at = fixed.px(feet);
    const tile = game_overworld.tile_index(at);
    if (!scene.solid.isSet(tile) or game_overworld.grids.solid.isSet(tile)) return false;
    return scene.wetness.depth(at) > deep_from * Wet.step;
}

/// a mob the flood has: held as he is, then under with a splash, beaten; true: it has no turn
pub fn drown_mob(scene: Scene, i: usize) bool {
    const mobs = scene.mobs;
    if (!mobs.alive(i)) return mobs.drowned(i);
    const feet = mobs.feet(i);
    const held = &mobs.flood[i];
    if (held.* == 0) {
        if (!takes(scene, feet)) return false;
        // pushed nowhere: its own feet
        _ = mobs.stagger(i, feet);
        scene.play_from(.splash, feet, 0);
    }
    const waterline = feet - fixed.from_px(.{ 0, layout.max_dip });
    if (held.* % struggle_ticks == 0) {
        mobs.jolted[i] = scene.tick;
        scene.parts.burst(.drop, waterline, 1, struggle_drops, 0.6, 1.2);
    }
    held.* += 1;
    if (held.* <= Drowning.held_ticks) return true;
    scene.parts.burst(.drop, waterline, 1, splash_drops, 1.0, 1.9);
    scene.play_from(.splash, feet, 0);
    scene.numbers.end_mob(@intCast(i), mobs.drawn_middle(i));
    scene.statuses.clear(.mob(i));
    mobs.drown(i);
    return true;
}

test {
    _ = @import("test_tide.zig");
}
