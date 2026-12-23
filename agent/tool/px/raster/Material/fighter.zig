//! materials of the body sets on review: the fighter; every name starts with set_fighter_

const Material = @import("../Material.zig");
const palette = @import("palette");

fn shaded(comptime name: []const u8, comptime ramp: []const palette.Color, base: f32) Material {
    return .{ .name = "set_fighter_" ++ name, .ramp = Material.tones(ramp), .base = base };
}

fn light(comptime name: []const u8, comptime color: palette.Color) Material {
    return .{
        .name = "set_fighter_" ++ name,
        .ramp = Material.tones(&.{color}),
        .base = 0.5,
        .detail = true,
    };
}

pub const materials = [_]Material{
    shaded("hide", &.{ .ink, .wine, .rust }, 0.45),
    light("eye", .sand),
};

/// two materials whose shared edge is drawn in ink
pub const inked = [_][2][]const u8{};
