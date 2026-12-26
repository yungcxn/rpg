//! leaves of light blown out of the ground under a foe, open flat like a flower

const palette = @import("palette");
const ease = @import("engine:ease.zig");
const cyborg_ink = @import("../ink.zig");
const Scratch = @import("../Scratch.zig");
const pipe_glass = @import("../pipe/glass.zig");
const cloth = @import("cloth.zig");
const umbrella_glow = @import("glow.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const bar = cyborg_ink.bar;
const polar = cyborg_ink.polar;

pub const Bloom = struct {
    seed: usize,
    leaves: usize = 5,
    size: f64 = 0.8,
    level: usize = 1,
    // what flies off it, a level
    motes: usize = 4,
};

const frames = 12;
// 180 lies flat on the grass
const fan = 180;

/// `at`: where it stands; level 2 has gold threads in its heart, level 3 a second, red round of
/// leaves under it
pub fn blooms(pen: anytype, scratch: *Scratch, at: [2]f64, age: usize, how: Bloom) void {
    const x, const ground = at;
    umbrella_glow.motes(pen, .{ x, ground - 12 * how.size }, age, .{
        .ground = ground,
        .seed = how.seed,
        .level = how.level,
        .n = 4 + how.motes * how.level,
    });
    if (age >= frames) return;
    const now = float(age);
    const u = ease.out(.cubic, (now + 2) / 8);
    const cooled: usize = @min(3, age / 3);
    const fat = 8 * (1 - now / 13) * (0.5 + 0.5 * how.size);
    if (how.level == 3) {
        for (0..how.leaves + 1) |k| {
            const part = float(k) / float(how.leaves);
            const end = polar(at, -90 + (part - 0.5) * (fan + 16), 31 * u * how.size);
            const waist = cyborg_ink.mix(at, end, 0.62);
            const tones = [2]Color{
                if (cooled < 1) .peach else .red,
                if (cooled < 2) .red else .wine,
            };
            bar(scratch, at, waist, 1, fat, &tones);
            bar(scratch, waist, end, fat, 0.6, &tones);
        }
        scratch.lay(pen, .wine, ground + 3);
    }
    for (0..how.leaves) |k| {
        const part = float(k) / float(how.leaves - 1);
        const aim = -90 + (part - 0.5) * fan;
        const long = (if (k % 2 == 0) @as(f64, 25) else 17) * u * how.size;
        const from = [2]f64{ x, ground - 1 };
        const root = polar(from, aim, if (age < 3) 2 else long * 0.35);
        const end = polar(from, aim + 4, long + 2);
        const waist = cyborg_ink.mix(root, end, 0.6);
        const tones = [2]Color{ cloth.spans[cooled], cloth.spans[@min(3, 1 + cooled + k % 2)] };
        bar(scratch, root, waist, 1, fat, &tones);
        bar(scratch, waist, end, fat, 0.6, &tones);
    }
    if (age < 3) {
        const high = ground - (34 - 6 * now) * how.size;
        bar(scratch, .{ x, ground }, .{ x, high }, 9 * how.size, 1, &.{.snow});
    }
    if (now > 4) pipe_glass.tear(scratch, (now - 4) * 0.11, 3);
    scratch.lay(pen, if (now < 5) .purple else .wine, ground + 3);
    if (how.level == 1 or now >= 9) return;
    for (0..5) |k| {
        const aim = -90 + (float(k) - 2) * 21;
        const end = polar(.{ x, ground - 2 }, aim, (20 + 6 * float(k % 2)) * u * how.size);
        cyborg_ink.line(pen, x, ground - 2, end[0], end[1], &.{.orange});
        cyborg_ink.disc(scratch, end[0], end[1], 1.4, .sand, 1);
        scratch.lay(pen, .rust, ground + 7);
    }
}
