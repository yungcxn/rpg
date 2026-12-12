//! stereo balance range shared by the audio code

// -`side` hard left, 0 middle, `side` hard right
pub const side = 127;

// the left and right share of a pan, each 0..`side`
pub inline fn sides(pan: i8) [2]i32 {
    const p: i32 = pan;
    return .{ @min(side, side - p), @min(side, side + p) };
}

/// `vol` split into the left and right gain of a pan
pub fn gains(vol: i32, pan: i8) [2]i32 {
    const shares = sides(@max(pan, -side));
    return .{ @divTrunc(vol * shares[0], side), @divTrunc(vol * shares[1], side) };
}
