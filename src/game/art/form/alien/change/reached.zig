//! the change into him, reached for: his own limbs come out of a seam in the air and fetch the man

// the picked strip as numbers, a frame two ticks, from the start of its own way; px from his feet,
// x ahead, y down. all of it as he faces right; what differs by side is `side_of`
const std = @import("std");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const palette = @import("palette");
const form_pack = @import("form_pack");
const number = @import("../../../base/number.zig");
const alien_pack = @import("../pack.zig");
const limb = @import("../limb.zig");
const AlienShape = @import("../Shape.zig");

const mix = number.mix;

pub const into_frames = 46;
pub const back_frames = 23;

/// the first frame of each part
pub const Into = struct {
    pub const falls = 0;
    pub const opens = 6;
    pub const reaches = 10;
    pub const takes = 15;
    pub const fetched = 20;
    pub const alone = 26;
    pub const again = 33;
    pub const steps = 37;
    pub const shuts = 43;
};
pub const Back = struct {
    pub const opens = 0;
    pub const drawn = 3;
    pub const gone = 9;
    pub const shut = 10;
    pub const set_down = 11;
    pub const kneels = 16;
    const rises = 21;
};

/// what the man does, a frame of his own bodies
pub const Man = enum { stands, turns, hurt, kneels, rises };
pub const Him = struct {
    who: union(enum) { nobody, man: Man, alien },
    /// px he is on his way to the seam, less than none
    gone: f64 = 0,
    /// px he leans a px of height
    leans: f64 = 0,
    /// half his shadow's width, px
    shade: f64 = 8,
    /// px ahead of the seam he is cut off at, he is drawn px by px; null: he is whole
    cut: ?f64 = null,
    /// what is past the cut comes round the seam at this share of its length, none: not seen
    unfolded: f64 = 0,
};

/// a lens stood on its point: half its width, its ends' heights
pub const Seam = struct { wide: f64, top: f64, low: f64 = 0, hot: bool = false };

/// from the seam to where they hold: px from his feet, y down
pub const Hold = struct { root_up: f64, at: [2]f64 };
pub const Arms = struct {
    holds: []const Hold,
    /// px they are led along with whom they hold
    led: f64 = 0,
    sag: f64 = 4,
    wild: f64 = 0,
    /// the share of their way they are out
    out: f64 = 1,
};

pub const Frame = struct {
    him: Him,
    seam: ?Seam = null,
    arms: ?Arms = null,
    /// how far the ring has turned, it hangs there
    ring: ?f64 = null,
    /// what flickers and writhes goes by it
    clock: u32,
};

/// where the seam stands, px from his feet
pub fn side_of(facing: form_pack.Facing) [2]f64 {
    return switch (facing) {
        .right => .{ seam_ahead, -1 },
        .down => .{ -12, -6 },
        .up => .{ -12, 4 },
    };
}
const seam_ahead = -13;
/// the ring's middle, px from his feet
pub const ring_at = [2]f64{ 6, -12 };

const seam_high = 38;
/// by level, shares of the first
const highs = [alien_pack.levels]f64{ 1, 42.0 / 38.0, 48.0 / 38.0 };
const wides = [alien_pack.levels]f64{ 1, 1.15, 1.35 };

const takes_him = [_]Hold{
    .{ .root_up = 26, .at = .{ 2, -17 } },
    .{ .root_up = 15, .at = .{ 6, -10 } },
    .{ .root_up = 8, .at = .{ 3, -2 } },
    .{ .root_up = 18, .at = .{ 1, -11 } },
    .{ .root_up = 32, .at = .{ 4, -14 } },
    .{ .root_up = 11, .at = .{ 5, -5 } },
};
const feels_out = [_]Hold{
    .{ .root_up = 14, .at = .{ 6, -12 } },
    .{ .root_up = 8, .at = .{ -2, 0 } },
    .{ .root_up = 22, .at = .{ -3, -24 } },
    .{ .root_up = 5, .at = .{ 4, 2 } },
    .{ .root_up = 28, .at = .{ 7, -21 } },
    .{ .root_up = 11, .at = .{ 11, -5 } },
};
const sets_him_down = [_]Hold{
    .{ .root_up = 12, .at = .{ 0, -12 } },
    .{ .root_up = 8, .at = .{ -3, -6 } },
    .{ .root_up = 17, .at = .{ 3, -9 } },
};
const arms_by_level = [alien_pack.levels]usize{ 4, 5, 6 };
const down_by_level = [alien_pack.levels]usize{ 2, 2, 3 };

// px past the seam he is taken to, and where he comes out of it from
const swallowed = seam_ahead - 10;
const comes_from = seam_ahead - 8;
const back_swallowed = seam_ahead - 14;
const back_comes_from = seam_ahead - 4;

/// frame `t` of the way into him
pub fn into(t: usize, level: u2) Frame {
    var out = into_first(t, level);
    // as on the strip, it began 6 frames in
    out.clock = @intCast(t + 6);
    if (out.seam) |*seam| seam.* = grown(seam.*, level);
    return out;
}

fn into_first(t: usize, level: u2) Frame {
    const arms = arms_by_level[level - 1];
    var out: Frame = .{ .him = .{ .who = .{ .man = .stands } }, .clock = 0 };
    if (t < Into.opens) {
        const fallen = seam_high * (1 - settling(t, Into.opens));
        out.seam = .{ .wide = 0, .top = seam_high, .low = fallen, .hot = true };
    } else if (t < Into.reaches) {
        const k = t - Into.opens;
        out.seam = .{ .wide = ([_]f64{ 1.6, 3, 4.6, 5.4 })[k], .top = seam_high, .hot = k < 2 };
        if (k > 1) out.him.who = .{ .man = .turns };
    } else if (t < Into.takes) {
        const k = t - Into.reaches;
        const past: f64 = if (k == 3) 1.06 else 1;
        out.him.who = .{ .man = .turns };
        out.seam = .{ .wide = 5.4, .top = seam_high };
        out.arms = .{
            .holds = takes_him[0..arms],
            .wild = 2,
            .out = settling(k, Into.takes - Into.reaches) * past,
        };
    } else if (t < Into.fetched) {
        out.him.who = .{ .man = .hurt };
        out.him.gone = ([_]f64{ -1, -2, -1, -2, -2 })[t - Into.takes];
        out.seam = .{ .wide = 5.4, .top = seam_high };
        out.arms = .{ .holds = takes_him[0..arms], .wild = 0.6 };
    } else if (t < Into.alone) {
        const k = hurrying(t - Into.fetched, Into.alone - Into.fetched);
        out.him = .{
            .who = .{ .man = .hurt },
            .gone = mix(-2, swallowed, k),
            .leans = 0.35 * k,
            .shade = number.half_even(8 * (1 - k)),
            .cut = -1,
        };
        out.seam = .{ .wide = 5.4 + 1.4 * trig.sin(k * 3), .top = seam_high };
        out.arms = .{ .holds = takes_him[0..arms], .led = out.him.gone, .wild = 0.6 };
        out.ring = 0.5 * float(t - Into.fetched);
    } else if (t < Into.again) {
        const k = t - Into.alone;
        const shrunk = shrinks * float(k -| 2) / 4;
        out.him = .{ .who = .nobody, .shade = 0 };
        out.seam = .{
            .wide = ([_]f64{ 4, 1.5, 0.5, 0.5, 0.5, 0.5, 0.5 })[k],
            .top = seam_high - shrunk,
            .low = shrunk,
            .hot = k == 1 or k == 2,
        };
        out.ring = 2.5 + 0.55 * float(k + 1);
    } else if (t < Into.steps) {
        const k = t - Into.again;
        out.him = .{ .who = .nobody, .shade = 0 };
        out.seam = .{ .wide = ([_]f64{ 2, 4.5, 6.5, 7 })[k], .top = seam_high, .hot = k < 2 };
        out.arms = .{
            .holds = feels_out[0..arms],
            .wild = 0.6,
            .out = ([_]f64{ 0.35, 0.8, 1.05, 1 })[k],
        };
        if (k < 2) out.ring = 6.35 + 0.4 * float(k + 1);
    } else if (t < Into.shuts) {
        const k = settling(t - Into.steps, Into.shuts - Into.steps);
        out.him = .{
            .who = .alien,
            .gone = mix(comes_from, 0, k),
            .shade = number.half_even(9 * k),
            .cut = if (k < 0.97) -2 else null,
            .unfolded = unfolds(level, t - Into.steps),
        };
        out.seam = .{ .wide = 7 - 2 * k, .top = seam_high };
        if (1 - k > least_out) {
            out.arms = .{ .holds = feels_out[0..arms], .wild = 0.6, .out = 1 - k };
        }
    } else {
        const k = @min(t - Into.shuts, 2);
        out.him = .{ .who = .alien };
        out.seam = .{
            .wide = ([_]f64{ 2.5, 0.6, 0.5 })[k],
            .top = if (k < 2) seam_high else 23,
            .low = if (k < 2) 0 else 15,
            .hot = true,
        };
    }
    return out;
}
const shrinks = 18;

// a body whose arms reach past the seam's far side: they come round it one after the other, not all
// at once as he is whole; `step` frames after he comes, four in all
fn unfolds(level: u2, step: usize) f64 {
    if (level == 1) return 0;
    return ([_]f64{ 0, 0.3, 0.6, 0.85 })[@min(step, folds_after)];
}
const folds_after = 3;
const least_out = 0.03;

/// frame `t` of the way back
pub fn back(t: usize, level: u2) Frame {
    var out = back_first(t, level);
    out.clock = @intCast(t + 70);
    if (out.seam) |*seam| seam.* = grown(seam.*, level);
    return out;
}

fn back_first(t: usize, level: u2) Frame {
    var out: Frame = .{ .him = .{ .who = .alien }, .clock = 0 };
    if (t < Back.drawn) {
        out.seam = .{
            .wide = ([_]f64{ 0.5, 3, 6 })[t],
            .top = seam_high,
            .low = ([_]f64{ 14, 5, 0 })[t],
            .hot = true,
        };
    } else if (t < Back.gone) {
        const k = hurrying(t - Back.drawn, Back.gone - Back.drawn);
        out.him.gone = mix(0, back_swallowed, k);
        out.him.leans = 0.2 * k;
        out.him.shade = number.half_even(8 * (1 - k));
        out.him.cut = -1;
        out.him.unfolded = unfolds(level, folds_after -| (t - Back.drawn));
        out.seam = .{ .wide = 6, .top = seam_high };
    } else if (t < Back.set_down) {
        const shut = t == Back.shut;
        out.him = .{ .who = .nobody, .shade = 0 };
        out.seam = .{ .wide = if (shut) 2 else 4, .top = seam_high, .hot = shut };
    } else if (t < Back.kneels) {
        const i = t - Back.set_down;
        const k = settling(i, Back.kneels - Back.set_down);
        out.him = .{
            .who = .{ .man = .hurt },
            .gone = mix(back_comes_from, 0, k),
            .shade = number.half_even(8 * k),
            .cut = if (i < 4) -1 else null,
        };
        out.seam = .{
            .wide = ([_]f64{ 7, 6, 4, 2, 0.5 })[i],
            .top = seam_high,
            .hot = i > 2,
        };
        if (i < 4) out.arms = .{
            .holds = sets_him_down[0..down_by_level[level - 1]],
            .sag = 2,
            .out = ([_]f64{ 0.7, 1, 0.8, 0.4 })[i],
        };
    } else out.him.who = .{ .man = if (t < Back.rises) .kneels else .rises };
    return out;
}

// the share of `count` frames gone after frame `t` of them, fast first
fn settling(t: usize, count: usize) f64 {
    return ease.out(.cubic, float(t + 1) / float(count));
}

// and slow first
fn hurrying(t: usize, count: usize) f64 {
    const share = float(t + 1) / float(count);
    return share * share * share;
}

fn grown(seam: Seam, level: u2) Seam {
    const high = highs[level - 1];
    return .{
        .wide = if (seam.wide > 1) seam.wide * wides[level - 1] else seam.wide,
        .top = seam.top * high,
        .low = seam.low * high,
        .hot = seam.hot,
    };
}

/// px down the view he is, `gone` so far to the seam at `side`
pub fn aside(gone: f64, side: [2]f64) f64 {
    return (side[1] + 1) * std.math.clamp(gone / side[0], 0, 1);
}

/// the seam round its foot
pub fn draw_seam(shape: *AlienShape, seam: Seam, clock: u32) void {
    const high = seam.top - seam.low;
    if (high < 1) return;
    const open = seam.wide > 1;
    const first: i32 = whole(-number.half_even(seam.top));
    const last: i32 = whole(-number.half_even(seam.low));
    const flickers: i32 = @intCast(clock / 2);
    const runs: i32 = @intCast(clock / 3);
    var y = first;
    while (y <= last) : (y += 1) {
        const up = std.math.clamp((-float(y) - seam.low) / high, 0, 1);
        const torn = if (open) 0.8 * (number.soft_noise(y * 2, flickers, 5) - 0.3) else 0;
        const lens = number.power(0.7, trig.sin(std.math.pi * up));
        const half: i32 = whole(number.half_even(seam.wide * lens + torn));
        var x = -half;
        while (x <= half) : (x += 1) {
            const inside = @abs(x) < half - 1 or (half < 2 and open);
            const lip: palette.Color = if (@mod(x + y + runs, 3) != 0) .purple else .blue;
            const hair: palette.Color = if (seam.hot) .snow else .navy;
            const rim = if (open) lip else hair;
            shape.put(x, y, if (inside) .ink else rim);
        }
        if (!open) continue;
        shape.put(-half - 1, y, if (seam.hot) .snow else .pink);
        shape.put(half + 1, y, if (seam.hot or @mod(y, 3) != 0) .snow else .sky);
    }
}

/// the arms from the seam at `side` to where they hold, one line of ink round them all
pub fn draw_arms(
    shape: *AlienShape,
    arms: *const Arms,
    grip: *const limb.Grip,
    side: [2]f64,
    level: u2,
    clock: u32,
) void {
    const beat = float(clock);
    for (arms.holds, 0..) |hold, j| {
        const nth = float(j);
        // they hang a px over the seam's foot
        const root = [2]f64{ side[0], side[1] + 1 - hold.root_up * highs[level - 1] };
        const led = [2]f64{
            @max(root[0] + 1, hold.at[0] + arms.led),
            hold.at[1] + aside(arms.led, side),
        };
        const held = if (arms.led == 0) hold.at else led;
        const end = [2]f64{ mix(root[0], held[0], arms.out), mix(root[1], held[1], arms.out) };
        const over = [2]f64{ end[0] - root[0], end[1] - root[1] };
        if (over[0] * over[0] + over[1] * over[1] <= 4) continue;
        const sags: f64 = if (j % 2 == 1) 1 else -0.8;
        const middle = [2]f64{
            (root[0] + end[0]) / 2 + trig.sin(beat * 0.8 + 2 * nth) * arms.wild,
            (root[1] + end[1]) / 2 - arms.sag * sags + trig.cos(beat * 0.7 + nth) * arms.wild,
        };
        limb.draw_grip(shape, grip, .{ root, middle, end }, clock, @intCast(j));
    }
    shape.outline(.ink);
    shape.lower(1);
}

const RingPx = struct { i32, i32, palette.Color };
// the Star-ring as it lies in the bag: a blue band, a stone with the night and one star in it
const ring_px = [_]RingPx{
    .{ -1, -4, .blue }, .{ 0, -4, .blue }, .{ 1, -4, .navy },   .{ -2, -3, .blue },
    .{ -1, -3, .navy }, .{ 0, -3, .sand }, .{ 1, -3, .navy },   .{ 2, -3, .navy },
    .{ -1, -2, .navy }, .{ 0, -2, .navy }, .{ 1, -2, .purple }, .{ -2, -1, .sky },
    .{ 2, -1, .blue },  .{ -2, 0, .snow }, .{ 2, 0, .blue },    .{ -2, 1, .sky },
    .{ 2, 1, .blue },   .{ -1, 2, .blue }, .{ 0, 2, .blue },    .{ 1, 2, .blue },
};

/// the ring round its middle, seen on its edge as it turns
pub fn draw_ring(shape: *AlienShape, turned: f64) void {
    const wide = @max(0.2, @abs(trig.cos(turned)));
    for (ring_px) |own| shape.put(whole(number.half_even(float(own[0]) * wide)), own[1], own[2]);
    shape.outline(.ink);
    if (wide > faces_from) for (star) |own| shape.put(own[0], own[1], own[2]);
}
// its star flashes as it faces the view
const faces_from = 0.93;
const star = [_]RingPx{
    .{ 0, -3, .snow },  .{ -1, -3, .snow }, .{ 1, -3, .snow }, .{ 0, -2, .snow },
    .{ 0, -4, .snow },  .{ 0, -5, .snow },  .{ 0, -6, .sand }, .{ -2, -3, .snow },
    .{ -3, -3, .sand }, .{ 2, -3, .snow },  .{ 3, -3, .sand },
};

/// a light by night: from the seam, or from the ring alone, px from his feet; how far, a share
pub const Shine = struct { at: [2]f64, far: f64 };

pub fn shines(frame: *const Frame, side: [2]f64) ?Shine {
    const seam = frame.seam orelse return null;
    if (seam.wide <= 1 and !seam.hot) return .{ .at = .{ ring_at[0], 0 }, .far = 0.35 };
    const hot: f64 = if (seam.hot) 0.35 else 0;
    return .{ .at = side, .far = @min(1, 0.3 + seam.wide / 10 + hot) };
}

fn float(value: anytype) f64 {
    return @floatFromInt(value);
}

fn whole(value: f64) i32 {
    return @intFromFloat(value);
}

test {
    _ = @import("test_reached.zig");
}
