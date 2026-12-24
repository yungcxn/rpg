//! the fangs' sounds: a word of the winch at his level, and how long before its blow one starts

const Rng = @import("engine:Rng.zig");
const recipe = @import("recipe");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

/// ticks from the swing to the bite or blow it ends in: the motor is at its loudest just before
pub const swing_lead = 6;
/// ticks by level from the start of a great sound to its blow, the drum screams up before it; the
/// hit is the greater of the two
pub const last_lead = [3]u8{ 7, 8, 9 };
pub const hit_lead = [3]u8{ 6, 7, 8 };
/// ticks by level from the start of the stop to the clack of the brake
pub const brake_lead = [3]u8{ 6, 7, 8 };

const take_salt = 0x77696e63;

pub fn level_of(scene: Scene) usize {
    return @min(scene.player.gain, 2);
}

pub fn say(scene: Scene, comptime label: []const u8) void {
    say_as(scene, label, take_of(scene));
}

pub fn say_tuned(scene: Scene, comptime label: []const u8) void {
    say_as(scene, label, 0);
}

fn say_as(scene: Scene, comptime label: []const u8, nth: usize) void {
    arm_sound.play(scene.sounds, "cyborg_fangs_" ++ label, level_of(scene), nth);
}

/// a sound a blow put this tick, to the set's own gain
pub fn turn_down(scene: Scene, sound: recipe.Id) void {
    const entry = scene.sounds.of(sound) orelse return;
    scene.sounds.put(sound, arm_sound.set_gain, entry.pan, entry.pitch);
}

/// for a blow: heard only where it goes in (system/fight/hit.zig)
pub fn id(scene: Scene, comptime label: []const u8) recipe.Id {
    return arm_sound.id("cyborg_fangs_" ++ label, level_of(scene), take_of(scene));
}

/// the drum turns as long as this is stated: once up to speed, then on and on
pub fn whir(scene: Scene) void {
    scene.sounds.held[whir_voice] = .{
        .head = @backingInt(arm_sound.id("cyborg_fangs_spin", level_of(scene), 0)),
        .loop = @backingInt(recipe.Id.cyborg_fangs_spin_hold),
        .gain = arm_sound.set_gain,
    };
}
const whir_voice = 0;

// the turns of the spinner last a fixed time: counted takes would fall in step with them
fn take_of(scene: Scene) usize {
    return Rng.hash(scene.tick, take_salt);
}
