//! the waves the ram drives out of the far side of a foe, another make a stage

const moved = @import("cyborg_drawn").punch_drawn.pressed_air;
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const bout = @import("bout.zig");

const float = kit.float;
const ground = kit.ground;

pub const Wave = moved.Wave;

/// what one hit sends out: a breath of air at a tap, one wave at a hit, one a stage at the last
pub fn hit(scene: bout.Scene, c: Canvas, blow: bout.Blow, i: usize, age: usize) !void {
    const layer = try kit.fresh(scene.cast);
    const when = blow.hits[i];
    const is_last = i + 1 == blow.hits.len;
    const from = scene.fist(when);
    const grade = float(blow.stage);
    if (blow.stage == 0) {
        bow(layer, .{ from[0] + 15, from[1] }, .{
            .stage = 0,
            .age = age,
            .life = if (is_last) 9 else 7,
            .far = 14,
            .tall = if (is_last) 15 else 11,
            .thick = 3,
            .ramp = blow.ramp(),
            .seed = when,
            .small = true,
        });
        return kit.lay(c, layer, .wine, ground + 3);
    }
    for (0..if (is_last) blow.stage else 1) |k| {
        if (age < k) continue;
        const small = 1 - 0.13 * float(k);
        const brass: f64 = if (is_last) 4 else 2.6;
        const other = if (is_last and k == 0) 5 + grade * 0.5 else 5;
        const thick = if (blow.stage == 1) brass else other;
        const at = [2]f64{
            from[0] + (if (is_last) @as(f64, 25) else 19) - 3 * float(k),
            if (is_last) ground - 8 - grade else from[1] - 1,
        };
        const how: Wave = .{
            .stage = blow.stage,
            .age = age - k,
            .life = if (is_last) 14 - k else 10,
            // a small one leaves the second foe behind before it thins out
            .far = if (is_last) (36 + grade * 6.5) * small else 48,
            .tall = if (is_last) (17 + grade * 6.5) * small else 11 + grade * 2 + float(i) * 1.5,
            .thick = thick,
            .ramp = bout.air(blow.stage),
            .seed = when + k,
            .small = !is_last,
        };
        bow(layer, at, how);
        kit.lay(c, layer, .ink, ground + 3);
    }
}

const bow = moved.bow;

pub fn furrow(c: Canvas, blow: bout.Blow, x: f64, age: usize) void {
    moved.furrow(c, blow.stage, x, ground, age);
}
