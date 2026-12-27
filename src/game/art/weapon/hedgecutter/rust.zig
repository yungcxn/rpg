//! the rust that cracks off a dull edge: plates along the blow's way, the splinters they fall into

// ported from agent/workfiles/art/weapons/hedgecutter.py plates, scab and shard: drawn as he faces
// right, a frame is two ticks
const std = @import("std");
const quick = @import("engine:quick.zig");
const trig = @import("engine:trig.zig");
const Color = @import("palette").Color;
const Cutout = @import("../Cutout.zig");
const BladeBeat = @import("../BladeBeat.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const art_weapon_hedgecutter = @import("../hedgecutter.zig");
const grain = @import("../../base/grain.zig");

// lit rim, body, dark belly
const tones = [3][3]Color{
    .{ .rust, .wine, .wine },
    .{ .sky, .rust, .wine },
    .{ .rust, .wine, .wine },
};
const plates_most = [3]usize{ 4, 5, 6 };
const plate_long = [3]f64{ 6.5, 8.5, 11 };
const plate_wide = [3]f64{ 3, 3.8, 5 };

pub const Blow = struct {
    level: u2,
    seed: u8,
    dir: SheetStrip.Dir,
    /// px from between his feet
    hand: [2]f64,
    /// degrees the blade came from and went to
    swung: [2]f64,
    big: f64,
};

const Plate = struct { at: [2]f64, degrees: f64, share: f64, size: f64 };

fn plate(blow: Blow, i: usize) Plate {
    const most: f64 = @floatFromInt(plates_most[blow.level]);
    const share = (@as(f64, @floatFromInt(i)) + 0.5) / most;
    const swung = std.math.lerp(blow.swung[0], blow.swung[1], quick.pow_wide(share, 0.85));
    const degrees = BladeBeat.faced(blow.dir, swung);
    const angle = std.math.degreesToRadians(degrees);
    const far = art_weapon_hedgecutter.reach[blow.level] * std.math.lerp(1.16, 0.86, share);
    return .{
        .at = .{ blow.hand[0] + trig.cos(angle) * far, blow.hand[1] + trig.sin(angle) * far },
        .degrees = degrees + 90 + grain.at(@intCast(i), 1, blow.seed) * 28 - 14,
        .share = share,
        .size = std.math.lerp(0.34, 1, quick.pow_wide(share, 1.2)) * blow.big,
    };
}

/// they hang joined, crack, drop and lie; `feet` between his feet as it was struck
pub fn draw(pen: anytype, feet: [2]f64, blow: Blow, age: u32) void {
    const frame = age / 2;
    const hangs: u32 = if (blow.big > 1) 4 else 3;
    for (0..plates_most[blow.level]) |i| {
        const own = plate(blow, i);
        if (frame >= hangs) {
            const drops: usize = if (own.share > 0.5) 2 else 1;
            for (0..drops) |n| fall(pen, feet, blow, own, i * 2 + n, age - 2 * hangs);
            continue;
        }
        if (frame == 0 and own.share > 0.8) continue;
        if (frame >= hangs - 1 and own.share < 0.3) continue;
        const lifts = @as(f64, @floatFromInt(frame -| 1)) * (1 - own.share) * 2;
        var cutout: Cutout = undefined;
        cutout.begin();
        const scab: Scab = .of(blow, own, i);
        cutout.shape(.of(@round(own.degrees)), .{
            .from = -scab.long * 1.1,
            .to = scab.long * 1.1,
            .across = scab.wide * 1.1 + 3,
        }, scab);
        cutout.outline();
        cutout.stamp(pen, .{ feet[0] + own.at[0], feet[1] + own.at[1] - lifts });
    }
    if (frame < hangs or blow.big < 1) return;
    for (0..3 + @as(usize, blow.level)) |i| spray(pen, feet, blow, i, age - 2 * hangs);
}

const Scab = struct {
    corners: [6][2]f64,
    long: f64,
    wide: f64,
    level: u2,
    seed: i64,

    fn of(blow: Blow, own: Plate, i: usize) Scab {
        const seed = @as(i64, blow.seed) + @as(i64, @intCast(i));
        const long = plate_long[blow.level] * own.size + 1;
        const wide = plate_wide[blow.level] * own.size + 0.6;
        var corners: [6][2]f64 = undefined;
        for (&corners, 0..) |*corner, n| {
            const angle = @as(f64, @floatFromInt(n)) * std.math.pi / 3 + 0.4;
            const at: i32 = @intCast(n);
            corner.* = .{
                trig.cos(angle) * long * (0.72 + 0.38 * grain.at(at, 11, seed)),
                trig.sin(angle) * wide * (0.7 + 0.4 * grain.at(at, 12, seed)),
            };
        }
        return .{
            .corners = corners,
            .long = long,
            .wide = wide,
            .level = blow.level,
            .seed = seed,
        };
    }

    pub fn color(self: Scab, along: f64, across: f64) Color {
        // a broken tooth of the saw on it
        const tooth = self.level == 2 and self.long > 6 and across > -self.wide - 3 and
            across < -self.wide * 0.6 and
            @abs(along - self.long * 0.2) < (across + self.wide + 3) * 0.5;
        if (tooth) return .snow;
        if (!art_weapon_hedgecutter.inside(&self.corners, .{ along, across })) return .clear;
        const x: i32 = @intFromFloat(@floor(along));
        const y: i32 = @intFromFloat(@floor(across));
        const own = tones[self.level];
        const rim = self.wide > 1.5 and !art_weapon_hedgecutter.inside(&self.corners, .{
            along,
            across - 1.6,
        });
        const zinc = self.level == 1 and across < 0 and grain.at(x, y, self.seed + 5) < 0.2;
        if (rim or zinc) return own[0];
        const dark = across > self.wide * 0.2 or grain.at(@divFloor(x, 2), y, self.seed) < 0.24;
        return if (dark) own[2] else own[1];
    }
};

// a thin torn splinter, sharp at both ends, no outline
const Splinter = struct {
    level: u2,
    long: f64,
    thick: f64,
    peak: f64,
    seed: i64,

    pub fn color(self: Splinter, along: f64, across: f64) Color {
        if (@abs(along) > self.long or across > 0.6) return .clear;
        const high = self.thick * (1 - @abs(along - self.peak) / (self.long + @abs(self.peak)));
        if (across < -high) return .clear;
        if (across < -0.4 and grain.at(@trunc(along), 3, self.seed) < 0.3) return .orange;
        return tones[self.level][if (across < 0.2) 0 else 1];
    }
};

const Flight = struct {
    at: [2]f64,
    high: f64,
    way: [2]f64,
    up: f64,
    falls: f64,
    bounces: f64,
    rests: f64,
    spins: f64,
};

fn fall(pen: anytype, feet: [2]f64, blow: Blow, own: Plate, n: usize, age: u32) void {
    const roll: Roll = .{ .n = @intCast(n), .seed = blow.seed };
    const ahead = way_of(blow.dir);
    const ground = ahead[1] * art_weapon_hedgecutter.reach[blow.level];
    const aside: f64 = if (n % 2 == 0) -1 else 1;
    const speed = 1.6 * own.share + roll.of(1, -0.4, 1.4);
    const longest = 2.9 + 0.5 * @as(f64, @floatFromInt(blow.level));
    splinter(pen, blow.level, roll, roll.of(2, 1.6, longest), age, .{
        .at = .{ feet[0] + own.at[0] + roll.of(3, -5, 5), feet[1] + ground + roll.of(4, -3, 5) },
        .high = @max(1, ground - own.at[1] + aside * 3),
        .way = .{ ahead[0] * speed + aside * 0.5, ahead[1] * own.share + roll.of(5, -0.5, 0.5) },
        .up = roll.of(6, -0.6, 0.8),
        .falls = 0.42,
        .bounces = 0.2,
        .rests = roll.of(7, 8, 22),
        .spins = 0,
    });
}

// what flies on ahead of the blade
fn spray(pen: anytype, feet: [2]f64, blow: Blow, n: usize, age: u32) void {
    const roll: Roll = .{ .n = @as(i32, @intCast(n)) + 40, .seed = blow.seed };
    const ahead = way_of(blow.dir);
    const reach = art_weapon_hedgecutter.reach[blow.level];
    splinter(pen, blow.level, roll, roll.of(2, 1.4, 2.6), age, .{
        .at = .{
            feet[0] + blow.hand[0] + ahead[0] * reach,
            feet[1] + ahead[1] * reach + roll.of(4, -3, 5),
        },
        .high = 9,
        .way = .{
            ahead[0] * roll.of(1, 1, 2.6) + roll.of(3, -0.5, 0.5),
            ahead[1] * roll.of(1, 1, 2) + roll.of(5, -0.6, 0.6),
        },
        .up = roll.of(6, 1.4, 2.8),
        .falls = 0.27,
        .bounces = 0.4,
        .rests = 26,
        .spins = 17,
    });
}

fn splinter(pen: anytype, level: u2, roll: Roll, long: f64, age: u32, flight: Flight) void {
    const time = @as(f64, @floatFromInt(age)) / 2;
    const lands = (flight.up + @sqrt(flight.up * flight.up + 2 * flight.falls * flight.high)) /
        flight.falls;
    const hop = flight.bounces * (flight.falls * lands - flight.up);
    const hops = 2 * hop / flight.falls;
    if (time > lands + hops + flight.rests) return;
    const flown = @min(time, lands + hops);
    const since = flown - lands;
    const high = if (since < 0)
        flight.high + flight.up * flown - flight.falls * flown * flown / 2
    else
        hop * since - flight.falls * since * since / 2;
    const long_way = @min(flown, lands) + 0.5 * @max(0, since);
    const shape: Splinter = .{
        .level = level,
        .long = long,
        .thick = roll.of(8, 0.9, 1.5),
        .peak = roll.of(9, -0.5, 0.5) * long,
        .seed = roll.seed + roll.n,
    };
    var cutout: Cutout = undefined;
    cutout.begin();
    const box: Cutout.Box = .{ .from = -long, .to = long, .across = 1.6 };
    cutout.shape(.of(@round(roll.of(10, -60, 60) + flight.spins * flown)), box, shape);
    cutout.stamp(pen, .{
        flight.at[0] + flight.way[0] * long_way,
        flight.at[1] + flight.way[1] * long_way - @max(0, high),
    });
}

const Roll = struct {
    n: i32,
    seed: i64,

    fn of(roll: Roll, which: i32, low: f64, high: f64) f64 {
        return low + (high - low) * grain.at(roll.n, which + 20, roll.seed);
    }
};

// as he faces right, left is mirrored
fn way_of(dir: SheetStrip.Dir) [2]f64 {
    return switch (dir) {
        .right, .left => .{ 1, 0 },
        .down => .{ 0, 1 },
        .up => .{ 0, -1 },
    };
}
