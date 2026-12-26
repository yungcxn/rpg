//! called: the arm falls out of the sky onto him, he goes down under it and stands up with it

const std = @import("std");
const palette = @import("palette");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const kit = @import("../kit.zig");
const stage = @import("stage.zig");

const Cast = kit.Cast;
const Color = palette.Color;
const float = kit.float;
const ground = kit.ground;
const since = kit.since;

const falls = 15;
const lands = 20;
const bites = [_]usize{ 25, 28 };
const lifts = 30;
const swings = 36;
const lets_go = 84;
const lit = 86;
const own = 92;
const high = 58;

const poses = [_]stage.Beat{
    .{ .at = lands, .frame = 2 }, .{ .at = 23, .frame = 3 },
    .{ .at = lifts, .frame = 4 }, .{ .at = swings, .frame = 5 },
    .{ .at = 41, .frame = 6 },
};
// he looks up, then sets his feet
const waits = [_]stage.Beat{
    .{ .at = stage.in, .frame = 6 },
    .{ .at = 13, .frame = 10 },
    .{ .at = 18, .frame = 5 },
};
const leaves = [_]stage.Beat{
    .{ .at = stage.back, .frame = 0 }, .{ .at = 82, .frame = 1 },
    .{ .at = lit + 1, .frame = 2 },    .{ .at = 89, .frame = 3 },
};

pub fn draw(cast: Cast, out: []Canvas) anyerror!void {
    for (out, 0..) |c, t| {
        cracks(c, t);
        stage.shade(c, 7);
        if (t < stage.in or t >= stage.undone) {
            stage.whole(c, cast, stage.man(stage.breath(t)), .{ 0, 0 });
        } else if (t < stage.changed) {
            change_in(c, cast, t);
        } else if (t < stage.back) {
            stage.idle(c, cast, t);
        } else change_back(c, cast, t);
        over(c, cast, t);
    }
}

fn cracks(c: Canvas, t: usize) void {
    // its shadow is there before it is
    if (t >= stage.in and t < lands) {
        const near = float(t - stage.in + 1) / float(lands - stage.in);
        kit.oval(
            c,
            stage.middle + 3,
            ground + 1.5,
            4 + 9 * near,
            1 + 2 * near,
            .navy,
            0.4 + 0.6 * near,
        );
    }
    const age = since(t, lands) orelse return;
    if (t >= 62) return;
    const keep = if (t < 50) 1 else 1 - float(t - 50) / 12;
    const grown = ease.out(.cubic, @min(1, float(age + 2) / 5));
    for ([_]f64{ -172, -150, -30, -10, 14, 40, 142, 168 }, 0..) |aim, k| {
        if (kit.noise(k, 8) > keep) continue;
        const from: [2]f64 = .{ stage.middle + 2, ground };
        const knee = kit.polar(from, aim, 6 * grown);
        const tip = kit.polar(knee, aim + (kit.noise(k, 5) - 0.5) * 80, 6 * grown);
        const y = ground + 1;
        const at: [2]f64 = .{ y + (knee[1] - ground) * 0.45, y + (tip[1] - ground) * 0.45 };
        c.line(from[0], y, knee[0], at[0], &.{.ink});
        c.line(knee[0], at[0], tip[0], at[1], &.{.ink});
    }
}

fn change_in(c: Canvas, cast: Cast, t: usize) void {
    if (t < lands) {
        stage.whole(c, cast, stage.man(stage.frame_at(&waits, t)), .{ 0, 0 });
        if (t < falls) return glint(c, t);
        const u = float(t - falls + 1) / float(lands - falls + 1);
        return falling(c, cast, high * (1 - u * u), t);
    }
    const frame = stage.frame_at(&poses, t);
    const heavy: f64 = if (t >= lifts and t < swings and t % 2 == 0) 1 else 0;
    const off: [2]f64 = .{ stage.jolt(t, &(bites ++ [_]usize{lands})) + heavy, 0 };
    stage.whole(c, cast, stage.at("bare_ch_call", frame), off);
    const arm = stage.at("arm_ch_call", frame);
    stage.figure(c, cast, arm, .{ off[0] + ahead(frame), 0 }, stage.Heat{
        .heat = 3.4 - float(t - lands) * 0.32,
        .lag = 1.2,
        .shoulder = stage.shoulder(cast, arm),
    }, stage.Heat.look);
}

// held up, the arm stands clear of his face
fn ahead(frame: u8) f64 {
    return if (frame >= 1 and frame <= 4) 2 else 0;
}

fn glint(c: Canvas, t: usize) void {
    const age = since(t, 11) orelse return;
    const wide = 5 - @abs(float(age) - 1.5) * 1.6;
    form_fx.star(c, stage.middle + 8, 3, wide, wide * 0.6, &.{ .snow, .sand });
}

fn falling(c: Canvas, cast: Cast, lift: f64, t: usize) void {
    const arm = stage.at("arm_down", 0);
    const box: [2]f64 = .{ stage.middle + 7, ground - 7 - lift };
    // the air burns behind it, a wedge with torn ends
    for (0..11) |lane| {
        const x = box[0] - 5 + float(lane);
        const mid = 1 - @abs(float(lane) - 5) / 6;
        const long = (14 + 22 * mid) * (0.7 + 0.5 * kit.noise(lane, t));
        const tones = [_]Color{ .snow, .sand, .orange, .red };
        var d: f64 = 0;
        while (d < long) : (d += 1) {
            const heat = d / long + (1 - mid) * 0.35;
            const pick: usize = @min(3, @as(usize, @intFromFloat(heat * 4)));
            c.put(x, box[1] - d, tones[pick]);
        }
    }
    // the joint comes first, the fist last
    stage.figure(c, cast, arm, .{ 5, -lift }, Diving{}, Diving.look);
}

// an arm hanging down, seen head over, its joint red from the air
const Diving = struct {
    fn look(_: Diving, _: f64, y: f64, color: Color) ?Color {
        if (color == .ink or y > ground - 17) return color;
        return if (y < ground - 20) .sand else .orange;
    }
};

fn change_back(c: Canvas, cast: Cast, t: usize) void {
    const frame = stage.frame_at(&leaves, t);
    const shakes: f64 = if (t >= lets_go and t < lit + 1) float(t % 2) else 0;
    if (t < own) {
        stage.whole(c, cast, stage.at("bare_ch_send", frame), .{ shakes, 0 });
    } else {
        const part = @min(1, float(t - own + 1) / 4);
        stage.figure(c, cast, stage.at("bare_ch_send", 3), .{ 0, 0 }, stage.Seam{
            .part = part,
            .inside = false,
        }, stage.Seam.look);
        const looks: u8 = if (t < 99) 6 else 0;
        stage.figure(c, cast, stage.man(looks), .{ 0, 0 }, stage.Seam{
            .part = part,
            .inside = true,
        }, stage.Seam.look);
    }
    const arm = stage.at("arm_ch_send", @min(frame, 1));
    const age = since(t, lit) orelse {
        return stage.whole(c, cast, arm, .{ shakes + if (frame == 1) @as(f64, 2) else 0, 0 });
    };
    const lift = 0.9 * float(age * age) + float(age);
    if (lift > high + 6) return;
    const tail: [2]f64 = .{ stage.middle + 5, ground - 11 - lift };
    c.jet(tail[0], tail[1], 0, 1, @min(ground - tail[1], 16 + 3 * float(age)), 4.4);
    stage.whole(c, cast, arm, .{ 2, -lift });
}

fn over(c: Canvas, cast: Cast, t: usize) void {
    const frame = stage.frame_at(&poses, t);
    const arm = stage.at("arm_ch_call", frame);
    const joint = stage.shoulder(cast, arm);
    if (since(t, lands)) |age| {
        const at: [2]f64 = .{ stage.middle + 4, ground - 12 };
        if (age < 5) kit.burst(c, at, age, 6, 18, &.{ .snow, .sand, .orange, .rust });
        kit.clods(c, .{ stage.middle + 2, ground }, age, 21, .{
            .n = 10,
            .up = 2.5,
            .out = 3,
            .grass = true,
        });
        stage.roll(c, stage.middle + 2, age, .{ .wide = 36, .tall = 6.5, .life = 17 });
    }
    for (bites, 0..) |at, k| if (since(t, at)) |age| {
        kit.sparks(c, joint, age, 33 + k * 8, .{ .n = 6, .aim = -140, .fan = 60, .speed = 4.5 });
    };
    if (since(t, swings)) |age| {
        stage.roll(c, stage.middle, age, .{ .wide = 18, .tall = 3, .life = 11, .seed = 5 });
    }
    if (since(t, 39)) |age| if (t < stage.back) {
        const pose = if (t < 41) stage.at("ch_call", 5) else stage.settled("ch_call", 6, t);
        stage.boot(c, cast, pose, age);
    };
    for ([_]usize{ 80, lets_go }, 0..) |at, k| if (since(t, at)) |age| {
        const p = stage.shoulder(cast, stage.at("arm_ch_send", @intCast(k)));
        stage.steam(c, p, age, 70 + k * 9, .{
            .n = 3,
            .aim = 170,
            .fan = 20,
            .size = 1.5,
            .life = 9,
        });
    };
    if (since(t, lit)) |age| {
        stage.roll(c, stage.middle + 5, age, .{ .wide = 28, .tall = 5, .life = 15, .seed = 9 });
    }
    ash(c, t);
}

// what burnt on its way up comes down slowly, swaying
fn ash(c: Canvas, t: usize) void {
    const age = since(t, lit + 5) orelse return;
    for (0..12) |k| {
        const late = 2 * k % 9;
        if (age < late) continue;
        const now = float(age - late);
        const x = stage.middle - 12 + 36 * kit.noise(k, 91);
        const y = 2 + now * (1.3 + 0.8 * kit.noise(k, 17));
        if (y > ground + 1) continue;
        const sway = @sin(now * 0.35 + float(k)) * 2.5;
        const tone: Color = switch (age - late) {
            0...6 => .orange,
            7...13 => .rust,
            else => .wine,
        };
        c.put(x + sway, y, tone);
        if (k % 2 == 0) c.put(x + sway + 1, y + @cos(std.math.pi * now / 6), tone);
    }
}
