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

/// the pan of a source `dx` px to the right: `widest` of the way to a side at `full_px` and past
pub fn of_offset(dx: f32, full_px: f32, widest: f32) i8 {
    const pan = @max(-1, @min(dx / full_px, 1)) * widest * side;
    return @intFromFloat(@round(pan));
}
