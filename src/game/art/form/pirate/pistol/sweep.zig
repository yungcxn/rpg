//! the moon his blade leaves in the air: whole at the blade, a thin torn rim at its old end

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const soft = @import("../gun/piece/soft.zig");
const cutlass_blade = @import("cutlass_blade.zig");
const Spine = @import("cutlass_blade/Spine.zig");
const Color = palette.Color;

/// strip frames a piece of the way is seen
pub const life = 5;

/// where the blade was on one strip frame, as it was drawn: hand in world px, the marks' angle
pub const Way = struct { hand: [2]f64, degrees: f64, long: f64 = 1 };

pub const Moon = struct {
    level: u2,
    /// oldest first: the last frame of the wind up, then the frames of the blow
    ways: []const Way,
    /// strip frames since the last of them, 0 on its own
    since: u32,
    /// where he stands now
    feet: [2]f64,
    left: bool = false,
    /// as the blade's
    turned: bool = false,
    /// looking to a side `blade.low`: the way between two angles is bent as the swing was; else 1
    opens: f64 = 1,
    /// px under his feet it still shows; up and down the field it goes as far as the blade
    sinks: f64 = 5,
};

/// by level - 1, from its fresh side in
pub const tones = [3][4]Color{
    .{ .snow, .sky, .sky, .blue },
    .{ .snow, .snow, .sky, .red },
    .{ .snow, .snow, .sand, .orange },
};

const Turn = struct {
    from: Way,
    to: Way,
    degrees: [2]f64,
    pieces: usize,

    fn between(sweep: Moon, from: Way, to: Way) Turn {
        const first = swung(sweep, from.degrees);
        const last = swung(sweep, to.degrees);
        const reach = Spine.lengths[sweep.level - 1];
        // a hair more: a whole count stays whole after the way back through the angles
        const pieces: usize = @intFromFloat(@abs(last - first) * reach * (1.0 / 50.0) + 1e-3);
        return .{
            .from = from,
            .to = to,
            .degrees = .{ first, last },
            .pieces = @max(4, pieces),
        };
    }
};

// the angle of the swing itself, before the view laid it flat; keeps its turns past half a circle
fn swung(sweep: Moon, degrees: f64) f64 {
    const own = if (sweep.left) 180 - degrees else degrees;
    if (sweep.opens == 1) return own;
    const aim = std.math.degreesToRadians(own);
    const down = trig.sin(aim);
    if (down <= 0) return own;
    const flat = std.math.radiansToDegrees(trig.atan2(down / sweep.opens, trig.cos(aim)));
    return flat + 360 * number.half_even((own - flat) * (1.0 / 360.0));
}

const most_samples = 48;

/// before him, over what he holds; torn air shines by itself
pub fn draw(pen: anytype, sweep: Moon) void {
    if (sweep.ways.len < 2 or sweep.since >= life) return;
    // what is older than its life is gone, piece by piece
    const kept = @min(sweep.ways.len, life - sweep.since + 1);
    const ways = sweep.ways[sweep.ways.len - kept ..];
    var count: usize = 0;
    for (ways[0 .. kept - 1], ways[1..]) |from, to| count += Turn.between(sweep, from, to).pieces;
    if (count < 6) return;

    const spine = &Spine.of[sweep.level - 1];
    const more = 1 + 0.03 * cyborg_ink.float(sweep.level);
    const reach = Spine.lengths[sweep.level - 1] * more + 4;
    const feet: [2]f64 = .{ number.half_even(sweep.feet[0]), number.half_even(sweep.feet[1]) };
    var low = ways[0].hand;
    var high = low;
    for (ways) |way| for (0..2) |i| {
        low[i] = @min(low[i], way.hand[i]);
        high[i] = @max(high[i], way.hand[i]);
    };
    var weave: Weave = undefined;
    weave.begin(.{ low[0] - reach, low[1] - reach }, .{ high[0] + reach, high[1] + reach });

    var rows: [most_samples]soft.Row = undefined;
    for (&rows, 0..) |*row, j| row.* = .init(cyborg_ink.float(j) * 0.9, 7);
    const old = cyborg_ink.float(sweep.since);
    const newer = 1 / cyborg_ink.float(count);
    const samples = (spine.count + 1) / 2;
    const per_sample = 1 / cyborg_ink.float(samples);
    const mirror: f64 = if (sweep.left) -1 else 1;
    const side: f64 = if (sweep.turned) -1 else 1;
    var i: usize = 0;
    for (ways[0 .. kept - 1], ways[1..]) |from, to| {
        const turn: Turn = .between(sweep, from, to);
        const share = 1 / cyborg_ink.float(turn.pieces);
        for (0..turn.pieces) |piece| {
            defer i += 1;
            const fresh = (cyborg_ink.float(i + 1) * newer - old * 0.2) * thinned[sweep.since];
            if (fresh <= 0) continue;
            const at = cyborg_ink.float(piece + 1) * share;
            const hand = cyborg_ink.mix(turn.from.hand, turn.to.hand, at);
            const aim = std.math.degreesToRadians(number.mix(turn.degrees[0], turn.degrees[1], at));
            const x = trig.cos(aim);
            const down = trig.sin(aim);
            const y = if (down > 0) down * sweep.opens else down;
            const seen = trig.hypot(x, y);
            const along: [2]f64 = .{ x / seen, y / seen };
            const own = seen * number.mix(from.long, to.long, at);
            const long = @max(cutlass_blade.shortest, own) * more;
            const root = number.mix(0.92, 0.2, number.power(1.45, fresh)) + old * 0.06;
            const per_wide = 1 / @max(0.02, 1 - root);
            const first: usize = @intFromFloat(root * cyborg_ink.float(samples));
            for (@min(first, samples)..samples) |j| {
                const w = (1 - cyborg_ink.float(j) * per_sample) * per_wide;
                const on = spine.samples[j * 2].at;
                const u = on[0] * long;
                const v = on[1] * side;
                const drop = hand[1] - sweep.feet[1] + u * along[1] + v * along[0];
                if (drop > sweep.sinks) continue;
                if (w > 0.55 and fresh < 0.93) {
                    const thread = number.noise(@intCast(j / 2), 5, @intCast(count / 60));
                    if (thread > 1.35 - 0.75 * w + 0.2 * fresh) continue;
                }
                if (sweep.since > 0 or fresh < 0.5) {
                    const torn = old * 0.15 + if (fresh < 0.5) 0.3 * w else 0;
                    const ragged = rows[j].at(cyborg_ink.float(i * 34) * newer);
                    if (ragged < torn * (1.25 - fresh * 0.6)) continue;
                }
                const out = (hand[0] - sweep.feet[0]) * mirror + u * along[0] - v * along[1];
                const tone = tones[sweep.level - 1][lane(w, fresh)];
                weave.put(
                    feet[0] + number.half_even(out) * mirror,
                    feet[1] + number.half_even(drop),
                    tone,
                    true,
                );
            }
        }
    }
    weave.lay(pen, pen, .ink, std.math.inf(f64));
}

// 1 over what is left of the way by its age
const thinned = [life]f64{ 1, 1.0 / 0.8, 1.0 / 0.6, 1.0 / 0.4, 1.0 / 0.2 };

fn lane(w: f64, fresh: f64) usize {
    if (w < 0.22) return 0;
    if (w < 0.42 and fresh > 0.4) return 1;
    return if (w < 0.76) 2 else 3;
}

const test_sweep: Moon = .{
    .level = 1,
    .ways = &.{
        .{ .hand = .{ -8, -16 }, .degrees = 174 },
        .{ .hand = .{ 4, -12 }, .degrees = 274 },
        .{ .hand = .{ 12, -8 }, .degrees = 364 },
    },
    .since = 0,
    .feet = .{ 2, 0 },
    .opens = cutlass_blade.low,
};

test "sweep: it keeps the px compared with the picked strips' own drawing" {
    var sum: u64 = 0;
    for (1..4) |level| for ([_]bool{ false, true }) |turned| for (0..life) |since| {
        var sweep = test_sweep;
        sweep.level = @intCast(level);
        sweep.since = @intCast(since);
        sweep.turned = turned;
        sweep.left = level == 2;
        draw(PxSum{ .sum = &sum }, sweep);
    };
    try std.testing.expectEqual(@as(u64, 8638522499154459515), sum);
}

test "sweep: nothing before the blow has two frames, nothing after its life" {
    var sum: u64 = 0;
    var sweep = test_sweep;
    sweep.level = 3;
    sweep.since = life;
    draw(PxSum{ .sum = &sum }, sweep);
    sweep.since = 0;
    sweep.ways = sweep.ways[0..1];
    draw(PxSum{ .sum = &sum }, sweep);
    try std.testing.expectEqual(0, sum);
}
