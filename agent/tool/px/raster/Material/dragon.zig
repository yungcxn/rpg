//! materials of the body sets on review: the dragon; every name starts with set_dragon_

const Material = @import("../Material.zig");
const palette = @import("palette");

fn shaded(comptime name: []const u8, comptime ramp: []const palette.Color, base: f32) Material {
    return .{ .name = "set_dragon_" ++ name, .ramp = Material.tones(ramp), .base = base };
}

fn light(comptime name: []const u8, comptime color: palette.Color) Material {
    return .{
        .name = "set_dragon_" ++ name,
        .ramp = Material.tones(&.{color}),
        .base = 0.5,
        .detail = true,
    };
}

pub const materials = [_]Material{
    shaded("hide", &.{ .ink, .wine, .wine, .rust }, 0.38),
    shaded("far", &.{.ink}, 0.4),
    shaded("char", &.{ .ink, .ink, .wine, .wine, .rust }, 0.3),
    shaded("night", &.{ .ink, .navy, .navy, .blue }, 0.45),
    shaded("black", &.{ .ink, .ink, .navy, .blue }, 0.45),
    shaded("wing", &.{ .ink, .navy, .purple }, 0.45),
    shaded("wing_deep", &.{ .wine, .purple, .purple, .pink }, 0.45),
    shaded("clay", &.{ .ink, .wine, .rust, .rust, .orange }, 0.3),
    shaded("clay_dark", &.{ .ink, .wine, .wine, .rust, .rust }, 0.36),
    shaded("hide_side", &.{ .wine, .wine, .wine, .rust }, 0.38),
    shaded("char_side", &.{ .ink, .wine, .wine, .wine, .rust }, 0.38),
    shaded("night_side", &.{ .navy, .navy, .navy, .blue }, 0.45),
    shaded("black_side", &.{ .ink, .navy, .navy, .blue }, 0.45),
    shaded("clay_side", &.{ .wine, .wine, .rust, .rust, .orange }, 0.36),
    shaded("clay_dark_side", &.{ .wine, .wine, .wine, .rust, .rust }, 0.36),
    shaded("plum_side", &.{ .wine, .wine, .wine, .purple, .purple }, 0.4),
    shaded("plum_dark_side", &.{ .ink, .wine, .wine, .wine, .purple }, 0.4),
    shaded("storm_side", &.{ .navy, .navy, .blue, .blue, .sky }, 0.36),
    shaded("storm_dark_side", &.{ .ink, .navy, .navy, .navy, .blue }, 0.45),
    shaded("iron", &.{ .navy, .blue, .sky }, 0.45),
    shaded("iron_dark", &.{ .ink, .navy, .blue, .sky }, 0.45),
    shaded("plum", &.{ .ink, .wine, .wine, .purple, .purple }, 0.36),
    shaded("plum_dark", &.{ .ink, .ink, .wine, .wine, .purple }, 0.4),
    shaded("bone", &.{ .rust, .peach, .snow }, 0.5),
    shaded("storm", &.{ .ink, .navy, .blue, .blue, .sky }, 0.36),
    shaded("storm_dark", &.{ .ink, .navy, .navy, .navy, .blue }, 0.4),
    shaded("fin", &.{ .navy, .blue, .sky }, 0.45),
    shaded("horn", &.{ .rust, .orange, .sand }, 0.5),
    shaded("horn_dark", &.{ .ink, .wine, .rust }, 0.5),
    light("claw", .sand),
    light("claw_far", .rust),
    light("claw_pale", .snow),
    light("claw_pale_far", .blue),
    light("lit", .orange),
};

/// two materials whose shared edge is drawn in ink
pub const inked = [_][2][]const u8{};
