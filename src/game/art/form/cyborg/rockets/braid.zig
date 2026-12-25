//! the smoke a rocket leaves: strands wound round the way flown, the sparks off their crossings

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const Loom = @import("Loom.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

/// a spot of the way flown: where, square to the way, how far along, when passed (frames)
pub const Spot = struct { at: [2]f64, side: [2]f64, run: f64, born: f64 };
/// of one way at most: of a strip, the game has half of it
pub const spots_most = 1024;

/// frames a strand lasts, by level
pub const lives = [3]f64{ 26, 21, 9 };
// a strand frays by up to half of this, so nothing of it is left past `gone` lives
const frays = 0.28;
pub const gone = 1 + frays / 2.0;

/// a colour a strand, so the braid can be read: light, body, shade
const ropes = [3][3]Color{
    .{ .snow, .sky, .blue },
    .{ .sand, .orange, .rust },
    .{ .peach, .pink, .purple },
};

/// three are told apart by one light and one dark each; the middle one is the bright one
const plaited = [3][2]Color{ .{ .sky, .blue }, .{ .snow, .sand }, .{ .pink, .purple } };
const bright = 1;

const Strands = struct {
    count: usize,
    life: f64,
    seed: usize,
    // the frame
    now: f64,
    // how much of the way lies behind its nozzle
    whole: f64,
    // the nozzle still holds it
    tied: bool,
};

const wave = [3]f64{ 30, 17, 32 };
const swing = [3]f64{ 1.1, 2.3, 2.1 };
// px a frame it rises
const rises = 0.05;
/// px beside the way it may lie
pub const wide = 8;

// px aside, and before the others above 0
fn off_of(strands: usize, strand: usize, run: f64) [2]f64 {
    const n = strands - 1;
    const turn = run / wave[n] * std.math.tau +
        float(strand) * std.math.tau / float(strands);
    // two are twisted, three are plaited: over and under twice a turn
    const depth = if (strands == 3) trig.sin(2 * turn + 0.6) else trig.cos(turn);
    return .{ trig.sin(turn) * swing[n], depth };
}

/// tied at the nozzle, open behind it, undone from the tail; into a `loom` begun over `way`
pub fn weave_in(loom: *Loom, way: []const Spot, how: Strands) void {
    // what lies behind is laid first: the second time round each is where it was
    var offs: [ropes.len][spots_most][2]f64 = undefined;
    for ([2]bool{ false, true }) |front| for (0..how.count) |strand| {
        const tones = ropes[strand];
        const id: u2 = @intCast(strand + 1);
        for (way, offs[strand][0..way.len]) |spot, *off| {
            if (spot.run > how.whole) continue;
            const age = how.now - spot.born;
            const old = age / how.life;
            if (old > gone) continue;
            const cell: usize = @intFromFloat(spot.run / 5);
            const worn_by = old + (noise(cell * 3 + strand, how.seed) - 0.5) * frays;
            if (worn_by > 1) continue;
            if (!front) off.* = off_of(how.count, strand, spot.run);
            if ((off[1] > 0) != front) continue;
            const tied = if (how.tied) @min(1, (how.whole - spot.run) / 7) else 1;
            const undone = 1 + 0.5 * @max(0, old - 0.55);
            const far = off[0] * tied * undone;
            const x = @round(spot.at[0] + spot.side[0] * far);
            const y = @round(spot.at[1] + spot.side[1] * far - age * rises);
            const step = @as(usize, @intFromBool(!front)) + @intFromBool(worn_by > 0.72);
            const worn: Color = if (how.count == 3)
                plaited[strand][@min(1, step)]
            else
                tones[@min(2, step)];
            const cooled: Color = if (age < 1.7) .sand else worn;
            const color: Color = if (age < 0.9) .snow else cooled;
            const burns = age < 1.7;
            // the one on top cuts a gap into the one below, three lie too close
            const cuts = front and how.count == 2;
            if (!loom.put(x, y, .{
                .color = color,
                .strand = id,
                .burns = burns,
            }, if (cuts) .cuts else .lies)) continue;
            const wide_one = how.count < 3 or strand == bright;
            const thick = wide_one and front and worn_by < 0.6 and tied > 0.6;
            if (thick) _ = loom.put(x, y + 1, .{
                .color = tones[if (burns or how.count == 3) 1 else 2],
                .strand = id,
            }, .gives);
        }
    };
}

// px of the way from one crossing to the next, by level; a lone strand only drops its cinders
pub const crossing = [3]f64{ 19, 8.5, 30 };
/// frames a spark lives at most
pub const spark_life = 9;
const heats = [_]Color{ .snow, .sand, .orange, .rust };

/// struck off crossing `i` as the rocket has just passed it, thrown square to the way
pub fn sparks(pen: anytype, spot: Spot, now: f64, level: usize, i: usize, shot: usize) void {
    const age = now - spot.born - 0.6;
    if (age < 0 or age > spark_life) return;
    const both: usize = if (level == 1) 1 else 2;
    for (0..both) |n| {
        const way: f64 = if ((i + n) % 2 == 0) 1 else -1;
        const seed = i * 5 + n + shot * 31;
        const speed = (1.3 + 1.3 * noise(seed, 3)) * way;
        const drift = (noise(seed, 8) - 0.5) * 1.2;
        const life = (if (level == 3) @as(f64, 4.5) else 6) + 3 * noise(seed, 6);
        if (age > life) continue;
        const head = thrown(spot, speed, drift, age);
        const back = thrown(spot, speed, drift, @max(0, age - 2));
        const heat: usize = @intFromFloat(age / life * 3.9);
        cyborg_ink.line(pen, back[0], back[1], head[0], head[1], &.{heats[@min(3, heat + 1)]});
        pen.put(head[0], head[1], heats[heat]);
    }
}

const slow_steps = 64;
// an exp is no call for the frame path
const slowed = blk: {
    @setEvalBranchQuota(100_000);
    var out: [spark_life * slow_steps + 2]f64 = undefined;
    for (&out, 0..) |*share, i| {
        share.* = 1 - @exp(-@as(f64, @floatFromInt(i)) / slow_steps / 3.2);
    }
    break :blk out;
};

fn thrown(spot: Spot, speed: f64, drift: f64, age: f64) [2]f64 {
    const place = age * slow_steps;
    const under: usize = @intFromFloat(place);
    const gone_by = slowed[under] + (slowed[under + 1] - slowed[under]) * (place - @floor(place));
    const far = speed * 4.4 * gone_by + (if (speed > 0) @as(f64, 1.5) else -1.5);
    return .{
        spot.at[0] + spot.side[0] * far + drift * age,
        spot.at[1] + spot.side[1] * far + 0.075 * age * age,
    };
}
