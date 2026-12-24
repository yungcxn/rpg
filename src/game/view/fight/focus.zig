//! the dark focus's rim: motes drifting off its clear ring, as the mockups drew them

const std = @import("std");
const palette = @import("palette");
const Focus = @import("../../fx/Focus.zig");
const DotPen = @import("DotPen.zig");
const Sorted = @import("engine:Sorted.zig");
const vampire_ink = @import("../../art/form/vampire/ink.zig");
const trig = @import("engine:trig.zig");

pub const max_sprites = 10;

const tick_frames = 2;
const squash = 0.8;
const over_all: f32 = 1 << 20;

fn rim(look: Focus.Look) ?palette.Color {
    return switch (look) {
        .night => .snow,
        .blood => .red,
        .dusk => .purple,
        .hollow => null,
    };
}

pub fn add(sorted: *Sorted, focus: *const Focus, tick: u32) void {
    if (focus.strength == 0) return;
    const color = rim(focus.look) orelse return;
    const pen: DotPen = .{ .sorted = sorted, .key = over_all };
    const t = tick / tick_frames;
    const pad: f64 = focus.pad();
    for (0..max_sprites) |k| {
        const drift = vampire_ink.float(t) * 0.05 + vampire_ink.noise(k, t / 8);
        const a = vampire_ink.float(k) / max_sprites * std.math.tau + drift;
        const life = vampire_ink.float((t + k * 3) % 8) / 8;
        const r = pad * (1.02 + life * 0.15);
        const share = focus.strength * (1 - life);
        if (!pen.kept(vampire_ink.float(k), vampire_ink.float(t), share)) continue;
        const x = focus.at[0] + trig.cos(a) * r;
        const y = focus.at[1] + trig.sin(a) * r * squash;
        pen.put(x, y, color);
    }
}
