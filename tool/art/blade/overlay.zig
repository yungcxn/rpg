//! the overlay frame geometry shared by the blade and rake commands

const blade_room = @import("blade_room");

pub const x = 16;
pub const y = 8;
pub const feet = 40;
pub const px = 48;

comptime {
    if (blade_room.frame_px != px) @compileError("the blade cell frames this overlay");
    // draw rounds halves to even: only an even shift draws a spec the same px over
    if (blade_room.room.left % 2 != 0 or blade_room.room.up % 2 != 0) {
        @compileError("an odd room shift");
    }
}
