//! the buster heard: a word of its set by level and place, what hums while he loads or it flies

const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const vecmath = @import("engine:vecmath.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const audio_sfx = @import("../../../audio/sfx.zig");
const load = @import("../../../fight/form/cyborg/load.zig");
const fight_form_cyborg_buster = @import("../../../fight/form/cyborg/buster.zig");
const Player = @import("../../../Player.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const set = "cyborg_buster_";

/// a little under the other arms': its heavy is one great sound after the other, the loudest of
/// them all in a fight (zig build listen); the shares in the set are the user's pick
const set_gain = Mixer.gain_of(0.6);

// what is left of the arm's gain from there
fn near(scene: Scene, at: [2]f32) f32 {
    const away = fixed.to_float(fixed.from_floats(at) - scene.player.feet_middle());
    const share: f32 = @floatFromInt(audio_sfx.gain_of(vecmath.len(away)));
    return share * set_gain / Mixer.full;
}

/// the held voices: his load, the newest shot in the air, the sphere
pub const Voice = enum { load, shot, sphere };

/// the arm's level from 0, also with another arm in the hand: what flies flies on
pub fn level_of(player: *const Player) usize {
    return player.arms.levels.get(.buster) -| 1;
}

/// `nth`: how many of it came before, repeats take turns
pub fn say(scene: Scene, comptime word: []const u8, at: [2]f32, level: usize, nth: usize) void {
    bent(scene, word, at, level, nth, arm_sound.pitch(nth));
}

pub fn bent(
    scene: Scene,
    comptime word: []const u8,
    at: [2]f32,
    level: usize,
    nth: usize,
    pitch: i8,
) void {
    const from = fixed.from_floats(at)[0];
    const gain: u8 = @intFromFloat(near(scene, at));
    if (gain > 0) scene.play_pitched(arm_sound.id(set ++ word, level, nth), from, gain, pitch);
}

const Staged = enum { shot, hit };

/// a word with a sound of its own for each stage, the tap's bears no number
pub fn staged(scene: Scene, comptime word: Staged, stage: u3, at: [2]f32, nth: usize) void {
    const level = level_of(scene.player);
    switch (stage) {
        0 => say(scene, @tagName(word), at, level, nth),
        inline 1...load.stages => |n| {
            say(scene, @tagName(word) ++ .{'0' + @as(u8, n)}, at, level, nth);
        },
        else => unreachable,
    }
}

/// `sound` over and over from where it is, this tick; `share` of the arm's gain
pub fn hums(
    scene: Scene,
    voice: Voice,
    sound: recipe.Id,
    at: [2]f32,
    share: f32,
    pitch: i8,
) void {
    scene.sounds.held[@backingInt(voice)] = .{
        .loop = @backingInt(sound),
        .gain = @intFromFloat(near(scene, at) * share),
        .pan = scene.pan_at(fixed.from_floats(at)[0]),
        .pitch = pitch,
    };
}

const catches = [load.stages]recipe.Id{
    .cyborg_buster_load1, .cyborg_buster_load2, .cyborg_buster_load3, .cyborg_buster_load4,
    .cyborg_buster_load5,
};
const runs_on = [load.stages]recipe.Id{
    .cyborg_buster_load1_hold, .cyborg_buster_load2_hold, .cyborg_buster_load3_hold,
    .cyborg_buster_load4_hold, .cyborg_buster_load5_hold,
};
const cranked: i32 = Mixer.pitch_of(-9);
const crank_share = 0.6;

/// the turbine from the tick its light is seen: cranked up to the first stage, then each stage
/// catches and runs on until the shot cuts it; a blow on him stalls it
pub fn loads(scene: Scene) void {
    const player = scene.player;
    if (player.in_hand() != .buster or player.flinching()) return;
    const held = player.arms.charge;
    const stage = if (held > 0) player.charge_stage() else let_go(player);
    if (stage > 0) {
        scene.sounds.held[@backingInt(Voice.load)] = .{
            .head = @backingInt(catches[stage - 1]),
            .loop = @backingInt(runs_on[stage - 1]),
            .gain = set_gain,
            .take = stage,
        };
        return;
    }
    if (held < load.shown_from) return;
    const whole = load.at[0] - load.shown_from;
    const left: i32 = load.at[0] - held;
    const come = 1 - @as(f32, @floatFromInt(left)) / whole;
    const pitch: i8 = @intCast(@divTrunc(cranked * left, whole));
    const at = fixed.px_float(player.feet_middle());
    hums(scene, .load, runs_on[0], at, crank_share * come, pitch);
}

// the stage that is let go and not out yet: it waits for a dash or a move to end
fn let_go(player: *const Player) u3 {
    const going = load.stage_of_move(player.move);
    const leaves = fight_form_cyborg_buster.leaves;
    if (player.mode == .attack and going > 0 and player.mode_ticks < leaves) return going;
    return if (player.buffered == .light) player.arms.release_stage orelse 0 else 0;
}
