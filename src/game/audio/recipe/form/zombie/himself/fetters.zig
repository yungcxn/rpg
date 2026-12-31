//! his chains over the ground: rings of bent wire that earth and rust stop

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const dice = @import("../../pirate/captain/dice.zig");
const stuff = @import("../stuff.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;

pub const makers = [_]Maker{.{ .name = "dead.links", .make = links }};

/// a chain pulled along: its links meet in rows as the pull runs through them
/// numbers: seconds, links that sound, hz of one, seconds it rings, how much mud is on it
fn links(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.4);
    const count = stuff.whole(ask.number(1, 9));
    const hz = ask.number(2, 1500);
    const ring = ask.number(3, 0.045);
    const mud = ask.number(4, 0.2);
    var rng = stuff.by_take(ask);
    const out = try signal.silence(ask.gpa, long + ring + 0.03);
    const push = try signal.silence(ask.gpa, ring * 1.3 + 0.004);
    const ratios = [_]f32{ 1, 2.83, 5.42 };
    const gains = [_]f32{ 1, 0.8, 0.45 };
    var at: f32 = 0;
    for (0..count) |k| {
        const share = @as(f32, @floatFromInt(k)) / @as(f32, @floatFromInt(count));
        // the next row of them
        if (signal.chance(&rng) < 0.3) at = long * share * dice.between(&rng, 0.9, 1.15);
        const own = hz * dice.between(&rng, 0.72, 1.36);
        const loud = dice.between(&rng, 0.25, 1) * (1 - 0.35 * share);
        const start = signal.samples_in(at);
        if (start >= out.len) break;
        // it lies between two others: it strikes one, then the other
        for ([_]f32{ 1, 1 - 0.4 }, 0..) |hits, nth| {
            const late = start + nth * signal.samples_in(dice.between(&rng, 0.004, 0.015));
            @memset(push, 0);
            stuff.shove(push, &rng, 0, loud * hits, 0.0006 + 0.001 * mud);
            for (ratios, gains) |ratio, gain| {
                var mode: signal.Mode = .{};
                const own_ring = ring * (1 - 0.6 * mud) / @sqrt(ratio);
                const own_gain = gain * (1 - 0.6 * mud * @min(1, ratio - 1));
                const own_hz = own * ratio * dice.between(&rng, 0.98, 1.02);
                const heard_to = 11000;
                if (own_hz > heard_to or late >= out.len) continue;
                const until = @min(late + push.len, out.len);
                for (out[late..until], push[0 .. until - late]) |*sample, force| {
                    sample.* += mode.next(force, own_hz, own_ring) * own_gain;
                }
            }
        }
        stuff.grain(out, &rng, at, 420, 0.8, 0.02, 0.5 * mud * loud);
        at += dice.between(&rng, 0.008, 0.034);
    }
    return dice.finished(out, 0.0003, 0.03);
}

test "a chain sounds the same each time, another take is another row of links" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const numbers = [_]f32{ 0.3, 5, 900, 0.03, 0.8 };
    var ask: Ask = .{ .gpa = arena.allocator(), .numbers = &numbers, .seed = 7 };
    const first = try links(ask);
    try t.expectEqualSlices(f32, first, try links(ask));
    ask.take = 1;
    try t.expect(!std.mem.eql(f32, first, try links(ask)));
}
