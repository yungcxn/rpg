//! the skull on the cloth: it grinds its teeth, mows the grass on its way, cracks a foe, is ash

const Take = @import("Take.zig");
const body = @import("body.zig");

const Gpa = Take.Gpa;
const Samples = Take.Samples;

/// the pole goes up over his head, the jaw knocks once
pub fn up(gpa: Gpa, level: usize, take: usize) Take.Error!Samples {
    var rng = Take.draw(321, take, 1, level + 1);
    const out: Take = try .init(gpa, 0.28, &rng);
    out.gust(0, 0.3, .{
        .top = 0.1,
        .seconds = 0.2,
        .hz = .{ 300, 700, 500 },
        .q = 0.9,
        .torn = 0.5,
    });
    out.ring(0.12, 0.9, 0.7, body.skull[level], 1);
    out.ring(0.165, 0.7, 0.4, body.skull[level], 1.12);
    return out.done();
}

// teeth over teeth: it catches, holds, slips on
fn grind(out: Take, at: f32, long: f32, size: f32, bites: f32, gain: f32) void {
    out.scrape(at, long, gain * 2, .{
        .loud = &.{ .{ 0, 0 }, .{ long * 0.2, 0.7 }, .{ long * 0.75, 1 }, .{ long, 0 } },
        .modes = &.{
            .{ 760 * size, 0.022, 1 },
            .{ 1420 * size, 0.016, 0.9 },
            .{ 2330 * size, 0.01, 0.5 },
        },
        .bites = &.{ .{ 0, bites }, .{ long, bites * 2.2 } },
        .grit = 2000,
        .dry = 0.12,
    });
}

const jaw_size = [_]f32{ 1, 0.74, 0.5 };

/// the jaw breaks open, one dry crack; then it grinds, light and quick
pub fn opens(gpa: Gpa, level: usize) Take.Error!Take.Hold {
    const jaw = body.skull[level];
    var head_rng = Take.draw(322, 0, 1, level + 1);
    const head: Take = try .init(gpa, 0.24, &head_rng);
    head.crunch(0, 0.012, 3, 1, jaw);
    head.ring(0.002, 1.5, 0.5, jaw, 0.7);
    head.turf(0.04, 0.12, 0.4, 50);

    const long = 1.2;
    var rng = Take.draw(323, 0, 1, level + 1);
    const out: Take = try .init(gpa, long + 0.3, &rng);
    grind(out, 0.05, 0.42, jaw_size[level], 34, 0.7);
    grind(out, 0.66, 0.36, jaw_size[level] * 1.08, 40, 0.9);
    return .of(head, out, long, ([_]f32{ 0.6, 0.45, 0.75 })[level]);
}

/// it bites shut, twice; then it grinds lower, now and then a tooth on a tooth
pub fn shuts(gpa: Gpa, level: usize) Take.Error!Take.Hold {
    const jaw = body.skull[level];
    var head_rng = Take.draw(324, 1, 2, level + 1);
    const head: Take = try .init(gpa, 0.3, &head_rng);
    for ([_]f32{ 0, 0.115 }, [_]f32{ 0.7, 1.1 }) |at, loud| {
        head.ring(at, 0.6, loud, jaw, 1);
        for (0..4) |nth| {
            head.ring(at + 0.005 * Take.real(nth), 0.25, loud * 0.4, body.tooth, jaw_size[level]);
        }
        head.ring(at + 0.002, 1.8, loud * 0.8, jaw, 0.68);
    }
    head.turf(0.13, 0.14, 0.5, 50);

    const long = 1.5;
    var rng = Take.draw(325, 1, 2, level + 1);
    const out: Take = try .init(gpa, long + 0.3, &rng);
    grind(out, 0, 0.5, jaw_size[level] * 0.8, 24, 1);
    grind(out, 0.62, 0.7, jaw_size[level] * 0.72, 18, 1);
    for ([_]f32{ 0.55, 1.41 }) |at| out.ring(at, 0.4, 0.7, jaw, 1);
    return .of(head, out, long, 0.5);
}

/// it comes off its hinge, a deep hollow break; then slow molars, like millstones
pub fn unhinges(gpa: Gpa, level: usize) Take.Error!Take.Hold {
    const jaw = body.skull[2];
    var head_rng = Take.draw(326, 2, 3, level + 1);
    const head: Take = try .init(gpa, 0.6, &head_rng);
    head.crunch(0, 0.03, 5, 1.3, jaw);
    head.ring(0.002, 3, 1.6, jaw, 0.58);
    head.creak(0.07, 0.12, 0.18, .{
        .speed = &.{ .{ 0, 50 }, .{ 0.12, 22 } },
        .loud = &.{.{ 0, 1 }},
        .modes = jaw,
        .uneven = 0.6,
    });
    head.ring(0.23, 1.6, 0.8, jaw, 0.74);
    head.turf(0.25, 0.25, 0.7, 50);

    const long = 1.6;
    var rng = Take.draw(327, 2, 3, level + 1);
    const out: Take = try .init(gpa, long + 0.3, &rng);
    grind(out, 0, 0.9, 0.3, 13, 1);
    grind(out, 0.8, 0.8, 0.28, 11, 0.8);
    grind(out, 0.35, 0.5, 0.62, 22, 0.4);
    out.crumbs(0, long, 0.4, .{
        .rate = &.{.{ 0, 24 }},
        .loud = &.{.{ 0, 1 }},
        .hz = .{ 800, 2400 },
        .ring = 0.01,
    });
    return .of(head, out, long, 0.5);
}

/// the mouth stays open
pub fn loose(gpa: Gpa, level: usize, take: usize) Take.Error!Samples {
    var rng = Take.draw(328, take, 1, level + 1);
    const out: Take = try .init(gpa, 0.26, &rng);
    out.ring(0, 0.6, 1, body.skull[level], 1);
    for (0..level + 2) |nth| {
        out.ring(0.03 + 0.021 * Take.real(nth), 0.25, 0.5, body.tooth, 1);
    }
    return out.done();
}

/// ticks before the skull is off that the swing begins
const swing_lead = 8;

/// pole and cloth thrown forward
pub fn swing(gpa: Gpa, level: usize, take: usize) Take.Error!Samples {
    var rng = Take.draw(431, take, 1, level + 1);
    const out: Take = try .init(gpa, 0.16, &rng);
    const low = ([_]f32{ 1, 0.7, 0.45 })[level];
    out.gust(0, 0.8, .{
        .top = 0.07,
        .seconds = 0.15,
        .hz = .{ 600 * low, 1500 * low, 1000 * low },
        .q = 0.9,
        .torn = 0.7,
    });
    return Take.starting(gpa, out.done(), 0.126 - Take.ticks(swing_lead));
}

fn breaks(out: Take, at: f32, level: usize, gain: f32) void {
    out.ring(at, 0.25, gain, body.stalk[level], out.between(0.75, 1.3));
    out.speck(at, out.between(1500, 3300), 0.012 + 0.004 * Take.real(level), gain * 0.7);
}

/// you hear only what it mows, from his feet out to the foe, faster and faster, a lane a stage: 1
/// straw, 2 reeds that split and singe, 3 stalks frozen hard, the ground pressed down behind it
pub fn mows(comptime stages: usize) Take.Voice {
    return &struct {
        fn make(gpa: Gpa, level: usize, take: usize) Take.Error!Samples {
            return mown(gpa, stages, level, take);
        }
    }.make;
}

fn mown(gpa: Gpa, stages: usize, level: usize, take: usize) !Samples {
    var rng = Take.draw(432, take, stages, level + 1);
    const out: Take = try .init(gpa, 0.8, &rng);
    // the first is torn out by the root
    out.turf(0, 0.07, 1.2, 80);
    out.earth(0, 150, 0.2, 0.9);
    breaks(out, 0, level, 1.3);
    for (0..stages) |lane| {
        var at = 0.045 + 0.02 * Take.real(lane);
        var gap: f32 = 0.056 + 0.01 * Take.real(level);
        while (at < 0.36) {
            breaks(out, at, level, 1.1 - 1.3 * at);
            at += gap * out.between(0.7, 1.3);
            gap *= 0.88;
        }
    }
    out.gust(0.04, 0.35, .{
        .top = 0.2,
        .seconds = 0.44,
        .hz = .{ 500, 900, 300 },
        .q = 0.8,
        .torn = 0.9,
    });
    if (level == 1) out.crumbs(0.1, 0.45, 0.5, .{
        .rate = &.{ .{ 0, 90 }, .{ 0.45, 20 } },
        .loud = &.{ .{ 0, 1 }, .{ 0.45, 0.2 } },
        .hz = .{ 2200, 4400 },
        .ring = 0.004,
    });
    if (level == 2) {
        out.gust(0.05, 1.2, .{
            .top = 0.16,
            .seconds = 0.5,
            .hz = .{ 100, 180, 90 },
            .q = 1,
            .torn = 0.6,
        });
        out.crumbs(0.3, 0.35, 0.7, .{
            .rate = &.{ .{ 0, 130 }, .{ 0.35, 20 } },
            .loud = &.{ .{ 0, 1 }, .{ 0.35, 0.2 } },
            .hz = .{ 1200, 3800 },
            .ring = 0.012,
        });
    }
    out.drive(1.4);
    return out.done();
}

/// no white left: three stalks, then it lies there
pub fn dark(gpa: Gpa, level: usize, take: usize) Take.Error!Samples {
    var rng = Take.draw(433, take, 1, level + 1);
    const out: Take = try .init(gpa, 0.5, &rng);
    for ([_]f32{ 0.04, 0.13, 0.25 }, [_]f32{ 0.5, 0.6, 0.3 }) |at, loud| {
        breaks(out, at, 0, loud);
    }
    out.earth(0.21, 118, 0.11, 0.9);
    out.turf(0.21, 0.09, 0.6, 40);
    return out.done();
}

/// a dog with a shell: teeth go in, then it breaks piece from piece, every eighth tick
pub fn chews(gpa: Gpa, level: usize, take: usize) Take.Error!Samples {
    const back = body.back[level];
    const heavy = Take.real(level + 1);
    var rng = Take.draw(501, take, 1, level + 1);
    const out: Take = try .init(gpa, 0.5 + 0.13 * heavy, &rng);
    out.crunch(0, 0.02 + 0.015 * heavy, 5 + 2 * level, 1.2, back);
    for (0..3 + level) |nth| out.ring(0.004 * Take.real(nth), 0.25, 0.5, body.tooth, 0.9);
    out.ring(0, 2, 1.2, body.belly[level], 1);
    for (0..4 + level) |nth| {
        const at = 0.033 * (3.3 + 4 * Take.real(nth)) + out.between(0, 0.012);
        const loud = (0.75 - 0.08 * Take.real(nth)) * out.between(0.8, 1.1);
        out.crunch(at, 0.04 + 0.012 * heavy, 4 + level, loud, back);
        out.ring(at, 2, loud * 0.8, body.belly[level], 1);
        if (level == 1) out.ring(at + 0.07, 0.4, loud * 0.4, body.shell, 1.3);
        if (level == 2) out.drops(at + 0.02, 0.08, 90, loud * 0.7);
    }
    out.drive(1.5);
    return out.done();
}

/// it goes dark, caves in, and its ash flies home
pub fn ash(gpa: Gpa, level: usize, take: usize) Take.Error!Samples {
    const size = ([_]f32{ 1.2, 0.9, 0.65 })[level];
    var rng = Take.draw(90, take, 1, level + 1);
    const out: Take = try .init(gpa, 0.68, &rng);
    out.crunch(0, 0.16, 7 + 2 * level, 0.7, body.skull[if (level == 2) 1 else 0]);
    out.crumbs(0.06, 0.2, 1, .{
        .rate = &.{ .{ 0, 260 }, .{ 0.2, 60 } },
        .loud = &.{ .{ 0, 1 }, .{ 0.2, 0.3 } },
        .hz = .{ 700 * size, 2600 * size },
        .law = 2,
    });
    out.gust(0.2, 0.4, .{
        .top = 0.2,
        .seconds = 0.46,
        .hz = .{ 700 * size, 1500 * size, 900 * size },
        .q = 0.9,
        .torn = 0.95,
    });
    return out.done();
}
