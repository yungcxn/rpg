//! what the fangs tear loose: grass, clods, the ring's pieces, its scar, two foes that clash

const palette = @import("palette");
const cyborg_ink = @import("../ink.zig");
const fang_blade = @import("fang_blade.zig");
const teeth = @import("teeth.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const grass = [_]Color{ .lime, .lime, .navy };
const soil = [_]Color{ .orange, .rust, .wine };

pub const Clash = struct { level: usize, way: f64, size: f64 = 8, seed: usize, floor: f64 };

/// a slung one meets the next at `at` on the ground: earth out to both sides, the level's own
/// pieces, its own shape; at the second level a sickle of ice laid open through both
pub fn clash(pen: anytype, at: [2]f64, age: usize, how: Clash) void {
    const look = teeth.looks[how.level];
    const from: [2]f64 = .{ at[0], at[1] - 8 };
    for ([2]f64{ -9, 9 }) |go| {
        fang_blade.dust(pen, at[0] + go, at[1], age, 3.4, go, how.seed);
    }
    fang_blade.bits(pen, age, .{
        .at = from,
        .n = 8 + 4 * how.level,
        .seed = how.seed,
        .life = 17 + 3 * float(how.level),
        .dir = -90 + 28 * how.way,
        .spread = 62,
        .far = 23 + 5 * float(how.level),
        .fall = 0.26,
        .ramp = look.embers,
        .shape = look.shape,
        .floor = how.floor,
    });
    if (how.level == 0) fang_blade.rays(pen, from, age, 9, how.size, look.embers);
    if (how.level != 1 or age >= teeth.eaten.len) return;
    fang_blade.sweep(pen, .{
        .at = .{ from[0] - 6 * how.way, from[1] - 3 },
        .rx = how.size * 3.4,
        .ry = how.size * 2.2,
        .tilt = -14 * how.way,
        .a0 = if (how.way > 0) 118 else 62,
        .a1 = if (how.way > 0) -48 else 228,
        .thick = how.size * (1.1 - 0.12 * float(age)),
        .eat = teeth.eaten[age],
        .bands = if (age < 3) look.bands else look.dying,
        .floor = how.floor + 1,
    });
}

/// grass and clods off both sides of a shell that ploughs `way`, `fast` from 0 to 1.6
pub fn ploughed(on: anytype, at: [2]f64, way: f64, fast: f64, age: usize, seed: usize) void {
    const pen = cyborg_ink.in_light(on, &.{});
    fang_blade.bits(pen, age, .{
        .at = .{ at[0] + 8 * way, at[1] },
        .n = 3,
        .seed = seed,
        .life = 12,
        .dir = -90 + 20 * way,
        .spread = 35,
        .far = 9 + 5 * fast,
        .fall = 0.3,
        .floor = at[1] + 1,
        .ramp = &grass,
        .shape = .blade,
    });
    fang_blade.bits(pen, age, .{
        .at = .{ at[0] - 7 * way, at[1] },
        .n = 3,
        .seed = seed * 5,
        .life = 13,
        .dir = -90 - 35 * way,
        .spread = 30,
        .far = 10 + 6 * fast,
        .fall = 0.34,
        .floor = at[1] + 1,
        .ramp = &soil,
        .shape = .clod,
    });
}

/// grass blades torn up under a spin
pub fn mown(on: anytype, at: [2]f64, age: usize, seed: usize, floor: f64) void {
    const pen = cyborg_ink.in_light(on, &.{});
    fang_blade.bits(pen, age, .{
        .at = at,
        .n = 5,
        .seed = seed,
        .life = 13,
        .spread = 85,
        .far = 15,
        .ramp = &grass,
        .shape = .blade,
        .floor = floor,
    });
}

/// the level's own pieces off the ring's edge
pub fn flung_off(
    pen: anytype,
    at: [2]f64,
    age: usize,
    level: usize,
    dir: f64,
    seed: usize,
    floor: f64,
) void {
    const look = teeth.looks[level];
    fang_blade.bits(pen, age, .{
        .at = at,
        .n = 2 + level,
        .seed = seed,
        .life = 14 + 3 * float(level),
        .dir = dir,
        .spread = 40,
        .far = 18 + 4 * float(level),
        .fall = if (level == 2) 0.34 else 0.14,
        .ramp = look.embers,
        .shape = look.shape,
        .floor = floor,
    });
}

/// the cut the ring left in a foe, lit until it bursts
pub fn scar(pen: anytype, at: [2]f64, deg: f64, lit: usize) void {
    const long = 11 + float(lit % 6) * 0.4;
    fang_blade.blade(pen, fang_blade.tip(at, deg + 180, long), deg, .{
        .len = 2 * long,
        .half = &.{ 0.5, 1.1, 0.5 },
        .ramp = if (lit % 6 < 3) &.{ .pink, .snow } else &.{.pink},
    });
}
