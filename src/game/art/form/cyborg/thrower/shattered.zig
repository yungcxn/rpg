//! a foe worn out as a weapon: it glows as it is dragged, goes to pieces, at the last level burns

const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const debris = @import("debris.zig");

const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

/// the dragged shell glows, at the last level it burns; `at` its middle at its feet, `heat` 0 to 1
pub fn hot(pen: anytype, at: [2]f64, heat: f64, t: usize) void {
    if (heat < 0.25) return;
    const count: usize = @intFromFloat(3 + heat * 5);
    for (0..count) |k| {
        const x = at[0] - 8 + float(k) * 16 / float(count);
        const y = at[1] - 5 - 5 * noise(k, 2);
        const long = heat * (6 + 8 * noise(k, t / 3));
        debris.blade(pen, .{ x, y }, -2.4, long, 4.4 * heat + 1, .red);
        debris.blade(pen, .{ x, y }, -2.4, long * 0.75, 3 * heat + 0.6, .orange);
        if (heat > 0.5) debris.blade(pen, .{ x, y }, -2.4, long * 0.45, 1.8, .sand);
    }
}

pub const Broken = struct { ground: f64, level: usize, aim: f64 = -1 };

pub const frames = 34;

/// plates first
pub fn broken(pen: anytype, at: [2]f64, age: usize, how: Broken) void {
    debris.scatter(pen, age, at, 31, .{
        .ground = how.ground,
        .count = 5 + 2 * how.level,
        .angle = how.aim,
        .spread = 2.6,
        .speed = 4.2,
        .life = frames,
        .ramp = &debris.shell,
        .big = true,
    });
    debris.scatter(pen, age, at, 37, .{
        .ground = how.ground,
        .count = 4,
        .angle = how.aim - 0.2,
        .spread = 3,
        .speed = 3.4,
        .life = 30,
        .ramp = &debris.iron,
    });
}

// the strips end here; in the game each piece ends on its own
const burning_frames = 26;
pub const burnt_out = 41;

/// both burst: their shells fly out in a fan with fire behind them and burn out on the grass;
/// `aim` its lowest one, `fan` radians from one to the next
pub fn burning(
    pen: anytype,
    at: [2]f64,
    age: usize,
    how: struct {
        ground: f64,
        aim: f64 = -0.2,
        fan: f64 = -0.27,
        until: usize = burning_frames,
    },
) void {
    if (age > how.until) return;
    for (0..5) |k| {
        const way: debris.Way = .{
            .angle = how.aim + how.fan * float(k),
            .speed = 3 + 1.4 * noise(k, 5),
            .pull = 0.34,
            .ground = how.ground,
        };
        const down = down: {
            for (1..how.until + 1) |n| {
                if (way.at(at, float(n))[1] > how.ground) break :down n;
            }
            break :down how.until + 1;
        };
        const p = way.at(at, float(@min(age, down)));
        const lying = age >= down;
        if (lying and age > down + 9) continue;
        const was = way.at(at, float(age) - 1);
        const back = if (lying) debris.up else trig.atan2(was[1] - p[1], was[0] - p[0]);
        const long = if (lying)
            (9 + 3 * noise(k, age / 2)) * (1 - float(age - down) / 10)
        else
            @min(15, 5 * float(age + 1));
        debris.blade(pen, p, back, long, 6, .red);
        debris.blade(pen, p, back, long * 0.75, 4, .orange);
        debris.blade(pen, p, back, long * 0.45, 2.4, .sand);
        cyborg_ink.disc(pen, p[0], p[1], 2.8, .ink, 1);
        cyborg_ink.disc(pen, p[0], p[1], 1.8, if (k % 2 == 0) .wine else .rust, 1);
    }
}
