//! the loose rope at every second pole of the humming line: how it swings, when it strikes the pole

const std = @import("std");
const quick = @import("engine:quick.zig");
const wind = @import("engine:shader/wind.zig");
const things_mast = @import("mast.zig");

/// from the pole's foot to where it hangs from the right arm's end
const arm = [2]f32{ 7.4, -55 };
/// px its end swings from hanging still to the wood
const to_wood = 4.0;
// turns of its own slow swing a tick, and of a slower one that makes no two alike
const swings = [2]f32{ 0.066, 0.0407 };
// px the wind holds it aside, and it swings beside that, in still air and for each blow
const held = 2.0;
const least = 0.6;
const wider = 9.5;
// what of a swing past the wood comes back off it
const bounces = 1.3;

pub fn hangs(span: things_mast.Span) bool {
    return span.pole and !span.turned;
}

pub fn root(span: things_mast.Span) [2]f32 {
    const foot: [2]f32 = .{ @floatFromInt(span.foot[0]), @floatFromInt(span.foot[1]) };
    return .{ foot[0] + arm[0], foot[1] + arm[1] };
}

pub fn long(index: usize) usize {
    // it ends over the sign on the pole
    return 14 - index % 2;
}

// px its end would be toward the pole if there were none
fn free(index: usize, tick: u32, blow: f32) f32 {
    const time: f32 = @floatFromInt(tick);
    const phase: f32 = @floatFromInt(index % 7);
    const swing = 0.65 * quick.sin(time * swings[0] + phase) +
        0.35 * quick.sin(time * swings[1] + 2 * phase);
    return held * blow + (least + wider * blow) * swing;
}

// the wind goes on in steps, a rope does not
fn blow_at(span: things_mast.Span, tick: u32, strength: f32) f32 {
    const x: f32 = @floatFromInt(span.foot[0]);
    const y: f32 = @floatFromInt(span.foot[1]);
    const now = wind.blow(tick, x, y, strength);
    const before = wind.blow(tick -| wind.wind_ticks, x, y, strength);
    const share = @as(f32, @floatFromInt(tick % wind.wind_ticks)) / wind.wind_ticks;
    return -(before + (now - before) * share);
}

/// px its end is toward the pole: it swings in, strikes, comes back off the wood
pub fn swung(index: usize, span: things_mast.Span, tick: u32, strength: f32) f32 {
    return off_wood(free(index, tick, blow_at(span, tick, strength)));
}

fn off_wood(way: f32) f32 {
    return if (way > to_wood) to_wood - bounces * (way - to_wood) else way;
}

/// 0 to 1: how hard it strikes the pole in this tick, null: it does not
pub fn strikes(index: usize, span: things_mast.Span, tick: u32, strength: f32) ?f32 {
    const now = free(index, tick, blow_at(span, tick, strength));
    const before = free(index, tick -| 1, blow_at(span, tick -| 1, strength));
    return struck(before, now);
}

// it comes in hard and, thrown back, a second time softer
fn struck(before: f32, now: f32) ?f32 {
    if ((before > to_wood) == (now > to_wood)) return null;
    const pace = std.math.clamp(@abs(now - before) / 0.2, 0.55, 1);
    return if (now > before) pace else pace * 0.6;
}

test "in still air it hangs quiet, in wind it strikes now and then, its end on the wood" {
    var counts: [3]u32 = @splat(0);
    for ([_]f32{ 0.1, 0.4, 0.8 }, &counts) |blow, *count| for (1..3600) |i| {
        const tick: u32 = @intCast(i);
        const before = free(1, tick - 1, blow);
        const now = free(1, tick, blow);
        try std.testing.expect(off_wood(now) <= to_wood);
        const hard = struck(before, now) orelse continue;
        count.* += 1;
        try std.testing.expect(hard > 0 and hard <= 1);
        try std.testing.expect(off_wood(now) > to_wood - 0.8);
    };
    try std.testing.expectEqual(0, counts[0]);
    try std.testing.expect(counts[1] > 0 and counts[1] < counts[2] and counts[2] < 100);
}
