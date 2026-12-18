//! the lights ubo the fragment shaders read: point lights and the palette remaps

const layout = @import("engine:shader/layout.zig");

pub const buffer = @extern(*addrspace(.uniform) layout.Lights, .{
    .name = "lights",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = layout.binding_lights } },
});

// palette index `index` under status tint `tint` (Cell.tint, 0 none)
pub fn tinted(tint: u32, index: u32) u32 {
    return buffer.remaps.tints[tint].get(index);
}

// the warm counterpart of palette index `index`
pub fn warm_of(index: u32) u32 {
    return buffer.remaps.warm.get(index);
}
