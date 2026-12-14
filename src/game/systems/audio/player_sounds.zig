//! the player's own body sounds: footfalls, turns, growls and breath (the recipes:
// audio/recipes/player.zig)

const std = @import("std");
const particles = @import("../fx/particles.zig");
const combat = @import("../../fight/combat.zig");
const kit = @import("../../audio/kit.zig");
const Game = @import("../../Game.zig");
const engine = @import("engine");
const game_sound = @import("sound.zig");
const player_look = @import("../../player/look.zig");
const test_util = @import("../test_util.zig");
const overworld = @import("../../world/overworld.zig");

const wander_salt = 0x500;
const growl_salt = 0x600;
const step_pan = 6;
const foot_b_pitch = 6;
const turn_gain = 170;
const settle_gain = 140;
const pivot_gain = 90;
const charge_step_gain = 150;
const growl_every = 30;
const growl_rise = 10;
pub const growl_top = 40;
const growl_gain = 200;
const idle_growl_odds = 6;
const idle_growl_gain = 110;
const idle_growl_pitch = -20;
const pant_every = 18;
pub const step_wander = 5;
pub const hit_wander = 16;
pub const step_quiet = 6;
pub const wet_ground = 0.3;
pub const winded_ticks = 3 * engine.layout.ticks_per_second;
pub const winded_after = 3 * engine.layout.ticks_per_second;

pub fn step_sound(game: *Game, foot: u1, scale: u8) void {
    game.stepped_at = game.tick;
    game.foot_next = ~foot;
    const tile = game.tile_under_feet();
    const wet = game.vitals.wetness > wet_ground;
    const ground = kit.ground_of(overworld.baked.surface[tile], wet, overworld.baked.shallow[tile]);
    const cue = game_sound.sound_kit(game).step.get(ground);
    const off: i16 = wander(game, step_wander);
    const pan = body_pan(game, if (foot == 0) -step_pan else step_pan);
    const pitch: i8 = @intCast(std.math.clamp(cue.pitch + off, -127, 127));
    const gain: u8 = @intCast(@as(u16, cue.gain) * scale / engine.Mixer.full);
    if (gain > 0) {
        const sound = cue.own orelse kit.steps.get(ground)[foot];
        game_sound.put(game, sound, gain, pan, pitch);
    }
    const low = @as(i16, foot) * foot_b_pitch;
    if (cue.layer) |layer| game_sound.put(game, layer, scale, pan, @intCast(off - low));
}

pub fn body_pan(game: *const Game, pan: i8) i8 {
    return switch (game.player.dir) {
        .up => pan,
        .down => -pan,
        .left, .right => 0,
    };
}

pub fn wander(game: *const Game, comptime most: u8) i8 {
    const roll = engine.Rng.hash(game.tick, wander_salt +% @as(u32, @intCast(game.sounds.count())));
    return @intCast(@as(i16, @intCast(roll % (2 * most + 1))) - most);
}

pub fn charge_growl(game: *Game) void {
    const player = &game.player;
    const growl = game_sound.sound_kit(game).growl orelse return;
    if (player.mode != .attack or player.move != .charge) return;
    const held = player.mode_ticks - combat.spec(player.fighter(), player.charge_from).windup;
    if (held % growl_every != 0) return;
    const pitch: i8 = @intCast(@min(held / growl_every * growl_rise, growl_top));
    game_sound.put(game, growl, growl_gain, 0, pitch);
}

// a blade's held charge comes full: a small ring (the view glints its tip)
pub fn charge_ready(game: *Game) void {
    if (game.player.charge_full_for() == 0) game.sounds.insert(.blade_ready);
}

pub fn breathe(game: *Game, ran: u16) void {
    const voice = game_sound.sound_kit(game);
    if (game.player.mode != .idle) {
        game.vitals.winded = 0;
        return;
    }
    if (voice.pants and ran >= winded_after) game.vitals.winded = winded_ticks;
    if (game.vitals.winded > 0) {
        game.vitals.winded -= 1;
        if (game.vitals.winded % pant_every == 0) game_sound.cue(game, .tired, voice.tired, 0);
        return;
    }
    const ticks = game.player.mode_ticks;
    const per = game.player.shape().idle_ticks;
    if (ticks == 0 or ticks % per != 0) return;
    const out = ticks / per % 2 == 1;
    const growls = !out and engine.Rng.hash(game.tick, growl_salt) % idle_growl_odds == 0;
    if (growls) if (voice.growl) |growl| {
        return game_sound.put(game, growl, idle_growl_gain, 0, idle_growl_pitch);
    };
    if (voice.breath[@intFromBool(out)]) |breath| {
        game_sound.put(game, breath, engine.Mixer.full, 0, 0);
    }
}

pub fn footfalls(game: *Game, frame: u32, strode: bool, was_facing: engine.Strip.Dir) void {
    const voice = game_sound.sound_kit(game);
    const moving = game.player.mode == .walk or game.player.mode == .run;
    const now = player_look.frame(&game.player);
    const contacts = game.player.shape().look.steps;
    // a striding move's frame 0 is its stance, the run's frames follow it (Reach's run)
    const striding = game.player.mode == .attack and player_look.pose(&game.player).strides;
    const stride = if (striding) now -% 1 else now;
    const footfall = ((moving and strode) or striding) and now != frame and
        (stride == contacts[0] or stride == contacts[1]);
    const quiet = game.tick -% game.stepped_at >= step_quiet;
    const pivots = !footfall and quiet and moving and strode and game.player.dir != was_facing;
    if (pivots) {
        step_sound(game, game.foot_next, turn_gain);
        if (voice.pivot) |pivot| {
            const pan = body_pan(game, 0);
            game_sound.put(game, pivot, pivot_gain, pan, wander(game, step_wander));
        }
    }
    const settles = !footfall and quiet and strode and !moving and game.player.mode == .idle;
    if (settles) step_sound(game, game.foot_next, settle_gain);
    if (game.player.charge_footfall()) |foot| {
        step_sound(game, foot, charge_step_gain);
        const player = &game.player;
        const at = particles.dust_at(player.feet(), player.feet_middle(), player.dir, foot == 1);
        const back = player.prev_pos - player.pos;
        particles.kick_up_ground(game, at, std.math.atan2(back[1], back[0]), 0.4, 1);
    }
    if (footfall) {
        const second = stride == contacts[1];
        step_sound(game, @intFromBool(second), engine.Mixer.full);
        const player = &game.player;
        const foot = particles.dust_at(player.feet(), player.feet_middle(), player.dir, second);
        const back = game.player.dir.angle() + std.math.pi;
        const motes: usize = if (game.player.mode == .walk) 1 else 2;
        particles.kick_up_ground(game, foot, back, 0.6, motes);
    }
}

test "step dust kicks from the side the foot is on, mirrored for walking down" {
    const feet = [4]f32{ 0, 0, 4, 4 };
    const middle = @Vector(2, f32){ 10, 2 };
    try std.testing.expectEqual(@as(f32, 8), particles.dust_at(feet, middle, .up, false)[0]);
    try std.testing.expectEqual(@as(f32, 12), particles.dust_at(feet, middle, .up, true)[0]);
    try std.testing.expectEqual(@as(f32, 12), particles.dust_at(feet, middle, .down, false)[0]);
    try std.testing.expectEqual(@as(f32, 8), particles.dust_at(feet, middle, .down, true)[0]);
}

test "a blade's charge rings once, on the tick it comes full; a scroll's hold never" {
    const t = std.testing;
    var game = Game.init();
    var rang_at: ?u32 = null;
    for (0..combat.charge_full + 20) |_| {
        game.step(test_util.press(.heavy));
        if (!game.sounds.contains(.blade_ready)) continue;
        try t.expectEqual(@as(?u32, null), rang_at);
        rang_at = game.player.mode_ticks;
    }
    try t.expectEqual(@as(?u32, combat.charge_full), rang_at);

    var scroll = Game.init();
    scroll.player.weapon = .fire;
    for (0..combat.charge_full + 20) |_| {
        scroll.step(test_util.press(.attack));
        try t.expect(!scroll.sounds.contains(.blade_ready));
    }
}
