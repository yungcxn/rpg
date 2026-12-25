//! spin heard, whoever gave it: the one loudest thing of all that whirl and turn this tick

const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const vecmath = @import("engine:vecmath.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const audio_sfx = @import("../../../audio/sfx.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Spin = @import("../../../entity/Status/Spin.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const set = "cyborg_drill_";
/// the drill's whole set a little under the other arms': its leap out of the ground is the loudest
/// of them all in a fight (zig build listen); the shares in the set are the user's pick
pub const set_gain = Mixer.gain_of(0.6);
/// shells that knock on in a cluster: the next one is heard so many ticks later
pub const apart_ticks = 6;
const quarter = Mixer.pitch_of(-3);
// by the stacks still left: slower and slower
const runs_out = [Spin.most]i8{
    Mixer.pitch_of(-11), Mixer.pitch_of(-8), Mixer.pitch_of(-4),
};

/// `begun` just began to whirl, `bounced` came off a wall or off him
pub fn step(scene: Scene, begun: Mobs.Set, bounced: Mobs.Set) void {
    if (bumps(scene)) return;
    if (first_of(begun)) |i| return says(scene, "whirl", i, arm_sound.pitch(i));
    const spin = &scene.statuses.spin;
    for (0..scene.mobs.n) |i| {
        // a big one a quarter on: the lower the farther it looks away
        if (spin.quartered[i + 1] == 0) {
            const off: i8 = @intCast(quarter * @as(i16, spin.quarters[i + 1]));
            return says(scene, "whirl", i, off);
        }
        if (spin.quarters[i + 1] > 0 or spin.whirls[i + 1].bumped == 0) continue;
        const stacks = spin.stacks[i + 1];
        const runs = stacks > 0 and spin.waits[i + 1] == 0;
        const next = runs and spin.left[i + 1] == Spin.stack_ticks;
        if (!next and spin.coasts[i + 1] != Spin.coast_ticks) continue;
        return says(scene, "whirl", i, runs_out[@min(stacks, runs_out.len - 1)]);
    }
    if (first_of(bounced)) |i| says(scene, "land", i, 0);
}

fn first_of(those: Mobs.Set) ?usize {
    return those.findFirstSet();
}

// of those that met in this tick the one with the most stacks
fn bumps(scene: Scene) bool {
    const spin = &scene.statuses.spin;
    var loudest: ?*Spin.Bump = null;
    for (&spin.bumps) |*bump| {
        if (!bump.live) continue;
        if (bump.heard and scene.tick -% bump.tick < apart_ticks) return false;
        if (bump.tick != scene.tick) continue;
        if (loudest == null or bump.left > loudest.?.left) loudest = bump;
    }
    const bump = loudest orelse return false;
    bump.heard = true;
    const sound = arm_sound.id(set ++ "bump", bump.left, 0);
    heard(scene, sound, bump.at, arm_sound.pitch(spin.next_bump));
    return true;
}

// at the level of the stacks it bears
fn says(scene: Scene, comptime word: []const u8, i: usize, off: i8) void {
    const level = scene.statuses.spin.stacks[i + 1] -| 1;
    const at = fixed.px_float(scene.mobs.feet(i));
    heard(scene, arm_sound.id(set ++ word, level, 0), at, off);
}

/// from where it is, px: fainter the farther off, to its side
pub fn heard(scene: Scene, sound: recipe.Id, at: [2]f32, off: i8) void {
    const from = fixed.from_floats(at);
    const away = vecmath.len(fixed.to_float(from - scene.player.feet_middle()));
    const gain: u8 = @intCast(@as(u16, audio_sfx.gain_of(away)) * set_gain / Mixer.full);
    if (gain > 0) scene.play_pitched(sound, from[0], gain, off);
}
