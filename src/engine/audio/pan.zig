// stereo balance: the middle plays at full on both sides, a hard side silences the other
// pan range: -`side` hard left, 0 middle, `side` hard right
pub const side = 127;

// the left and right share of a pan, each 0..`side`
pub inline fn sides(pan: i8) [2]i32 {
    const p: i32 = pan;
    return .{ @min(side, side - p), @min(side, side + p) };
}
