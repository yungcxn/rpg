//! cast: the earth is the mould; the arm is torn out of it white hot and cools on him

const palette = @import("palette");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const stage = @import("stage.zig");

const Cast = kit.Cast;
const Color = palette.Color;
const float = kit.float;
const ground = kit.ground;
const since = kit.since;

const driven = 15;
const torn = 28;
const shaken = 40;
const melts = 84;
const own = 94;
const mould: [2]f64 = .{ stage.middle + 3, ground };

const poses = [_]stage.Beat{
    .{ .at = driven, .frame = 1 }, .{ .at = 20, .frame = 2 },
    .{ .at = 23, .frame = 3 },     .{ .at = 25, .frame = 2 },
    .{ .at = 27, .frame = 3 },     .{ .at = torn, .frame = 4 },
    .{ .at = 31, .frame = 5 },     .{ .at = 35, .frame = 6 },
    .{ .at = shaken, .frame = 7 }, .{ .at = 43, .frame = 8 },
};

const melting = [_]stage.Beat{
    .{ .at = stage.back, .frame = 0 }, .{ .at = 85, .frame = 1 },
    .{ .at = 90, .frame = 2 },         .{ .at = own, .frame = 3 },
};

pub fn draw(cast: Cast, out: []Canvas) anyerror!void {
    for (out, 0..) |c, t| {
        try earth(c, cast, t);
        stage.shade(c, 7);
        if (t < stage.in or t >= stage.undone) {
            stage.whole(c, cast, stage.man(stage.breath(t)), .{ 0, 0 });
        } else if (t < stage.changed) {
            change_in(c, cast, t);
        } else if (t < stage.back) {
            stage.idle(c, cast, t);
        } else try change_back(c, cast, t);
        over(c, cast, t);
    }
}

// what lies on the grass: the cracks that glow, the hole left behind, the puddle
fn earth(c: Canvas, cast: Cast, t: usize) !void {
    if (t < driven or t >= 64) return;
    const age = t - driven;
    const lit: usize = if (t < torn) @min(3, age / 3) else 3 -| (t - torn) / 4;
    const layer = try kit.fresh(cast);
    if (t < torn + 12) {
        const grown = ease.out(.cubic, @min(1, float(age + 2) / 10));
        const tones = [4]Color{ .wine, .red, .orange, .sand };
        for ([_]f64{ -168, -146, -24, -8, 12, 34, 150, 172 }, 0..) |aim, k| {
            const long = (9 + 8 * kit.noise(k, 21)) * grown;
            const knee = kit.polar(mould, aim, long * 0.5);
            const tip = kit.polar(knee, aim + (kit.noise(k, 5) - 0.5) * 70, long * 0.5);
            const flat = [2][2]f64{ squash(knee), squash(tip) };
            c.line(mould[0], mould[1], flat[0][0], flat[0][1], &.{tones[lit]});
            c.line(flat[0][0], flat[0][1], flat[1][0], flat[1][1], &.{tones[lit -| 1]});
        }
        if (t < torn) kit.glow(c, mould[0], 8 + 14 * grown, if (lit > 2) .sand else .orange);
    }
    const sunk = if (t < 50) 1 else 1 - float(t - 50) / 14;
    const wide = 6 * sunk * ease.out(.cubic, @min(1, float(age + 1) / 4));
    kit.oval(layer, mould[0], ground + 1.5, wide, wide * 0.36, .ink, 1);
    kit.lay(c, layer, .wine, 64);
    if (t >= torn and t < torn + 14) {
        kit.oval(c, mould[0], ground + 1.8, wide - 2, 1, if (t < torn + 7) .orange else .rust, 1);
    }
}

fn squash(p: [2]f64) [2]f64 {
    return .{ p[0], ground + 1 + (p[1] - ground) * 0.45 };
}

fn heat_at(t: usize) f64 {
    if (t < torn) return 5.4;
    if (t < stage.changed) return 5.4 * (1 - ease_in(float(t - torn) / 15));
    return 0;
}

fn ease_in(u: f64) f64 {
    const v = @min(1, u);
    return v * (0.55 + 0.45 * v);
}

fn change_in(c: Canvas, cast: Cast, t: usize) void {
    if (t < driven) {
        const frame: u8 = if (t < 13) 2 else 5;
        const off: f64 = if (t < 13) -float(t - stage.in) * 0.7 else 1;
        return stage.whole(c, cast, stage.man(frame), .{ off, 0 });
    }
    const frame = stage.frame_at(&poses, t);
    // under the burst he is the man still, strained at he is not any more
    if (t < 18) return stage.whole(c, cast, stage.man(3), .{ -3, 0 });
    const strain: f64 = if (t >= 20 and t < torn and t % 2 == 0) 1 else 0;
    stage.whole(c, cast, stage.at("bare_ch_cast", frame), .{ strain, 0 });
    const arm = stage.at("arm_ch_cast", frame);
    const how: stage.Heat = .{
        .heat = heat_at(t),
        .lag = if (t < torn) 5 * (1 - float(t - 18) / 10) else -0.8,
        .shoulder = stage.shoulder(cast, arm),
    };
    stage.figure(c, cast, arm, .{ strain, 0 }, how, stage.Heat.look);
}

const Melt = struct {
    heat: stage.Heat,
    gone: f64,

    fn look(how: Melt, x: f64, y: f64, color: Color) ?Color {
        const column: usize = @intFromFloat(@max(0, x));
        const line = ground - 26 + how.gone * 34 + 5 * (kit.noise(column / 2, 3) - 0.5);
        return if (y < line) null else how.heat.look(x, y, color);
    }
};

fn change_back(c: Canvas, cast: Cast, t: usize) !void {
    const age = t - stage.back;
    const frame = stage.frame_at(&melting, t);
    if (t < own) {
        stage.whole(c, cast, stage.at("bare_ch_melt", frame), .{ 0, 0 });
        const arm = stage.at("arm_ch_melt", frame);
        const how: Melt = .{
            .heat = .{
                .heat = @min(4.4, float(age) * 0.75),
                .lag = @max(0, 3 - float(age) * 0.5),
                .shoulder = stage.shoulder(cast, arm),
            },
            .gone = if (t < melts) 0 else float(t - melts + 1) / float(own - melts),
        };
        stage.figure(c, cast, arm, .{ 0, 0 }, how, Melt.look);
    } else {
        const seam = @min(1, float(t - own + 1) / 4);
        const pose = stage.at("bare_ch_melt", 3);
        stage.figure(c, cast, pose, .{ 0, 0 }, stage.Seam{
            .part = seam,
            .inside = false,
        }, stage.Seam.look);
        const shakes: f64 = if (t % 4 < 2) 0 else 1;
        stage.figure(c, cast, stage.man(if (t < 99) 2 else 6), .{ shakes, 0 }, stage.Seam{
            .part = seam,
            .inside = true,
            .light = .orange,
        }, stage.Seam.look);
    }
    puddle(c, t);
}

// it runs off him, sets dull, sinks into the grass
fn puddle(c: Canvas, t: usize) void {
    const age = since(t, melts + 1) orelse return;
    const wide = 11 * ease.out(.cubic, @min(1, float(age + 1) / 11));
    const x = stage.middle + 5;
    const tones: [3]Color = switch (t) {
        0...91 => .{ .red, .orange, .sand },
        92...96 => .{ .wine, .red, .orange },
        else => .{ .ink, .wine, .purple },
    };
    const sink = if (t < 98) 1 else @max(0, 1 - float(t - 98) / 14);
    kit.oval(c, x, ground + 2, (wide + 1) * sink, 3 * sink, .ink, 1);
    kit.oval(c, x, ground + 2, wide * sink, 2.2 * sink, tones[1], 1);
    kit.oval(c, x - 2, ground + 1.5, wide * 0.5 * sink, 1 * sink, tones[2], 1);
    if (t < own) for (0..5) |k| {
        const drop = @mod(float(age) * 1.9 + float(k) * 4.3, 15);
        const at_x = stage.middle + 2 + float(k) * 2.4;
        c.line(
            at_x,
            ground - 14 + drop,
            at_x,
            ground - 12 + drop,
            &.{if (k % 2 == 0) .sand else .orange},
        );
    };
}

fn over(c: Canvas, cast: Cast, t: usize) void {
    if (since(t, driven)) |age| {
        if (age < 5) {
            kit.burst(c, .{ mould[0], ground - 2 }, age, 4, 13, &.{
                .snow,
                .sand,
                .orange,
                .rust,
            });
        }
        kit.clods(c, .{ mould[0], ground - 2 }, age, 11, .{
            .n = 8,
            .up = 2.4,
            .out = 2.2,
            .grass = true,
        });
    }
    // sparks jump out of the mould, faster and faster
    for ([_]usize{ 19, 22, 24, 26 }, 0..) |at, k| if (since(t, at)) |age| {
        kit.sparks(c, mould, age, k * 13, .{ .n = 4 + k, .aim = -90, .fan = 55, .speed = 4 });
    };
    const frame = stage.frame_at(&poses, t);
    const hand = stage.fist(cast, stage.at("arm_ch_cast", frame));
    if (since(t, torn)) |age| {
        kit.clods(c, mould, age, 29, .{ .n = 9, .up = 2.7, .out = 2.6, .lean = 0.6, .rest = 9 });
        kit.sparks(c, mould, age, 40, .{ .n = 12, .aim = -60, .fan = 40, .speed = 7, .life = 13 });
        if (age < 3) kit.burst(c, hand, age, 8, 11, &.{ .snow, .snow, .sand, .orange });
    }
    // slag breaks off the cooling skin and steams where it lies
    for ([_]usize{ 32, 35, 38 }, 0..) |at, k| if (since(t, at)) |age| {
        kit.clods(c, hand, age, 50 + k * 9, .{
            .n = 3,
            .up = 1.4,
            .out = 1.3,
            .lean = 0.7 - float(k) * 0.6,
            .colors = &.{ .orange, .red, .wine },
            .rest = 12,
        });
        if (age > 9) stage.steam(c, .{
            stage.middle + 12 - float(k) * 9,
            ground - 1,
        }, age - 9, k * 7, .{ .n = 2, .size = 1.6, .life = 10 });
    };
    if (since(t, shaken)) |age| {
        stage.steam(c, hand, age, 3, .{ .n = 7, .aim = -30, .fan = 60, .size = 2.2, .life = 13 });
    }
    if (since(t, 43)) |age| if (t < stage.back) {
        const pose = stage.settled("ch_cast", 8, t);
        stage.boot(c, cast, pose, age);
    };
    if (since(t, own)) |age| if (t < 118) {
        stage.steam(c, .{ stage.middle + 6, ground - 1 }, age, 17, .{
            .n = 4,
            .fan = 35,
            .size = 1.8,
        });
    };
}
