//! what the dead one leaves in the air: a torn band on the way it went, four lines of its fingers

const std = @import("std");
const trig = @import("engine:trig.zig");
const Sorted = @import("engine:Sorted.zig");
const Gallows = @import("../../../system/weapon/Gallows.zig");
const number = @import("../../../art/base/number.zig");
const hanged = @import("../../../art/form/zombie/hanged.zig");
const ZombieShape = @import("../../../art/form/zombie/Shape.zig");
const Layer = @import("../../fight/Layer.zig");
const gallows_drawn = @import("gallows_drawn.zig");

// the rule: Wake of agent/workfiles/art/zombie/gallowsround.py, Maw.rakes of gallowshungry.py
const Seen = gallows_drawn.Seen;
const Trace = Gallows.Trace;
const slant = Gallows.Corpse.slant;
/// frames a px of the band stays
const keeps = 4;
const seed = 17;
const over_him = 3;

pub fn add(sorted: *Sorted, layer: *Layer, seen: Seen) void {
    add_band(sorted, layer, seen);
    add_fingers(sorted, layer, seen);
}

fn add_band(sorted: *Sorted, layer: *Layer, seen: Seen) void {
    const level = seen.run.corpse.level;
    var back: ZombieShape = undefined;
    var front: ZombieShape = undefined;
    back.clear();
    front.clear();
    draw_band(&back, &front, &seen.run.trail, level);
    if (is_empty(&back) and is_empty(&front)) return;

    // one line round both, so that no seam is where it comes round him
    var whole: ZombieShape = undefined;
    whole.clear();
    whole.lay(&back);
    whole.lay(&front);
    if (level < 3) whole.outline(.ink);
    var hind: ZombieShape = undefined;
    var fore: ZombieShape = undefined;
    hind.clear();
    fore.clear();
    var each = whole.drawn();
    while (each.next()) |px| {
        const is_front = front.at(px.x, px.y) != .clear or
            back.at(px.x, px.y) == .clear and touches(&front, px.x, px.y);
        (if (is_front) &fore else &hind).put(px.x, px.y, px.color);
    }
    const feet = [2]f64{ seen.feet[0], seen.feet[1] };
    gallows_drawn.put_shape(sorted, layer, seen, &hind, feet, seen.key - over_him);
    gallows_drawn.put_shape(sorted, layer, seen, &fore, feet, seen.key + over_him);
}

fn is_empty(shape: *const ZombieShape) bool {
    var each = shape.drawn();
    return each.next() == null;
}

fn touches(shape: *const ZombieShape, x: i32, y: i32) bool {
    return shape.at(x - 1, y) != .clear or shape.at(x + 1, y) != .clear or
        shape.at(x, y - 1) != .clear or shape.at(x, y + 1) != .clear;
}

/// round his feet, px as seen: behind him, before him
pub fn draw_band(
    back: *ZombieShape,
    front: *ZombieShape,
    trail: *const [Gallows.trail_most]Trace,
    level: u2,
) void {
    for (trail[0 .. trail.len - 1], trail[1..], 0..) |*from, *to, i| {
        if (!from.live or !to.live) continue;
        const age: f64 = @floatFromInt(trail.len - 1 - i);
        if (age > keeps) continue;
        draw_part(back, front, .{
            .neck = .between(from.neck, to.neck),
            .foot = .between(from.foot, to.foot),
            .age = age,
        }, level);
    }
}

// one end of it on its way round him, from one frame to the next
const Way = struct {
    from: [3]f64,
    to: [3]f64,
    turn: f64,

    fn between(from: [3]f64, to: [3]f64) Way {
        const pi = std.math.pi;
        const turn = number.past(to[0] - from[0] + pi, 2 * pi) - pi;
        return .{ .from = from, .to = to, .turn = turn };
    }

    fn px(way: Way) f64 {
        return @abs(way.turn) * way.to[1] + @abs(way.to[1] - way.from[1]) +
            @abs(way.to[2] - way.from[2]);
    }

    // x, y on the ground as it is, up
    fn at(way: Way, share: f64) [3]f64 {
        const angle = way.from[0] + way.turn * share;
        const far = number.mix(way.from[1], way.to[1], share);
        return .{
            trig.cos(angle) * far,
            trig.sin(angle) * far,
            number.mix(way.from[2], way.to[2], share),
        };
    }
};

const Part = struct { neck: Way, foot: Way, age: f64 };

fn draw_part(back: *ZombieShape, front: *ZombieShape, part: Part, level: u2) void {
    const goes = @max(part.neck.px(), part.foot.px());
    const least = 3.4;
    if (goes < least) return;
    const steps = @max(2, number.count_of(goes * 1.4));
    for (0..steps) |i| {
        const share = @as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(steps));
        const old = (part.age - share) / keeps;
        const along = (part.foot.from[0] + part.foot.turn * share) * part.foot.to[1] * 0.22;
        draw_strands(back, front, part.neck.at(share), part.foot.at(share), old, along, level);
    }
}

// from neck to foot: hair, hems, a rope's end, each of a length of its own
fn draw_strands(
    back: *ZombieShape,
    front: *ZombieShape,
    neck: [3]f64,
    foot: [3]f64,
    old: f64,
    along: f64,
    level: u2,
) void {
    const tones = switch (level) {
        0...2 => hanged.pen.colors("suw"),
        3 => hanged.pen.colors("uwk"),
    };
    const long = trig.hypot(foot[0] - neck[0], (foot[1] - neck[1]) * slant - foot[2] + neck[2]);
    const count = @max(2, number.count_of(long * 1.5));
    for (0..count + 1) |i| {
        const down = @as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(count));
        const edge = @abs(down - 0.55) * 2;
        const strand = number.noise(@intFromFloat(down * long / 1.7), seed, 0) * 0.75 +
            (1 - edge) * 0.3;
        if (old > 0.12 + strand) continue;
        const torn = old > 0.16 and
            number.soft_noise_at(down * long * 1.1, along, seed) < 0.2 + old * 0.5;
        if (torn) continue;
        const fresh = old < 0.22 and strand > 0.6;
        const worn = if (old < 0.5) tones[1] else tones[2];
        const y = number.mix(neck[1], foot[1], down) * slant;
        const out = if (y > 0) front else back;
        const up = number.mix(neck[2], foot[2], down);
        out.put_at(number.mix(neck[0], foot[0], down), y - up, if (fresh) tones[0] else worn);
    }
}

// as it leaps its hands are first: thin torn lines on the way they went
fn add_fingers(sorted: *Sorted, layer: *Layer, seen: Seen) void {
    const claws = &seen.run.crawl.claws;
    const newest = claws[claws.len - 1];
    const middle = gallows_drawn.rounded(newest.at);
    const level = seen.run.corpse.level;
    var shape: ZombieShape = undefined;
    shape.clear();
    for (claws[0 .. claws.len - 1], claws[1..], 0..) |*from, *to, i| {
        if (!from.live or !to.live) continue;
        const age = claws.len - 1 - i;
        draw_fingers(&shape, near(from.at, middle), near(to.at, middle), age, level);
    }
    if (is_empty(&shape)) return;
    shape.outline(.ink);
    const lies = seen.ground(seen.run.corpse.middle(), 0)[1];
    const key = seen.row(@max(seen.feet[1], lies) + over_him + 0.5);
    gallows_drawn.put_shape(sorted, layer, seen, &shape, middle, key);
}

fn near(at: [2]f64, middle: [2]f64) [2]f64 {
    return .{ at[0] - middle[0], at[1] - middle[1] };
}

fn draw_fingers(shape: *ZombieShape, from: [2]f64, to: [2]f64, age: usize, level: u2) void {
    const far = hanged.pen.far_of(from, to);
    const least = 2.5;
    if (far < least) return;
    const tones = switch (level) {
        0, 1 => hanged.pen.colors("Wuw"),
        2 => hanged.pen.colors("uwn"),
        3 => hanged.pen.colors("euk"),
    };
    const way = [2]f64{ (to[0] - from[0]) / far, (to[1] - from[1]) / far };
    const Finger = struct { off: f64, first: usize, last: usize };
    const fingers = [_]Finger{
        .{ .off = -1.5, .first = 2, .last = 4 }, .{ .off = -0.5, .first = 1, .last = 5 },
        .{ .off = 0.5, .first = 1, .last = 3 },  .{ .off = 1.5, .first = 2, .last = 4 },
    };
    const apart: f64 = if (level < 3) 2.6 else 1.9;
    const count: usize = if (level < 3) 4 else 3;
    for (fingers[0..count]) |finger| {
        if (age < finger.first or age > finger.last) continue;
        const off = finger.off * apart;
        for (0..number.count_of(far * 2) + 1) |i| {
            const gone = @as(f64, @floatFromInt(i)) / 2;
            shape.put_at(
                from[0] + way[0] * gone - way[1] * off,
                from[1] + way[1] * gone + way[0] * off,
                tones[@min(2, (age - 1) / 2)],
            );
        }
    }
}
