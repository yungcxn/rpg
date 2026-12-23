//! the fire a hot wheel leaves on its way, and takes in again when it runs home over it

const std = @import("std");
const kit = @import("../kit.zig");
const wheel_parts = @import("wheel_parts.zig");
const wheel_flecks = @import("wheel_flecks.zig");
const show = @import("show.zig");

const float = kit.float;
const noise = kit.noise;
const step = 5;
const burns_for = 58;
// px of the rut that catch
const fuse = 44;

pub fn draw(frame: show.Frame) !void {
    for (frame.show.legs) |leg| {
        if (!leg.burns or leg.at > frame.t) continue;
        const end = frame.end_of(leg);
        const lit_at = frame.wheel(float(leg.at))[0];
        var x: f64 = 0;
        while (x < float(frame.c.w)) : (x += step) {
            const born = passed(frame, leg.at, end, x) orelse
                caught(frame, leg.at, lit_at - x) orelse continue;
            if (born <= frame.t) tongue(frame, x, born);
        }
    }
}

/// the rut behind the first burning bite catches fire too, away from the wheel
fn caught(frame: show.Frame, lit: usize, behind: f64) ?usize {
    if (behind < 0 or behind > fuse) return null;
    for (frame.show.legs) |leg| if (leg.burns and leg.at < lit) return null;
    return lit + @as(usize, @intFromFloat(behind / 6));
}

/// the first frame in which the wheel's middle runs over the column
fn passed(frame: show.Frame, from: usize, end: usize, x: f64) ?usize {
    for (from + 1..end) |t| {
        const a = frame.wheel(float(t - 1))[0];
        const b = frame.wheel(float(t))[0];
        if ((a <= x and x < b) or (b < x and x <= a)) return t;
    }
    return null;
}

fn drunk(frame: show.Frame, x: f64) ?usize {
    for (frame.show.legs) |leg| {
        if (!leg.drinks) continue;
        if (passed(frame, leg.at, frame.end_of(leg), x)) |t| return t;
    }
    return null;
}

fn tongue(frame: show.Frame, x: f64, born: usize) void {
    const c = frame.c;
    const t = frame.t;
    const accent = wheel_parts.accents[frame.show.level];
    const column: usize = @intFromFloat(x);
    const age = float(t - born);
    const lives = burns_for * (0.75 + 0.35 * noise(column, 21));
    const y = kit.ground + 1;
    var lean: f64 = 0;
    var flare: f64 = 1;
    if (drunk(frame, x)) |taken| {
        if (t >= taken) {
            const after = t - taken;
            if (after < 22) for (0..step) |i| {
                if (noise(column + i, 5) > float(after) / 22) c.put(x + float(i), y, .ink);
            };
            if (column % 4 == 0) kit.puff(c, x, y - 2, 2, after, 13, column);
            return;
        }
        const left = float(taken - t);
        if (left < 5) {
            const hub = frame.wheel(float(t))[0];
            lean = if (hub > x) 0.7 else -0.7;
            flare = 1.8 - 0.16 * left;
        }
    }
    if (age > lives) return;
    const rise = @min(1, (age + 1) / 4);
    const flicker = 0.7 + 0.5 * noise(column + t / 2 * 7, 9);
    // every other one is a small one
    const own: f64 = if (column / step % 2 == 0) 1 + 0.4 * noise(column, 31) else 0.4;
    // low where he walks, he stays a shape of his own
    const near = @abs(x - frame.bodies[t].pose.x) < 8;
    const held: f64 = if (near) 0.45 else 1;
    const high = @round((2 + 7 * (1 - age / lives)) * rise * flicker * own * flare * held);
    for (0..step) |i| {
        const charred = noise(column + i, 3) < 0.3;
        c.put(x + float(i) - 1, y + 1, if (charred) .ink else accent[3]);
    }
    var up: f64 = 0;
    while (up <= high) : (up += 1) {
        const u = up / @max(1, high);
        const sway = @sin(up * 0.7 + float(t) * 0.5 + x) * u + lean * up;
        const half: f64 = if (u < 0.7 and high > 2) 1 else 0;
        const cool = u + 0.5 * age / lives;
        c.put(x + sway - half, y - up, accent[if (cool < 0.7) 2 else 3]);
        c.put(x + sway + half, y - up, accent[if (cool < 0.7) 2 else 3]);
        const core: kit.Color = if (frame.show.level == 1) .sand else .snow;
        const bright = if (cool < 0.45) core else accent[1];
        c.put(x + sway, y - up, if (cool < 0.85) bright else accent[2]);
    }
    // the blue one spits from tongue to tongue
    if (frame.show.level == 2 and (column / step + t / 2) % 13 == 0 and age < lives * 0.7) {
        wheel_flecks.bolt(c, .{ x, y - 3 }, .{ x + 11, y - 4 }, t / 2 + column, 1);
    }
}
