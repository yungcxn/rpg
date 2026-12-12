//! a tile grid of any size: its collision grid and the box tests over it
const frame = @import("../frame.zig");
const layout = @import("../Renderer/shaders/layout.zig");

const edge_epsilon = 0.001;

pub fn Grid(comptime width: u32, comptime height: u32) type {
    return struct {
        pub const w = width;
        pub const h = height;
        pub const Solid = [w * h]bool;

        pub fn first_solid_in(solid: *const Solid, box: [4]f32) ?[2]i32 {
            const tx0 = tile_of(box[0]);
            const ty0 = tile_of(box[1]);
            const tx1 = tile_of(box[0] + box[2] - edge_epsilon);
            const ty1 = tile_of(box[1] + box[3] - edge_epsilon);
            var ty = ty0;
            while (ty <= ty1) : (ty += 1) {
                var tx = tx0;
                while (tx <= tx1) : (tx += 1) if (is_solid_in(solid, tx, ty)) return .{ tx, ty };
            }
            return null;
        }

        pub fn is_solid_in(solid: *const Solid, tx: i32, ty: i32) bool {
            if (tx < 0 or ty < 0 or tx >= w or ty >= h) return true;
            return solid[@as(usize, @intCast(ty)) * w + @as(usize, @intCast(tx))];
        }
    };
}

pub fn tile_of(px: f32) i32 {
    return @intFromFloat(@floor(px / layout.tile_px));
}

pub fn tile_pos(t: i32) f32 {
    return @floatFromInt(t * layout.tile_px);
}
