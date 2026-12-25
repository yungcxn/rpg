//! the falls' sounds, by how far and how big a fall is: the ground hears it first, then the hiss

const std = @import("std");
const quick = @import("engine:quick.zig");
const Rng = @import("engine:Rng.zig");
const layout = @import("engine:shader/layout.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const audio_sfx = @import("../../../audio/sfx.zig");
const Heard = @import("../Heard.zig");
const Where = @import("../Where.zig");

const tile: f32 = layout.tile_px;

/// a fall in px: its sides, its lip, its foot; `big` 1 is the biggest
pub const Fall = struct {
    left: f32,
    right: f32,
    rim: f32,
    foot: f32,
    big: f32,

    fn offset(fall: Fall, at: [2]f32) [2]f32 {
        return .{
            std.math.clamp(at[0], fall.left, fall.right) - at[0],
            std.math.clamp(at[1], fall.rim, fall.foot) - at[1],
        };
    }
};
pub const all = [_]Fall{
    .{ .left = 8556, .right = 8916, .rim = 1284, .foot = 1376, .big = 1 },
    .{ .left = 6876, .right = 7060, .rim = 2740, .foot = 2800, .big = 0.75 },
    .{ .left = 7420, .right = 7572, .rim = 2052, .foot = 2112, .big = 0.5 },
};

/// tiles each layer carries from the biggest fall, a small one's reach is less
const reach = struct {
    const deep = 58;
    const hiss = 11;
};

// the deep layer thins out evenly, the rest is gone sooner
fn far(fall: Fall, at: [2]f32) f32 {
    return quick.pow(near(fall, at, reach.deep), 2.0 / 3.0);
}

fn near(fall: Fall, at: [2]f32, tiles: f32) f32 {
    const off = fall.offset(at);
    const away = @sqrt(off[0] * off[0] + off[1] * off[1]);
    const carries = tiles * tile * (0.45 + 0.55 * fall.big);
    const share = std.math.clamp(1 - away / carries, 0, 1);
    return share * @sqrt(share);
}

fn nearest(at: [2]f32) Fall {
    var best = all[0];
    var least = std.math.inf(f32);
    for (all) |fall| {
        const off = fall.offset(at);
        const away = off[0] * off[0] + off[1] * off[1];
        if (away < least) {
            least = away;
            best = fall;
        }
    }
    return best;
}

/// how much of the plain water stays under the fall's own voice
const keeps = 0.5;

const Salt = enum(u32) { boom = 762 };

pub fn sounds(out: *Heard, where: Where, _: f32) void {
    const fall = nearest(where.at);
    const off = fall.offset(where.at);
    const heard = far(fall, where.at);
    if (heard == 0) return;
    const pan = audio_sfx.pan_of(off[0]);
    // the fall's own voice takes the place of a part of the plain water, so it grows no louder
    const water = out.levels.getPtr(.water);
    water.gain = Mixer.gain_of(@as(f32, @floatFromInt(water.gain)) / Mixer.full * keeps);
    // the deep layer is there long before the hiss
    out.set_bed(.falls_deep, heard * @sqrt(fall.big) * 0.61, @divTrunc(pan, 2));
    const loud = 0.6 + 0.16 * fall.big;
    out.set_bed(.falls_hiss, near(fall, where.at, reach.hiss) * loud * 0.83, pan);
    if (Rng.poisson(where.tick, @backingInt(Salt.boom), 9 * fall.big * heard)) {
        out.add(.air_falls_boom, Mixer.gain_of(0.48 * heard), pan);
    }
}

test "air water: far off only the deep layer is there, a small fall carries less far" {
    const t = std.testing;
    const big = all[0];
    const small = all[2];
    const steps = 15 * tile;
    const from_big = [2]f32{ big.left, big.foot + steps };
    const from_small = [2]f32{ small.left, small.foot + steps };
    try t.expect(far(big, from_big) > 0.5);
    try t.expectEqual(0, near(big, from_big, reach.hiss));
    try t.expect(far(small, from_small) < far(big, from_big));
}
