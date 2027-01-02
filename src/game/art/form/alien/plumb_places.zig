//! where Plumb's stone, his splinters and the light between his pieces are on every frame

// written beside his sheets, assets/alien/plumb_<level>.num.txt, lines a frame, each opens with
// `<move> <facing> <frame>`:
//   stone <x> <ground y> <up> <angle> <gap> <squash> <lights> <before him> <clock> <land>
//   cord <x y> <x y> <sag>: from the hand that holds it to the stone
//   glow <x y> <x y> <out>, tie <x y> <x y>: the light between two pieces, in a stretched arm
//   needle <n> <x y> <angle> <long> <broad> <spin> <before him>: a splinter
//   smear ..: the stone swings; streak <n> ..: splinter n is too fast for the eye
//   px ..: how much it all comes to, for who reads the file
// tool/plumb_places.zig bakes them
pub const levels = 3;
pub const facings = 3;
pub const name_bytes = 20;
pub const most_needles = 5;

/// px round his feet in tenths, y down, degrees in tenths, `gap` and `squash` in hundredths
pub const Stone = struct {
    at: [2]i16,
    up: i16,
    angle: i16,
    gap: i16,
    squash: i16,
    hand: [2]i16,
    sag: i16,
    lights: bool,
    before: bool,
    swings: bool,
};
pub const Needle = struct {
    at: [2]i16,
    angle: i16,
    long: i16,
    broad: i16,
    spin: i16,
    before: bool,
    streaks: bool,
};
pub const Glow = struct { from: [2]i16, to: [2]i16, out: u8 };
pub const Tie = struct { from: [2]i16, to: [2]i16 };

/// what lies in the lists from here on, as long as the next frame's begins
pub const Lists = struct { needles: u16, glows: u16, ties: u16 };
/// `facing` of form_pack
pub const Clip = struct { move: [name_bytes]u8, level: u8, facing: u8, first: u16, count: u16 };

pub const Blob = struct {
    clips: []const Clip,
    stones: []const Stone,
    lists: []const Lists,
    needles: []const Needle,
    glows: []const Glow,
    ties: []const Tie,
};

pub fn kept(number: f64, comptime scale: f64) i16 {
    return @intFromFloat(@round(number * scale));
}

pub fn tenths(whole: [2]i16) [2]f64 {
    return .{ of(whole[0], 10), of(whole[1], 10) };
}

pub fn of(whole: i16, comptime scale: f64) f64 {
    return @as(f64, @floatFromInt(whole)) / scale;
}
