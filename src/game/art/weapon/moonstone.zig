//! the Moon Sword by rule: a broken basalt column, the frosted leaf, a night, its moon in a bite

// ported from agent/workfiles/art/weapons/moon.py Moon, the look the user picked: along from the
// hand to the tip, across, the lit limb positive
const std = @import("std");
const quick = @import("engine:quick.zig");
const trig = @import("engine:trig.zig");
const Color = @import("palette").Color;
const Cutout = @import("Cutout.zig");
const grain = @import("../base/grain.zig");

/// film frames after which its own clock starts over
pub const turns = 1 << 16;
/// px from the hand to the tip
pub const reach = [3]f64{ 16, 24, 28 };

const grip_long = 5;
const farthest_across = 8;
// the place of the bite, along and across, and its moon's
const bite = [2]f64{ 13.5, -6.2 };
const bite_wide = 5.2;
const own_moon = [2]f64{ 13.5, -6.4 };
const own_moon_wide = 3;

pub const Seen = struct {
    level: u2,
    degrees: f64,
    /// the limb looks the other way round
    turned: bool = false,
    /// how much of its length is seen: less as he looks up or down
    share: f64 = 1,
    /// its own clock, a step a film frame: light runs along it, the moon in the bite turns
    beat: f64 = 0,
};

/// what is left of its length at `degrees` on the screen as he looks up or down
pub fn foreshortened(degrees: f64) f64 {
    const angle = std.math.degreesToRadians(degrees);
    return trig.hypot(trig.cos(angle), 0.74 * trig.sin(angle));
}

pub fn draw(out: *Cutout, seen: Seen) void {
    const long = reach[seen.level] * seen.share;
    const turn: Cutout.Turn = .of(seen.degrees);
    const box: Cutout.Box = .{ .from = -grip_long, .to = long, .across = farthest_across };
    out.shape(turn, box, Stone{ .seen = seen });
    out.outline();
    if (seen.level == 2) hung_moon(out, turn, seen);
}

const Stone = struct {
    seen: Seen,

    pub fn color(self: Stone, seen_along: f64, straight: f64) Color {
        const level = self.seen.level;
        const along = seen_along / self.seen.share;
        const across = if (self.seen.turned) -straight else straight;
        const at: i32 = @trunc(along);
        if (along < -grip_long or along > reach[level]) return .clear;
        if (along < 0) {
            if (@abs(across) >= 1.1) return .clear;
            return if (@rem(at, 2) != 0) .rust else .wine;
        }
        if (along < 1.6) return if (@abs(across) < guard_wide[level]) .sky else .clear;
        return switch (level) {
            0 => self.column(along, across),
            1 => self.leaf(along, across),
            else => self.night(along, across),
        };
    }

    // basalt breaks in steps
    fn column(self: Stone, along: f64, across: f64) Color {
        const at: i32 = @trunc(along);
        const stepped: f64 = if (across > -1.6) 2.5 else 6;
        const end = reach[0] - if (across > 0.8) 0 else stepped;
        const chipped = along > 6 and along < 7.6 and across < -2.2;
        if (@abs(across) > column_wide or along > end or chipped) return .clear;
        if (across > column_wide - 1.3) {
            const run = self.seen.beat * 0.45;
            const glint = run - 26 * @floor(run / 26);
            return if (@abs(along - glint) < 4) .snow else .sky;
        }
        if (across < -1.4) {
            return if (grain.at(at, @trunc(across), 4) > 0.3) .rust else .wine;
        }
        return switch (@mod(at, 5)) {
            0, 1 => .blue,
            4 => .ink,
            else => .navy,
        };
    }

    fn leaf(self: Stone, along: f64, across: f64) Color {
        const share = along / reach[1];
        const wide = 3.9 * if (share < 0.45)
            trig.sin(@min(1, share * 1.7 + 0.2) * std.math.pi * 0.5)
        else
            1 - quick.pow_wide((share - 0.45) / 0.55, 1.5);
        if (@abs(across) > wide) return .clear;
        const breathes: f64 = if (trig.sin(self.seen.beat * 0.13 - along * 0.22) > 0.2) 0.9 else 0;
        const limb = 1.3 + breathes;
        if (across > wide - limb) return .snow;
        const run: i32 = @trunc(along + self.seen.beat * 0.1);
        const frost = @abs(across + 0.4) < 0.5 and @mod(run, 7) < 3;
        if (across < 1.1 - wide or frost) return .sky;
        return if (across > -1) .blue else .navy;
    }

    fn night(self: Stone, along: f64, across: f64) Color {
        const share = along / reach[2];
        const wide = 6.6 * if (share < 0.6)
            trig.sin(@min(1, share * 1.3 + 0.2) * std.math.pi * 0.5)
        else
            1 - quick.pow_wide((share - 0.6) / 0.4, 1.9);
        const off = trig.hypot(along - bite[0], across - bite[1]);
        if (@abs(across) > wide or off < bite_wide) return .clear;
        if (across > wide - 1.9) return .snow;
        if (across > wide - 3) return .sky;
        if (off < bite_wide + 1.1) return .purple;
        if (across < 1 - wide) return .blue;
        const x: i32 = @trunc(along);
        const y: i32 = @trunc(across);
        const beat: i32 = @trunc(self.seen.beat);
        const twinkles = @mod(@divFloor(beat, 8) + x, 5) != 0;
        if (@mod(x * 7 + y * 13, 31) == 0 and twinkles) return .snow;
        return if (@mod(x + y * 2, 9) != 0) .navy else .ink;
    }
};
const guard_wide = [3]f64{ 2.2, 2.6, 3.2 };
const column_wide = 3.7;

// its own small moon: it bobs in the bite and turns, new to full and back
fn hung_moon(out: *Cutout, turn: Cutout.Turn, seen: Seen) void {
    const way: f64 = if (seen.turned) -1 else 1;
    const bob = trig.sin(seen.beat * 0.16) * 0.8;
    const along = own_moon[0] * seen.share;
    const across = (own_moon[1] - bob) * way;
    const at = [2]f64{
        turn.cos * along - turn.sin * across,
        turn.sin * along + turn.cos * across,
    };
    const phase = 0.3 + 0.7 * @abs(trig.sin(seen.beat * 0.05));
    var moon: Cutout = undefined;
    moon.begin();
    var y = @floor(at[1] - own_moon_wide);
    while (y <= @ceil(at[1] + own_moon_wide)) : (y += 1) {
        var x = @floor(at[0] - own_moon_wide);
        while (x <= @ceil(at[0] + own_moon_wide)) : (x += 1) {
            const aside = (x - at[0]) / own_moon_wide;
            const down = (y - at[1]) / own_moon_wide;
            if (trig.hypot(aside, down) > 1 + 0.32 / @as(f64, own_moon_wide)) continue;
            const half = @sqrt(@max(0, 1 - down * down));
            const lit = aside >= half * (1 - 2 * phase);
            moon.set(.{ @intFromFloat(x), @intFromFloat(y) }, if (lit) .snow else .blue);
        }
    }
    moon.outline();
    out.lay(&moon);
}

test "the stone is as long as it reaches, and shorter seen from before or behind" {
    for (0..3) |level| for ([_]f64{ 0, 90 }) |degrees| {
        const share = if (degrees == 90) foreshortened(90) else 1;
        var cutout: Cutout = .{};
        draw(&cutout, .{ .level = @intCast(level), .degrees = degrees, .share = share });
        const far: i32 = @round(reach[level] * share);
        var last: i32 = 0;
        for (0..Cutout.middle - 2) |i| {
            for ([_]i32{ -4, -2, 0, 2, 4 }) |aside| {
                const along: i32 = @intCast(i);
                const at: [2]i32 = if (degrees == 0) .{ along, aside } else .{ aside, along };
                const color = cutout.get(at);
                if (color != .clear and color != .ink) last = @max(last, along);
            }
        }
        try std.testing.expect(last <= far and far - last <= 2);
    };
}
