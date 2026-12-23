//! what the three heavies share: his waiting, the ram that uses the won time, what it does to a row

const bout = @import("../fist/bout.zig");
const puncher = @import("puncher.zig");
const spent = @import("spent.zig");

const Step = puncher.Step;

/// a level's stage of the ram: brass, orange, red
pub fn stage(level: usize) usize {
    return ([_]usize{ 1, 3, 5 })[level - 1];
}

/// he waits low, still walking; the light comes on stage by stage
pub fn waiting(comptime light: usize, comptime beats: usize, comptime go: f64) [beats]Step {
    var out: [beats]Step = undefined;
    for (&out, 0..) |*step, i| step.* = .{
        .stance = if (i % 2 == 0) .wait else .wait_on,
        .hold = 5,
        .go = go,
        .light = @min(light, i + 1),
        .open = 0.6,
    };
    return out;
}

/// the whole ram, loaded in peace: every stage in its order, one hit more than stages
pub fn ram(comptime light: usize) Step {
    const blow: bout.Blow = switch (light) {
        1 => .{
            .stage = 1,
            .load = 0,
            .lit = &.{6},
            .drive = 12,
            .hits = &.{ 16, 21 },
            .recoil = 28,
            .end = 35,
            .go = 12,
            .through = 5,
        },
        // let go at its second stage
        2 => .{
            .stage = 2,
            .load = 0,
            .lit = &.{ 6, 11 },
            .drive = 15,
            .hits = &.{ 19, 23, 28 },
            .recoil = 35,
            .end = 42,
            .go = 13,
            .through = 7,
        },
        3 => .{
            .stage = 3,
            .load = 0,
            .lit = &.{ 7, 12, 18 },
            .drive = 26,
            .hits = &.{ 30, 35, 40, 48 },
            .recoil = 55,
            .end = 62,
            .go = 14,
            .through = 8,
        },
        else => .{
            .stage = 5,
            .load = 0,
            .lit = &.{ 5, 8, 11, 14, 17 },
            .drive = 21,
            .hits = &.{ 24, 28, 32, 35, 38, 44 },
            .recoil = 53,
            .end = 59,
            .go = 15,
            .through = 20,
            .through_long = 11,
            .back = 4,
        },
    };
    return .{ .stance = .idle, .hold = blow.end, .ram = blow };
}

/// the ram out of a light that is on his fist already: up and off, no loading
pub fn stored(comptime light: usize) Step {
    // the fist is on its way up from the first frame
    const lead = 11;
    const hits: []const usize = switch (light) {
        1 => &.{ 18, 24 },
        3 => &.{ 18, 22, 27, 34 },
        else => &.{ 18, 22, 26, 29, 32, 38 },
    };
    const last = hits[hits.len - 1];
    const long_lit: [light]usize = @splat(0);
    const blow: bout.Blow = .{
        .stage = light,
        .load = lead - 3,
        .lit = &long_lit,
        .drive = lead + 3,
        .hits = hits,
        .recoil = last + 7,
        .end = last + 14,
        .go = 14,
        .through = if (light == 5) 20 else 6,
        .through_long = if (light == 5) 11 else 7,
    };
    return .{ .stance = .idle, .hold = blow.end - lead, .ram = blow, .lead = lead };
}

/// he loads and a foe's blow comes first: `long` frames of it, the light as far as it got
pub fn broken(comptime lit: []const usize, comptime long: usize) Step {
    return .{ .stance = .idle, .hold = long, .ram = .{
        .stage = lit.len,
        .load = 0,
        .lit = lit,
        .drive = puncher.never,
        .hits = &.{ puncher.never, puncher.never + 9 },
        .recoil = puncher.never + 20,
        .end = puncher.never + 30,
        .go = 0,
    } };
}

pub const Row = struct {
    // frames after the first in the row
    late: usize = 0,
    big: bool = false,
    by: f64 = 38,
    up: f64 = 3,
};

/// what every hit of the nth ram does to one foe, behind what was done to it `before`
pub fn row(
    him: puncher.Him,
    nth: usize,
    how: Row,
    before: []const spent.Push,
    out: *[12]spent.Push,
) []const spent.Push {
    @memcpy(out[0..before.len], before);
    const hits = him.rams[nth].?.scene.blows[0].hits;
    for (hits, before.len..) |_, i| {
        const hit = i - before.len;
        const at = him.struck_at(nth, hit) + how.late;
        const last = hit + 1 == hits.len;
        const step: f64 = if (how.big) 1 else bout.dig;
        out[i] = .{ .at = at, .by = step, .long = 3 };
        if (last and how.big) out[i] = .{ .at = at, .by = 13, .long = 12 };
        if (last and !how.big) out[i] = .{ .at = at, .by = how.by, .up = how.up, .long = 17 };
    }
    return out[0 .. before.len + hits.len];
}
