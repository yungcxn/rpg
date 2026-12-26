//! where the row stands on his back: a rack along his spine from the side, splayed from the front

const std = @import("std");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");

/// a fin's tail from his feet, the way it points, the share of its length seen
pub const Place = struct { at: [2]f64, deg: f64, seen: f64 = 1 };

// bowed so far the picked row stood up
const bowed_deg = 46;
// upright, from his neck: the middle of the rack, the step from fin to fin, the way they lie back
const middle = [2]f64{ -5.5, 3.1 };
const step = [2]f64{ -0.6, 3 };
const lies_deg = 208;
// bowed: farther down his spine, and less turned than he is
const bowed_by = [2]f64{ 1.6, 3.5 };
const bowed_less = 12;
// so far back nobody leans: he goes round over his hand, his back up still
const rolled_deg = -55;

/// fin `seat` of `count` as he faces right, his neck at `neck`, leant ahead by `lean` degrees
pub fn beside(neck: [2]f64, lean: f64, seat: usize, count: usize) Place {
    if (lean < rolled_deg) {
        const left = beside(.{ -neck[0], neck[1] }, -lean, seat, count);
        return .{ .at = .{ -left.at[0], left.at[1] }, .deg = 180 - left.deg };
    }
    const bow = std.math.clamp(lean / bowed_deg, 0, 1);
    const off = cyborg_ink.float(seat) - cyborg_ink.float(count - 1) / 2;
    const own = [2]f64{
        middle[0] + bowed_by[0] * bow + step[0] * off,
        middle[1] + bowed_by[1] * bow + step[1] * off,
    };
    const a = std.math.degreesToRadians(lean);
    const cos = trig.cos(a);
    const sin = trig.sin(a);
    return .{
        .at = .{ neck[0] + own[0] * cos - own[1] * sin, neck[1] + own[0] * sin + own[1] * cos },
        .deg = lies_deg + lean - bowed_less * bow,
    };
}

// px beside his spine and under his neck, degrees from upright to that side, the share seen
const Splayed = struct { x: f64, y: f64, deg: f64, seen: f64 = 1 };

// left and right by turns; from the front his head stands before them. closer on the side of his
// arm, that a fork's prongs are none of them
const ahead = [_]Splayed{
    .{ .x = -4, .y = -3, .deg = -20 },
    .{ .x = 5, .y = -2, .deg = 26 },
    .{ .x = -5, .y = -1, .deg = -46 },
    .{ .x = 5, .y = 1, .deg = 54 },
    .{ .x = 0, .y = -1, .deg = 0 },
};
const away = [_]Splayed{
    .{ .x = -2, .y = 5, .deg = -30, .seen = 0.95 },
    .{ .x = 2, .y = 5, .deg = 26, .seen = 0.95 },
    .{ .x = -3, .y = 7, .deg = -60, .seen = 0.95 },
    .{ .x = 3, .y = 7, .deg = 52, .seen = 0.95 },
    .{ .x = 0, .y = 5, .deg = 0, .seen = 0.95 },
};

// a gap over the shoulder of his arm, where the pipes of levels 2 and 3 stand
const away_piped = [_]Splayed{
    .{ .x = -2, .y = 5, .deg = -36, .seen = 0.95 },
    .{ .x = 1, .y = 5, .deg = 6, .seen = 0.95 },
    .{ .x = -3, .y = 7, .deg = -64, .seen = 0.95 },
    .{ .x = 3, .y = 8, .deg = 66, .seen = 0.95 },
    .{ .x = -1, .y = 5, .deg = -14, .seen = 0.95 },
};

/// how he is seen as the row is splayed: he hides most of it from the front
pub const Seen = enum { ahead, away, away_piped };

/// a lone one stands left or right by `turn`
pub fn splayed(neck: [2]f64, seen: Seen, seat: usize, count: usize, turn: usize) Place {
    const from_behind = seen != .ahead;
    const row = switch (seen) {
        .ahead => &ahead,
        .away => &away,
        .away_piped => &away_piped,
    };
    // the third of three stands upright on his spine
    const spine = from_behind and count == 3 and seat == 2;
    const lone = if (count == 1) turn % 2 else seat;
    const own = row[if (spine) row.len - 1 else lone];
    return .{
        .at = .{ neck[0] + own.x, neck[1] + own.y },
        .deg = -90 + own.deg,
        .seen = own.seen,
    };
}
