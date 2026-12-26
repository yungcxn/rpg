//! what the saw's rim tears off: sparks out from under it, a fountain over a big one's head

const cyborg_ink = @import("../ink.zig");
const splinters = @import("splinters.zig");

const float = cyborg_ink.float;
const noise = cyborg_ink.noise;
const polar = cyborg_ink.polar;

pub const spray_life = 6;

/// those of one moment, `age` frames later: they leave the way the rim runs at `from`, `n` most 6
pub fn spray(
    pen: anytype,
    from: [2]f64,
    run: f64,
    born: usize,
    age: usize,
    n: usize,
    floor: f64,
) void {
    if (age >= spray_life) return;
    const now = float(age);
    for (0..n) |k| {
        const seed = born * 7 + k * 3;
        const deg = run + 46 * (noise(seed, 5) - 0.4);
        const quick = 3 + 5 * noise(seed, 9);
        const far = 2 + now * quick;
        const long = (4 + 6 * noise(seed, 2)) * (1 - now / spray_life);
        var a = polar(from, deg, far);
        var b = polar(from, deg, far + long);
        const fall = now * now * 0.25;
        a[1] += fall;
        b[1] += fall;
        // what meets the ground skids off along it
        if (a[1] > floor) continue;
        b[1] = @min(b[1], floor);
        const tone = cyborg_ink.hot[@min(3, (age + k % 2) / 2 + k % 2)];
        cyborg_ink.bar(pen, a, b, if (age < 2 and k == 0) 2 else 1, 1, &.{tone});
    }
}

pub const fountain_life = 13;

pub const Fountain = struct {
    // the wheel's middle, px to its rim
    middle: [2]f64,
    size: f64,
    level: usize,
    // how hard it bites, 0.6 to 1
    strong: f64 = 1,
    // past this x it is out of the big one's back: fire no more light
    back: f64,
    floor: f64,
    n: usize = 5,
    // from the front or behind it goes to both sides
    both: bool = false,
};

/// one moment's share of it: over his back and the big one's head, white and the blade's own light
pub fn fountain(pen: anytype, born: usize, age: usize, how: Fountain) void {
    if (age >= fountain_life) return;
    const now = float(age);
    const ramp = splinters.ramps[how.level];
    for (0..how.n) |k| {
        const seed = born * 11 + k * 5;
        const own = noise(seed, 3);
        const from = polar(how.middle, -118 + 34 * own, how.size + 2);
        const quick = (4.4 + 3.6 * noise(seed, 8)) * how.strong;
        const aim = -58 + 34 * own;
        var a = thrown(from, aim, quick, now);
        var b = thrown(from, aim, quick, now + 1.5 - now / fountain_life * 0.7);
        if (a[1] > how.floor) continue;
        if (how.both and k % 2 == 0) {
            a[0] = 2 * how.middle[0] - a[0];
            b[0] = 2 * how.middle[0] - b[0];
        }
        const cooled = cyborg_ink.hot[@min(3, 1 + age / 5 + k % 2)];
        const wide: f64 = if (age < 9 and k % 2 == 0) 2 else 1;
        const own_light = ramp[if (age < 2 or k % 3 == 0) 0 else 1];
        const tone = if (a[0] > how.back) cooled else own_light;
        cyborg_ink.bar(pen, a, .{ b[0], @min(b[1], how.floor) }, wide, 1, &.{tone});
    }
}

/// and straight down the big one's front, where the rim bites
pub fn front(pen: anytype, born: usize, age: usize, how: Fountain) void {
    if (age > 4) return;
    const now = float(age);
    for (0..3) |k| {
        const from = [2]f64{ how.middle[0] + how.size + 1, how.middle[1] - 2 + 3 * float(k) };
        const deg = 84 + 40 * noise(born * 5 + k * 3, 6);
        const a = polar(from, deg, now * 3.4);
        const b = polar(from, deg, now * 3.4 + 4 - now * 0.6);
        if (a[1] > how.floor) continue;
        const tone = splinters.ramps[how.level][@min(2, age)];
        const wide: f64 = if (age < 2) 2 else 1;
        cyborg_ink.bar(pen, a, .{ b[0], @min(b[1], how.floor) }, wide, 1, &.{tone});
    }
}

fn thrown(from: [2]f64, aim: f64, quick: f64, age: f64) [2]f64 {
    const at = polar(from, aim, quick * age);
    return .{ at[0], at[1] + 0.33 * age * age };
}
