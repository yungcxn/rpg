//! the hot arm's heavy: the core left in the grass, the torn line back to him, the spark on it

const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const metal = @import("metal.zig");
const iron_fire = @import("fire.zig");

const Color = palette.Color;
const Fx = metal.Fx;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

pub const ember: metal.Stamp = .{ .pivot = .{ 2, 2 }, .rows = &.{
    "..22.",
    ".2112",
    "21110",
    "11100",
    ".000.",
} };

/// let go into the earth the fire opens as a fan
pub fn fan(pane: anytype, fx: Fx) void {
    const s = 10 + 5 * float(fx.heat);
    const lamp = metal.along(pane, fx.at, 4);
    if (fx.age < 5) pane.glow(lamp[0], s * 1.5, metal.light(fx.heat));
    const spits = [3][3]f64{ .{ -32, 0.95, 3 }, .{ 28, 0.8, 5 }, .{ 0, 1.25, 0 } };
    for (spits) |spit| iron_fire.tongue(pane, fx.at, fx.aim + spit[0], fx.age, .{
        .long = s * spit[1],
        .heat = fx.heat,
        .seed = fx.seed + @as(usize, @intFromFloat(spit[2])),
    });
}

/// a round fire with shards of the core on arcs
pub fn blown(pane: anytype, fx: Fx) void {
    const s = fx.size * (0.8 + 0.28 * float(fx.heat));
    if (fx.age < 6) pane.glow(fx.at[0], s * 1.7, metal.light(fx.heat));
    iron_fire.boom(pane, fx.at, fx.age, .{ .size = s, .heat = fx.heat, .seed = fx.seed });
    if (fx.age > 2) metal.motes(pane, fx.at, fx.age, fx.seed, .{ .n = 4, .fan = 80 });
    iron_fire.shards(pane, fx.at, fx.age, .{
        .n = 4 + 2 * fx.heat,
        .speed = 2.2 + 0.5 * float(fx.heat),
        .heat = fx.heat,
        .seed = fx.seed,
    });
}

/// the core in the grass, beating
pub fn lies(pane: anytype, fx: Fx) void {
    const at = [2]f64{ @round(fx.at[0]), fx.at[1] - 1 };
    const beats = fx.age / 4 % 2 == 0;
    pane.glow(at[0], 9 + 3 * float(fx.heat), metal.light(fx.heat));
    ember.put(pane.layer, at, 0, .{
        .ramp = metal.heats[if (beats) fx.heat else @max(1, fx.heat -| 1)],
        .level = pane.level,
    });
    pane.layer.lay(pane.c, metal.edge(fx.heat), pane.ground + 2);
    metal.smoke(pane.c, .{ at[0], at[1] - 2 }, pane.t, 0.8);
}

/// from the core back to him, along his way: how far his heels have torn it; how much of it the
/// spark has eaten, 0 to 1; frames since it all went up
pub const Line = struct {
    core: [2]f64,
    heel: f64,
    from: f64,
    burnt: f64 = 0,
    gone: f64 = 0,
    age: usize,
};

/// torn as far as he has come, glowing till the spark has eaten it, black behind the spark; its
/// points are counted along the x of a line that runs to the right (metal.zig Lying)
pub fn furrow(pane: anytype, line: Line) void {
    const core = line.core[0];
    const ground = line.core[1];
    const pen = metal.lying(pane, pane.c, line.core);
    const eaten = line.from + (core - line.from) * line.burnt;
    var x = @min(line.heel, core);
    while (x < core) : (x += 1) {
        const cell: usize = @intFromFloat(@abs(x - pane.left));
        if (line.gone > 0 and noise(cell / 2, 4) < line.gone / 20) continue;
        const burnt = line.burnt > 0 and x < eaten;
        const wave = @round(0.7 * trig.sin((x - pane.left) * 0.35));
        const hot: Color = if (noise(cell, line.age / 3) > 0.45) .orange else .red;
        const seam: Color = if (cell % 5 == 0) .sand else hot;
        pen.put(x, ground + wave, if (burnt) .ink else hot);
        pen.put(x, ground + 1 + wave, if (burnt) .wine else seam);
        pen.put(x, ground + 2 + wave, .wine);
        if (cell % 3 == 0) pen.put(x, ground - 1 + wave, .rust);
    }
}

/// the spark at `fx.at`, `u` of the way run: it drags its own fire after it
pub fn runs(pane: anytype, fx: Fx, u: f64) void {
    if (u > 0) metal.comb(pane, .{
        fx.at[0],
        fx.at[1] - 1,
    }, fx.aim, 26 * u, 1, .{ .red, .orange, .sand });
    const heat = if (fx.age % 6 < 3) fx.heat else @max(1, fx.heat -| 1);
    iron_fire.spark(pane, .{ @round(fx.at[0]), fx.at[1] }, heat);
}

/// the great one: a second fire opens inside the first as that tears
pub fn goes_up(pane: anytype, fx: Fx) void {
    const s = fx.size;
    const at = fx.at;
    if (fx.age < 9) pane.glow(at[0], s * 2.2, metal.light(fx.heat));
    iron_fire.boom(pane, .{ at[0], at[1] - 3 }, fx.age, .{
        .size = s,
        .heat = fx.heat,
        .seed = fx.seed,
        .life = 20,
        .rise = 16,
    });
    if (fx.age > 5) iron_fire.boom(pane, .{ at[0] + 3, at[1] - 6 }, fx.age - 5, .{
        .size = s * 0.6,
        .heat = fx.heat,
        .seed = fx.seed + 5,
        .life = 17,
        .rise = 20,
    });
    iron_fire.star(pane.c, .{ at[0], at[1] - 4 }, fx.age, s * 1.1, 0, .sand);
    iron_fire.shards(pane, at, fx.age, .{
        .n = 7 + 3 * fx.heat,
        .speed = 3.4 + 0.6 * float(fx.heat),
        .heat = fx.heat,
        .seed = fx.seed,
    });
    if (fx.age < 5) return;
    metal.motes(pane, at, fx.age, fx.seed, .{ .n = 11, .fan = 85, .speed = 5 });
    cyborg_ink.clods(pane.c, .{ at[0], pane.ground }, fx.age, fx.seed, .{
        .ground = pane.ground,
        .n = 6 + 2 * fx.heat,
        .up = 4,
        .out = 2.4,
    });
}
