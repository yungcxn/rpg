//! how the numbers of the alien's limbs lie in their blob (tool/limbs.zig writes, limbs.zig reads)

const std = @import("std");

/// tenths of a px or a degree; wave and aimed in hundredths
pub const Arm = extern struct {
    root: [2]i16,
    heading: i16,
    bend: i16,
    curl: i16,
    length: i16,
    wave: i16,
    drag: i16,
    aimed: i16,
    aim: [2]i16,
    bow: i16,
    flags: Flags,

    pub const Flags = packed struct(u16) {
        /// it hangs to his left as drawn from the front
        left: bool,
        front: bool,
        smears: bool,
        _: u13 = 0,
    };
};

/// tenths of a px, the hip's place across in hundredths
pub const Leg = extern struct {
    hip: [2]i16,
    foot: [2]i16,
    up: i16,
    flags: Flags,

    pub const Flags = packed struct(u16) {
        /// drawn over him
        over: bool,
        led: bool,
        near: bool,
        _: u13 = 0,
    };
};

pub const Frame = extern struct {
    first_arm: u32,
    first_leg: u32,
    /// tenths of a px he stands down the picture from his place
    ground: i16,
    /// hundredths
    ring: i16,
    /// tenths of a px; no_face: he turns his back
    face: [2]i16,
    arms: u8,
    legs: u8,
    /// the arm that holds his fire, no_fire: none does
    fire: u8,
    _: u8 = 0,
};
pub const no_face: i16 = std.math.minInt(i16);
pub const no_fire: u8 = std.math.maxInt(u8);

pub const Clip = extern struct {
    move: [name_bytes]u8,
    first: u32,
    count: u16,
    level: u8,
    /// form_pack.Facing
    facing: u8,
};
pub const name_bytes = 20;

/// the blob: this, the clips, the frames, the arms, the legs
pub const Header = extern struct { stamp: u64, clips: u32, frames: u32, arms: u32, legs: u32 };
pub const Row = struct { Clip, Frame, Arm, Leg };
