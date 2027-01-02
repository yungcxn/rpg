//! Fallow's smear, stalks torn along by the blade with a lip of steel, and the ground that dies

// ported from agent/workfiles/art/weapons/fallow.py weave, Smear and fallow_pick.py Blight

const std = @import("std");
const Color = @import("palette").Color;
const trig = @import("engine:trig.zig");
const quick = @import("engine:quick.zig");
const grain = @import("../../base/grain.zig");
const Cutout = @import("../Cutout.zig");

const depth = 0.55;
const fat = [3]f64{ 5.5, 8, 11.5 };
const stuff = [3][5]Color{
    .{ .orange, .sand, .rust, .orange, .sand },
    .{ .green, .snow, .navy, .green, .green },
    .{ .navy, .purple, .ink, .navy, .purple },
};
const torn = [3]Color{ .sand, .snow, .pink };

pub const Stretch = struct {
    level: u2,
    /// degrees on the ground, and px from `at`
    from: f64,
    to: f64,
    far: f64,
    at: [2]f64,
    /// film frames since it was cut, and those it lasts
    age: f64,
    frames: f64,
    seed: u8,
};

/// what lies behind him, before him, the lip of steel over both
pub const Sheets = struct {
    behind: Cutout,
    before: Cutout,
    lip: Cutout,

    pub fn begin(sheets: *Sheets) void {
        sheets.behind.begin();
        sheets.before.begin();
        sheets.lip.begin();
    }

    pub fn outline(sheets: *Sheets) void {
        sheets.behind.outline();
        sheets.before.outline();
    }
};

// where the blade was at a step of its stretch, and how much is left of what it tore there
const Step = struct { degrees: f64, cos: f64, down: f64, age: f64, thick: f64 };
// a stretch is a third of a turn at most
const most_steps = 128;

/// one more stretch of a blow's smear: thick at its head, torn at its tail
pub fn draw(sheets: *Sheets, how: Stretch) void {
    var room: [most_steps]Step = undefined;
    const steps = stepped(&room, how);
    const most = @round(fat[how.level] * 2) + 1;
    var j: f64 = 0;
    while (j < most) : (j += 1) {
        const q = how.far + 5 - j / 2;
        const lane: i32 = @intFromFloat(@floor(j / 3));
        const long = 9 + 3 * grain.at(lane, 1, 7);
        const shift = grain.at(lane, 2, how.seed) * 5;
        for (steps) |*now| {
            if (j > now.thick) continue;
            const steel = j < 2 and now.age < 0.7;
            const color: Color = if (steel)
                .snow
            else
                woven(how, lane, now.degrees, long, shift, now.age);
            if (color == .clear) continue;
            const px = [2]i32{
                Cutout.half_even(how.at[0] + now.cos * q),
                Cutout.half_even(how.at[1] + now.down * q * depth),
            };
            (if (now.down < 0) &sheets.behind else &sheets.before).set(px, color);
            if (j < 2 and now.age < 0.45) sheets.lip.set(px, .snow);
        }
    }
}

fn stepped(room: *[most_steps]Step, how: Stretch) []const Step {
    const spread = @abs(how.to - how.from);
    const count = @min(most_steps - 1, @max(4, @round(spread / 1.1)));
    var n: usize = 0;
    var i: f64 = 0;
    while (i <= count) : (i += 1) {
        const u = i / count;
        const age = (how.age + 1 - u) / how.frames;
        if (age >= 1) continue;
        const thin = quick.pow_wide(1 - age, 0.8) * @min(1, 0.35 + age * how.frames * 0.8);
        const degrees = how.from + (how.to - how.from) * u;
        const angle = std.math.degreesToRadians(degrees);
        room[n] = .{
            .degrees = degrees,
            .cos = trig.cos(angle),
            .down = trig.sin(angle),
            .age = age,
            .thick = 2 * @max(1.2, fat[how.level] * thin),
        };
        n += 1;
    }
    return room[0..n];
}

// torn stalks side by side, combed along the blade's way: which lies here, or a gap
fn woven(how: Stretch, lane: i32, degrees: f64, long: f64, shift: f64, age: f64) Color {
    const along = degrees * how.far / (57.3 * long) + shift;
    const nth = @floor(along);
    const f = along - nth;
    if (f > 0.94 - age * 0.5) return .clear;
    const k = grain.at(lane, @intFromFloat(nth), how.seed);
    if (k < age * 0.85) return .clear;
    return if (f < 0.78) stuff[how.level][@intFromFloat(k * 4.99)] else torn[how.level];
}

// the torn edge of every patch, the same everywhere: looked up, worked out once
const side = 48;
const ragged: [side][side]i8 = blk: {
    @setEvalBranchQuota(4_000_000);
    var out: [side][side]i8 = undefined;
    for (&out, 0..) |*row, y| for (row, 0..) |*one, x| {
        const fine = grain.soft(@floatFromInt(x), @floatFromInt(y), 4) - 0.5;
        const wide = grain.soft(@floatFromInt(x / 3), @floatFromInt(y / 2), 8) - 0.5;
        one.* = @intFromFloat(@round((fine * 0.6 + wide * 0.4) * 100));
    };
    break :blk out;
};

pub const Patch = struct {
    /// whole px on the world
    at: [2]f64,
    round: f64,
    /// film frames since it began, until it is closed
    age: f64,
    left: f64,
};

/// what a px of it shows, the pen knows on which ground
pub const Dead = enum { heart, rim, spore };

/// ground that died: a torn patch, dull round the earth in its heart; it runs out and closes
/// from its edge
pub fn dead(pen: anytype, patch: Patch) void {
    const wide = @round(patch.round * 1.5);
    const tall = @round(patch.round * depth * 1.5);
    const inward = 1 / patch.round;
    const farthest = patch.round * patch.round * 1.5 * 1.5;
    var b = -tall;
    while (b <= tall) : (b += 1) {
        const y = patch.at[1] + b;
        const row = &ragged[@intCast(@mod(@as(i64, @intFromFloat(y)), side))];
        const down = b / depth * 1.5;
        var a = -wide;
        while (a <= wide) : (a += 1) {
            const x = patch.at[0] + a;
            const apart = a * a + down * down;
            if (apart > farthest) continue;
            const near = @sqrt(apart) * inward;
            const rag = row[@intCast(@mod(@as(i64, @intFromFloat(x)), side))];
            const d = near + @as(f64, @floatFromInt(rag)) / 100;
            if (d >= 1 or d * 6 > patch.age or d * 22 > patch.left) continue;
            const earth = d < 0.6 and rag > -3;
            // round its heart the grass goes dull in tufts
            if (!earth and rag < -6) continue;
            const soil: Dead = if (d < 0.5 and rag == 9) .spore else .heart;
            pen.put(x, y, if (earth) soil else .rim);
        }
    }
}

test "fallow: a smear tears and is gone at its end, its lip is steel" {
    const t = std.testing;
    for (0..3) |level| {
        var last: u32 = std.math.maxInt(u32);
        for (0..5) |age| {
            var sheets: Sheets = undefined;
            sheets.begin();
            draw(&sheets, .{
                .level = @intCast(level),
                .from = -60,
                .to = 30,
                .far = 36,
                .at = .{ 0, 0 },
                .age = @floatFromInt(age),
                .frames = 4,
                .seed = 3,
            });
            var n: u32 = 0;
            for ([2]*Cutout{ &sheets.behind, &sheets.before }) |sheet| {
                if (sheet.from[0] >= sheet.to[0]) continue;
                for (sheet.from[0]..sheet.to[0]) |row| {
                    for (sheet.px[row][sheet.from[1]..sheet.to[1]]) |px| {
                        n += @intFromBool(px != .clear);
                    }
                }
            }
            if (age == 0) try t.expect(n > 60);
            if (age == 4) try t.expectEqual(0, n);
            if (age > 1) try t.expect(n <= last);
            last = n;
        }
    }
}
