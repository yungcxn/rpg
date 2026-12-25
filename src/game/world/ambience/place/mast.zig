//! the mast heard: the wind plays its guys, and the rings hum with them

const std = @import("std");
const Mixer = @import("engine:audio/Mixer.zig");
const Rng = @import("engine:Rng.zig");
const layout = @import("engine:shader/layout.zig");
const wind = @import("engine:shader/wind.zig");
const ease = @import("engine:ease.zig");
const audio_sfx = @import("../../../audio/sfx.zig");
const Heard = @import("../Heard.zig");
const Where = @import("../Where.zig");

const tile = layout.tile_px;
pub const foot = [2]f32{ 888 * tile + 8, 375 * tile + 8 };
pub const high = 288.0;
const reach = 30.0 * tile;
const night_reach = 1.5;
/// how loud the guys breathe: in a moderate wind alone
fn song(blow: f32) f32 {
    const rise = std.math.clamp((blow - 0.14) / 0.12, 0, 1);
    const torn = std.math.clamp((0.66 - blow) / 0.12, 0, 1);
    return @sqrt(rise) * torn;
}

const puff_salt = 0x6b1;
const puff_ticks = [_]u32{ 37, 11 };

/// a wind that comes in puffs, none like the last: 0.2 to 1
fn uneven(tick: u32) f32 {
    var share: f32 = 1;
    for (puff_ticks, [_]f32{ 0.6, 0.45 }) |every, deep| {
        const slot = tick / every;
        const t = @as(f32, @floatFromInt(tick % every)) / @as(f32, @floatFromInt(every));
        const from = unit(slot, every);
        const now = from + (unit(slot + 1, every) - from) * ease.smoothstep(t);
        share *= 1 - deep * now;
    }
    return share;
}

fn unit(slot: u32, every: u32) f32 {
    return @as(f32, @floatFromInt(Rng.hash(slot, puff_salt + every) >> 16)) / 65535;
}

pub fn sounds(out: *Heard, where: Where, _: f32) void {
    const across = foot[0] - where.at[0];
    const down = @max(0, where.at[1] - foot[1]) + @max(0, foot[1] - high - where.at[1]);
    const carries: f32 = if (where.hour >= 20 or where.hour < 6) night_reach else 1;
    const gain = Mixer.falloff(std.math.hypot(across, down), reach * carries);
    if (gain == 0) return;
    const share = @as(f32, @floatFromInt(gain)) / Mixer.full;
    const gusts = where.weather.gusts();
    const sung = song(-wind.blow(where.tick, foot[0], foot[1] - high, gusts));
    const pan = audio_sfx.pan_of(across);
    out.levels.set(.guy_song, .{
        .gain = gain,
        .pan = pan,
        .drive = Mixer.gain_of(sung * uneven(where.tick)),
    });
    // the rings hum with the same wind
    out.levels.set(.ring_hum, .{
        .gain = Mixer.gain_of(share * 0.22 * sung),
        .pan = pan,
        .drive = Mixer.gain_of(sung),
    });
}

test "the guys sing in a light wind, not in still air nor in a storm" {
    try std.testing.expectEqual(0, song(0.1));
    try std.testing.expect(song(0.4) > 0.9);
    try std.testing.expectEqual(0, song(0.7));
    for (0..2000) |tick| {
        const share = uneven(@intCast(tick));
        try std.testing.expect(share > 0.2 and share <= 1);
        try std.testing.expect(@abs(uneven(@intCast(tick + 1)) - share) < 0.13);
    }
}
