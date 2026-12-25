//! where the loose wheel ran: its print and its rut on the grass, the fire of a white one in it

const Wheel = @import("../../../../system/weapon/Wheel.zig");
const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const track = @import("../../../../art/form/cyborg/wheel/track.zig");
const flecks = @import("../../../../art/form/cyborg/wheel/flecks.zig");
const Purse = @import("../Purse.zig");
const Pane = @import("Pane.zig");
const float = cyborg_ink.float;

// ticks and px between two spots of one way
const apart_ticks = 12;
const apart_px = 40;
const fire_most = 60;

const Piece = struct { from: [2]f64, to: [2]f64, long: f64, age: f64, spot: *const Wheel.Spot };

// from the spot before it to this one, null: a new way begins here
fn piece_of(pane: Pane, index: usize) ?Piece {
    const spots = &pane.wheel.spots;
    const spot = &spots[index];
    const before = &spots[(index + spots.len - 1) % spots.len];
    if (!spot.live or !before.live or before.tick > spot.tick) return null;
    if (spot.tick - before.tick > apart_ticks) return null;
    const from = Pane.px64(before.at);
    const to = Pane.px64(spot.at);
    const long = @max(@abs(to[0] - from[0]), @abs(to[1] - from[1]));
    if (long < 1 or long > apart_px) return null;
    return .{
        .from = from,
        .to = to,
        .long = long,
        .age = float(pane.tick -| spot.tick) / Pane.tick_frames,
        .spot = spot,
    };
}

/// what lies on the grass under all who stand on it
pub fn add(pane: Pane) void {
    for (0..pane.wheel.spots.len) |index| {
        const piece = piece_of(pane, index) orelse continue;
        const upright = @abs(piece.to[1] - piece.from[1]) > @abs(piece.to[0] - piece.from[0]);
        var d: f64 = 0;
        while (d < piece.long) : (d += 1) {
            const at = cyborg_ink.mix(piece.from, piece.to, d / piece.long);
            const spot: track.Spot = .{
                .at = .{ @round(at[0]), @round(at[1]) + 1 },
                .far = @intFromFloat(@abs(@round(if (upright) at[1] else at[0]))),
                .age = piece.age,
            };
            if (piece.spot.light) {
                track.print(pane.c, spot, upright);
            } else track.rut(pane.c, spot, piece.spot.heat, pane.level);
        }
    }
}

// frames what the teeth throw stays seen
const tail_frames = 14;
const tail_most = 200;

/// what the teeth of a driven wheel throw out behind them, against the way it runs
pub fn tail(pane: Pane, purse: *Purse) void {
    for (0..pane.wheel.spots.len) |index| {
        const piece = piece_of(pane, index) orelse continue;
        if (piece.spot.light or piece.age >= tail_frames) continue;
        const age: usize = @intFromFloat(piece.age);
        const go = [2]f64{
            (piece.to[0] - piece.from[0]) / piece.long,
            (piece.to[1] - piece.from[1]) / piece.long,
        };
        const foot = [2]f64{ piece.to[0] - 5 * go[0], piece.to[1] - 5 * go[1] };
        if (index % 2 == 0) {
            const y = foot[1] - 1 - go[1] * 2;
            cyborg_ink.puff(pane.c, foot[0] - go[0] * 3, y, 2.2, age, 12, index, foot[1] + 1);
        }
        const aside: f64 = if (go[0] > 0) -150 else -35;
        flecks.throw(pane.c, foot, age, index, .{
            .level = pane.level,
            .n = 1,
            .aim = if (@abs(go[0]) < 0.4) -90 else aside,
            .fan = 18,
            .speed = 2 + piece.spot.heat * 0.7,
            .floor = foot[1],
        });
    }
    purse.pay(pane.wheel.at[1], tail_most, .{});
}

/// the fire, each tongue on its own ground
pub fn burns(pane: Pane, purse: *Purse) void {
    for (0..pane.wheel.spots.len) |index| {
        const piece = piece_of(pane, index) orelse continue;
        if (!piece.spot.burns) continue;
        const taken: ?f64 = if (piece.spot.drunk) |tick|
            float(pane.tick -| tick) / Pane.tick_frames
        else
            null;
        var d: f64 = 0;
        while (d < piece.long) : (d += track.step) {
            const at = cyborg_ink.mix(piece.from, piece.to, d / piece.long);
            const off = [2]f64{ at[0] - pane.feet[0], at[1] - pane.feet[1] };
            const near = @abs(off[0]) < 9 and off[1] > -2 and off[1] < 14;
            track.lick(pane.c, .{
                .at = .{ @round(at[0]), @round(at[1]) + 1 },
                .age = piece.age,
                .taken = taken,
                .k = index * 3 + @as(usize, @intFromFloat(d / track.step)),
                .lean = if (piece.to[0] >= piece.from[0]) -0.25 else 0.25,
                .floor = @round(at[1]) + 1,
            }, pane.level, pane.t, if (near) 0.35 else 1);
        }
        purse.pay(piece.spot.at[1], fire_most, .{});
    }
}
