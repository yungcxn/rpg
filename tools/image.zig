//! images: the png and gif codecs, image files, palette indices to rgba and back

pub const png = @import("png");
pub const Rgba = png.Rgba;
pub const gif = @import("image/gif.zig");
pub const file = @import("image/file.zig");
pub const palette = @import("image/palette.zig");

test {
    @import("std").testing.refAllDecls(@This());
}
