// wind math shared by the shaders and cpu tests: no gpu state.
pub const ticks_per_second = 60.0;
// a lean past this tips a row one art pixel
const lean_tip = 0.45;
// the wind changes every this many ticks, so a leaning row holds at least that long
// (a smooth gust near the tip would otherwise toggle a row tick by tick: flicker)
pub const wind_ticks = 6;

// wind strength -1..1 at a world spot and tick: gusts roll across the map
pub fn gust(tick: u32, wx: f32, wy: f32) f32 {
    const t = @as(f32, @floatFromInt(tick / wind_ticks * wind_ticks)) / ticks_per_second;
    return @sin(t * 1.7 - wx * 0.045 - wy * 0.02) * 0.65 + @sin(t * 0.53 + wx * 0.013) * 0.35;
}

// whole art pixels a row leans: `up` is 0 at the base, 1 at the top; `most` px at most
// (tall trees bend 2 px at the crown in strong gusts)
pub fn lean(g: f32, up: f32, most: i32) i32 {
    const l = g * up;
    const far: i32 = if (most >= 2 and @abs(l) > 2 * lean_tip) 2 else 1;
    if (l > lean_tip) return far;
    if (l < -lean_tip) return -far;
    return 0;
}

// how far up a sprite row is, 0..1, for leaning: tall sprites (trees) bend only above their
// trunk, short ones (grass) from the base
pub fn up_of(row: i32, h: i32) f32 {
    const hf: f32 = @floatFromInt(h);
    const stem: f32 = if (h >= tall) hf * trunk_share else 0;
    const above = hf - stem - @as(f32, @floatFromInt(row));
    return std.math.clamp(above / (hf - stem), 0, 1);
}

// sprites this tall count as trees; their lower part is trunk
pub const tall = 48;
const trunk_share = 0.4;
const std = @import("std");

test "trees bend above the trunk only, grass from the base" {
    try std.testing.expectEqual(@as(f32, 0), up_of(60, 64));
    try std.testing.expectEqual(@as(f32, 0), up_of(40, 64));
    try std.testing.expect(up_of(5, 64) > 0.8);
    try std.testing.expect(up_of(14, 16) > 0 and up_of(15, 16) > 0);
}

test "the base never moves, the top leans at most one pixel" {
    for (0..600) |t| {
        const g = gust(@intCast(t), 37, 12);
        try std.testing.expectEqual(@as(i32, 0), lean(g, 0, 2));
        try std.testing.expect(@abs(lean(g, 1, 1)) <= 1);
        try std.testing.expect(@abs(lean(g, 1, 2)) <= 2);
    }
}

test "no row flickers: a lean holds at least wind_ticks ticks" {
    var x: f32 = 0;
    while (x < 1600) : (x += 7) {
        for ([_]f32{ 0.3, 0.6, 1.0 }) |up| {
            var last = lean(gust(0, x, 40), up, 2);
            var held: u32 = wind_ticks;
            for (1..60 * 60) |t| {
                const now = lean(gust(@intCast(t), x, 40), up, 2);
                if (now != last) {
                    try std.testing.expect(held >= wind_ticks);
                    held = 0;
                }
                held += 1;
                last = now;
            }
        }
    }
}
