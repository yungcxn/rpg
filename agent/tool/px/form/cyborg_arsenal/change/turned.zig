//! turned: he turns inside out, coat and arm, a plate at a time from the shoulder to the fist

const std = @import("std");
const palette = @import("palette");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const stage = @import("stage.zig");

const Cast = kit.Cast;
const Color = palette.Color;
const float = kit.float;
const since = kit.since;

// each plate comes sooner than the one before
const plates = [_]usize{ 17, 21, 24, 26, 28 };
const flung = 28;
const shut = 33;
// and back, the fist first
const folds = [_]usize{ 82, 84, 86, 88, 90 };
const own = 91;

const poses = [_]stage.Beat{
    .{ .at = 13, .frame = 0 },   .{ .at = plates[0], .frame = 1 },
    .{ .at = 21, .frame = 2 },   .{ .at = 24, .frame = 3 },
    .{ .at = 26, .frame = 2 },   .{ .at = flung, .frame = 4 },
    .{ .at = shut, .frame = 5 }, .{ .at = 41, .frame = 6 },
    .{ .at = 78, .frame = 5 },   .{ .at = 82, .frame = 4 },
    .{ .at = 84, .frame = 3 },   .{ .at = 86, .frame = 2 },
    .{ .at = 88, .frame = 1 },   .{ .at = 90, .frame = 0 },
};

// the man under it: he grips his shoulder, bends, and comes out of it again
const men = [_]stage.Beat{
    .{ .at = stage.in, .frame = 2 },   .{ .at = 14, .frame = 8 },
    .{ .at = stage.back, .frame = 5 }, .{ .at = 97, .frame = 2 },
};

pub fn draw(cast: Cast, out: []Canvas) anyerror!void {
    for (out, 0..) |c, t| {
        stage.shade(c, 7);
        if (t < stage.in or t >= stage.undone) {
            stage.whole(c, cast, stage.man(stage.breath(t)), .{ 0, 0 });
        } else if (t >= stage.changed and t < stage.back) {
            stage.idle(c, cast, t);
        } else change(c, cast, t);
        over(c, cast, t);
    }
}

fn grown(t: usize) f64 {
    var part: f64 = 0;
    if (t < stage.back) {
        for (plates) |plate| part += step(t, plate) / plates.len;
        return part;
    }
    for (folds) |fold| part += step(t, fold) / folds.len;
    return 1 - part;
}

fn step(t: usize, at: usize) f64 {
    const age = since(t, at) orelse return 0;
    return @min(1, float(age + 1) / 2);
}

// the coat turned: from the front hem over the back, all of him by the third plate
fn seam(t: usize) f64 {
    if (t < stage.back) return if (t < 13) 0 else @min(1, float(t - 12) / 9);
    return if (t < own - 3) 1 else 1 - @min(1, float(t - (own - 4)) / 6);
}

fn change(c: Canvas, cast: Cast, t: usize) void {
    const off: [2]f64 = .{ stage.jolt(t, &plates) + stage.jolt(t, &folds), 0 };
    const part = seam(t);
    const frame = stage.frame_at(&poses, t);
    if (part < 1) {
        const man = stage.frame_at(&men, t);
        const shivers: f64 = if (t < 16 or (t > 95 and t < 100)) float(t % 2) else 0;
        stage.figure(c, cast, stage.man(man), .{ off[0] + shivers, 0 }, stage.Seam{
            .part = part,
            .inside = false,
        }, stage.Seam.look);
    }
    if (part > 0) stage.figure(c, cast, stage.at("bare_ch_turn", frame), off, stage.Seam{
        .part = part,
        .inside = true,
        .light = .pink,
    }, turned_look);
    const arm = stage.at("arm_ch_turn", frame);
    const out = grown(t);
    if (out > 0) stage.figure(c, cast, arm, off, stage.Grown{
        .part = out,
        .shoulder = stage.shoulder(cast, arm),
        .rim = if (out > 0.3) .sand else null,
    }, stage.Grown.look);
    leaves(c, cast, t, frame, off);
}

fn turned_look(how: stage.Seam, x: f64, y: f64, color: Color) ?Color {
    return if (how.part >= 1) color else how.look(x, y, color);
}

// the plate that turns is pushed off both sides of the arm, hangs there, slams shut on it
fn leaves(c: Canvas, cast: Cast, t: usize, frame: u8, off: [2]f64) void {
    const marks = if (t < stage.back) plates else folds;
    const arm = stage.at("arm_ch_turn", frame);
    const from = stage.shoulder(cast, arm);
    const to = stage.fist(cast, arm);
    const along = std.math.radiansToDegrees(std.math.atan2(to[1] - from[1], to[0] - from[0]));
    for (marks, 0..) |at, k| {
        // open two frames before it shuts
        const age = since(t + 2, at) orelse continue;
        if (age > 2) continue;
        const place = if (t < stage.back) k else marks.len - 1 - k;
        const hinge = kit.mix(from, to, float(place) / 3.6);
        const open: f64 = if (age == 1) 7 else 5;
        for ([_]f64{ -90, 90 }) |side| {
            const middle = kit.polar(.{ hinge[0] + off[0], hinge[1] }, along + side, open);
            const a = kit.polar(middle, along, -2.5);
            const b = kit.polar(middle, along, 2.5);
            kit.bar(c, kit.polar(a, along, -1), kit.polar(b, along, 1), 5, 5, &.{.ink});
            kit.bar(c, a, b, 3, 3, &.{ if (age == 1) .snow else .sand, .pink, .purple });
        }
    }
}

fn over(c: Canvas, cast: Cast, t: usize) void {
    const frame = stage.frame_at(&poses, t);
    const arm = stage.at("arm_ch_turn", frame);
    const from = stage.shoulder(cast, arm);
    const hand = stage.fist(cast, arm);
    for (plates, 0..) |at, k| if (since(t, at)) |age| {
        const p = kit.mix(from, hand, float(k) / 4);
        kit.sparks(c, p, age, k * 17, .{
            .n = 3 + k,
            .aim = -120 + float(k) * 25,
            .fan = 45,
            .speed = 4,
            .life = 7,
        });
    };
    for (folds, 0..) |at, k| if (since(t, at)) |age| {
        const p = kit.mix(hand, from, float(k) / 4);
        kit.sparks(c, p, age, 90 + k * 17, .{
            .n = 3,
            .aim = 60,
            .fan = 60,
            .speed = 3,
            .life = 6,
        });
    };
    if (since(t, shut)) |age| {
        const p = stage.fist(cast, stage.at("arm_ch_turn", 5));
        if (age < 5) kit.burst(c, p, age, 3, 10, &.{ .snow, .sand, .orange, .orange });
        kit.sparks(c, p, age, 71, .{ .n = 10, .aim = -90, .fan = 170, .speed = 6 });
    }
    if (since(t, 36)) |age| if (t < stage.back) {
        const pose = if (t < 41) stage.at("ch_turn", 5) else stage.settled("ch_turn", 6, t);
        stage.boot(c, cast, pose, age);
    };
    // the arm breathes out: two jets back from the shoulder
    if (since(t, 41)) |age| for ([_]f64{ -172, -128 }, 0..) |aim, k| {
        stage.steam(c, from, age, 30 + k * 11, .{
            .n = 6,
            .aim = aim,
            .fan = 10,
            .size = 2.4,
            .life = 13,
        });
    };
    if (since(t, own)) |age| if (t < 116) {
        const rise = ease.out(.cubic, @min(1, float(age) / 12)) * 4;
        stage.steam(c, .{ stage.middle + 4, kit.ground - 10 - rise }, age, 60, .{
            .n = 4,
            .size = 2,
        });
    };
}
