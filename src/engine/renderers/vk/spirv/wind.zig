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

// whole art pixels a row leans: `up` is 0 at the base, 1 at the top
pub fn lean(g: f32, up: f32) i32 {
    const l = g * up;
    if (l > lean_tip) return 1;
    if (l < -lean_tip) return -1;
    return 0;
}

test "the base never moves, the top leans at most one pixel" {
    const std = @import("std");
    for (0..600) |t| {
        const g = gust(@intCast(t), 37, 12);
        try std.testing.expectEqual(@as(i32, 0), lean(g, 0));
        try std.testing.expect(@abs(lean(g, 1)) <= 1);
    }
}

test "no row flickers: a lean holds at least wind_ticks ticks" {
    const std = @import("std");
    var x: f32 = 0;
    while (x < 1600) : (x += 7) {
        for ([_]f32{ 0.3, 0.6, 1.0 }) |up| {
            var last = lean(gust(0, x, 40), up);
            var held: u32 = wind_ticks;
            for (1..60 * 60) |t| {
                const now = lean(gust(@intCast(t), x, 40), up);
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
