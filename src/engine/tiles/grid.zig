//! a tile grid of any size: its collision grid and the box tests over it
const shaders_layout = @import("engine:shaders/layout.zig");

const edge_epsilon = 0.001;

pub fn Grid(comptime width: u32, comptime height: u32) type {
    return struct {
        pub const w = width;
        pub const h = height;
        pub const Solid = [w * h]bool;

        pub fn first_solid_in(solid: *const Solid, box: [4]f32) ?[2]i32 {
            const left = tile_of(box[0]);
            const top = tile_of(box[1]);
            const right = tile_of(box[0] + box[2] - edge_epsilon);
            const bottom = tile_of(box[1] + box[3] - edge_epsilon);
            var tile_y = top;
            while (tile_y <= bottom) : (tile_y += 1) {
                var tile_x = left;
                while (tile_x <= right) : (tile_x += 1) {
                    if (is_solid_in(solid, tile_x, tile_y)) return .{ tile_x, tile_y };
                }
            }
            return null;
        }

        pub fn is_solid_in(solid: *const Solid, tile_x: i32, tile_y: i32) bool {
            const outside = tile_x < 0 or tile_y < 0 or tile_x >= w or tile_y >= h;
            if (outside) return true;
            return solid[@as(usize, @intCast(tile_y)) * w + @as(usize, @intCast(tile_x))];
        }
    };
}

pub fn tile_of(px: f32) i32 {
    return @intFromFloat(@floor(px / shaders_layout.tile_px));
}

pub fn tile_pos(t: i32) f32 {
    return @floatFromInt(t * shaders_layout.tile_px);
}
