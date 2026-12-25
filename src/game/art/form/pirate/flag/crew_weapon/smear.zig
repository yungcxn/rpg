//! the smears of the crew's blows: the blade's own way of the last frames, the pike's thorn

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../../../cyborg/ink.zig");
const Scratch = @import("../../../cyborg/Scratch.zig");
const pirate_crew_pack = @import("../../crew_pack.zig");
const number = @import("../../../../base/number.zig");

const Color = palette.Color;
const float = cyborg_ink.float;

pub const Blow = struct {
    who: pirate_crew_pack.Man,
    level: u2,
    strip: pirate_crew_pack.Strip,
    move: pirate_crew_pack.Move,
    /// px a strip frame he goes ahead in it
    stride: f64,

    /// the strip frames from its wind up to where it ends, a frame of its move each
    const long = 3;

    /// the hand and the angle `at` strip frames after the wind up
    fn blade(blow: Blow, at: usize) struct { [2]f64, f64 } {
        const table = &pirate_crew_pack.table;
        // the axe sticks where it fell, a cut goes on into its next frame
        const last = if (blow.move == .chop) long else blow.strip.count - 1;
        const frame = blow.strip.first + @min(at, last);
        const hand = table.hand[frame];
        // the cut from below comes off a deeper wind up than its frame shows
        const deeper = blow.move == .low and at == 0;
        const degrees = if (deeper) 140 else float(table.angle[frame]);
        return .{ .{ float(hand[0]), float(hand[1]) }, degrees };
    }
};

/// inner to outer px of the blade its way is drawn of
const reach = [pirate_crew_pack.men][2]f64{ .{ 10, 17 }, .{ 15, 27 }, .{ 17, 22 } };
const tones = [pirate_crew_pack.levels][3]Color{
    .{ .snow, .sky, .blue },
    .{ .snow, .sand, .orange },
    .{ .snow, .sand, .red },
};

/// `age`: strip frames since the wind up; thin and dark at its old end, nothing from the fifth on
pub fn swept(pen: anytype, scratch: *Scratch, blow: Blow, age: usize) void {
    if (age > Blow.long) return;
    const now = age + 1;
    const from = now -| (if (blow.who == .axe) @as(usize, 1) else 3);
    const base, const tip = reach[@backingInt(blow.who)];
    const outer = tip + 0.5;

    var cuts: [Blow.long]f64 = @splat(0);
    var all: f64 = 0;
    for (from..now) |leg| {
        const turned = @abs(blow.blade(leg + 1)[1] - blow.blade(leg)[1]);
        cuts[leg - from] = @max(6, @trunc(turned * tip / 34));
        all += cuts[leg - from];
    }
    scratch.begin(.{ -56, -56 }, .{ 112, 64 });
    var done: f64 = 0;
    for (from..now) |leg| {
        const a_hand, const a_degrees = blow.blade(leg);
        const b_hand, const b_degrees = blow.blade(leg + 1);
        const a_back = -blow.stride * float(@min(now, Blow.long) - @min(leg, Blow.long));
        const b_back = -blow.stride * float(@min(now, Blow.long) - @min(leg + 1, Blow.long));
        const count = cuts[leg - from];
        var j: f64 = 0;
        while (j < count) : (j += 1) {
            const share = j / count;
            done += 1;
            const young = done / all;
            const hand = cyborg_ink.mix(a_hand, b_hand, share);
            const back = number.mix(a_back, b_back, share);
            const turned = std.math.degreesToRadians(number.mix(a_degrees, b_degrees, share));
            const way = [2]f64{ trig.cos(turned), trig.sin(turned) };
            const inner = number.mix(outer - 1, base, number.power(1.6, young));
            var r = inner;
            while (r <= outer) : (r += 0.5) {
                const y = number.half_even(hand[1] + way[1] * r);
                if (y > 5) continue;
                const wide = (r - inner) / @max(1, outer - inner);
                const bright = young > 0.5 and wide > 0.62;
                const clear = young > 0.3 and wide > 0.25;
                const own = tones[blow.level - 1];
                const color = if (bright) own[0] else own[if (clear) 1 else 2];
                scratch.put(back + hand[0] + way[0] * r, y, color);
            }
        }
    }
    scratch.lay(pen, .ink, std.math.inf(f64));
}

/// the thrust's: a thin thorn along the pike from the second strip frame on, gone after four
pub fn thorn(pen: anytype, hand: [2]i8, age: usize) void {
    if (age < 2 or age > 5) return;
    const k = age - 2;
    for (k * 5..26) |i| for (0..2) |row| {
        if (row == 1 and i + k * 3 >= 12) continue;
        const shaft: Color = if (i < 17) .sky else .blue;
        const color = if (i < 9 and row == 0) .snow else shaft;
        pen.put(float(hand[0]) + 30 - float(i), float(hand[1]) + float(row), color);
    };
}
