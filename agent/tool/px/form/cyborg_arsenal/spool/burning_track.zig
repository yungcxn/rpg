//! the rut of the driven wheel, and the fire a white one leaves in it: his whole way can be read

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const wheel_parts = @import("wheel_parts.zig");
const wheel_flecks = @import("wheel_flecks.zig");
const wheel_drag = @import("wheel_drag.zig");

const float = kit.float;
const noise = kit.noise;
const step = 5;
const burns_for = 64;
const rut_lives = 60;
// it burns from here on
const white = 2.6;

/// a tongue of fire in the rut
pub const Tongue = struct { at: [2]f64, age: f64, taken: ?f64, k: usize, lean: f64 };

pub const Track = struct {
    tongues: [200]Tongue = undefined,
    count: usize = 0,

    /// those whose foot is on this row
    pub fn draw(
        track: *const Track,
        c: Canvas,
        row: f64,
        level: usize,
        t: usize,
        him: [2]f64,
    ) void {
        for (track.tongues[0..track.count]) |tongue| {
            if (@round(tongue.at[1]) != row) continue;
            const off = [2]f64{ tongue.at[0] - him[0], tongue.at[1] - him[1] };
            const near = @abs(off[0]) < 9 and off[1] > -2 and off[1] < 14;
            lick(c, tongue, level, t, if (near) 0.35 else 1);
        }
    }
};

fn on_ground(wheel: wheel_drag.Wheel) bool {
    return switch (wheel.phase) {
        .ride, .loose, .sawing => true,
        .away, .held, .homing => false,
    };
}

/// draws the rut and tells where it burns
pub fn lay(c: Canvas, run: *const wheel_drag.Run, t: usize) Track {
    var track: Track = .{};
    var far: f64 = 0;
    var next: f64 = 0;
    for (1..t + 1) |then| {
        const a = run.moments[then - 1].wheel;
        const b = run.moments[then].wheel;
        if (!on_ground(a) or !on_ground(b)) continue;
        const long = std.math.hypot(b.at[0] - a.at[0], b.at[1] - a.at[1]);
        const age = float(t - then);
        var d: f64 = 0;
        while (d < long) : (d += 0.5) {
            const at = kit.mix(a.at, b.at, d / long);
            rut(c, at, @intFromFloat(far + d), age, b.heat, run.scene.level);
        }
        far += long;
        if (b.heat < white or run.scene.level == 0) continue;
        while (next < far) : (next += step) {
            if (next < far - long) continue;
            const at = kit.mix(a.at, b.at, 1 - (far - next) / long);
            const taken = drunk(run, at, t);
            if (track.count == track.tongues.len) break;
            const lean = if (b.at[0] >= a.at[0]) @as(f64, -0.25) else 0.25;
            const k: usize = @intFromFloat(next / step);
            track.tongues[track.count] =
                .{ .at = at, .age = age, .taken = taken, .k = k, .lean = lean };
            track.count += 1;
        }
    }
    return track;
}

/// frames since the wheel took this fire in on its way home, minus: until then
fn drunk(run: *const wheel_drag.Run, at: [2]f64, t: usize) ?f64 {
    if (run.scene.level < 2) return null;
    for (1..wheel_drag.last) |then| {
        const a = run.moments[then - 1].wheel;
        const b = run.moments[then].wheel;
        if (b.phase != .homing) continue;
        if (at[0] > a.at[0] or at[0] < b.at[0] or @abs(at[1] - b.at[1]) > 5) continue;
        return float(t) - float(then);
    }
    return null;
}

/// two dotted lines the teeth press, glowing at first
fn rut(c: Canvas, at: [2]f64, far: usize, age: f64, heat: f64, level: usize) void {
    if (age > rut_lives * (0.6 + 0.4 * noise(far, 4)) or far % 4 == 3) return;
    const y = kit.ground + 1 + @round(at[1]);
    const accent = wheel_parts.accents[level];
    const cold = far % 4 == 0;
    const cooled: kit.Color = if (cold) .ink else .wine;
    const glows = heat >= 1 and age < 9;
    const tone = if (glows) accent[if (age < 4) 1 else 2] else cooled;
    c.put(@round(at[0]), y, tone);
    if (far % 4 == 1) c.put(@round(at[0]) + 1, y + 1, .ink);
}

fn lick(c: Canvas, tongue: Tongue, level: usize, t: usize, held: f64) void {
    const accent = wheel_parts.accents[level];
    const k = tongue.k;
    const x = @round(tongue.at[0]);
    const y = kit.ground + 1 + @round(tongue.at[1]);
    var lean = tongue.lean;
    var flare: f64 = 1;
    if (tongue.taken) |after| {
        if (after >= 0) {
            if (after < 16 and k % 2 == 0) kit.puff(c, x, y - 2, 2, @intFromFloat(after), 13, k);
            return;
        }
        if (after > -5) {
            lean = 0.7;
            flare = 1.8 + 0.16 * after;
        }
    }
    const lives = burns_for * (0.75 + 0.35 * noise(k, 21));
    if (tongue.age > lives) return;
    const rise = @min(1, (tongue.age + 1) / 4);
    const flicker = 0.7 + 0.5 * noise(k + t / 2 * 7, 9);
    // every other one is a small one
    const own: f64 = if (k % 2 == 0) 1 + 0.4 * noise(k, 31) else 0.4;
    const left = 1 - tongue.age / lives;
    const high = @round((2 + 7 * left) * rise * flicker * own * flare * held);
    for (0..step) |i| {
        const charred = noise(k * 5 + i, 3) < 0.3;
        c.put(x + float(i) - 2, y + 1, if (charred) .ink else accent[3]);
    }
    var up: f64 = 0;
    while (up <= high) : (up += 1) {
        const u = up / @max(1, high);
        const sway = @sin(up * 0.7 + float(t) * 0.5 + x) * u + lean * up;
        const half: f64 = if (u < 0.7 and high > 2) 1 else 0;
        const cool = u + 0.5 * (1 - left);
        c.put(x + sway - half, y - up, accent[if (cool < 0.7) 2 else 3]);
        c.put(x + sway + half, y - up, accent[if (cool < 0.7) 2 else 3]);
        const core: kit.Color = if (level == 1) .sand else .snow;
        const bright = if (cool < 0.45) core else accent[1];
        c.put(x + sway, y - up, if (cool < 0.85) bright else accent[2]);
    }
    if (level == 2 and (k + t / 2) % 13 == 0 and left > 0.4) {
        wheel_flecks.bolt(c, .{ x, y - 3 }, .{ x + 11, y - 4 }, t / 2 + k, 1);
    }
}
