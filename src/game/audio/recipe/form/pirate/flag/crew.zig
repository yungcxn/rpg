//! the dead he calls: each comes up behind his iron, strikes with it, goes to rags in the wind

const Take = @import("Take.zig");
const body = @import("body.zig");

const Gpa = Take.Gpa;
const Samples = Take.Samples;

pub const Man = enum { sabre, pike, axe };

/// his weapon comes first and tells who comes: 1 rust, 2 warm iron, 3 frost breaks round it
pub fn rises(comptime man: Man) Take.Voice {
    return &struct {
        fn make(gpa: Gpa, level: usize, take: usize) Take.Error!Samples {
            return risen(gpa, man, level, take);
        }
    }.make;
}

fn risen(gpa: Gpa, man: Man, level: usize, take: usize) !Samples {
    const nth: usize = @backingInt(man);
    var rng = Take.draw(631, nth + take * 4, nth + 1, level + 1);
    const out: Take = try .init(gpa, 0.72 + 0.12 * Take.real(nth), &rng);
    switch (man) {
        .sabre => drawn_from_gravel(out),
        .pike => punches_through(out),
        .axe => chops_its_way_out(out),
    }
    if (level == 1) out.embers(0.05, 0.35, .{ 45, 45 }, 0.3, 0.5);
    if (level == 2) out.crunch(0.004, 0.1, 5, 0.6, body.frost);
    out.drive(1.4);
    return out.done();
}

fn gravel(out: Take, at: f32, gain: f32) void {
    out.crumbs(at, 0.05, gain, .{
        .rate = &.{.{ 0, 300 }},
        .loud = &.{ .{ 0, 1 }, .{ 0.05, 0.2 } },
        .hz = .{ 700, 2800 },
        .ring = 0.014,
        .law = 2,
    });
}

fn drawn_from_gravel(out: Take) void {
    out.ring(0, 0.3, 1.3, body.sabre, 1);
    gravel(out, 0, 1.4);
    out.scrape(0.01, 0.2, 1.9, .{
        .loud = &.{ .{ 0, 0.5 }, .{ 0.15, 1 }, .{ 0.19, 0.8 }, .{ 0.2, 0 } },
        .modes = body.sabre,
        .bites = &.{ .{ 0, 70 }, .{ 0.2, 240 } },
        .grit = 5200,
    });
    // the blade is free, his fist chokes it
    out.ring(0.21, 0.25, 0.9, body.sabre, 1);
    out.clods(0.22, 0.2, 60, 0.6);
}

fn punches_through(out: Take) void {
    for ([_]f32{ 0, 0.14, 0.27 }, [_]f32{ 1.2, 0.7, 1 }) |at, loud| {
        out.ring(at, 1.4, loud, body.pike, out.between(0.9, 1.05));
        gravel(out, at, loud);
        out.turf(at, 0.07, loud * 0.7, 70);
    }
    out.scrape(0.29, 0.14, 1, .{
        .loud = &.{ .{ 0, 1 }, .{ 0.14, 0 } },
        .modes = body.pike,
        .bites = &.{.{ 0, 90 }},
        .grit = 2400,
    });
    out.clods(0.3, 0.25, 70, 0.7);
}

fn chops_its_way_out(out: Take) void {
    for ([_]f32{ 0, 0.19 }, [_]f32{ 1.7, 1.1 }) |at, loud| {
        out.ring(at, 0.6, loud * 1.4, body.axe, 1.12);
        out.earth(at, 98, 0.26, loud * 0.8);
        out.turf(at, 0.12, loud * 0.8, 50);
    }
    out.scrape(0.25, 0.24, 1.1, .{
        .loud = &.{ .{ 0, 0.3 }, .{ 0.2, 1 }, .{ 0.24, 0 } },
        .modes = body.axe,
        .bites = &.{ .{ 0, 40 }, .{ 0.24, 90 } },
        .grit = 2200,
    });
    out.clods(0.25, 0.5, 110, 0.9);
}

// a blow is played on its contact: what it was drawn with before that is cut off, but for this
const early = 0.001;

/// it slides, bites, is pulled free: 1 one chip, 2 two, the shell spits, 3 a plate breaks off
pub fn cut(gpa: Gpa, level: usize, take: usize) Take.Error!Samples {
    var rng = Take.draw(701, take, 1, level + 1);
    const out: Take = try .init(gpa, 0.36, &rng);
    const at = 0.035;
    const size = ([_]f32{ 1.12, 1, 0.8 })[level];
    out.gust(0, 0.2, .{
        .top = 0.028,
        .seconds = 0.04,
        .hz = .{ 900, 2000, 1500 },
        .q = 0.9,
        .torn = 0.4,
    });
    out.ring(at, 0.3, 1, body.sabre, size);
    out.crunch(at, 0.02 * Take.real(level + 1), 2 + level, 1, body.shell);
    out.ring(at, 1.4, 0.8, body.belly[level], 1.15);
    // drawn back over the edge of the wound
    out.scrape(at + 0.05, 0.08, 1.1, .{
        .loud = &.{ .{ 0, 1 }, .{ 0.08, 0.2 } },
        .modes = body.sabre,
        .bites = &.{.{ 0, 160 }},
        .grit = 4200,
    });
    if (level > 0) out.crumbs(at + 0.03, 0.16, 0.5, .{
        .rate = &.{ .{ 0, 120 }, .{ 0.16, 30 } },
        .loud = &.{ .{ 0, 1 }, .{ 0.16, 0.2 } },
        .hz = if (level == 1) .{ 2200, 4300 } else .{ 700, 2000 },
        .ring = 0.008,
    });
    if (level == 2) out.ring(at + 0.1, 0.6, 0.6, body.shell, 0.7);
    out.drive(1.4);
    return Take.starting(gpa, out.done(), at - early);
}

/// a shaft's push and a point that goes in
pub fn thrust(gpa: Gpa, level: usize, take: usize) Take.Error!Samples {
    var rng = Take.draw(702, take, 1, level + 1);
    const out: Take = try .init(gpa, 0.34, &rng);
    const at = 0.02;
    out.ring(at, 1.2, 1.2, body.pike, 1);
    out.ring(at, 0.25, 0.6, body.sabre, 1.25);
    out.crunch(at + 0.002, 0.03, 3, 0.8, body.shell);
    out.ring(at + 0.07, 1.6, 0.5, body.pike, 0.85);
    out.drive(1.4);
    return Take.starting(gpa, out.done(), at - early);
}

/// a whisper: half a cut, and the way of a whole one through the air
pub fn feint(gpa: Gpa, level: usize, take: usize) Take.Error!Samples {
    var rng = Take.draw(703, take, 1, level + 1);
    const out: Take = try .init(gpa, 0.16, &rng);
    out.gust(0, 1, .{
        .top = 0.05,
        .seconds = 0.12,
        .hz = .{ 900, 2300, 1500 },
        .q = 1.2,
        .torn = 0.3,
    });
    return out.done();
}

/// struck down: ribs, then his iron falls
pub fn broken(gpa: Gpa, level: usize, take: usize) Take.Error!Samples {
    var rng = Take.draw(704, take, 1, level + 1);
    const out: Take = try .init(gpa, 0.75, &rng);
    out.crunch(0, 0.07, 9, 1.3, body.bone);
    out.ring(0, 1, 1, body.skull[1], 1);
    out.earth(0, 130, 0.14, 0.6);
    out.heap(0.2, 0.26, 9, 0.6, body.bone);
    out.ring(0.42, 0.4, 0.6, body.sabre, 0.85);
    out.ring(0.475, 0.4, 0.3, body.sabre, 0.95);
    return out.done();
}

/// ticks before the axe lands that its sound begins
const axe_lead = 6;
const falls = 0.09;

// the whole head rings, low and cracked, and buzzes at the crack while it is loud
fn axe_blow(out: Take, size: f32) void {
    out.gust(0, 0.16, .{
        .top = falls - 0.02,
        .seconds = falls,
        .hz = .{ 260, 900, 600 },
        .q = 1,
        .torn = 0.4,
    });
    out.ring(falls, 0.45, 2.4, body.axe_head, size);
    out.crunch(falls, 0.03, 6, 1.8, body.shell);
    out.blast(falls, 2.4, 0.6, 1);
    out.scrape(falls + 0.004, 0.16, 1.2, .{
        .loud = &.{ .{ 0, 1 }, .{ 0.16, 0 } },
        .modes = &.{ .{ 702 * size, 0.04, 1 }, .{ 1164 * size, 0.03, 1 } },
        .bites = &.{.{ 0, 200 }},
        .grit = 3000,
    });
}

fn wrench(out: Take, at: f32, gain: f32) void {
    out.crunch(at, 0.06, 5, gain, body.shell);
    out.ring(at + 0.02, 1.6, gain, body.pike, 0.8);
    out.earth(at + 0.05, 130, 0.14, gain * 0.7);
}

/// black iron rings until he wrenches it out and the ring is choked: soon, or it is a bell
pub fn axe(gpa: Gpa, level: usize, take: usize) Take.Error!Samples {
    var rng = Take.draw(831, take, 1, level + 1);
    const out: Take = try .init(gpa, 0.95, &rng);
    const stuck = comptime Take.ticks(16);
    axe_blow(out, 1);
    out.choke(falls + stuck);
    wrench(out, falls + stuck, 0.6);
    out.drive(1.5);
    return Take.starting(gpa, out.done(), falls - Take.ticks(axe_lead));
}

/// into the big horned one: deeper, against the horn, torn out in two pulls; the foe takes a knee
pub fn axe_big(gpa: Gpa, level: usize, take: usize) Take.Error!Samples {
    var rng = Take.draw(832, take, 1, level + 1);
    const out: Take = try .init(gpa, 0.85, &rng);
    axe_blow(out, 0.8);
    out.ring(falls + 0.03, 0.8, 0.8, body.axe_head, 1.27);
    wrench(out, falls + 0.125, 0.5);
    // it is out, and his hand is on it
    out.choke(falls + 0.2);
    wrench(out, falls + 0.2, 0.9);
    out.ring(falls + 0.2, 2.4, 0.8, body.belly[2], 1);
    out.earth(falls + 0.335, 92, 0.24, 1);
    out.turf(falls + 0.335, 0.14, 0.5, 50);
    out.drive(1.5);
    return Take.starting(gpa, out.done(), falls - Take.ticks(axe_lead));
}

/// the light sinks in his skull, almost nothing
pub fn fades(gpa: Gpa, level: usize, take: usize) Take.Error!Samples {
    var rng = Take.draw(901, take, 1, level + 1);
    const out: Take = try .init(gpa, 0.3, &rng);
    out.gust(0, 1, .{
        .top = 0.03,
        .seconds = 0.26,
        .hz = .{ 900, 700, 300 },
        .q = 0.9,
        .torn = 0.6,
    });
    return out.done();
}

/// his coat gives without force, rags flap off, each smaller, the last lands in the flag: 1 dry
/// linen, 2 a scorched hem, ticking, 3 wet and heavy
pub fn rags(gpa: Gpa, level: usize, take: usize) Take.Error!Samples {
    var rng = Take.draw(902, take, 1, level + 1);
    const out: Take = try .init(gpa, 0.8, &rng);
    const heavy = ([_]f32{ 0.45, 0.8, 1.4 })[level];
    out.snap(0, heavy * 1.2, 1);
    out.rip(0.01, 0.16, 1.1, .{
        .threads = &.{ .{ 0, 200 }, .{ 0.16, 60 } },
        .loud = &.{ .{ 0, 1 }, .{ 0.16, 0.3 } },
        .hz = &.{ .{ 0, 1800 - 500 * Take.real(level) }, .{ 0.16, 1000 } },
        .thread = 1.5,
    });
    const count = 7 - 2 * level;
    var at: f32 = 0.13;
    for (0..count) |nth| {
        const far = Take.real(nth) / Take.real(count);
        out.snap(at, heavy * out.between(0.5, 0.9), 0.62 * (1 - 0.7 * far));
        at += 0.4 / Take.real(count) * out.between(0.7, 1.3);
    }
    if (level == 1) out.embers(0.05, 0.45, .{ 60, 15 }, 0.2, 0.6);
    if (level == 2) out.drops(0.05, 0.4, 45, 0.6);
    out.snap(0.6, heavy * 1.1, 0.5);
    return out.done();
}
