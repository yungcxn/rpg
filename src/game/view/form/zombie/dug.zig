//! what he tears out of the ground, in the colours of the ground he tore it out of

const form_pack = @import("form_pack");
const bare_ground = @import("../pirate/bare_ground.zig");

/// `mark`, one that lies on the ground at `at`, world px
pub fn piece(mark: form_pack.Piece, at: [2]f32) form_pack.Piece {
    return if (bare_ground.is_bare(.{ at[0], at[1] })) mark.on_bare_ground() else mark;
}
