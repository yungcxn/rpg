//! the low tide: a torn sheet of mist over the grass, its lip a scalloped line of foam

const std = @import("std");
const Color = @import("palette").Color;
const SheetStrip = @import("engine:sheet/Strip.zig");
const grain = @import("../../base/grain.zig");
const foam = @import("foam.zig");
const Water = @import("Water.zig");

/// px the sheet lies behind its lip at a weapon level
pub const long = [3]f64{ 15, 21, 28 };

pub const Seen = struct {
    /// the way it runs
    dir: SheetStrip.Dir,
    level: u2,
    /// px to each side of its middle, px its lip stands
    half: f64,
    high: f64,
    long: f64,
    /// 0 to 1 it comes up, to 2 it runs, to 3 it lies down
    phase: f64,
    beat: f64,
    seed: i32,
};

pub fn draw(water: *Water, seen: Seen) void {
    const up = @min(1, seen.phase);
    const lies = std.math.clamp(seen.phase - 2, 0, 1);
    const sheet = seen.long * (0.3 + 0.7 * up) * (1 - 0.35 * lies);
    const side = seen.dir == .right or seen.dir == .left;
    const bows: f64 = if (side) 0.5 else 0.25;
    const under: Color = if (seen.level == 2) .navy else .blue;
    var lip: foam.Row = undefined;
    foam.across(&lip, seen.half, 3.5, 6.5, seen.seed);

    // the nearest first
    var aside = seen.half;
    while (aside >= -seen.half) : (aside -= 0.5) {
        const head = nearest(&lip, aside);
        const off = (aside - head.at) / head.wide;
        const swells = @sqrt(@max(0, 1 - off * off));
        const out = @abs(aside / seen.half);
        const end = @sqrt(@max(0, 1 - out * out * out));
        const front = swells * 2.6 + head.hangs - seen.half * bows * out * out;
        const back = sheet * end * (0.55 + 0.7 * grain.soft(aside * 0.6, 3, seen.seed));
        const stands = seen.high * end * (0.35 + 0.65 * swells) * up * (1 - lies);
        const steps: usize = @intFromFloat(@ceil(back * 2));
        var nth = steps;
        while (nth > 0) {
            nth -= 1;
            const behind = @as(f64, @floatFromInt(nth)) / 2;
            const ahead = front - behind;
            const share = behind / @max(1, back);
            const height = stands * @max(0, 1 - behind / 5);
            const at: Water.Point = .of(seen.dir, ahead, aside, height);
            const deep: usize = if (height > 1 and behind < 2) @intFromFloat(@ceil(height)) else 0;
            const spot = water.free(at.x, at.y, at.ground);
            if (spot == null and deep == 0) continue;
            const torn = grain.soft(aside * 0.8, ahead * 0.9 + seen.beat * 0.3, seen.seed + 1);
            if (torn < share * 0.8 - 0.1 + lies * 0.55) continue;
            if (spot) |own| water.put(own, tone(seen.level, behind, swells, torn), false);
            for (1..deep + 1) |down| {
                const low = at.y + @as(f64, @floatFromInt(down));
                water.put(water.free(at.x, low, at.ground - 0.5) orelse continue, under, false);
            }
        }
    }
}

fn nearest(lip: *const foam.Row, aside: f64) foam.Head {
    var best = lip.heads[0];
    for (lip.all()[1..]) |head| {
        const nearer = @abs(aside - head.at) / head.wide < @abs(aside - best.at) / best.wide;
        if (nearer) best = head;
    }
    return best;
}

fn tone(level: u2, behind: f64, swells: f64, torn: f64) Color {
    if (behind < 1.6 + 1.6 * swells or torn > 0.82) return .snow;
    const light = behind < 5 or torn > 0.55 or (level == 0 and torn > 0.35);
    return if (light) .sky else .blue;
}

test "the lip is foam all along, the sheet behind it thins out" {
    const t = std.testing;
    var water: Water = undefined;
    water.begin();
    draw(&water, .{
        .dir = .right,
        .level = 2,
        .half = 25,
        .high = 8,
        .long = long[2],
        .phase = 1.5,
        .beat = 9,
        .seed = 3,
    });
    var snow: usize = 0;
    var drawn: usize = 0;
    for (water.colors, 0..) |line, row| if (!water.empty(row)) for (line) |color| {
        snow += @intFromBool(color == @backingInt(Color.snow));
        drawn += @intFromBool(color != 0);
    };
    try t.expect(snow > 100 and drawn > 600);
}
