//! the machine arm hot from its fall: its four tones run from its own colors up to white

const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");

const Color = palette.Color;

// 0 cold to 5 white, its far end `lag` cooler than its shoulder
heat: f64,
lag: f64,
shoulder: [2]f64,
feet: [2]f64,

const ArmHeat = @This();

/// a px as shown; one that burns keeps its color at night
pub const Px = struct { color: Color, burns: bool = false };

const heats = [_][4]Color{
    .{ .wine, .purple, .purple, .pink },
    .{ .wine, .red, .red, .orange },
    .{ .red, .orange, .orange, .sand },
    .{ .orange, .sand, .sand, .snow },
    .{ .sand, .snow, .snow, .snow },
};

pub fn look(how: ArmHeat, x: f64, y: f64, color: Color) ?Px {
    const far = trig.hypot(x - how.shoulder[0], y - how.shoulder[1]) / 12;
    const grain = cell(x - how.feet[0], y - how.feet[1]);
    const now = how.heat - how.lag * (1 - @min(1, far)) + 0.4 * (grain - 0.5);
    if (now < 0.5) return .{ .color = color };
    if (color == .ink) return .{ .color = if (now > 3.5) .orange else .ink, .burns = now > 3.5 };
    const tones = heats[@min(heats.len - 1, @as(usize, @intFromFloat(now - 0.5)))];
    return .{ .color = tones[step_of(color)], .burns = true };
}

/// how bright a color of the arm is, 0 its darkest
fn step_of(color: Color) usize {
    return switch (color) {
        .clear, .ink, .wine, .navy => 0,
        .purple, .blue, .rust, .red, .green => 1,
        .pink, .sky, .orange, .lime => 2,
        .sand, .peach, .snow => 3,
    };
}

// 2x2 px grains, counted as in the picked strip: his feet at 80, 56
fn cell(x: f64, y: f64) f64 {
    return cyborg_ink.noise(
        @intFromFloat(@max(0, x + 80) / 2),
        @intFromFloat(@max(0, y + 56) / 2),
    );
}
