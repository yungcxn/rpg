//! the humming line heard: the poles hum with the wind, a loose rope taps its pole

const Mixer = @import("engine:audio/Mixer.zig");
const Rng = @import("engine:Rng.zig");
const vecmath = @import("engine:vecmath.zig");
const audio_sfx = @import("../../../audio/sfx.zig");
const Heard = @import("../Heard.zig");
const Where = @import("../Where.zig");

const hum_reach = 170.0;
pub const tap_reach = 420.0;
const tap_salt = 0x4c3;
const tap_pitch_wide = 14;

pub fn sounds(out: *Heard, where: Where, blow: f32) void {
    if (where.iron.pole) |off| out.levels.set(.pole_hum, .{
        .gain = Mixer.falloff(vecmath.len(off), hum_reach),
        .pan = audio_sfx.pan_of(off[0]),
        .drive = Mixer.gain_of(0.3 + 0.7 * @min(1, blow / 0.9)),
    });
    // as the rope's end is seen to touch the wood (overworld/things/rope.zig)
    if (where.iron.tap) |tap| {
        const near = Mixer.falloff(vecmath.len(tap.off), tap_reach);
        const bits = Rng.hash(where.tick, tap_salt);
        const gain = Mixer.gain_of(@as(f32, @floatFromInt(near)) / Mixer.full * tap.hard);
        const pitch = @as(i32, @intCast(bits % (2 * tap_pitch_wide + 1))) - tap_pitch_wide;
        out.shots.put(.line_strand, gain, audio_sfx.pan_of(tap.off[0]), @intCast(pitch));
    }
}
