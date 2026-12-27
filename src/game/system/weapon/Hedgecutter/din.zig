//! the Whet heard: wet wood where a dull edge jams, thin air where a bright one goes through

const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const BladeBeat = @import("../../../art/weapon/BladeBeat.zig");
const combat = @import("../../../fight/combat.zig");
const fight_weapon_hedgecutter = @import("../../../fight/weapon/hedgecutter.zig");
const Player = @import("../../../Player.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const set = "hedge_";
// ticks the air is heard ahead of a light, of a heavy; a stroke of the stone before it is whetted
const light_ahead = 8;
const heavy_ahead = 11;
pub const stone_ahead = 11;

/// the set is balanced in itself, it stands under the other weapons as the arms do
pub fn say(scene: Scene, comptime word: []const u8) void {
    scene.put(arm_sound.id(set ++ word, scene.player.gain, take(scene)), arm_sound.set_gain, 0, 0);
}

/// `word` where it happens
pub fn say_from(scene: Scene, comptime word: []const u8, level: u2, at: @Vector(2, i32)) void {
    arm_sound.heard(scene, arm_sound.id(set ++ word, level, take(scene)), fixed.px_float(at), 0);
}

/// the second level's: the burr leaves the edge, then it has its foe
pub fn burr(scene: Scene) void {
    scene.put(.hedge_burr_2, arm_sound.set_gain, 0, 0);
}

pub fn taut(scene: Scene, at: @Vector(2, i32)) void {
    arm_sound.heard(scene, .hedge_taut_2, fixed.px_float(at), 0);
}

/// the turf opens along the chop; at the third level the hedge is heard in its place
pub fn furrow(scene: Scene, level: u2, at: @Vector(2, i32)) void {
    if (level == 2) return;
    const opens: recipe.Id = if (level == 0) .hedge_furrow_1 else .hedge_furrow_2;
    arm_sound.heard(scene, opens, fixed.px_float(at), 0);
}

/// where a word has two takes they come mixed
pub fn take(scene: Scene) usize {
    return scene.tick / 16 % 2;
}

/// the blade through the air, and a bright one through what stands there
pub fn swing(scene: Scene, beats: BladeBeat.Move, bright: bool, tick: u32) void {
    const move = scene.player.move;
    const fells = move == fight_weapon_hedgecutter.fells;
    const heavy = fells or combat.is_heavy(move);
    const strikes = beats.strikes().from;
    if (tick == strikes -| @as(u16, if (heavy) heavy_ahead else light_ahead)) {
        if (fells) say(scene, "air_fells") else if (!bright) {
            if (heavy) say(scene, "air_chop") else say(scene, "air_dull");
        } else if (wide(move)) say(scene, "air_wide") else say(scene, "air_thin");
    }
    if (!bright or fells) return;
    if (tick == strikes) say_for(scene, .{
        .{ fight_weapon_hedgecutter.back, "bright2" },
        .{ fight_weapon_hedgecutter.hook, "bright3" },
        .{ .channeled, "bright4" },
        .{ .charged, "bright5" },
    }, "bright1");
    if (beats.again()) |again| if (tick == again) say_for(scene, .{
        .{ fight_weapon_hedgecutter.back, "back2" },
        .{ fight_weapon_hedgecutter.hook, "back2" },
        .{ .charged, "back3" },
    }, "back1");
}

// the word of the move under way, `rest` for one that has none of its own
fn say_for(scene: Scene, comptime words: anytype, comptime rest: []const u8) void {
    inline for (words) |row| if (scene.player.move == row[0]) return say(scene, row[1]);
    say(scene, rest);
}

fn wide(move: combat.Move) bool {
    return move == .charged or move == .channeled;
}

/// what a foe adds to the blow it meets: a dull edge sticks in it, a bright one is through
pub fn hit_id(player: *const Player, through: bool, nth: usize) recipe.Id {
    const gain = player.gain;
    if (through) return arm_sound.id(set ++ "lands", gain, nth);
    if (combat.is_heavy(player.move)) return arm_sound.id(set ++ "chop", gain, nth);
    if (player.move == .light2) return arm_sound.id(set ++ "torn", gain, nth);
    if (player.move == .light3) return arm_sound.id(set ++ "draws", gain, nth);
    return arm_sound.id(set ++ "jams", gain, nth);
}

pub fn meets_dummy(scene: Scene, through: bool) void {
    scene.put(hit_id(scene.player, through, 0), arm_sound.set_gain, 0, 0);
}

/// one stroke of the stone, the third rings on
pub fn stroke(scene: Scene, nth: usize) void {
    switch (nth) {
        0 => say(scene, "stone1"),
        1 => say(scene, "stone2"),
        else => say(scene, "stone3"),
    }
}

/// what is loose on it as he walks with it, a tick after his step
pub fn carried(scene: Scene) void {
    if (scene.tick -% scene.steps.at != 1) return;
    const nth = scene.steps.next;
    const loose = switch (scene.player.mode) {
        .walk => arm_sound.id(set ++ "steps", scene.player.gain, nth),
        .run => arm_sound.id(set ++ "runs", scene.player.gain, nth),
        .idle, .roll, .attack, .swap, .morph => return,
    };
    scene.put(loose, Mixer.full, 0, 0);
}
