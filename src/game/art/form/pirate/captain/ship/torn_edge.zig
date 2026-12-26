//! his ship as she lies in her cloud: she comes out of its torn edge, she rolls

const std = @import("std");
const trig = @import("engine:trig.zig");
const number = @import("../../../../base/number.zig");
const soft = @import("../../gun/piece/soft.zig");
const cyborg_ink = @import("../../../cyborg/ink.zig");

/// nothing of her aft of the torn edge `veil`, `tilt` px a px round `about`
const Berth = struct { t: f64, veil: f64, tilt: f64, about: f64 };

/// all of the canvas `her` under what is on the canvas `over`
pub fn lay_under(her: anytype, over: anytype, berth: Berth) void {
    const words = her.filled[0].len;
    // how far each column of her sinks as she rolls: a word of them lies on a few rows
    var steps: [words]Steps = undefined;
    for (&steps, 0..) |*step, word| step.read(her.corner[0] + @as(i32, @intCast(word * 64)), berth);
    for (&her.filled, &her.px, 0..) |*filled, *line, row| {
        const y = @as(i32, @intCast(row)) + her.corner[1];
        const down = cyborg_ink.float(y - 10);
        const ragged = soft.at(down * 0.8, berth.t * 0.1, 4) - 0.5;
        const edge = berth.veil - 4 * trig.sin(down * 0.33 + 1) - 5 * ragged;
        const from: i32 = @intFromFloat(@ceil(edge));
        const colors: *const [words][64]u8 = @ptrCast(line);
        for (filled, colors, &steps, 0..) |own, *px, *step, word| {
            const x = @as(i32, @intCast(word * 64)) + her.corner[0];
            const aft = std.math.clamp(from - x, 0, 64);
            if (own == 0 or aft == 64) continue;
            const out = own & ~@as(u64, 0) << @intCast(aft);
            for (step.columns[0..step.count], step.sinks[0..step.count]) |columns, sinks| {
                const found = out & columns & over.empty(x, y + sinks);
                if (found != 0) over.put_row(x, y + sinks, found, px);
            }
        }
    }
}

// which of 64 columns sink by the same px
const Steps = struct {
    columns: [most]u64,
    sinks: [most]i32,
    count: usize,

    // she tilts a px in fifty at most
    const most = 4;

    fn read(steps: *Steps, x0: i32, berth: Berth) void {
        steps.count = 0;
        for (0..64) |column| {
            const x = cyborg_ink.float(x0 + @as(i32, @intCast(column)));
            const sinks: i32 = @intFromFloat(number.half_even((x - berth.about) * berth.tilt));
            if (steps.count == 0 or steps.sinks[steps.count - 1] != sinks) {
                steps.columns[steps.count] = 0;
                steps.sinks[steps.count] = sinks;
                steps.count += 1;
            }
            steps.columns[steps.count - 1] |= @as(u64, 1) << @intCast(column);
        }
    }
};
