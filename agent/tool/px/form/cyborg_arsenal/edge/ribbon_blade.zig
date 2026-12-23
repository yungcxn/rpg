//! the saber in the hand and its light: the settled ribbon and lance, cut short while it is stuck

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const form_saber = @import("../../saber.zig");
const slash = @import("../../slash.zig");
const kit = @import("../kit.zig");
const HitReel = @import("HitReel.zig");

const float = kit.float;
const floor = kit.ground - 1;
// how much of the ribbon is gone, from its tail on
const lit = [6]f64{ 0, 0.1, 0.28, 0.5, 0.74, 0.9 };

// a cut that passes in front of his legs is seen flat, over the head it is round
fn flat(angle: f64) f64 {
    return if (@sin(std.math.degreesToRadians(angle)) > 0) HitReel.ribbon_flat else 1;
}

pub fn ribbon(c: Canvas, reel: *const HitReel, r: HitReel.Ribbon) void {
    if (r.cut == .lance) return;
    const level = form_saber.levels[reel.level];
    const full = reel.reach();
    const grown = 1 + 0.07 * float(reel.level);
    const base: slash.Sweep = .{
        .cx = r.center[0],
        .cy = r.center[1],
        .r0 = full * 0.86,
        .r1 = full * grown,
        .a0 = r.from,
        .a1 = r.to + @as(f64, if (r.age == 0 and r.to > 0) 6 else 0),
        .thick = level.thick * (1 - float(r.age) * 0.14),
        .bands = if (reel.level == 0 and r.age > 0) &.{ .sky, .blue } else level.bands,
        .eat = lit[r.age],
        .breaks = if (reel.level == 0) @min(r.age, 1) else 1,
        .feather = if (reel.level == 0) 0 else 4 - reel.level,
        .floor = floor,
    };
    sweep(c, base);
    if (reel.level >= 1) {
        var inner = base;
        inner.r0 -= 5;
        inner.r1 -= level.thick + 2;
        inner.thick = 1.5;
        inner.feather = 0;
        inner.bands = if (reel.level == 1) &.{.pink} else &.{.snow};
        inner.eat = @min(0.95, base.eat + 0.3);
        sweep(c, inner);
    }
    if (reel.level == 2) {
        var second = base;
        second.r0 -= 2;
        second.r1 -= 4;
        second.thick = 1;
        second.feather = 0;
        second.bands = &.{.snow};
        second.eat = @min(0.95, base.eat + 0.15);
        sweep(c, second);
    }
    if (@abs(r.to - r.from) > 200 or r.to < -40) return;
    slash.speed_lines(c, base, reel.level * 2 + 1, if (reel.level == 0) .sky else .snow);
}

// slash.sweep with its lower half laid flat
fn sweep(c: Canvas, s: slash.Sweep) void {
    const span = s.a1 - s.a0;
    const steps: usize = @intFromFloat(
        @ceil(@abs(std.math.degreesToRadians(span)) * @max(s.r0, s.r1) * 2.5),
    );
    for (0..steps + 1) |i| {
        const part = float(i) / float(@max(steps, 2));
        if (part < s.eat) continue;
        if (s.breaks > 0 and part < 0.4) {
            const cell = @trunc(part / 0.4 * float(s.breaks * 2 + 1));
            if (@mod(cell, 2) == 1) continue;
        }
        const angle = s.a0 + span * part;
        const unit = kit.polar(.{ 0, 0 }, angle, 1);
        const down = flat(angle);
        const r = s.r0 + (s.r1 - s.r0) * part;
        const w = slash.width_at((part - s.eat) / (1 - s.eat), s.thick);
        var d: f64 = 0;
        while (d < w) : (d += 0.5) slash.put_above(
            c,
            s.cx + unit[0] * (r - d),
            s.cy + unit[1] * (r - d) * down,
            slash.band_at(s.bands, d, w),
            s.floor,
        );
        if (s.feather == 0 or i % s.feather != 0 or part < 0.25) continue;
        const out = 1 + float(i / s.feather % 3);
        const back = kit.polar(.{ 0, 0 }, s.a0 + span * (part - 0.04), 1);
        const tone = s.bands[@min(1, s.bands.len - 1)];
        slash.put_above(
            c,
            s.cx + back[0] * (r + out),
            s.cy + back[1] * (r + out) * down,
            tone,
            s.floor,
        );
        slash.put_above(
            c,
            s.cx + unit[0] * (r + 1),
            s.cy + unit[1] * (r + 1) * down,
            s.bands[0],
            s.floor,
        );
    }
}

pub fn lance(c: Canvas, reel: *const HitReel, step: HitReel.Step, front: bool) void {
    const r = step.ribbon orelse return;
    if (r.cut != .lance) return;
    const level = form_saber.levels[reel.level];
    const lead = ([3]f64{ 4, 8, 13 })[reel.level];
    const tip = @min(step.hand[0] + reel.reach(), if (r.stops) |edge| edge - lead else 999);
    const long: f64 = if (r.stops != null) 30 else 52;
    form_saber.thrust_smear(
        c,
        level,
        reel.level,
        .{ tip - long, tip, step.hand[1] },
        r.age,
        if (front) .front else .behind,
    );
}

const Row = struct { tone: kit.Color, stop: f64 = 0 };
const Beam = struct {
    grip: f64,
    grip_tone: kit.Color,
    hub: kit.Color,
    // px from the axis: the near side, the far side
    near: []const Row,
    far: []const Row,
    guard: f64,
    guard_tones: [2]kit.Color,
};

// the accepted sabers (tool/art/blade/saber.zig), measured across the axis: there a slant steps
// off the px and falls into a chessboard
const beams = [3]Beam{
    .{
        .grip = 3,
        .grip_tone = .navy,
        .hub = .sky,
        .near = &.{},
        .far = &.{.{ .tone = .sky, .stop = 1 }},
        .guard = 1,
        .guard_tones = .{ .blue, .blue },
    },
    .{
        .grip = 3,
        .grip_tone = .wine,
        .hub = .snow,
        .near = &.{.{ .tone = .pink, .stop = 1 }},
        .far = &.{ .{ .tone = .red }, .{ .tone = .red, .stop = 5 } },
        .guard = 1.5,
        .guard_tones = .{ .pink, .red },
    },
    .{
        .grip = 4,
        .grip_tone = .navy,
        .hub = .snow,
        .near = &.{ .{ .tone = .lime }, .{ .tone = .lime, .stop = 6 } },
        .far = &.{ .{ .tone = .lime }, .{ .tone = .green, .stop = 3 } },
        .guard = 2.5,
        .guard_tones = .{ .lime, .snow },
    },
};

fn tone_at(b: Beam, long: f64, along: f64, across: f64) ?kit.Color {
    if (along < -0.5 or along > long) return null;
    if (@abs(along - b.grip) < 0.6 and @abs(across) > 0.6 and @abs(across) < b.guard + 0.5) {
        return b.guard_tones[@intFromBool(across > 0)];
    }
    if (along < b.grip + 0.5) {
        if (@abs(across) > 0.55) return null;
        return if (along < b.grip - 0.5) b.grip_tone else b.hub;
    }
    const row = @round(@abs(across));
    if (@abs(across) < 0.55) return .snow;
    const rows = if (across > 0) b.far else b.near;
    const index: usize = @intFromFloat(@max(1, row) - 1);
    if (index >= rows.len or along > long - rows[index].stop) return null;
    return rows[index].tone;
}

/// the blade; `bitten` frames after a tooth its core swells and settles
pub fn draw(c: Canvas, reel: *const HitReel, step: HitReel.Step, bitten: ?usize) !void {
    const level = form_saber.levels[reel.level];
    const b = beams[reel.level];
    const layer = try kit.fresh(reel.cast);
    const hand = [2]f64{ @round(step.hand[0]), @round(step.hand[1]) };
    const unit = kit.polar(.{ 0, 0 }, step.angle, 1);
    const flip: f64 = if (unit[0] - unit[1] < 0) -1 else 1;
    const long = @round((reel.reach() - 1.5) * step.seen * 2) / 2;
    for (0..layer.h) |y| for (0..layer.w) |x| {
        const dx = float(x) - hand[0];
        const dy = float(y) - hand[1];
        const across = (dy * unit[0] - dx * unit[1]) * flip;
        const tone = tone_at(b, long, dx * unit[0] + dy * unit[1], across) orelse continue;
        layer.put(float(x), float(y), tone);
    };
    ring(layer, null, level.outline);
    if (level.glow) |glow| ring(layer, level.outline, glow);
    lay_above(c, layer);
    if (step.load) |load| glint(c, reel, step, load);
    const age = bitten orelse return;
    if (age > 0) return;
    const from = kit.polar(step.hand, step.angle, 4);
    const to = kit.polar(step.hand, step.angle, reel.reach() - 2);
    kit.bar(c, from, to, 1.6 + float(reel.level) * 0.7, 1, &.{.snow});
}

/// a layer laid down, but nothing under the grass line
pub fn lay_above(c: Canvas, layer: Canvas) void {
    for (layer.px, 0..) |index, i| {
        const y = float(i / layer.w);
        if (index != 0 and y <= floor) c.put_raw(float(i % layer.w), y, index);
    }
}

/// one px of `tone` round all that is drawn, or round one tone of it
pub fn ring(layer: Canvas, of: ?kit.Color, tone: kit.Color) void {
    const mark = 255;
    for (0..layer.h) |y| for (0..layer.w) |x| {
        if (layer.px[y * layer.w + x] != 0) continue;
        for ([4][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |side| {
            const index = layer.index_at(float(x) + side[0], float(y) + side[1]) orelse continue;
            if (index == 0 or index == mark) continue;
            if (of) |only| if (index != @backingInt(only)) continue;
            layer.px[y * layer.w + x] = mark;
        }
    };
    for (layer.px) |*index| if (index.* == mark) {
        index.* = @backingInt(tone);
    };
}

/// while he draws the last bite a light runs from the guard to the tip
pub fn glint(c: Canvas, reel: *const HitReel, step: HitReel.Step, load: f64) void {
    const at = kit.polar(step.hand, step.angle, 5 + (reel.reach() - 5) * load);
    const long = 1 + 2 * load + 0.5 * float(reel.level);
    const tone = form_saber.levels[reel.level].bands[1];
    c.disc(at[0], at[1], 1.6 + load, tone, 1);
    for ([4][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |way| {
        c.line(at[0], at[1], at[0] + way[0] * long, at[1] + way[1] * long, &.{.snow});
    }
}
