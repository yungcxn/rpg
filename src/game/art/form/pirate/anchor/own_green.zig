//! weed is green for itself: on sand and paths it keeps the green torn grass does not have there

const std = @import("std");

/// `pen` past the ground's colors, where it has any
pub fn on(pen: anytype) @TypeOf(pen) {
    if (comptime std.meta.hasMethod(@TypeOf(pen), "own_green")) return pen.own_green();
    if (comptime !@hasField(@TypeOf(pen), "remap")) return pen;
    var out = pen;
    out.remap = null;
    return out;
}
