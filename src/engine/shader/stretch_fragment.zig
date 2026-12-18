//! stretch pass fragment shader: the lit art image onto the screen, nearest, camera shifted

const layout = @import("engine:shader/layout.zig");
const fetch = @import("engine:shader/fetch.zig");
const push = @import("engine:shader/push.zig");

const lit = @extern(*addrspace(.constant) fetch.Image(f32), .{
    .name = "lit",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = layout.binding_lit } },
});
const out_color = @extern(*addrspace(.output) @Vector(4, f32), .{
    .name = "out_color",
    .decoration = .{ .location = 0 },
});

// the camera's fraction of an art px shifts the image, so the world scrolls smoothly while
// everything in it stands on whole art pixels
export fn main() callconv(.{ .spirv_fragment = .{} }) void {
    const fc = @import("std").spirv.frag_coord;
    const fraction = @as(@Vector(2, f32), push.pc.cam) - layout.art_origin(push.pc.cam);
    const x = @floor((fc[0] - push.pc.viewport_x) / push.pc.scale + fraction[0]);
    const y = @floor((fc[1] - push.pc.viewport_y) / push.pc.scale + fraction[1]);
    out_color.* = fetch.texel(f32, lit, .{ @intFromFloat(x), @intFromFloat(y) });
}
