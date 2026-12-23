//! the iron foot whose plates unfold round his boot turn by turn, its stamp, the big foe it fells

const std = @import("std");
const art = @import("art");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const kit = @import("../kit.zig");
const palm_parts = @import("palm_parts.zig");
const tossed = @import("tossed.zig");

const Color = palm_parts.Color;
const float = palm_parts.float;
const ground = palm_parts.ground;

// upright, the toe to the right, the ankle on top
const small = Canvas.rows(&.{
    ".kkkkk......",
    "kpnbypk.....",
    "ksipnikkk...",
    "kssikssiikk.",
    "kssikssiksik",
    "kiipkiiikiik",
    "kpwwkppwkppk",
    "kkkkkkkkkkkk",
    ".kWk.....kWk",
});
const middle = Canvas.rows(&.{
    "...kkkkk.........",
    "..kpnbypk........",
    ".kkpnnpkkk.......",
    "kssikksssikk.....",
    "kssipkssiiikkk...",
    "ksiipksiiikssikk.",
    "kiippkkkiksssiisk",
    "kiipwk.kkssiiipik",
    "kippwk..kiiippppk",
    "kkkkkkkkkkkkkkkkk",
    "knbbbk..knbbbbbnk",
    "kWWsk...kWsk.kWsk",
    ".kkk.....kk...kk.",
});
const great = Canvas.rows(&.{
    "....kkkkkkk.............",
    "...kpnbbyynk............",
    "..kkkpnbbnkkk...........",
    ".ksssikkkksssikk........",
    "ksssssikssssiiipkk......",
    "ksssiipksssiiikssikk....",
    "kssiiipkssiiiksssiiikk..",
    "ksiiippkkiiiksssiiipksk.",
    "kiiiipwkpkkksssiiipkssik",
    "kiiippwkkkkssiiiippksiik",
    "kiippwwk..kiiiipppwkiipk",
    "kkkkkkkkkkkkkkkkkkkkkkkk",
    "knbbbbbnk..knbbbbbbbbbnk",
    "knnnnnnnk..knnnnnnnnnnnk",
    "kWWskWWsk..kWWsk.kWWsk..",
    "kWsk.kWsk..kWsk...kWsk..",
    ".kk...kk....kk.....kk...",
});
const shapes = [3][]const []const u8{ small, middle, great };
const ankles = [3][2]f64{ .{ 3, 0 }, .{ 5.5, 0 }, .{ 7, 0 } };
/// from the ankle to the sole
pub const heights = [3]f64{ 8, 12, 16 };

pub const steel = [4]Color{ .snow, .sand, .orange, .rust };
pub const violet = [4]Color{ .snow, .peach, .pink, .purple };
pub const fire = [4]Color{ .snow, .sand, .orange, .red };
pub const ramps = [3]*const [4]Color{ &steel, &violet, &fire };

const joints = [3][]const [2]Color{
    &.{},
    &.{ .{ .navy, .purple }, .{ .blue, .pink }, .{ .sky, .snow } },
    &.{ .{ .navy, .red }, .{ .blue, .orange }, .{ .sky, .snow }, .{ .wine, .red } },
};

pub const How = struct {
    stage: usize,
    level: usize,
    /// how it is turned from the side on, 1 the whole side
    thin: f64 = 1,
    /// frames since the plates of this stage sprang out
    fresh: usize = 9,
};

/// the leg's piston from the hip and the foot at its end, the sole away from him
pub fn draw(c: Canvas, hip: [2]f64, ankle: [2]f64, how: How) void {
    const angle = std.math.atan2(ankle[1] - hip[1], ankle[0] - hip[0]);
    const flip = @cos(angle) < -0.01;
    rod(c, hip, ankle, how);
    const half = std.math.pi / 2.0;
    boot(c, ankle, if (flip) angle + half else angle - half, flip, how);
}

/// his leg thrown out from the hip to tread: his own thigh, a knee barely bent, the piston, then
/// the sole tilted by `tilt`
pub fn tread(c: Canvas, hip: [2]f64, ankle: [2]f64, tilt: f64, how: How) void {
    const along = std.math.atan2(ankle[1] - hip[1], ankle[0] - hip[0]);
    const long = std.math.hypot(ankle[0] - hip[0], ankle[1] - hip[1]);
    const bend: f64 = if (@cos(along) < 0) 0 else @min(6, @max(1.5, 26 - long));
    const middle_of = palm_parts.polar(hip, along, long * 0.48);
    const knee = palm_parts.polar(middle_of, along - std.math.pi / 2.0, bend);
    rod(c, knee, ankle, how);
    c.line(hip[0], hip[1], knee[0], knee[1], &.{ .ink, .orange, .rust, .rust, .wine, .ink });
    c.disc(knee[0], knee[1], 3, .ink, 1);
    c.disc(knee[0], knee[1], 2, .pink, 1);
    c.disc(knee[0] - 0.5, knee[1] - 0.5, 1, .sand, 1);
    boot(c, ankle, tilt, false, how);
}

fn rod(c: Canvas, from: [2]f64, to: [2]f64, how: How) void {
    const tints = joints[how.level - 1];
    const mid: Color = if (tints.len > 0) tints[1][1] else .blue;
    const low: Color = if (tints.len > 0) tints[0][1] else .navy;
    c.line(from[0], from[1], to[0], to[1], if (how.stage < 2)
        &.{ .ink, .pink, .purple, .ink }
    else
        &.{ .ink, mid, .snow, low, .ink });
}

fn boot(c: Canvas, ankle: [2]f64, angle: f64, flip: bool, how: How) void {
    const n = @min(2, how.stage -| 1);
    palm_parts.turned_about(c, shapes[n], ankle, ankles[n], .{
        .angle = angle,
        .flip = flip,
        .thin = how.thin,
        .scale = if (how.fresh < 2) 1.15 else 1,
        .solid = if (how.fresh < 1) .snow else null,
        .swap = joints[how.level - 1],
    });
    if (how.fresh < 4) plates(c, ankle, how.fresh, how.level);
}

/// the plates that fly to it as it grows
fn plates(c: Canvas, at: [2]f64, age: usize, level: usize) void {
    const far = 14 - 3 * float(age);
    for (0..4) |k| {
        const a = 0.6 + std.math.tau * float(k) / 4;
        const p = palm_parts.polar(at, a, far);
        palm_parts.blade(c, p, a, 5, 3.4, .ink);
        palm_parts.blade(c, p, a, 4, 2, ramps[level - 1][1 + k % 2]);
    }
}

/// what a level throws off: clods and grass, splinters of light, tongues of flame
pub fn bits(c: Canvas, at: [2]f64, age: usize, seed: usize, level: usize, size: f64) void {
    switch (level) {
        1 => kit.clods(c, at, age, seed, .{ .n = 7, .up = 2 + size, .grass = true }),
        2 => {
            palm_parts.scatter(c, age, at, seed, .{
                .count = 6,
                .spread = 2.8,
                .speed = 2.4 + size,
                .life = 20,
                .ramp = &.{ .ink, .purple, .pink, .peach, .snow },
            });
            steam(c, at, age, seed);
        },
        else => for (0..6) |k| {
            const life = 16 - k;
            if (age >= life) continue;
            const a = -0.35 - 2.4 * float(k) / 5;
            const p = palm_parts.fall(at, a, 1.6 + size * 0.8, 0.2, float(age));
            const long = (5 + 6 * palm_parts.noise(k, age / 2 + seed)) *
                (1 - float(age) / float(life));
            tongue(c, p, palm_parts.up - 0.3, long);
        },
    }
}

pub fn tongue(c: Canvas, root: [2]f64, aim: f64, long: f64) void {
    palm_parts.blade(c, root, aim, long, 5, .red);
    palm_parts.blade(c, root, aim, long * 0.75, 3.4, .orange);
    palm_parts.blade(c, root, aim, long * 0.45, 2, .sand);
}

/// two flat jets out of the ankle
fn steam(c: Canvas, at: [2]f64, age: usize, seed: usize) void {
    if (age > 8) return;
    for ([2]f64{ -1, 1 }) |side| {
        const near = float(age) * 2.4;
        const root = [2]f64{ at[0] + side * (4 + near), at[1] - 3 - palm_parts.noise(seed, 3) * 3 };
        const aim = if (side < 0) palm_parts.left + 0.3 else -0.3;
        palm_parts.blade(c, root, aim, 11 - float(age), 4 - float(age) * 0.4, .peach);
        palm_parts.blade(c, root, aim, 6 - float(age) * 0.6, 2, .snow);
    }
}

/// the great foot comes down at `x`: cracks, dust to both sides, the level's own bits, its print
pub fn stamp(c: Canvas, x: f64, age: usize, level: usize) void {
    if (age > 34) return;
    const size = float(level);
    const keep = 1.7 - float(age) / 20;
    palm_parts.cracks(c, x, (12 + 5 * size) * @min(1, float(age + 1) / 3), 5 + level, 3, keep);
    if (level == 3) {
        palm_parts.glow(c, x, 26 * @min(1, 2 - float(age) / 17), .orange, age);
        for (0..7) |k| {
            const long = (4 + 7 * palm_parts.noise(k, age / 3)) * (1 - float(age) / 34);
            tongue(c, .{ x - 12 + 4 * float(k), ground + 1 + float(k % 2) }, palm_parts.up, long);
        }
    }
    if (age < 5) for ([2]f64{ -1, 1 }) |side| for (0..3) |k| {
        const aim = if (side < 0) palm_parts.left + 0.2 * float(k) else -0.2 * float(k);
        const from = palm_parts.polar(.{ x + side * 8, ground }, aim, float(age) * 3);
        const long = (9 + 4 * size - 4 * float(k)) * (1 - float(age) / 7);
        palm_parts.blade(c, from, aim, long, 4, ramps[level - 1][@min(3, 1 + k)]);
        palm_parts.blade(c, from, aim, long * 0.6, 2, .snow);
    };
    palm_parts.puff(c, age, .{ x - 15, ground + 1 }, 5, .{ .push = -2.6, .size = 3 + size * 0.5 });
    palm_parts.puff(c, age, .{ x + 18, ground + 1 }, 8, .{ .push = 2.6, .size = 4 + size * 0.5 });
    bits(c, .{ x, ground - 1 }, age, 17, level, 1.2 + size * 0.4);
}

/// the big foe sinking onto its knees, its legs folded into the grass
pub fn kneeler(c: Canvas, cast: palm_parts.Cast, big: tossed.Big, sink: f64) !void {
    const spec: @import("../../Rig.zig").Spec = .{
        .frame_w = 64,
        .center = 32,
        .ground = 30,
        .mark_dx = 0,
        .mark_dy = 0,
    };
    form_fx.shade(c, big.x, ground + 1, 10);
    const rig = try cast.env.rig(if (big.hurt > 0) "banger_hurt" else "banger_walk", spec);
    const frame = if (big.hurt > 0) (12 - big.hurt) / 4 else 0;
    const down = @round(sink);
    for (rig.frames[frame % rig.frames.len], 0..) |row, j| for (row, 0..) |index, i| {
        if (index == 0 or index == art.Grid.hole) continue;
        // the head goes down first
        const nod = @round((float(i) - 32) / 32 * sink * 0.5);
        const y = ground + float(j) - 30 + down + nod;
        if (y > ground + 1) continue;
        const x = @round(big.x) + 32 - float(i);
        if (big.flash > 0 and index != @backingInt(Color.ink)) {
            c.put(x, y, .snow);
        } else c.put_raw(x, y, index);
    };
}
