//! the fist in the sky while it loads: what the light draws in, the light itself, how it is let go

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const charge = @import("../../cannon/charge.zig");
const kit = @import("../kit.zig");
const bout = @import("bout.zig");
const fist_of_light = @import("fist_of_light.zig");
const grit = @import("grit.zig");

const Color = kit.Color;
const float = kit.float;
const ground = kit.ground;

/// under him: the grass goes dark and burns
pub fn behind(scene: bout.Scene, c: Canvas, t: usize) void {
    const light = scene.light(t) orelse return;
    if (light.stage != 5) return;
    const x = @round(scene.moments[t].x);
    const ramp = fist_of_light.ramps[light.stage - 1];
    const wide = @min(15, 6 + 1.5 * float(light.age));
    if (kit.since(t, scene.now(t).drive)) |gone| {
        // it closes where he stood
        const left = wide - 4 * float(gone + 1);
        const stood = @round(scene.moments[scene.now(t).drive - 1].x);
        if (left > 3) charge.gloom(c, stood, ground, left, 1);
        return;
    }
    if (!scene.moments[t].beat.loads()) return;
    charge.gloom(c, x, ground, wide, 1);
    for (0..6) |k| {
        const climb = @mod(float(t) * (2 + kit.noise(k, 4)) + 40 * kit.noise(k, 7), 34);
        const px = x - 17 + 6.6 * float(k);
        bout.tongue(c, .{ px, ground - climb }, 90, .{
            .long = 4 + 5 * kit.noise(k, 2),
            .wide = 2.2,
            .white = 0.4,
            .ramp = ramp,
        });
    }
}

/// what is drawn in, then the fist of light over his own
pub fn front(scene: bout.Scene, c: Canvas, t: usize) void {
    const light = scene.light(t) orelse return;
    const at = scene.fist(t);
    const aim = scene.aim(t);
    const beat = scene.moments[t].beat;
    if (beat.loads()) {
        drawn_in(c, at, scene.moments[t].x, light.stage, t);
        flames(c, at, light.stage, t);
    }
    if (light.age >= 1 and light.age <= 3) fist_of_light.draw(c, at, .{
        .stage = light.stage,
        .aim = aim,
        .shell = 2 * float(light.age),
    });
    fist_of_light.draw(c, at, .{
        .stage = light.stage,
        .aim = aim,
        .solid = if (light.age == 0) .snow else null,
        .edge = if (beat.loads()) null else .ink,
    });
}

/// spent: the fist of light tears where it struck
pub fn spent(scene: bout.Scene, c: Canvas, t: usize) void {
    for (scene.blows) |blow| {
        if (blow.stage == 0) continue;
        const age = kit.since(t, blow.recoil) orelse continue;
        if (age > 3) continue;
        const at = kit.mix(scene.fist(blow.recoil - 1), scene.fist(t), 0.6);
        fist_of_light.draw(c, .{ at[0] + float(age), at[1] - float(age) }, .{
            .stage = blow.stage,
            .aim = 0,
            .torn = 0.22 + 0.2 * float(age),
        });
    }
}

// small flames off the wrist and over the knuckles: it burns, it is no ball
fn flames(c: Canvas, at: [2]f64, stage: usize, t: usize) void {
    const ramp = fist_of_light.ramps[stage - 1];
    const half = fist_of_light.radius(stage);
    const step = t / 2;
    for (0..stage) |k| {
        const side: f64 = if (k % 2 == 0) -1 else 1;
        const roll = kit.noise(k + 11 * step, 3);
        const root = [2]f64{ at[0] + side * (half - 2), at[1] + half - 1 - float(k / 2) };
        bout.tongue(c, root, -90 + side * (62 - 14 * roll), .{
            .long = 3 + float(stage) * (0.3 + 0.7 * roll),
            .wide = 2 + 0.3 * float(stage),
            .ramp = ramp,
            .white = 0,
            .curl = -side * 50,
        });
    }
}

fn drawn_in(c: Canvas, at: [2]f64, x: f64, stage: usize, t: usize) void {
    const ramp = fist_of_light.ramps[stage - 1];
    switch (stage) {
        // grass and dust off the ground
        1 => for (0..5) |k| {
            const life = 14;
            const age = (t + k * 5) % life;
            const u = float(age) / float(life);
            const from = [2]f64{ x - 14 + 30 * kit.noise(k, (t + k * 5) / life), ground };
            const side: f64 = if (from[0] < at[0]) -9 else 9;
            const p = kit.bend(from, .{ at[0] + side, at[1] + 16 }, at, u * u);
            const turn = float((age / 2 + k) % 4) * 45;
            const a = kit.polar(p, turn, 1.2);
            const b = kit.polar(p, turn + 180, 1.2);
            c.line(a[0], a[1], b[0], b[1], &.{if (k % 2 == 0) .lime else .sand});
        },
        // bolts out of the air and down his sleeve
        2 => for (0..2) |k| {
            const step = t / 2 + k * 3;
            if (step % 3 == 2) continue;
            const aim = 360 * kit.noise(step / 3 + k, 21);
            const far = kit.polar(at, aim, 17);
            const near = kit.polar(at, aim, if (step % 3 == 0) 10 else 5);
            grit.bolt(c, far, near, step, 3.5, .{ .blue, .snow });
        },
        // sparks rise along him, hot air is sucked in
        3 => {
            for (0..8) |k| {
                const climb = @mod(float(t) * (1 + kit.noise(k, 21)) + 30 * kit.noise(k, 22), 30);
                const px = x - 10 + 20 * kit.noise(k, 23) + 1.5 * @sin(float(t) * 0.4 + float(k));
                const heat: usize = @intFromFloat(climb / 10);
                const tones = [_]Color{ .sand, .orange, .red };
                c.put(px, ground - climb, tones[heat]);
                c.put(px, ground - climb + 1, tones[heat]);
            }
            charge.wind(c, t, at[0], at[1], 5, 20, &.{ ramp[2], ramp[3] }, 11);
        },
        // splinters circle the fist, the wind is drawn in from afar
        4 => {
            charge.wind(c, t, at[0], at[1], 8, 34, &.{ ramp[2], ramp[1], ramp[2] }, 11);
            for (0..3) |k| {
                const turn = float(t) * 14 + 120 * float(k);
                const a = std.math.degreesToRadians(turn);
                const p = [2]f64{ at[0] + 12 * @cos(a), at[1] + 1 + 4.5 * @sin(a) };
                bout.tongue(c, p, turn + 90, .{
                    .long = 6,
                    .wide = 3,
                    .root = 1,
                    .white = 0.3,
                    .ramp = ramp,
                });
            }
        },
        // lumps of fire torn off the ground fly in to the fist, slow and then fast
        else => {
            for (0..5) |k| {
                const life = 15;
                const shifted = t + k * 3;
                const u = float(shifted % life) / life;
                const side: f64 = if ((k + shifted / life) % 2 == 0) -1 else 1;
                const from = [2]f64{ x + side * (13 + 13 * kit.noise(k, shifted / life)), ground };
                const bent = [2]f64{ at[0] + side * 24, at[1] + 10 };
                const p = kit.bend(from, bent, at, u * u);
                const q = kit.bend(from, bent, at, @min(1, u * u + 0.08));
                if (std.math.hypot(at[0] - p[0], at[1] - p[1]) < 8) continue;
                const back = std.math.radiansToDegrees(std.math.atan2(p[1] - q[1], p[0] - q[0]));
                bout.tongue(c, p, back, .{
                    .long = 4 + 5 * u,
                    .wide = 3.4 - 1.2 * u,
                    .white = 0.45,
                    .ramp = ramp,
                });
            }
            charge.wind(c, t, at[0], at[1], 7, 44, &.{ .snow, ramp[2], ramp[1] }, 17);
        },
    }
}

/// down out of the sky: one crescent from where the fist stood to where it is, eaten from there
pub fn swing(scene: bout.Scene, c: Canvas, t: usize) !void {
    const light = scene.light(t) orelse return;
    const blow = scene.now(t);
    const age = kit.since(t, blow.drive + 2) orelse return;
    const life = blow.hits[0] + 1 - blow.drive;
    if (age >= life) return;
    const shoulder = scene.cast.mark("paul", scene.pose(blow.drive));
    const from = scene.fist(blow.drive - 1);
    const low = [2]f64{ shoulder[0] - 21, shoulder[1] + 2 };
    const to = scene.fist(@min(t, blow.hits[0]));
    const layer = try kit.fresh(scene.cast);
    const half = fist_of_light.radius(light.stage) - 0.5;
    const eaten = float(age) / float(life);
    var u = eaten;
    while (u <= 1) : (u += 0.01) {
        const p = kit.bend(from, low, to, u);
        const q = kit.bend(from, low, to, u + 0.01);
        const v = (u - eaten) / (1 - eaten);
        const wide = half * (0.1 + 0.9 * v) * (1 - 0.5 * eaten);
        const aim = std.math.radiansToDegrees(std.math.atan2(q[1] - p[1], q[0] - p[0]));
        var e = -wide;
        while (e <= wide) : (e += 0.5) {
            // hollow side to him, the bright rim outside
            const at = kit.polar(p, aim + 90, e);
            const deep = (wide - e) / (2 * wide);
            layer.put(at[0], at[1], bout.tone_at(blow.ramp(), deep, 0.24, 0.55));
        }
    }
    kit.lay(c, layer, blow.ramp()[0], ground + 2);
}

/// the breath before the last hit: light is drawn back in to the fist
pub fn gather(scene: bout.Scene, c: Canvas, t: usize) void {
    for (scene.blows) |blow| {
        if (blow.stage == 0) continue;
        for (blow.hits, 0..) |hit, i| if (kit.since(t, hit)) |age| {
            if (i + 1 == blow.hits.len) continue;
            const heel = scene.moments[hit].x - 7;
            bout.heel_dust(c, heel, age, hit);
        };
        const from = blow.hits[blow.hits.len - 2] + 3;
        if (t < from or t >= blow.last()) continue;
        const at = scene.fist(t);
        const u = bout.part(t, from, blow.last() - from);
        for (0..3 + 2 * blow.stage) |k| {
            const aim = float(k * 137 % 360);
            const lag = 0.35 * kit.noise(k, from);
            const near = (14 + 2 * float(blow.stage)) * (1 - @max(0, u - lag) / (1 - lag));
            if (near < 6) continue;
            const a = kit.polar(at, aim, near);
            const b = kit.polar(at, aim + 10, near + 2 + 3 * u);
            c.line(a[0], a[1], b[0], b[1], &.{blow.ramp()[if (near < 10) 3 else 2]});
        }
    }
}
