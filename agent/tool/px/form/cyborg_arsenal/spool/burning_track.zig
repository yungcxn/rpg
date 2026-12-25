//! the rut of the driven wheel, and the fire a white one leaves in it: his whole way can be read

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const wheel_track = @import("cyborg_drawn").track;
const wheel_drag = @import("wheel_drag.zig");

const float = kit.float;
const step = wheel_track.step;
// it burns from here on
const white = 2.6;

const Tongue = wheel_track.Tongue;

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
            var one = tongue;
            one.at = .{ @round(tongue.at[0]), kit.ground + 1 + row };
            wheel_track.lick(c, one, level, t, if (near) 0.35 else 1);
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
            wheel_track.rut(c, .{
                .at = .{ @round(at[0]), kit.ground + 1 + @round(at[1]) },
                .far = @intFromFloat(far + d),
                .age = age,
            }, b.heat, run.scene.level);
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
            track.tongues[track.count] = .{
                .at = at,
                .age = age,
                .taken = taken,
                .k = k,
                .lean = lean,
                .floor = kit.ground + 1,
            };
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
