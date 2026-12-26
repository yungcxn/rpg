//! what the anchor loses all the time as it goes, and how wet it hangs and stands

const std = @import("std");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const forged = @import("forged.zig");
const discs = @import("forged/discs.zig");
const Turn = @import("forged/Turn.zig");
const fleck = @import("fleck.zig");
const slap = @import("slap.zig");
const Hump = @import("mound.zig").Hump;
const Drips = @This();

const most = 48;

pieces: [most]Piece = @splat(.{}),
next: u8 = 0,
// its crown, or the middle of its hump
last: [3]f64 = .{ 0, 0, 0 },
/// for `wet.hangs`: it goes this fast, late
lag: f64 = 0,
/// for `wet.puddle`
full: f64 = 0,

const Piece = struct {
    kind: enum { rust, flecks, earth, spray, foam } = .foam,
    fleck: fleck.Kind = .foam,
    level: u2 = 1,
    at: [3]f32 = undefined,
    // the way a spray goes; how far a fleck drifts a frame and rises; how hard earth is thrown
    way: [2]f32 = undefined,
    seed: u32 = 0,
    age: u8 = life,

    fn draw(piece: *const Piece, pen: anytype, which: crumbs.Which) void {
        const at: [2]f64 = .{ piece.at[0], piece.at[1] };
        const up: f64 = piece.at[2];
        const way: [2]f64 = .{ piece.way[0], piece.way[1] };
        const steps = @as(u32, piece.age) + 1;
        switch (piece.kind) {
            .rust => crumbs.draw(pen, at, .{
                .kind = .rust,
                .count = 2,
                .power = 1.4,
                .up = up,
                .lift = 0.8,
                .life = 18,
                .rest = 14,
            }, which, steps, piece.seed),
            .flecks => {
                const place = [3]f64{ at[0], at[1], up };
                var rolls: number.Rolls = .init(piece.seed);
                const phase = rolls.unit() * 6;
                fleck.draw(pen, .off(piece.fleck, place, way, phase), which, steps);
            },
            .earth => {
                crumbs.draw(pen, at, .{
                    .kind = .dirt,
                    .count = if (way[0] > 4) 2 else 1,
                    .power = 0.7 + way[0] * 0.13,
                    .up = up,
                    .lift = 1 + way[0] * 0.12,
                    .life = 20,
                    .rest = 8,
                }, which, steps, piece.seed);
                slap.scrap(pen, at, .{
                    .level = piece.level,
                    .count = 1,
                    .power = 0.8 + way[0] * 0.12,
                }, which, piece.age, crumbs.part_seed(piece.seed, 2));
            },
            .spray => crumbs.draw(pen, at, .{
                .kind = if (piece.level == 1) .dirt else .water,
                .count = 2,
                .power = 1.2,
                .look = way,
                .fan = 150,
                .up = up,
                .lift = 1.7,
                .life = 18,
                .rest = 5,
                .long = 3,
            }, which, steps, piece.seed),
            .foam => fleck.foam(pen, at, .{}, which, steps, piece.seed),
        }
    }
};

/// strip frames the last of a piece is there
pub const life = 50;

const Goes = struct {
    /// on his chain: it leaves no puddle
    held: bool = false,
    /// it drags through the grass
    ploughs: bool = false,
};

/// nothing of it is there yet; in place: it is 1.4 KB
pub fn begin(shed: *Drips, at: [3]f64) void {
    for (&shed.pieces) |*piece| piece.age = life;
    shed.next = 0;
    shed.last = at;
    shed.lag = 0;
    shed.full = 0;
}

/// a strip frame on, the anchor over the ground. `t`: strip frames, any count
pub fn step(shed: *Drips, anchor: forged.Anchor, goes: Goes, t: u32, seed: u32) void {
    shed.grow();
    var rolls: number.Rolls = .init(crumbs.part_seed(seed, t));
    const level = anchor.level;
    const end = forged.crown(anchor);
    const went = [3]f64{
        end[0] - shed.last[0], end[1] - shed.last[1], end[2] - shed.last[2],
    };
    shed.last = end;
    const far = trig.hypot(went[0], went[1]);
    const quick = far + @abs(went[2]) > 7;
    shed.lag += (std.math.clamp(went[0] * 0.5, -6, 6) - shed.lag) * 0.3;
    const stands = far < 0.6 and !goes.held and level > 1;
    shed.full = std.math.clamp(shed.full + @as(f64, if (stands) 0.06 else -0.12), 0, 1);
    const drags = goes.ploughs and end[2] < 6 and far > 0.4 and far < 40;
    const throws = if (far < 3) t % 5 == 0 else t % 2 == 0;
    if (drags and throws) shed.put(&rolls, .{
        .kind = .earth,
        .level = level,
        .at = .{ @floatCast(end[0]), @floatCast(end[1]), 1 },
        .way = .{ @floatCast(far), 0 },
    });
    const long = anchor.length();
    const arm = discs.measures[level - 1].arm;
    switch (level) {
        1 => {
            if (t % 13 == 0) {
                const from = forged.point(anchor, rolls.between(4, long), 0, 0);
                shed.off(&rolls, .rust, from, rolls.between(-0.3, 0.3), 0.3);
            }
            if (quick) shed.put(&rolls, .{ .kind = .rust, .at = narrow(end) });
        },
        else => {
            const calm = if (level == 2) t % 11 == 0 else t % 6 == 0;
            if (if (quick) t % 2 == 1 else calm) {
                const along = long * rolls.between(0.5, 1);
                const from = forged.point(anchor, along, rolls.between(-arm, arm), 0);
                const rise: f64 = if (quick) 0.3 else 0;
                shed.off(&rolls, .drop, from, went[0] * 0.12 * rolls.unit(), rise);
            }
            if (level == 3 and t % 9 == 0) {
                const along = rolls.between(2, long);
                const from = forged.point(anchor, along, rolls.between(-5, 5), 0);
                shed.off(&rolls, .light, from, rolls.between(-0.2, 0.2), 0.35);
            }
        },
    }
}

/// a strip frame on, the anchor under the grass
pub fn swim(shed: *Drips, mound: Hump, t: u32, seed: u32) void {
    shed.grow();
    var rolls: number.Rolls = .init(crumbs.part_seed(seed, t));
    const across = mound.at[0] - shed.last[0];
    const down = (mound.at[1] - shed.last[1]) * (1 / @as(f64, Turn.flat));
    shed.last = .{ mound.at[0], mound.at[1], 0 };
    shed.full = @max(0, shed.full - 0.12);
    if (across * across + down * down > 0.4 * 0.4 and t % 4 == 0) shed.put(&rolls, .{
        .kind = .spray,
        .level = mound.stage,
        .at = narrow(.{ mound.at[0] + mound.way[0] * 9, mound.at[1] + mound.way[1] * 5, 5 }),
        .way = .{ @floatCast(mound.way[0]), @floatCast(mound.way[1]) },
    });
    const foams = if (mound.stage < 3) t % 9 == 0 else t % 5 == 0;
    if (mound.level == 3 and foams)
        shed.put(&rolls, .{ .kind = .foam, .at = narrow(.{ mound.at[0], mound.at[1], 0 }) });
}

fn grow(shed: *Drips) void {
    for (&shed.pieces) |*piece| piece.age +|= 1;
}

fn off(
    shed: *Drips,
    rolls: *number.Rolls,
    kind: fleck.Kind,
    at: [3]f64,
    drift: f64,
    rise: f64,
) void {
    shed.put(rolls, .{
        .kind = .flecks,
        .fleck = kind,
        // nearer than the iron
        .at = narrow(.{ at[0], at[1] + 1, at[2] }),
        .way = .{ @floatCast(drift), @floatCast(rise) },
    });
}

// the oldest goes when there are more than `most`
fn put(shed: *Drips, rolls: *number.Rolls, piece: Piece) void {
    const to = &shed.pieces[shed.next];
    to.* = piece;
    to.seed = rolls.rng.next();
    to.age = 0;
    shed.next = (shed.next + 1) % most;
}

fn narrow(at: [3]f64) [3]f32 {
    return .{ @floatCast(at[0]), @floatCast(at[1]), @floatCast(at[2]) };
}

/// lit by the hour but the lights that rise at level 3. earth and turf of it are the ground's
pub fn draw(shed: *const Drips, pen: anytype, which: crumbs.Which) void {
    for (&shed.pieces) |*piece| {
        if (piece.age < life) piece.draw(pen, which);
    }
}

test "shed: every level loses its own, all is gone a life after it, wet only where it stands" {
    const t = std.testing;
    const all = [_]crumbs.Which{ .lying, .flying };
    for (1..4) |level| {
        var sum: u64 = 0;
        const pen: PxSum = .{ .sum = &sum };
        var anchor: forged.Anchor = .{
            .level = @intCast(level),
            .at = .{ 40, 60 },
            .up = 30,
            .turn = .{ .yaw = 0, .pitch = -90 },
        };
        var shed: Drips = .{};
        shed.begin(forged.crown(anchor));
        for (0..40) |i| {
            shed.step(anchor, .{}, @intCast(i), 5);
            for (all) |which| shed.draw(pen, which);
        }
        try t.expect(sum != 0);
        try t.expectEqual(@as(f64, if (level == 1) 0 else 1), shed.full);
        // dragged, then under the grass
        var mound: Hump = .{
            .level = anchor.level,
            .stage = anchor.level,
            .at = anchor.at,
            .way = .{ 1, 0 },
            .hump = 1,
            .t = 0,
        };
        for (0..60) |i| {
            const step_px = cyborg_ink.float(i) * 3;
            anchor.at[0] = 40 + step_px;
            mound.at[0] = 40 + step_px;
            if (i < 30)
                shed.step(anchor, .{ .ploughs = true }, @intCast(i), 5)
            else
                shed.swim(mound, @intCast(i), 5);
            for (all) |which| shed.draw(pen, which);
        }
        try t.expectEqual(@as(f64, 0), shed.full);
        try t.expectEqual(drawn[level - 1], sum);
        for (0..life) |_| shed.grow();
        const so_far = sum;
        for (all) |which| shed.draw(pen, which);
        try t.expectEqual(so_far, sum);
    }
}

const drawn = [3]u64{ 3300795358062307025, 9013631977706591737, 4698937175116542988 };
