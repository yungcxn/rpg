// light pass: one triangle covering the viewport, the fragment shader does the work
const spv = @import("std").spirv;

export fn main() callconv(.spirv_vertex) void {
    const vid = spv.vertex_index;
    const x: f32 = if (vid == 1) 3.0 else -1.0;
    const y: f32 = if (vid == 2) 3.0 else -1.0;
    spv.position_out.* = .{ x, y, 0.0, 1.0 };
}
