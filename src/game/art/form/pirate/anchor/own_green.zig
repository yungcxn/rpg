//! weed is green for itself: on sand and paths it keeps the green torn grass does not have there

/// `pen` past the ground's colors, where it has any
pub fn on(pen: anytype) @TypeOf(pen) {
    if (comptime !@hasField(@TypeOf(pen), "remap")) return pen;
    var out = pen;
    out.remap = null;
    return out;
}
