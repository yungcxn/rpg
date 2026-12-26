//! the saber's ticks: when each cut bites, how long a blade is, as in the strips it was picked from

// a strip's frame is two ticks; a bite holds the world for three of them, so what lies between two
// bites is that much shorter here
const std = @import("std");

/// ticks a bite holds the world, the one that lets go
pub const stop = 3;
pub const levels = 3;
/// ticks a blade is on its way before its first bite
pub const swings = 2;

/// the ticks a cut bites at, the last one lets go; `frames`: the strip's, from bite to bite
fn bites(comptime first: u16, comptime frames: []const u16) []const u16 {
    return comptime blk: {
        var out: [frames.len + 1]u16 = undefined;
        out[0] = first;
        for (frames, out[0..frames.len], out[1..]) |gap, from, *to| to.* = from + 2 * gap - stop;
        const own = out;
        break :blk &own;
    };
}

/// ahead and up, a px of a blade that stands at so many degrees
fn ways(comptime degrees: []const f64) [degrees.len][2]f32 {
    return comptime blk: {
        var out: [degrees.len][2]f32 = undefined;
        for (degrees, &out) |deg, *way| {
            const angle = std.math.degreesToRadians(deg);
            way.* = .{ @floatCast(@cos(angle)), @floatCast(-@sin(angle)) };
        }
        break :blk out;
    };
}

const ByLevel = [levels][]const u16;

/// the chop and the chop back
pub const chop: ByLevel = .{
    bites(10, &.{7}), bites(10, &.{ 5, 6 }), bites(10, &.{ 4, 4, 5 }),
};
/// he dashes in the ticks before the first bite
pub const dash = 4;
pub const lance: ByLevel = .{
    bites(14, &.{ 5, 7 }), bites(14, &.{ 5, 5, 6 }), bites(14, &.{ 4, 4, 4, 5 }),
};
/// ticks he hangs on in a cut's last bite before the next press may follow
pub const hangs = 8;

/// held: from bite to bite; let go: drawn back so long, then the last one
pub const saw_beat = 2 * 5 - stop;
pub const tear = 8;
pub const slides = [2]u16{ 10, 18 };
pub const slides_px = 11;

/// a heavy's bites pressed and held to the full. its move is as long as the longest: a shorter one
/// goes on from its last small bite to the last of all at once (`slot`)
pub const Heavy = struct {
    tap: ByLevel,
    full: ByLevel,
    slot: u16,

    pub fn of(heavy: *const Heavy, level: usize, notch: u2) []const u16 {
        return if (notch == full_notch) heavy.full[level] else heavy.tap[level];
    }
};
pub const full_notch = 3;

const cleave_tap = bites(26, &.{ 2, 3, 5 });
pub const cleave: Heavy = .{
    .tap = @splat(cleave_tap),
    .full = .{ cleave_tap, bites(26, &.{ 2, 3, 4, 4 }), bites(26, &.{ 2, 3, 4, 4 }) },
    .slot = 40,
};
/// a spear's way into the next foe, the ticks a crown stands, small and great
pub const spear = 6;
pub const crowns = [2]u16{ 10, 12 };

pub const rise: Heavy = .{
    .tap = @splat(bites(28, &.{ 2, 3, 4 })),
    .full = @splat(bites(28, &.{ 2, 3, 4, 5 })),
    .slot = 44,
};
/// degrees the blade stands at by the rise's bites, 0 ahead, -90 up: the first level lifts it less;
/// as the last one lets go
pub const rise_turns = [2][4]f64{ .{ 28, 4, -12, -17 }, .{ 28, 4, -24, -29 } };
pub const rise_out = -66;
/// he turns the blade down over the foe, falls, tears it out
pub const Fall = struct {
    pub const over = 10;
    pub const lands = 16;
    pub const levers = 22;
    pub const torn = 28;
    pub const total = 42;
};
/// into a small foe on its back, into a big one's foot
pub const nails = [_]u16{ 16, 17, 18 };
pub const foot_tap = [_]u16{16};
pub const foot_full = [_]u16{ 16, 17, 20 };
/// ticks the splinter holds the foot
pub const pinned = [2]u16{ 20, 32 };
/// the nailed one heaved over his head and down on the next, then the ring in the ground
pub const slam = 18;
/// degrees the blade stands at each tick until then
pub const heave = [slam]f64{
    4, 4, 0, -20, -47, -61, -73, -84, -92, -96, -96, -96, -96, -95, -86, -66, -38, -8,
};
pub const heaved = ways(&heave);
pub const lifted = [2][4][2]f32{ ways(&rise_turns[0]), ways(&rise_turns[1]) };
pub const let_out = ways(&.{rise_out})[0];
pub const ring = 20;

pub const winds = 10;
/// into a small one under the wheel, bite to bite; into a big one's front, pressed and held
pub const teeth = [_]u16{ 2, 4 };
pub const grind_tap = [_]u16{ 7, 5, 3 };
pub const grind_full = [_]u16{ 9, 5, 3, 3, 1, 1, 1 };
/// thrown off a big one: pressed, held, held at the last level
pub const off = [3]u16{ 12, 16, 24 };
/// how long the chop out of the wheel is: held at the last level it bites twice
pub fn bites_twice(level: usize, notch: u2) bool {
    return level == levels - 1 and notch == full_notch;
}
pub fn chop_grown(level: usize, notch: u2) f32 {
    return if (bites_twice(level, notch)) longest[level] else 1.25;
}
/// the long chop's second bite
pub const again = 5;

pub const hew: Heavy = .{
    .tap = @splat(bites(20, &.{ 3, 4, 7 })),
    .full = @splat(bites(20, &.{ 3, 4, 4, 7 })),
    .slot = 44,
};
/// after the boot he turns: behind him, then before him
pub const turns_after = 3;
pub const turn_back = 2;
pub const turn_front = 6;

/// ticks of a hold until the blade grows a notch
pub const notches = [full_notch]u16{ 2, 12, 22 };

pub fn notch_of(held_ticks: u32) u2 {
    var out: u2 = 0;
    for (notches) |from| out += @intFromBool(held_ticks >= from);
    return out;
}

/// px from his fist to the blade's point as it is in the light
pub const blades = [levels]f64{ 16, 19, 24 };
/// px from his feet to his fist as a cut lets go
const fist_px = 5;
/// px its smear is wider than the blade, how much more as the last bite lets it go
pub const rim = 2;
pub fn loosens(level: usize) f64 {
    return @floatFromInt(3 + level);
}
// px from his feet to where a body sits on it: the hilt and `lengths` times what it has grown
const lengths = [levels]f32{ 11, 14, 18 };
const hilt = 10;
const longest = [levels]f32{ 1.7, 1.75, 1.8 };

/// how long the blade is drawn, 1 its length in the light: `tap` pressed, more a notch
pub fn grown(level: usize, tap: f32, notch: u2) f32 {
    const share = @as(f32, @floatFromInt(notch)) / full_notch;
    return tap + (longest[level] - tap) * share;
}

/// px from his feet to where its light ends: what that touches is struck
pub fn reach(level: usize, long: f32) i32 {
    return @intFromFloat(@round(fist_px + rim + blades[level] * long + loosens(level)));
}

/// px ahead of him the middle of a body on the blade is, the point goes into the soil there
pub fn sits(level: usize, long: f32) i32 {
    return @intFromFloat(@round(hilt + lengths[level] * long));
}

/// px the hew's level sweep is wide by the notch, the turn after it more
pub fn sweep(notch: u2) f64 {
    return 26 + 7 * @as(f64, @floatFromInt(notch)) / full_notch;
}
pub const turns_wider = 1.3;

test "a cut's bites: the strip's frames less the stops; held never fewer or softer spaced" {
    const t = std.testing;
    try t.expectEqualSlices(u16, &.{ 10, 21 }, chop[0]);
    try t.expectEqualSlices(u16, &.{ 10, 15, 20, 27 }, chop[2]);
    try t.expectEqualSlices(u16, &.{ 26, 27, 30, 35, 40 }, cleave.full[2]);
    for ([_]*const Heavy{ &cleave, &rise, &hew }) |heavy| for (0..levels) |level| {
        try t.expect(heavy.full[level].len >= heavy.tap[level].len);
        for ([_][]const u16{ heavy.tap[level], heavy.full[level] }) |own| {
            try t.expect(own[own.len - 1] <= heavy.slot);
        }
    };
    try t.expectEqual(0, notch_of(1));
    try t.expectEqual(full_notch, notch_of(400));
    for (0..levels) |level| {
        try t.expect(reach(level, grown(level, 1.35, 3)) > reach(level, grown(level, 1.35, 0)));
        for ([_]f32{ 1, 1.25, 1.8 }) |long| try t.expect(sits(level, long) < reach(level, long));
    }
}
