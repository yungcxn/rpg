//! the ram of fist/ram.zig laid into a scene of the heavy: its private half copied, the rest called

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const bout = @import("../fist/bout.zig");
const fist_grit = @import("../fist/grit.zig");
const fist_pressed_air = @import("../fist/pressed_air.zig");
const fist_sky_charge = @import("../fist/sky_charge.zig");

const float = kit.float;
const ground = kit.ground;

/// from the middle of the fist to the middle of the crab it is in
pub const inside = 11;

/// the grass, the loading and the waves: under the foes
pub fn under(scene: bout.Scene, c: Canvas, t: usize) !void {
    for (scene.blows) |blow| if (kit.since(t, blow.last())) |age| {
        const from = scene.fist(blow.last());
        fist_pressed_air.furrow(c, blow, from[0] + 8, age);
        if (blow.stage >= 2) bout.skid(c, from[0] - 24, from[0] - 8, age);
    };
    fist_sky_charge.behind(scene, c, t);
    fist_sky_charge.gather(scene, c, t);
    for (scene.blows) |blow| for (blow.hits, 0..) |hit, i| if (kit.since(t, hit)) |age| {
        try fist_pressed_air.hit(scene, c, blow, i, age);
    };
}

/// the swing, the strokes and him; `there` false once he has gone on to something else
pub fn over(scene: bout.Scene, c: Canvas, t: usize, there: bool) !void {
    if (there) try fist_sky_charge.swing(scene, c, t);
    for (scene.blows) |blow| for (blow.hits, 0..) |hit, i| if (kit.since(t, hit)) |age| {
        try stroke(scene, c, blow, i, age, t);
    };
    if (!there) return;
    // wound up behind his back before the last one
    const behind = scene.moments[t].beat == .breath;
    if (!behind) scene.body(c, t);
    try arm(scene, c, t);
    if (!behind) scene.head(c, t);
    fist_sky_charge.front(scene, c, t);
    if (behind) scene.body(c, t);
    fist_sky_charge.spent(scene, c, t);
}

pub fn shakes(scene: bout.Scene, c: Canvas, t: usize) void {
    const age = kit.since(t, scene.blows[0].last()) orelse return;
    if (scene.blows[0].stage == 5) bout.quake(c, age);
}

fn arm(scene: bout.Scene, c: Canvas, t: usize) !void {
    const moment = scene.moments[t];
    const now = scene.now(t);
    var plates: [6]bout.Scene.Plate = undefined;
    const lit = scene.light(t) != null;
    try scene.arm(c, t, .{
        .slid = slid(scene, t),
        .size = if (moment.beat == .last and now.stage >= 2) 1.2 else 1,
        .plates = plates[0..kicked(scene, t, &plates)],
        .lit = if (lit and !moment.beat.loads()) &.{
            .snow, now.ramp()[2], now.ramp()[1],
        } else null,
    });
    if (moment.beat.draws_back() and now.stage >= 2) {
        kit.click(c, scene.joints(t).elbow, moment.age, .snow);
    }
}

fn slid(scene: bout.Scene, t: usize) f64 {
    const moment = scene.moments[t];
    // orange: the sleeve runs back over the elbow and throws its shell
    const kick: f64 = if (scene.now(t).stage == 3) -0.7 else 0;
    return switch (moment.beat) {
        .in, .in_deep, .last, .push => 1,
        .recoil => 0.6,
        .pull, .pull_deep, .breath => kick * bout.part(t, t -| moment.age, 2),
        .tuck, .rise, .up, .fall, .drive, .settle, .idle => 0,
    };
}

/// how the plates of the sleeve stand open: another way every stage
fn kicked(scene: bout.Scene, t: usize, out: *[6]bout.Scene.Plate) usize {
    const moment = scene.moments[t];
    const stage = scene.now(t).stage;
    const wide: f64 = switch (moment.beat) {
        .pull, .pull_deep => bout.part(t, t -| moment.age, 2),
        .breath => bout.part(t, t -| moment.age, 5),
        // red stands open to the end: the jets burn out of it
        .last, .push => if (stage == 5) 0.8 else 0,
        .in, .in_deep => if (stage == 5) 0.45 else 0,
        .recoil => if (stage < 4) 0.4 * @max(0, 1 - float(moment.age) / 3) else 0,
        .settle, .tuck, .rise, .up, .fall, .drive, .idle => 0,
    };
    if (wide == 0) return 0;
    const upper = moment.hit % 2 == 0;
    switch (stage) {
        0 => return 0,
        1 => out[0] = .{ .hinge = 0.7, .side = -1, .long = 6, .open = 75 * wide },
        2 => {
            out[0] = .{
                .hinge = 0.7,
                .side = if (upper) -1 else 1,
                .long = 7,
                .open = 70 * wide,
            };
            out[1] = .{
                .hinge = 0.2,
                .side = if (upper) 1 else -1,
                .long = 5,
                .open = 50 * wide,
            };
            return 2;
        },
        3 => for ([_]f64{ -1, 1 }, 0..) |side, k| {
            out[k] = .{ .hinge = 0.75, .side = side, .long = 4, .open = 95 * wide };
        },
        4 => for ([_]f64{ -1, 1 }, 0..) |side, k| {
            out[2 * k] = .{ .hinge = 0.8, .side = side, .long = 7, .open = 125 * wide };
            out[2 * k + 1] = .{ .hinge = 0.6, .side = side, .long = 6, .open = 60 * wide };
        },
        else => for ([_]f64{ -1, 1 }, 0..) |side, k| {
            for (0..3) |n| out[3 * k + n] = .{
                .hinge = 0.75 - 0.35 * float(n),
                .side = side,
                .long = (if (side < 0) @as(f64, 8) else 5) - 1.5 * float(n),
                .open = (58 - 8 * float(n)) * wide,
            };
        },
    }
    return ([_]usize{ 0, 1, 2, 2, 4, 6 })[stage];
}

fn stroke(scene: bout.Scene, c: Canvas, blow: bout.Blow, i: usize, age: usize, t: usize) !void {
    const layer = try kit.fresh(scene.cast);
    const ramp = blow.ramp();
    const when = blow.hits[i];
    const is_last = i + 1 == blow.hits.len;
    const from = scene.fist(when);
    const grade = float(blow.stage);
    exhaust(layer, scene.joints(t).elbow, age, blow, is_last);
    kit.lay(c, layer, .ink, ground + 2);
    if (blow.stage >= 1 and age < 4) {
        // the blow splashes back round the fist
        const at = scene.fist(t);
        const long = if (is_last) 8 + grade * 1.6 else 5 + grade * 0.8;
        const grown: f64 = ([_]f64{ 0.7, 1, 1.05, 1.1, 1.1, 1.1 })[age];
        // blue would look like one more claw above the fist
        const steep: f64 = if (blow.stage == 2) 146 else 118;
        for ([_]f64{ -steep, steep, -150, 152 }, [_]f64{ 1, 0.8, 0.6, 0.7 }, 0..) |aim, share, k| {
            if (k >= 2 and blow.stage < 3) break;
            bout.tongue(layer, .{ at[0] + 5, at[1] }, aim, .{
                .long = long * share * grown,
                .wide = (if (is_last) 3 + grade * 0.6 else 2.8) * (1 - float(age) * 0.12),
                .eaten = 0.16 * float(age),
                .white = 0.6 - 0.1 * float(age),
                .ramp = ramp,
            });
        }
        kit.lay(c, layer, .ink, ground + 3);
    }
    if (blow.stage == 3 and !is_last) if (kit.since(age, 3)) |out| {
        const joint = scene.joints(when + 3);
        fist_grit.shell(c, .{ joint.elbow[0] + 4, joint.elbow[1] - 3 }, out, when);
    };
    fist_grit.off(c, .{ from[0] + 3, from[1] }, .{
        .stage = blow.stage,
        .age = age,
        .seed = when,
        .last = is_last,
    });
}

/// the jet the open plates let out behind the elbow
fn exhaust(c: Canvas, elbow: [2]f64, age: usize, blow: bout.Blow, is_last: bool) void {
    const rides = blow.through > 14;
    const long_life: usize = if (rides) 11 else 7;
    const life: usize = if (is_last) long_life else 4;
    if (age >= life or blow.stage == 0) return;
    const grade = float(blow.stage);
    const u = float(age) / float(life);
    const flicker: f64 = if (age % 2 == 0) 1 else 0.72;
    const long = (if (is_last) 6 + grade * 4.6 else 4 + grade * 2) * flicker * (1 - u * 0.5);
    const wide = (if (is_last) 3 + grade * 0.9 else 3.4) * (1 - u * 0.4);
    bout.tongue(c, .{ elbow[0] - 1, elbow[1] }, 180, .{
        .long = long,
        .wide = wide,
        .white = 0.5 - 0.3 * u,
        .ramp = blow.ramp(),
    });
    if (blow.stage == 5 and is_last) for ([_]f64{ 150, 210 }) |aim| bout.tongue(c, elbow, aim, .{
        .long = long * 0.55,
        .wide = wide * 0.6,
        .white = 0.3,
        .ramp = blow.ramp(),
    });
}
