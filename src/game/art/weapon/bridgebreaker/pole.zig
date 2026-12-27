//! the beam along the view: it goes over away from the eye or towards it, its broad face seen

// ported from agent/workfiles/art/weapons/bridgebreaker.py Pole and above
const std = @import("std");
const cyborg_ink = @import("../../form/cyborg/ink.zig");
const trig = @import("engine:trig.zig");
const Color = @import("palette").Color;
const Scratch = @import("../../form/cyborg/Scratch.zig");
const art_weapon_bridgebreaker = @import("../bridgebreaker.zig");
const grain = @import("../../base/grain.zig");
const Place = @import("Place.zig");

pub const Seen = struct {
    level: u2,
    /// 0 flat the way he looks, 90 on its end, 180 behind him
    degrees: f64,
    /// px of it behind what it turns on
    back: f64,
    /// he looks towards the eye
    nearer: bool,
    turned: bool,
};

const window: Color = .lime;
pub const seen_through = window;

/// px down the screen from what it turns on, `far` px along the beam
fn down(seen: Seen, far: f64) f64 {
    const angle = std.math.degreesToRadians(seen.degrees);
    const way: f64 = if (seen.nearer) 1 else -1;
    return way * Place.share_seen * trig.cos(angle) * far - trig.sin(angle) * far;
}

pub fn draw(scratch: *Scratch, at: [2]f64, seen: Seen) void {
    const long = art_weapon_bridgebreaker.long[seen.level];
    const half = art_weapon_bridgebreaker.half[seen.level];
    const flat = trig.cos(std.math.degreesToRadians(seen.degrees));
    const way: f64 = if (seen.nearer) 1 else -1;
    // what is nearer the eye is wider
    const near_wide = half * (1 - way * 0.06 * flat);
    const far_wide = half * (1 + way * 0.2 * flat);
    const first = down(seen, -seen.back);
    const last = down(seen, long - seen.back);
    const count: usize = @intFromFloat(@max(1, @round(@abs(last - first))));
    for (0..count + 1) |j| {
        const share = num(j) / num(count);
        const wide = std.math.lerp(near_wide, far_wide, share);
        const y = @round(at[1]) + @round(std.math.lerp(first, last, share));
        const along = @min(long - 0.1, share * long);
        var x: i32 = -@as(i32, @round(wide));
        while (x <= @as(i32, @round(wide))) : (x += 1) {
            const across = num(x) / @max(1, wide);
            const color = face(seen.level, if (seen.turned) long - 0.1 - along else along, across);
            scratch.put(@round(at[0]) + num(x), y, color);
        }
    }
    // the end that looks at us, its cut
    const lower = @max(first, last);
    const wide: i32 = @round(if (last > first) far_wide else near_wide);
    const deep: i32 = @round(1 + 6 * @abs(flat));
    var x = -wide;
    while (x <= wide) : (x += 1) {
        var z: i32 = 1;
        while (z <= deep) : (z += 1) {
            const under: Color = if (num(z) > num(deep) - 1.5) .navy else .blue;
            const color = if (z == 1) .sky else under;
            scratch.put(@round(at[0]) + num(x), @round(at[1]) + @round(lower) + num(z), color);
        }
    }
}

/// its broad face, `across` -1 to 1
fn face(level: u2, along: f64, across: f64) Color {
    if (level != 1) {
        const off = across * art_weapon_bridgebreaker.half[level] * 0.8;
        return art_weapon_bridgebreaker.skin(level, along, off, across < 0);
    }
    const brace = 1 - @abs(cyborg_ink.wrap(along, 13) / 6.5 - 1) * 2;
    const end = art_weapon_bridgebreaker.long[1] - 2.4;
    const rim = @abs(across) > 0.74 or along < 2.4 or along > end;
    if (rim) return if (across < 0) .snow else .sky;
    if (@abs(across - brace * 0.74) < 0.2) return if (across < brace) .snow else .blue;
    return window;
}

/// the wall on its way: where its tip was a moment ago, dark, coming apart upwards
pub fn wall(scratch: *Scratch, at: [2]f64, was: Seen, now: Seen) void {
    const long = art_weapon_bridgebreaker.long[now.level];
    const half = art_weapon_bridgebreaker.half[now.level] * 1.1;
    const top = down(was, long);
    const tip = down(now, long);
    if (top >= tip - 3) return;
    const lowest = @min(tip, down(now, 0));
    var y: i32 = @round(top);
    while (num(y) <= lowest) : (y += 1) {
        const share = (lowest - num(y)) / @max(1, lowest - top);
        var x: i32 = -@as(i32, @round(half));
        while (x <= @as(i32, @round(half))) : (x += 1) {
            if (grain.soft(num(x), num(y), 5) <= 0.62 * share - 0.06) continue;
            const brace = 1 - @abs(cyborg_ink.wrap(num(y), 13) / 6.5 - 1) * 2;
            const lattice = now.level == 1 and @abs(num(x) / half - brace) < 0.16;
            const color: Color = if (@abs(num(x)) > half - 1.6 or lattice) .sky else .navy;
            scratch.put(@round(at[0]) + num(x), @round(at[1]) + num(y), color);
        }
    }
}

fn num(whole: anytype) f64 {
    return @floatFromInt(whole);
}
