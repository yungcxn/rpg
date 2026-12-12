//! the vampire's change in and back on the world: its cues on their ticks, mist, red, light, shake

const std = @import("std");
const Game = @import("../../Game.zig");
const overworld = @import("../../world/overworld.zig");
const lighting = @import("../../world/lighting.zig");
const art_vampire = @import("../../art/forms/vampire.zig");
const engine = @import("engine");
const recipes = @import("recipes");
const terrain = @import("../../world/overworld/terrain.zig");
const player_look = @import("../../player/look.zig");

const Cue = struct { tick: u32, sfx: recipes.Id };

// on the beats of art_vampire.change_in: heart and breath from the first curl, the creak in the
// deep one, the shimmer on the first white, the coat's snap and swell at the flare
pub const in_cues = [_]Cue{
    .{ .tick = 0, .sfx = .vamp_in_heart },
    .{ .tick = 12, .sfx = .vamp_in_creak },
    .{ .tick = 14, .sfx = .vamp_in_breath },
    .{ .tick = 24, .sfx = .vamp_in_flash },
    .{ .tick = 40, .sfx = .vamp_in_flare },
    .{ .tick = 40, .sfx = .vamp_in_swell },
    .{ .tick = 43, .sfx = .vamp_in_eyes },
    .{ .tick = 62, .sfx = .vamp_in_hiss },
};
pub const out_cues = [_]Cue{
    .{ .tick = 0, .sfx = .vamp_out_fold },
    .{ .tick = 14, .sfx = .vamp_out_flash },
    .{ .tick = 18, .sfx = .vamp_out_sigh },
    .{ .tick = 26, .sfx = .vamp_out_heart },
};

const pool_every = 3;
const flare_tick = 40;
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

pub fn active(game: *const Game) bool {
    const p = &game.player;
    if (p.mode != .morph) return false;
    return p.morph_to == .vampire or (p.form == .vampire and p.morph_to == .human);
}

// the change's own tick, as Player.frame reads it
fn tick(game: *const Game) u32 {
    return game.player.mode_ticks -| 1;
}

fn frame(game: *const Game) art_vampire.Frame {
    const beats = game.player.change_beats().?;
    return @fromBackingInt(@intCast(beats[engine.Strip.beat_at(beats, tick(game))].frame));
}

fn flashing(f: art_vampire.Frame) bool {
    return f == .deep_flash or f == .risen_flash or f == .flare_flash;
}

// after the player's update, every tick of a vampire change
pub fn step(game: *Game) void {
    if (!active(game)) return;
    const into = game.player.morph_to == .vampire;
    const t = tick(game);
    for (if (into) &in_cues else &out_cues) |c| if (c.tick == t) game.sounds.insert(c.sfx);

    const feet = game.player.feet_middle();
    const f = frame(game);
    const pool = @Vector(2, f32){
        feet[0],
        engine.cull.bottom(player_look.sprite(&game.player)) + mist_front,
    };
    const pooling = f == .curl or f == .deep or (!into and f == .deep_flash);
    if (pooling and t % pool_every == 0) game.parts.burst(.mist, pool, mist_up, 2, 0.35, 0.02);
    if (into and t == flare_tick) {
        game.parts.burst(.mist, pool, mist_up, flare_mist, 1.1, 0.05);
        game.parts.burst(.blood, feet, chest_up, flare_blood, 1.3, 0.35);
        game.shake = @max(game.shake, flare_shake);
    }
    const sink_flash = !into and t == out_cues[1].tick;
    if (sink_flash) game.parts.burst(.mist, pool, mist_up, flash_mist, 0.8, 0.05);
}

// the change's light: white on the flashes, the eyes' red from the flare on (into the form)
pub fn light(game: *const Game, me: engine.layout.Sprite) ?engine.layout.Light {
    if (!active(game)) return null;
    const ground = @Vector(2, f32){ me.x + engine.layout.tile_px / 2, engine.cull.bottom(me) - 1 };
    const f = frame(game);
    if (flashing(f)) return .{
        .x = ground[0],
        .y = ground[1],
        .radius = flash_radius,
        .color = flash_color,
        .height = chest_up,
    };
    const lit = f == .flare or f == .billow or f == .settle or f == .stand;
    if (!lit or game.player.morph_to != .vampire) return null;
    return .{
        .x = ground[0],
        .y = ground[1],
        .radius = eyes_radius,
        .color = lighting.by_night(eyes_color, game.hour()),
        .height = eyes_up,
    };
}

// FIXME: both tests check comptime tables (the cues, the beats): a comptime block fails the
// build instead of the gate; flare_tick restates in_cues' 40, and step reads out_cues[1] by
// index: name those cue ticks once
test "the cues sit inside their change and each sound plays once" {
    const in_len = engine.Strip.ticks_of(&art_vampire.change_in);
    const out_len = engine.Strip.ticks_of(&art_vampire.change_out);
    for (in_cues) |c| try std.testing.expect(c.tick < in_len);
    for (out_cues) |c| try std.testing.expect(c.tick < out_len);
    const all = in_cues ++ out_cues;
    for (all, 0..) |a, i| for (all[i + 1 ..]) |b| try std.testing.expect(a.sfx != b.sfx);
}

test "the flare's cues land on the first tick of the flare frame" {
    const beats = &art_vampire.change_in;
    const at = engine.Strip.beat_at(beats, flare_tick);
    try std.testing.expectEqual(art_vampire.Frame.flare, art_vampire.frame_of(beats[at]));
    try std.testing.expectEqual(@as(u32, flare_tick), engine.Strip.start_of(beats, at));
}
