//! what the hot arm leaves for a moment: his heels' tracks, the light of a hit, the core's landing

const palette = @import("palette");
const cyborg_ink = @import("../ink.zig");
const metal = @import("metal.zig");
const iron_fire = @import("fire.zig");

const Color = palette.Color;
const Fx = metal.Fx;
const float = cyborg_ink.float;

/// heels through the grass from where he ends (`fx.at`) ahead to where he stood, `fx.size` px
pub fn skid(pane: anytype, fx: Fx) void {
    const age = float(fx.age);
    const x0 = fx.at[0] + 2;
    const drawn = x0 + fx.size * (1 - @min(1, age / 8));
    const steel = cyborg_ink.in_light(pane.c, &.{});
    const pen = metal.lying(pane, steel, .{ fx.at[0], fx.at[1] });
    metal.scar(pen, drawn, x0 + fx.size, fx.at[1], .{
        .rows = 2,
        .left = 1.2 - age / 34,
        .colors = .{ .wine, .rust },
    });
    if (fx.size > 12) for (0..2 + fx.heat) |k| {
        if (fx.age < 2 + k * 2) continue;
        const own = float(k) / float(1 + fx.heat);
        const far = 2 + fx.size * (0.75 - 0.75 * own);
        const at = metal.along(pane, fx.at, far);
        const r = 2 + 0.7 * float(fx.heat);
        const since = fx.age - 2 - k * 2;
        cyborg_ink.puff(pane.c, at[0], at[1] - 1, r, since, 14, fx.seed + k, at[1] + 1);
    };
}

/// the light of a blow, before the foe
pub fn glint(pane: anytype, fx: Fx) void {
    const size = 7 + 2.5 * float(fx.heat);
    const turn: f64 = if (fx.heat % 2 == 0) 0 else 22;
    iron_fire.star(pane.c, fx.at, fx.age, size, turn, metal.light(fx.heat));
}

/// the core drops into the grass
pub fn thud(pane: anytype, fx: Fx) void {
    const burnt: Color = if (fx.heat > 1) .red else .wine;
    metal.scar(pane.c, fx.at[0] - 6, fx.at[0] + 6, fx.at[1], .{
        .rows = 3,
        .left = 1.4 - float(fx.age) / 30,
        .colors = .{ .ink, burnt },
    });
    cyborg_ink.clods(pane.c, fx.at, fx.age, fx.seed, .{
        .ground = pane.ground,
        .n = 4,
        .up = 2,
        .out = 1.1,
        .grass = true,
    });
    if (fx.age < 10) iron_fire.ring(pane.c, fx.at, fx.age, 9, fx.seed);
}

/// it is in the arm (`fx.at` the lips): the plates take the heat, light runs out along them once
pub fn gained(pane: anytype, fx: Fx) void {
    const middle = metal.along(pane, fx.at, -6);
    const size = 9 + 2 * float(fx.heat);
    iron_fire.star(pane.c, middle, fx.age, size, 45, metal.light(fx.heat));
    metal.motes(pane, middle, fx.age, fx.seed, .{ .n = 3 + fx.heat, .fan = 80, .speed = 1.8 });
}
