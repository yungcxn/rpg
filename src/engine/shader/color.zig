//! a palette index as the color written out: in ink and snow on an impact frame

const layout = @import("engine:shader/layout.zig");
const push = @import("engine:shader/push.zig");

// impact frames: pixels brighter than this show in snow, the rest in ink (palette indices)
const impact_split = 0.32;
const impact_light = 15;
const impact_dark = 1;

pub fn out(index: u32) @Vector(4, f32) {
    var color = push.pc.palette[index];
    if (layout.get(layout.Flags, "impact", push.pc.flags) != 0) {
        const bright = layout.luma_of(color) > impact_split;
        color = push.pc.palette[if (bright) impact_light else impact_dark];
    }
    return .{
        @as(f32, @floatFromInt(color >> 16 & 255)) / 255.0,
        @as(f32, @floatFromInt(color >> 8 & 255)) / 255.0,
        @as(f32, @floatFromInt(color & 255)) / 255.0,
        1.0,
    };
}
