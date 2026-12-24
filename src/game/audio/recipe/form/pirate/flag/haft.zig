//! the flag's pole: each blow lands on another part of it; his run with it on his hip

const signal = @import("engine:audio/made/signal.zig");
const Take = @import("Take.zig");
const body = @import("body.zig");

const Gpa = Take.Gpa;
const Samples = Take.Samples;

pub const Blow = enum {
    across,
    over,
    round,
    point,

    /// ticks its swing is heard before it lands
    fn lead(blow: Blow) f32 {
        return switch (blow) {
            .across => 9,
            .over => 8,
            .round => 15,
            .point => 6,
        };
    }

    fn seconds(blow: Blow) f32 {
        return switch (blow) {
            .across => 0.15,
            .over => 0.13,
            .round => 0.24,
            .point => 0.09,
        };
    }
};

/// the pole alone, heard on every blow: it bends, and what hangs on it jumps after the landing
pub fn swung(comptime blow: Blow) Take.Voice {
    return &struct {
        fn make(gpa: Gpa, level: usize, take: usize) Take.Error!Samples {
            const whole = (try struck(gpa, blow, level, take))[0];
            const early = Take.ticks(blow.lead()) - blow.seconds();
            return Take.starting(gpa, whole, -early);
        }
    }.make;
}

/// what a foe adds to it, from the contact on
pub fn landed(comptime blow: Blow) Take.Voice {
    return &struct {
        fn make(gpa: Gpa, level: usize, take: usize) Take.Error!Samples {
            const on_foe = (try struck(gpa, blow, level, take))[1];
            return on_foe[signal.samples_in(blow.seconds())..];
        }
    }.make;
}

fn struck(gpa: Gpa, blow: Blow, level: usize, take: usize) ![2]Samples {
    // the draws of the page: a blow's place in the row
    const place: usize = if (blow == .point) level + 1 else @min(@backingInt(blow), 2);
    var rng = Take.draw(111, place + take * 4, @as(usize, @backingInt(blow)) + 1, level + 1);
    const at = blow.seconds();
    const pole: Take = try .init(gpa, at + 0.6, &rng);
    const foe: Take = try .init(gpa, at + 0.6, &rng);
    switch (level) {
        0 => cane(pole, foe, at, blow),
        1 => banded(pole, foe, at, blow),
        else => mast(pole, foe, at, blow),
    }
    pole.done_apart(foe, 1.4);
    return .{ pole.out, foe.out };
}

const Bend = struct { from: f32, to: f32, seconds: f32, first: f32, uneven: f32, loud: f32 };

fn bends(pole: Take, level: usize, at: f32, how: Bend) void {
    pole.creak(0, how.seconds, how.loud, .{
        .speed = &.{ .{ 0, how.from }, .{ at, how.to } },
        .loud = &.{ .{ 0, how.first }, .{ at, 1 } },
        .modes = body.pole[level],
        .uneven = how.uneven,
    });
}

fn cane(pole: Take, foe: Take, at: f32, blow: Blow) void {
    bends(pole, 0, at, .{
        .from = 22,
        .to = 48,
        .seconds = at - 0.035,
        .first = 0.1,
        .uneven = 0.6,
        .loud = 0.08,
    });
    if (blow == .point) return thrust(foe, at, 350, 0.1, 1.1);
    lands(foe, at, blow, body.pole[0], 0.9, 1);
    foe.speck(at, 2300, 0.01, 0.6);
    foe.ring(at, 0.5, 0.5, body.shell, 1);
    // it springs off and lies down again, softly, on another place
    foe.speck(at + 0.062, 760, 0.03, 0.4);
}

fn banded(pole: Take, foe: Take, at: f32, blow: Blow) void {
    bends(pole, 1, at, .{
        .from = 18,
        .to = 36,
        .seconds = at - 0.04,
        .first = 0.1,
        .uneven = 0.6,
        .loud = 0.09,
    });
    if (blow == .point) thrust(foe, at, 190, 0.16, 1.2) else {
        lands(foe, at, blow, body.pole[1], 1.2, 1);
        foe.ring(at, 0.6, 0.5, body.shell, 1);
    }
    // its two rings jump, a thrust throws them forward against the spear head
    const wide: f32 = if (blow == .over) 1.6 else 1;
    const thrown: f32 = if (blow == .point) 2.4 else 1;
    pole.ring(at + 0.05 * wide, 0.3, 0.34 * thrown, body.sabre, 0.8);
    pole.ring(at + 0.092 * wide, 0.3, 0.24 * thrown, body.sabre, 0.93);
}

fn mast(pole: Take, foe: Take, at: f32, blow: Blow) void {
    bends(pole, 2, at, .{
        .from = 14,
        .to = 30,
        .seconds = at - 0.05,
        .first = 0.15,
        .uneven = 0.5,
        .loud = 0.14,
    });
    if (blow == .point) {
        thrust(foe, at, 118, 0.16, 1.5);
        foe.ring(at, 2.2, 1.4, &.{ .{ 196, 0.05, 1 }, .{ 330, 0.035, 0.8 } }, 1);
        // it bows under his weight and comes back
        foe.scrape(at + 0.06, 0.2, 2.2, .{
            .loud = &.{ .{ 0, 0.2 }, .{ 0.07, 1 }, .{ 0.2, 0 } },
            .modes = &.{ .{ 230, 0.03, 1 }, .{ 540, 0.02, 1 }, .{ 1240, 0.01, 0.6 } },
            .bites = &.{ .{ 0, 60 }, .{ 0.2, 22 } },
            .grit = 1500,
            .dry = 0.1,
        });
    } else {
        lands(foe, at, blow, body.pole[2], 1.8, 1.2);
        foe.ring(at, 0.5, 0.6, body.shell, 1);
        foe.crunch(at, 0.03, 4, 0.5, body.shell);
    }
    if (blow == .round) pole.speck(at - 0.07, 420, 0.04, 0.5);
    // the rope runs along it and slaps back, twice on the wide ones
    pole.air(at + 0.09, 0.03, 0.8, .{
        .loud = &.{ .{ 0, 1 }, .{ 0.03, 0 } },
        .hz = &.{.{ 0, 1300 }},
    });
    pole.speck(at + 0.09, 520, 0.03, 0.6);
    if (blow != .point) pole.speck(at + 0.17, 390, 0.035, 0.4);
}

// the shaft lands: near its tip short and dry, at a third it booms, far down it is choked
fn lands(foe: Take, at: f32, blow: Blow, wood: Take.Modes, ms: f32, gain: f32) void {
    // each mode's pitch, how long it rings, its loudness
    const parts: [3][3]f32 = switch (blow) {
        .across => .{ .{ 1, 0.5, 0.8 }, .{ 1, 0.8, 1 }, .{ 1, 1, 0.8 } },
        .over => .{ .{ 0.71, 0.55, 1 }, .{ 0.83, 0.6, 0.7 }, .{ 0.9, 0.7, 0.4 } },
        .round, .point => .{ .{ 1.37, 0.4, 0.5 }, .{ 1.18, 0.8, 1.2 }, .{ 1.24, 1, 1.1 } },
    };
    for (wood, parts) |mode, part| {
        const own = .{ mode[0] * part[0], mode[1] * part[1], mode[2] * part[2] };
        foe.ring(at, ms, gain, &.{own}, 1);
    }
    // its bark: what is hit and what hits are never one clean thing
    foe.speck(at, wood[1][0] * foe.between(1.3, 1.9), 0.02, gain * 0.55);
    foe.earth(at, wood[0][0] * 0.55, 0.06 + 0.02 * ms, gain * 0.42);
}

// straight in with the end of it: a thick dull stop, then what it stands in gives
fn thrust(foe: Take, at: f32, low: f32, long: f32, gain: f32) void {
    foe.blast(at, 260 / low, 0.4, gain * 0.35);
    foe.earth(at, low * 0.8, long * 0.7, gain * 0.35);
    foe.ring(at, 0.8, gain * 1.6, &.{
        .{ low * 2.15, 0.026, 1.2 },
        .{ low * 3.7, 0.02, 1.1 },
        .{ low * 7.3, 0.012, 0.9 },
    }, 1);
    // the shaft shudders in his hands
    foe.ring(at + 0.034, 1.6, gain * 0.7, &.{.{ low * 1.32, 0.03, 1 }}, 1);
    foe.ring(at + 0.061, 1.6, gain * 0.4, &.{.{ low * 1.55, 0.03, 1 }}, 1);
    foe.crunch(at + 0.012, long * 0.6, 5, gain * 0.45, body.shell);
}

fn boot(out: Take, at: f32, level: usize, gain: f32) void {
    const deep = [_]f32{ 150, 122, 96 };
    const heavy = Take.real(level + 1);
    out.earth(at, deep[level], 0.09 + 0.03 * heavy, gain);
    out.speck(at, 420, 0.03, gain * 0.9);
    out.turf(at + 0.025, 0.05 + 0.02 * heavy, gain * 0.55, 60);
    if (level == 2) out.clods(at + 0.05, 0.12, 60, gain * 0.5);
}

/// he lowers it and runs
pub fn run(gpa: Gpa, level: usize) Take.Error!Take.Hold {
    const wood = body.pole[level];
    var head_rng = Take.draw(211, 0, 1, level + 1);
    const head: Take = try .init(gpa, 0.24, &head_rng);
    head.ring(0.02, 1.4, 0.6, wood, 1);
    boot(head, 0.13, level, 1);

    const long = 1.24;
    var rng = Take.draw(212, 0, 1, level + 1);
    const out: Take = try .init(gpa, long + 0.35, &rng);
    // six quick steps, five heavier, four wide ones a round
    const steps = 6 - level;
    const gap = long / Take.real(steps);
    for (0..steps) |nth| {
        const at = gap * Take.real(nth) + out.between(0, 0.02);
        boot(out, at, level, if (nth % 2 == 0) 1 else 0.8);
        // it swings on his hip and hits buckle, coat and leg: never the same place of it
        const loud = out.between(0.2, 0.45);
        const place = out.between(0.72, 1.3);
        out.ring(at + gap * 0.42, 1, loud * 0.7, &.{
            .{ wood[0][0] * place, 0.022, 1 },
            .{ wood[1][0] * place, 0.02, 0.9 },
        }, 1);
        out.speck(at + gap * 0.42, 900 * place, 0.016, loud);
        if (level == 1) {
            out.snap(at + gap * 0.6, 0.6, 0.3);
            out.ring(at + gap * 0.5, 0.3, 0.16, body.sabre, out.between(0.8, 1));
        }
        if (level == 2) out.creak(at + gap * 0.3, gap * 0.5, 0.4, .{
            .speed = &.{ .{ 0, 16 }, .{ gap * 0.5, 30 } },
            .loud = &.{ .{ 0, 0.2 }, .{ gap * 0.3, 1 }, .{ gap * 0.5, 0 } },
            .modes = wood,
        });
    }
    return .of(head, out, long, 0.85);
}

/// his whole weight behind it: it bends, the shell gives, he goes on; the first foe is run through
/// at the tip, the second lies farther down the shaft
pub fn ram(gpa: Gpa, level: usize, take: usize) Take.Error!Samples {
    var rng = Take.draw(213, take, 1, level + 1);
    const out: Take = try .init(gpa, 0.5, &rng);
    const wood = body.pole[level];
    const hand = wood[0][0];
    const heavy = Take.real(level + 1);
    const at_tip = take == 0;
    out.ring(0, 1.2, 1.1, &.{
        .{ hand * @as(f32, if (at_tip) 1.08 else 0.76), 0.035, 1 },
        .{ wood[1][0] * @as(f32, if (at_tip) 0.93 else 1.21), 0.04, 0.9 },
        .{ wood[2][0], 0.03, 0.7 },
    }, 1);
    out.earth(0, hand * 0.42, 0.09 + 0.03 * heavy, 1.3);
    out.speck(0, hand * @as(f32, if (at_tip) 5.2 else 3.1), 0.022, 0.9);
    out.crunch(0.004, 0.02 + 0.03 * heavy, 5 + 3 * level, 0.8, body.shell);
    out.scrape(0.05, 0.13, 0.9, .{
        .loud = &.{ .{ 0, 1 }, .{ 0.13, 0.1 } },
        .modes = &.{ .{ hand * 1.7, 0.012, 1 }, .{ hand * 4.3, 0.008, 0.8 } },
        .bites = &.{ .{ 0, 70 }, .{ 0.13, 25 } },
        .grit = 1800,
    });
    if (level > 0) out.ring(0.09, 0.3, 0.3, body.sabre, 0.8);
    if (level == 2) out.clods(0.08, 0.35, 80, 0.7);
    out.drive(1.5);
    return out.done();
}

/// both heels in, he stands
pub fn stop(gpa: Gpa, level: usize, take: usize) Take.Error!Samples {
    var rng = Take.draw(214, take, 1, level + 1);
    const out: Take = try .init(gpa, 0.5, &rng);
    const heavy = Take.real(level + 1);
    out.earth(0, 120, 0.16, 1);
    out.turf(0, 0.12 + 0.07 * heavy, 1, 90);
    out.clods(0.1, 0.1 * heavy, 60, 0.6);
    out.ring(0.09 + 0.05 * heavy, 1.6, 0.8, body.pole[level], 1);
    return out.done();
}
