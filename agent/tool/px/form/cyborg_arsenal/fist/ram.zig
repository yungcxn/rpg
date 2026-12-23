//! the ram: every stroke drives a wave of pressed air out of the far side of the foe

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const kit = @import("../kit.zig");
const bout = @import("bout.zig");
const fist_grit = @import("grit.zig");
const fist_pressed_air = @import("pressed_air.zig");
const fist_sky_charge = @import("sky_charge.zig");

const float = kit.float;
const ground = kit.ground;

// from the middle of the fist to the middle of the crab it is in
const inside = 11;

pub fn one(cast: kit.Cast, out: []Canvas) !void {
    const scene: bout.Scene = .init(cast, 24, &.{
        .{ .load = 2, .drive = 6, .hits = &.{ 7, 12 }, .recoil = 17, .end = 19, .go = 7 },
        .{
            .stage = 1,
            .load = 21,
            .lit = &.{31},
            .drive = 45,
            .hits = &.{ 49, 57 },
            .recoil = 63,
            .end = 70,
            .walk = 13,
            .go = 14,
            .through = 5,
        },
        .{
            .stage = 1,
            .load = 71,
            .lit = &.{81},
            .drive = 100,
            .hits = &.{ 104, 112 },
            .recoil = 118,
            .end = 125,
            .walk = -20,
            .go = 19,
            .through = 5,
        },
    });
    const near = scene.fist(7)[0] + inside;
    const again = scene.fist(49)[0] + inside;
    const third = scene.fist(104)[0] + inside;
    try play(scene, &.{
        .{
            .x = third,
            .from = .{ .x = 214, .start = 58, .frames = 28 },
            .strikes = 87,
            .dies = true,
            .hits = &.{
                .{ .at = 104, .push = bout.dig },
                .{ .at = 112, .push = 42, .up = 2.6, .far = 15 },
            },
        },
        .{ .x = again + 23, .dies = true, .hits = &.{
            .{ .at = 51, .push = 2 },
            .{ .at = 60, .push = 34, .up = 2.8, .far = 17 },
        } },
        .{ .x = near, .dies = true, .hits = &.{
            .{ .at = 7, .push = 4 },
            .{ .at = 12, .push = again - near - 4, .far = 9 },
            .{ .at = 49, .push = bout.dig },
            .{ .at = 57, .push = 30, .up = 2.9, .far = 17 },
        } },
    }, out);
}

pub fn two(cast: kit.Cast, out: []Canvas) !void {
    const scene: bout.Scene = .init(cast, 20, &.{
        .{
            .stage = 2,
            .load = 1,
            .lit = &.{ 8, 15 },
            .drive = 25,
            .hits = &.{ 29, 34, 42 },
            .recoil = 48,
            .end = 54,
            .walk = 11,
            .go = 14,
            .through = 6,
        },
        .{
            .stage = 3,
            .load = 54,
            .lit = &.{ 62, 68, 76 },
            .drive = 87,
            .hits = &.{ 91, 96, 101, 109 },
            .recoil = 116,
            .end = 124,
            .walk = 9,
            .go = 16,
            .through = 9,
        },
    });
    const near = scene.fist(29)[0] + inside;
    const again = scene.fist(91)[0] + inside;
    try play(scene, &.{
        .{
            .x = again + 25,
            .from = .{ .x = 236, .start = 50, .frames = 30 },
            .dies = true,
            .hits = &.{
                .{ .at = 93, .push = 2 },
                .{ .at = 98, .push = bout.dig },
                .{ .at = 103, .push = bout.dig },
                .{ .at = 112, .push = 26, .up = 3.1, .far = 19 },
            },
        },
        .{
            .x = again,
            .from = .{ .x = 206, .start = 50, .frames = 30 },
            .dies = true,
            .hits = &.{
                .{ .at = 91, .push = bout.dig },
                .{ .at = 96, .push = bout.dig },
                .{ .at = 101, .push = bout.dig },
                .{ .at = 109, .push = 18, .up = 3.2, .far = 17 },
            },
        },
        .{ .x = near + 25, .dies = true, .hits = &.{
            .{ .at = 31, .push = 2 },
            .{ .at = 36, .push = bout.dig },
            .{ .at = 45, .push = 31, .up = 3, .far = 19 },
        } },
        .{ .x = near, .dies = true, .hits = &.{
            .{ .at = 29, .push = bout.dig },
            .{ .at = 34, .push = bout.dig },
            .{ .at = 42, .push = 25, .up = 3.2, .far = 17 },
        } },
    }, out);
}

pub fn three(cast: kit.Cast, out: []Canvas) !void {
    const scene: bout.Scene = .init(cast, 18, &.{
        .{
            .stage = 4,
            .load = 1,
            .lit = &.{ 7, 10, 13, 17 },
            .drive = 22,
            .hits = &.{ 26, 31, 35, 39, 46 },
            .recoil = 52,
            .end = 58,
            .walk = 9,
            .go = 13,
            .through = 7,
        },
        .{
            .stage = 5,
            .load = 56,
            .lit = &.{ 62, 65, 68, 72, 77 },
            .drive = 84,
            .hits = &.{ 87, 92, 96, 99, 102, 109 },
            .recoil = 119,
            .end = 126,
            .walk = -18,
            .go = 17,
            .through = 24,
            .through_long = 11,
            .back = 4,
        },
    });
    const near = scene.fist(26)[0] + inside;
    const again = scene.fist(87)[0] + inside;
    try play(scene, &.{
        .{
            .x = again + 26,
            .from = .{ .x = 236, .start = 50, .frames = 30 },
            .dies = true,
            .hits = &.{
                .{ .at = 90, .push = 1 },
                .{ .at = 94, .push = 2 },
                .{ .at = 98, .push = bout.dig },
                .{ .at = 101, .push = bout.dig },
                .{ .at = 104, .push = bout.dig },
                .{ .at = 112, .push = 42, .up = 3, .far = 17 },
            },
        },
        .{
            .x = again,
            .from = .{ .x = 206, .start = 50, .frames = 30 },
            .dies = true,
            .hits = &.{
                .{ .at = 87, .push = bout.dig },
                .{ .at = 92, .push = bout.dig },
                .{ .at = 96, .push = bout.dig },
                .{ .at = 99, .push = bout.dig },
                .{ .at = 102, .push = bout.dig },
                .{ .at = 109, .push = 24, .far = 11 },
                .{ .at = 117, .push = 22, .up = 1.9, .far = 13, .quiet = true },
            },
        },
        .{ .x = near + 25, .dies = true, .hits = &.{
            .{ .at = 28, .push = 2 },
            .{ .at = 33, .push = bout.dig },
            .{ .at = 37, .push = bout.dig },
            .{ .at = 41, .push = bout.dig },
            .{ .at = 49, .push = 32, .up = 3, .far = 17 },
        } },
        .{ .x = near, .dies = true, .hits = &.{
            .{ .at = 26, .push = bout.dig },
            .{ .at = 31, .push = bout.dig },
            .{ .at = 35, .push = bout.dig },
            .{ .at = 39, .push = bout.dig },
            .{ .at = 46, .push = 24, .up = 3.2, .far = 18 },
        } },
    }, out);
}

pub fn big(cast: kit.Cast, out: []Canvas) !void {
    const scene: bout.Scene = .init(cast, 48, &.{
        .{
            .stage = 5,
            .load = 4,
            .lit = &.{ 12, 21, 30, 40, 52 },
            .drive = 68,
            .hits = &.{ 72, 78, 83, 87, 90, 99 },
            .recoil = 108,
            .end = 120,
            .walk = -24,
            .go = 30,
            .through = 5,
            .dig = 1,
            .back = 9,
        },
    });
    const wall = scene.fist(72)[0] + inside + 3;
    try play(scene, &.{
        .{
            .x = wall + 27,
            .from = .{ .x = 206, .start = 20, .frames = 40 },
            .dies = true,
            .hits = &.{
                .{ .at = 74, .push = 1 },
                .{ .at = 80, .push = 1 },
                .{ .at = 85, .push = 1 },
                .{ .at = 89, .push = 1 },
                .{ .at = 92, .push = 1 },
                .{ .at = 101, .push = 48, .up = 3.2, .far = 16 },
            },
        },
        .{
            .x = wall,
            .heavy = true,
            .from = .{ .x = wall + 72, .start = 0, .frames = 34 },
            .strikes = 30,
            .rears = 56,
            .hits = &.{
                .{ .at = 72, .push = 1 },
                .{ .at = 78, .push = 1 },
                .{ .at = 83, .push = 1 },
                .{ .at = 87, .push = 1 },
                .{ .at = 90, .push = 1 },
                .{ .at = 99, .push = 15, .far = 11 },
            },
        },
    }, out);
}

fn play(scene: bout.Scene, foes: []const bout.Foe, out: []Canvas) !void {
    for (out, 0..) |c, t| {
        const now = scene.now(t);
        const last_age = kit.since(t, now.last());
        if (last_age) |age| if (now.stage == 5 and age < 4) form_fx.dim(c);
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
        // the thrown ones fly in front of the air that throws them
        for (foes) |foe| try foe.draw(c, scene.cast, t);
        try fist_sky_charge.swing(scene, c, t);
        for (scene.blows) |blow| for (blow.hits, 0..) |hit, i| if (kit.since(t, hit)) |age| {
            try stroke(scene, c, blow, i, age, t);
        };
        // wound up behind his back before the last one
        const behind = scene.moments[t].beat == .breath;
        if (!behind) scene.body(c, t);
        try arm(scene, c, t);
        if (!behind) scene.head(c, t);
        fist_sky_charge.front(scene, c, t);
        if (behind) scene.body(c, t);
        fist_sky_charge.spent(scene, c, t);
        if (last_age) |age| if (now.stage == 5) bout.quake(c, age);
    }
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
