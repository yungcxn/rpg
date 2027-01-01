//! the crows of the field without a voice: many wings at once, claws that find a hold

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const dice = @import("../../pirate/captain/dice.zig");
const stuff = @import("../stuff.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;

pub const makers = [_]Maker{
    .{ .name = "field.flock", .make = flock },
    .{ .name = "field.talons", .make = talons },
};

/// wings of many birds, no two in time
/// numbers: seconds, birds, loudest second as a share, size, how near they are at the end 0 to 1
fn flock(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.6);
    const birds = stuff.whole(ask.number(1, 12));
    const top = ask.number(2, 0.7);
    const size = ask.number(3, 1);
    const near = ask.number(4, 0.7);
    var rng = stuff.for_his_change(ask);
    const out = try signal.silence(ask.gpa, long);
    for (0..birds) |_| {
        const gap = dice.between(&rng, 0.085, 0.15);
        const pitch = dice.between(&rng, 0.75, 1.35) / size;
        const loud = dice.between(&rng, 0.3, 1);
        var at = dice.between(&rng, 0, gap) + long * 0.35 * signal.chance(&rng);
        while (at < long) : (at += gap * dice.between(&rng, 0.9, 1.12)) {
            const share = at / long;
            const swell = if (share < top)
                stuff.along(0.15, 1, share / top)
            else
                stuff.along(1, 1 - near, (share - top) / (1 - top));
            var air: signal.Filter = .{};
            var quill: signal.Filter = .{};
            for (out[@min(signal.samples_in(at), out.len)..], 0..) |*sample, i| {
                const beat = signal.seconds_at(i) / (gap * 0.55);
                if (beat >= 1) break;
                const push = @sin(std.math.pi * std.math.pow(f32, beat, 0.6));
                const noise = signal.white(&rng) * push * push * loud * swell;
                sample.* += air.next(noise, (300 + 380 * push) * pitch, 0.8).band * 1.8 +
                    quill.next(noise, 2300 * pitch, 1.2).band * 0.4;
            }
        }
    }
    return dice.finished(out, 0.01, 0.06);
}

/// claws find a hold, on old wood or on cloth. numbers: claws, seconds, hz, cloth 0 to 1
fn talons(ask: Ask) Error!Samples {
    const count = stuff.whole(ask.number(0, 4));
    const long = ask.number(1, 0.09);
    const hz = ask.number(2, 900);
    const cloth = ask.number(3, 0.5);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long + 0.14);
    const wood = [_]stuff.Partial{
        .{ .hz = 0.5, .gain = 1, .ring = 0.05 },
        .{ .hz = 1, .gain = 1, .ring = 0.03 },
        .{ .hz = 2.2, .gain = 0.9, .ring = 0.018 },
        .{ .hz = 3.7, .gain = 0.7, .ring = 0.01 },
    };
    for (0..count) |k| {
        const nth = @as(f32, @floatFromInt(k)) + 0.6 * signal.chance(&rng);
        const at = long * nth / @as(f32, @floatFromInt(count));
        const loud = dice.between(&rng, 0.5, 1);
        stuff.strike(out, &rng, at, .{
            .hz = hz * dice.between(&rng, 0.85, 1.2),
            .modes = &wood,
            .gain = loud * (1.1 - cloth * 0.7),
            .dull = 0.0008,
        });
        stuff.grain(out, &rng, at + 0.004, 1700, 0.9, 0.03, loud * cloth * 2);
    }
    return dice.finished(out, 0.0004, 0.03);
}
