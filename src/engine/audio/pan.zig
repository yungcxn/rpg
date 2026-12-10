//! stereo balance range shared by the audio code

// -`side` hard left, 0 middle, `side` hard right
pub const side = 127;

// FIXME: every caller turns these shares into side gains by hand (vol * share / side in
// Mixer.start, call.sound, cricket.add, rustle.start): a gains(vol, pan) [2]i32 here serves
// all four
// the left and right share of a pan, each 0..`side`
pub inline fn sides(pan: i8) [2]i32 {
    const p: i32 = pan;
    return .{ @min(side, side - p), @min(side, side + p) };
}
