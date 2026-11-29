// sun shadow math shared by the shadow pass, the light pass and cpu tests: no gpu state.
// a sprite pixel u art px right of the sprite's middle and h px above its feet is thrown to
// feet + u * across + h * shadow (the sprite turned to face the sun). the shadow map keeps,
// per ground texel, the highest such point with the feet row of its sprite, so a receiver
// can skip its own sprite.
const L = @import("layout.zig");

const feet_bits = 9;
const feet_mask = (1 << feet_bits) - 1;
const unorm16 = 65535.0;

comptime {
    if (L.max_lift << feet_bits | feet_mask > unorm16) @compileError("key overflows 16 bits");
}
// a receiver counts as shadowed when a point higher than itself by this lands on it
pub const above = 1.0;
// flat sprites (grass on the ground) throw shadows as if this much of their height stood
const flat_cast = 0.15;

// the height a sprite pixel throws its shadow from
pub fn cast_lift(lift: f32, flat: bool) f32 {
    return if (flat) lift * flat_cast else lift;
}

// across: perpendicular to the shadow, pointing east where it can (y never flips by day)
pub fn across(d: [2]f32) [2]f32 {
    const len = @sqrt(d[0] * d[0] + d[1] * d[1]);
    if (len < 0.01) return .{ 1, 0 };
    const flip: f32 = if (d[1] > 0) -1.0 else 1.0;
    return .{ -d[1] / len * flip, d[0] / len * flip };
}

// how much a surface with normal n faces the sun (1 = flat ground): toward the sun is
// against the shadow sideways and up out of the image plane. only the sideways part of a
// normal counts: a standing sprite's silhouette bevel points down at its feet, which is no
// side turned away from the sun (it darkened every pair of shoes)
pub fn facing(n: [3]f32, d: [2]f32) f32 {
    return n[2] - n[0] * d[0];
}

// world point a caster pixel throws its shadow to
pub fn thrown(feet: [2]f32, u: f32, h: f32, d: [2]f32) [2]f32 {
    const a = across(d);
    return .{ feet[0] + u * a[0] + h * d[0], feet[1] + u * a[1] + h * d[1] };
}

// the ground point whose shadow texel decides a receiver at world center p, `lift` px above
// its feet: its feet point moved along the shadow by its height
pub fn looked_up(p: [2]f32, lift: f32, d: [2]f32) [2]f32 {
    return .{ p[0] + lift * d[0], p[1] + lift + lift * d[1] };
}

// terrain block (a plateau part): ground footprint x0, y0, x1, y1 and its top `top` px up.
// the lowest and highest point of the block whose shadow lands on ground point q (the ray
// back to the sun enters the block at the lowest), highest -1 when none does
pub fn block_span(q: [2]f32, rect: [4]f32, top: f32, d: [2]f32) [2]f32 {
    var lo: f32 = 0;
    var hi: f32 = top;
    inline for (0..2) |a| {
        if (@abs(d[a]) < 0.0001) {
            if (q[a] < rect[a] or q[a] > rect[a + 2]) return .{ 0, -1 };
        } else {
            const h1 = (q[a] - rect[a + 2]) / d[a];
            const h2 = (q[a] - rect[a]) / d[a];
            lo = @max(lo, @min(h1, h2));
            hi = @min(hi, @max(h1, h2));
        }
    }
    return .{ lo, if (lo <= hi) hi else -1 };
}

// the nearest caster point's height in the shadow map's second channel: the max blend
// keeps the lowest landing point, whose distance sets how soft the shadow edge is
pub fn near(h: f32) f32 {
    return 1.0 - @min(h, L.max_lift) / L.max_lift;
}

pub fn near_height(texel: f32) f32 {
    return (1.0 - texel) * L.max_lift;
}

// penumbra radius on the ground of a caster point h px up seen from a receiver lift px up:
// grows with their distance along the sun ray (contact stays crisp), capped
pub const soft = 0.08;
pub const max_soft = 6.0;
pub fn penumbra(h: f32, lift: f32, d: [2]f32) f32 {
    const len = @sqrt(d[0] * d[0] + d[1] * d[1]);
    return @min(@max(h - lift, 0.0) * len * soft, max_soft);
}

// a shadow map texel value: height in the high bits, the caster's feet row in the low bits
pub fn key(h: f32, feet_y: f32) f32 {
    const hi: u32 = @intFromFloat(@min(h, L.max_lift));
    const row: u32 = @as(u32, @intFromFloat(@mod(@floor(feet_y), 1 << feet_bits)));
    return @as(f32, @floatFromInt(hi << feet_bits | row)) / unorm16;
}

// a raised receiver (a sprite pixel, a cliff face) skips casters on its own feet row: its
// own sprite or terrain block
pub fn shadowed(texel: f32, lift: f32, feet_y: f32) bool {
    const k: u32 = @intFromFloat(@round(texel * unorm16));
    const h: f32 = @floatFromInt(k >> feet_bits);
    const row: f32 = @floatFromInt(k & feet_mask);
    const own = @mod(@floor(feet_y), 1 << feet_bits);
    const apart = @abs(row - own);
    // only standing pixels can be part of the caster; the ground right at its feet is not
    // (skipping it left a gap between the feet and their shadow)
    const same = lift > 0 and (apart <= 1 or apart >= feet_mask);
    return h > lift + above and !same;
}

const std = @import("std");

test "across stays a unit vector at right angles to the shadow, east facing all day" {
    const hour_shadows = [_][2]f32{
        .{ -2.5, -0.1 }, .{ -1.2, -0.4 }, .{ 0, -0.35 }, .{ 1.3, -0.4 }, .{ 2.5, -0.1 },
    };
    for (hour_shadows) |d| {
        const a = across(d);
        try std.testing.expectApproxEqAbs(@as(f32, 1), a[0] * a[0] + a[1] * a[1], 1e-5);
        try std.testing.expectApproxEqAbs(@as(f32, 0), a[0] * d[0] + a[1] * d[1], 1e-5);
        try std.testing.expect(a[0] >= 0);
    }
}

test "shadows stay attached: the bottom row is thrown onto the feet line" {
    const d = [2]f32{ 2.2, -0.3 };
    const p = thrown(.{ 100, 200 }, 0, 0, d);
    try std.testing.expectEqual([2]f32{ 100, 200 }, p);
    // a pixel right above the feet lands right next to them
    const q = thrown(.{ 100, 200 }, 0, 1, d);
    try std.testing.expect(@abs(q[0] - 100) <= 3 and @abs(q[1] - 200) <= 1);
}

test "terrain blocks: the shadow sweeps the footprint along the sun up to the top" {
    const t = std.testing;
    const noon = [2]f32{ 0, 0.5 };
    const rect = [4]f32{ 10, 20, 30, 40 };
    // inside and south of the footprint the top's shadow lands, out to 16 * 0.5 px south
    try t.expectEqual(@as(f32, 16), block_span(.{ 15, 30 }, rect, 16, noon)[1]);
    try t.expectEqual(@as(f32, 16), block_span(.{ 15, 44 }, rect, 16, noon)[1]);
    try t.expectEqual(@as(f32, 16), block_span(.{ 15, 48 }, rect, 16, noon)[1]);
    // by the north edge only the low part reaches
    try t.expectEqual(@as(f32, 2), block_span(.{ 15, 21 }, rect, 16, noon)[1]);
    try t.expectEqual(@as(f32, -1), block_span(.{ 15, 48.5 }, rect, 16, noon)[1]);
    // nothing north of it or beside it
    try t.expectEqual(@as(f32, -1), block_span(.{ 15, 19 }, rect, 16, noon)[1]);
    try t.expectEqual(@as(f32, -1), block_span(.{ 31, 30 }, rect, 16, noon)[1]);
    // evening: the shadow leans east
    const evening = [2]f32{ 2, 0.25 };
    try t.expect(block_span(.{ 50, 42 }, rect, 16, evening)[1] > 9);
    try t.expectEqual(@as(f32, -1), block_span(.{ 5, 30 }, rect, 16, evening)[1]);
}

test "terrain blocks: the ray back to the sun enters the block at the lowest point" {
    const noon = [2]f32{ 0, 0.5 };
    const rect = [4]f32{ 10, 20, 30, 40 };
    // 4 px south of the foot row the ray enters 8 px up; inside the footprint at the ground
    try std.testing.expectEqual(@as(f32, 8), block_span(.{ 15, 44 }, rect, 16, noon)[0]);
    try std.testing.expectEqual(@as(f32, 0), block_span(.{ 15, 30 }, rect, 16, noon)[0]);
}

test "penumbra: crisp at contact, wider with distance, capped" {
    const evening = [2]f32{ 2, 0 };
    try std.testing.expectEqual(@as(f32, 0), penumbra(5, 5, evening));
    try std.testing.expectEqual(@as(f32, 0), penumbra(3, 5, evening));
    try std.testing.expectApproxEqAbs(@as(f32, 1.6), penumbra(15, 5, evening), 1e-5);
    try std.testing.expectEqual(@as(f32, max_soft), penumbra(64, 0, evening));
    try std.testing.expectApproxEqAbs(@as(f32, 20), near_height(near(20)), 1e-4);
}

test "terrain is not shaded by its own block, a taller caster still shades it" {
    // a plateau top pixel 16 px up (ground row 40) looks where its sun ray meets the ground;
    // the block (foot row 60) lands there at most 16 high
    try std.testing.expect(!shadowed(key(16, 60), 16, 40));
    try std.testing.expect(shadowed(key(30, 100), 16, 40));
    // a cliff face pixel 3 px above the foot row 60 skips its own block, like sprites do
    try std.testing.expect(!shadowed(key(16, 60), 3, 60));
}

test "a sprite never shades itself, another one's higher point does" {
    const feet: f32 = 300;
    // a tree pixel 30 px up throws its shadow; the player's own pixel 10 px up looks there
    const own = key(30, feet);
    try std.testing.expect(!shadowed(own, 10, feet));
    try std.testing.expect(!shadowed(own, 10, feet + 1));
    const tree = key(30, feet - 40);
    try std.testing.expect(shadowed(tree, 10, feet));
    // lower casters do not shade higher receivers
    try std.testing.expect(!shadowed(tree, 30, feet));
    // feet rows wrap at 512 without mistaking far sprites for the receiver itself
    try std.testing.expect(!shadowed(key(20, 511), 2, 512));
    try std.testing.expect(shadowed(key(20, 100), 2, 612 - 300));
}

test "sun facing: flat is 1, feet are not shaded, the side away from the sun is" {
    const evening = [2]f32{ 2.2, -0.3 };
    try std.testing.expectEqual(@as(f32, 1), facing(.{ 0, 0, 1 }, evening));
    // a steep bevel pointing down (bottom edge, feet) stays as lit as one pointing up
    const down = facing(.{ 0, 0.866, 0.5 }, evening);
    const up = facing(.{ 0, -0.866, 0.5 }, evening);
    try std.testing.expectEqual(up, down);
    // evening sun from the west: the east (right) rim faces away, the west rim toward it
    try std.testing.expect(facing(.{ 0.866, 0, 0.5 }, evening) < down);
    try std.testing.expect(facing(.{ -0.866, 0, 0.5 }, evening) > down);
}

test "the ground right at a caster's feet takes its shadow (no gap under the feet)" {
    const feet: f32 = 300;
    const player = key(20, feet);
    try std.testing.expect(shadowed(player, 0, feet));
    try std.testing.expect(shadowed(player, 0, feet - 1));
    // the player's own standing pixels still skip it
    try std.testing.expect(!shadowed(player, 5, feet));
}

test "flat grass shadows stay too low to shade anything standing" {
    // a 15 px tuft lying flat throws from at most 15 * flat_cast; feet stand 1 px up
    const tuft = key(cast_lift(15, true), 100);
    try std.testing.expect(!shadowed(tuft, 1, 300));
    try std.testing.expect(shadowed(tuft, 0, 300));
    try std.testing.expect(shadowed(key(cast_lift(15, false), 100), 1, 300));
}

test "the receiver looks up where a sun ray through it meets the ground" {
    const d = [2]f32{ 1.5, -0.25 };
    // a ground pixel looks at itself; a pixel h up at the same feet looks where its own
    // height throws (lift h, screen y = feet - h)
    try std.testing.expectEqual([2]f32{ 50, 80 }, looked_up(.{ 50, 80 }, 0, d));
    const up = looked_up(.{ 50, 70 }, 10, d);
    const thrown_here = thrown(.{ 50, 80 }, 0, 10, d);
    try std.testing.expectApproxEqAbs(thrown_here[0], up[0], 1e-4);
    try std.testing.expectApproxEqAbs(thrown_here[1], up[1], 1e-4);
}
