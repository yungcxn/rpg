//! the drill's motor heard: a word of its set, the bit as it turns, the rumble under the grass

const Mixer = @import("engine:audio/Mixer.zig");
const vecmath = @import("engine:vecmath.zig");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../../fight/combat.zig");
const fight_form_cyborg_drill = @import("../../../fight/form/cyborg/drill.zig");
const Player = @import("../../../Player.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");
const humming = @import("../spun/humming.zig");
const Drill = @import("../Drill.zig");
const Burrow = @import("Burrow.zig");

const set = "cyborg_drill_";
/// the held voice, one for both: in his hand or below
pub const voice = 1;

// after a thrust it labours, then it is up to speed again
const labours_after = 10;
const labours_ticks = 14;
const labours: Hum = .{ .share = 0.5, .bend = Mixer.pitch_of(-5) };
const bites_from = 6;
// in a foe it goes slower, its bites are the loud part
const loaded: Hum = .{ .share = 0.5, .bend = Mixer.pitch_of(-4) };
const gathers_bend: f32 = Mixer.pitch_of(3);
// the rumble climbs over a way as long as the strips'
const climbs: f32 = Mixer.pitch_of(6);
const climbs_ticks = 62;
const stands_share = 0.55;
const full_pace = fixed.float_of(
    fight_form_cyborg_drill.moves.arm_heavy2.niche.walk,
);

/// the arm's level from 0, also with another arm in the hand: thrown foes come down all the same
pub fn level_of(player: *const Player) usize {
    return player.arms.levels.get(.drill) -| 1;
}

/// `nth`: how many of it came before, repeats take turns
pub fn say(scene: Scene, comptime word: []const u8, nth: usize) void {
    const sound = arm_sound.id(set ++ word, level_of(scene.player), nth);
    scene.put(sound, humming.set_gain, 0, arm_sound.pitch(nth));
}

/// from where it is, px; `bend` in pitch units
pub fn heard(scene: Scene, comptime word: []const u8, at: [2]f32, bend: i8) void {
    humming.heard(scene, arm_sound.id(set ++ word, level_of(scene.player), 0), at, bend);
}

/// the bit turns in his hand: out of such a move it runs down, others come to their own end
pub fn turns_in(move: combat.Move) bool {
    return move == .light1 or move == .light2 or move == .light3 or
        move == fight_form_cyborg_drill.bores or move == fight_form_cyborg_drill.lasts or
        move == fight_form_cyborg_drill.dives;
}

// `bend` in the pitch units of a voice
const Hum = struct { share: f32 = 1, bend: f32 = 0 };

/// each tick, one that slows him too: until the blow, the hole or the burst cuts it
pub fn hums(drill: *const Drill, scene: Scene) void {
    const player = scene.player;
    if (player.in_hand() != .drill or player.mode != .attack) return;
    const under = drill.burrow.since != null;
    const hum = (if (under) rumbles(drill, player) else turns(drill, player)) orelse return;
    const bit = arm_sound.id(set ++ "spin_hold", 0, 0);
    const below = arm_sound.id(set ++ "below_hold", 0, 0);
    scene.sounds.held[voice] = .{
        .loop = @backingInt(if (under) below else bit),
        .gain = @intFromFloat(humming.set_gain * hum.share),
        .pitch = @intFromFloat(hum.bend),
    };
}

fn turns(drill: *const Drill, player: *const Player) ?Hum {
    const ticks = player.mode_ticks;
    const move = player.move;
    if (move == .light1 or move == .light2) {
        const from = fight_form_cyborg_drill.thrust_from[if (move == .light1) 0 else 1];
        if (ticks < from) return .{};
        if (ticks < from + labours_after) return null;
        const over = float(ticks - from - labours_after) / labours_ticks;
        const up = @min(1, over);
        return .{
            .share = labours.share + (1 - labours.share) * up,
            .bend = labours.bend * (1 - up),
        };
    }
    if (move == fight_form_cyborg_drill.bores) {
        if (ticks < bites_from) return null;
        return if (drill.bored) loaded else .{};
    }
    if (move == fight_form_cyborg_drill.dives)
        return if (ticks < Burrow.opens_at) .{} else null;
    const gathers = fight_form_cyborg_drill.gathers;
    const cut: u32 = if (player.gain == 0) gathers else gathers - Drill.winds_up;
    if (!turns_in(move) or ticks >= cut) return null;
    return .{ .bend = gathers_bend * float(ticks) / gathers };
}

// higher the longer the way, fainter where he stands still
fn rumbles(drill: *const Drill, player: *const Player) ?Hum {
    const ticks = float(player.mode_ticks);
    const tapped = player.move == fight_form_cyborg_drill.digs;
    const way = if (tapped)
        ticks / fight_form_cyborg_drill.digs_ticks
    else
        ticks / climbs_ticks;
    const pace = @min(1, vecmath.len(drill.burrow.heading) / full_pace);
    return .{
        .share = if (tapped) 1 else stands_share + (1 - stands_share) * pace,
        .bend = climbs * @min(1, way),
    };
}

fn float(ticks: u32) f32 {
    return @floatFromInt(ticks);
}
