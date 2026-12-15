//! the vampire's change in and back on the world: its cues on their ticks, mist, red, light, shake

const Scene = @import("../Scene.zig");
const Player = @import("../../Player.zig");
const world_lighting = @import("../../world/lighting.zig");
const art_forms_vampire = @import("../../art/forms/vampire.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_cull = @import("engine:cull.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const recipes = @import("recipes");
const player_look = @import("../../player/look.zig");

const Cue = struct { tick: u32, sfx: recipes.Id };

const flare_tick = 40;
const sink_flash_tick = 14;

// on the beats of art_forms_vampire.change_in: heart and breath from the first curl, the creak
// in the deep one, the shimmer on the first white, the coat's snap and swell at the flare
pub const in_cues = [_]Cue{
    .{ .tick = 0, .sfx = .vamp_in_heart },
    .{ .tick = 12, .sfx = .vamp_in_creak },
    .{ .tick = 14, .sfx = .vamp_in_breath },
    .{ .tick = 24, .sfx = .vamp_in_flash },
    .{ .tick = flare_tick, .sfx = .vamp_in_flare },
    .{ .tick = flare_tick, .sfx = .vamp_in_swell },
    .{ .tick = 43, .sfx = .vamp_in_eyes },
    .{ .tick = 62, .sfx = .vamp_in_hiss },
};
pub const out_cues = [_]Cue{
    .{ .tick = 0, .sfx = .vamp_out_fold },
    .{ .tick = sink_flash_tick, .sfx = .vamp_out_flash },
    .{ .tick = 18, .sfx = .vamp_out_sigh },
    .{ .tick = 26, .sfx = .vamp_out_heart },
};

const pool_every = 3;
const flare_shake = 3;
const flare_blood = 12;
const flare_mist = 14;
const flash_mist = 6;
const chest_up = 20;
const mist_up = 2;
// the mist sorts by its ground row: below the sprite's bottom row it is drawn over the coat
const mist_front = 3;
const eyes_up = 33;
const flash_radius = 56;
const flash_color = 0xd8e4ff;
const eyes_radius = 12;
const eyes_color = 0xc01828;

pub fn active(player: *const Player) bool {
    if (player.mode != .morph) return false;
    return player.morph_to == .vampire or (player.form == .vampire and player.morph_to == .human);
}

// the change's own tick, as Player.frame reads it
fn tick(player: *const Player) u32 {
    return player.mode_ticks -| 1;
}

fn frame(player: *const Player) art_forms_vampire.Frame {
    const beats = player.change_beats().?;
    return @fromBackingInt(@intCast(beats[EngineSheetStrip.beat_at(beats, tick(player))].frame));
}

fn flashing(shown: art_forms_vampire.Frame) bool {
    return shown == .deep_flash or shown == .risen_flash or shown == .flare_flash;
}

// after the player's update, every tick of a vampire change
pub fn step(scene: Scene) void {
    if (!active(scene.player)) return;
    const into = scene.player.morph_to == .vampire;
    const now = tick(scene.player);
    for (if (into) &in_cues else &out_cues) |cue| if (cue.tick == now) scene.sounds.insert(cue.sfx);

    const feet = scene.player.feet_middle();
    const shown = frame(scene.player);
    const pool = @Vector(2, f32){
        feet[0],
        engine_cull.bottom(player_look.sprite(scene.player)) + mist_front,
    };
    const pooling = shown == .curl or shown == .deep or (!into and shown == .deep_flash);
    if (pooling and now % pool_every == 0) scene.parts.burst(.mist, pool, mist_up, 2, 0.35, 0.02);
    if (into and now == flare_tick) {
        scene.parts.burst(.mist, pool, mist_up, flare_mist, 1.1, 0.05);
        scene.parts.burst(.blood, feet, chest_up, flare_blood, 1.3, 0.35);
        scene.juice.shake = @max(scene.juice.shake, flare_shake);
    }
    const sink_flash = !into and now == sink_flash_tick;
    if (sink_flash) scene.parts.burst(.mist, pool, mist_up, flash_mist, 0.8, 0.05);
}

// the change's light: white on the flashes, the eyes' red from the flare on (into the form)
pub fn light(
    player: *const Player,
    hour: f32,
    sprite: engine_shaders_layout.Sprite,
) ?engine_shaders_layout.Light {
    if (!active(player)) return null;
    const ground = @Vector(2, f32){
        sprite.x + engine_shaders_layout.tile_px / 2,
        engine_cull.bottom(sprite) - 1,
    };
    const shown = frame(player);
    if (flashing(shown)) return .{
        .x = ground[0],
        .y = ground[1],
        .radius = flash_radius,
        .color = flash_color,
        .height = chest_up,
    };
    const lit = shown == .flare or shown == .billow or shown == .settle or shown == .stand;
    if (!lit or player.morph_to != .vampire) return null;
    return .{
        .x = ground[0],
        .y = ground[1],
        .radius = eyes_radius,
        .color = world_lighting.by_night(eyes_color, hour),
        .height = eyes_up,
    };
}

// the cues sit inside their change, each sound plays once, the flare's on its frame's first tick
comptime {
    const in_len = EngineSheetStrip.ticks_of(&art_forms_vampire.change_in);
    const out_len = EngineSheetStrip.ticks_of(&art_forms_vampire.change_out);
    for (in_cues) |cue| {
        if (cue.tick >= in_len) @compileError(@tagName(cue.sfx) ++ ": past the change");
    }
    for (out_cues) |cue| {
        if (cue.tick >= out_len) @compileError(@tagName(cue.sfx) ++ ": past the change");
    }
    const all = in_cues ++ out_cues;
    for (all, 0..) |first, i| for (all[i + 1 ..]) |second| {
        if (first.sfx == second.sfx) @compileError(@tagName(first.sfx) ++ ": cued twice");
    };
    const beats = &art_forms_vampire.change_in;
    const at = EngineSheetStrip.beat_at(beats, flare_tick);
    const missed = art_forms_vampire.frame_of(beats[at]) != .flare or
        EngineSheetStrip.start_of(beats, at) != flare_tick;
    if (missed) @compileError("the flare's cues miss the flare frame's first tick");
}
