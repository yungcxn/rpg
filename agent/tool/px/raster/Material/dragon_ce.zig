//! materials of the body sets on review: dragon_ce; every name starts with set_dragon_ce_

const Material = @import("../Material.zig");
const palette = @import("palette");

fn shaded(comptime name: []const u8, comptime ramp: []const palette.Color, base: f32) Material {
    return .{ .name = "set_dragon_ce_" ++ name, .ramp = Material.tones(ramp), .base = base };
}

fn dot(comptime name: []const u8, comptime color: palette.Color) Material {
    return .{
        .name = "set_dragon_ce_px_" ++ name,
        .ramp = Material.tones(&.{color}),
        .base = 0.5,
        .detail = true,
        .free = true,
    };
}

fn sheet(
    comptime name: []const u8,
    comptime edge: palette.Color,
    comptime color: palette.Color,
) Material {
    return .{
        .name = "set_dragon_ce_flat_" ++ name,
        .ramp = Material.tones(&.{ edge, color, color, color }),
        .base = 0.9,
        .free = true,
    };
}

pub const materials = [_]Material{
    dot("k", .ink),
    dot("w", .wine),
    dot("n", .navy),
    dot("r", .red),
    dot("u", .rust),
    dot("o", .orange),
    dot("s", .sand),
    dot("p", .purple),
    dot("b", .blue),
    dot("i", .pink),
    dot("y", .sky),
    dot("W", .snow),
    sheet("k", .ink, .ink),
    sheet("w", .ink, .wine),
    sheet("n", .ink, .navy),
    sheet("r", .ink, .red),
    sheet("u", .ink, .rust),
    sheet("o", .ink, .orange),
    sheet("s", .rust, .sand),
    sheet("p", .ink, .purple),
    sheet("b", .ink, .blue),
    sheet("i", .ink, .pink),
    sheet("y", .navy, .sky),
    sheet("W", .navy, .snow),
    shaded("b", &.{ .ink, .navy, .blue, .blue, .sky }, 0.42),
    shaded("n", &.{ .ink, .navy, .navy, .blue }, 0.42),
    shaded("k", &.{ .ink, .ink, .wine, .wine }, 0.42),
    shaded("s", &.{ .wine, .rust, .sand, .sand }, 0.5),
    shaded("w", &.{ .ink, .wine, .wine, .rust }, 0.42),
    shaded("p", &.{ .ink, .wine, .purple, .purple, .pink }, 0.42),
    shaded("y", &.{ .navy, .blue, .sky, .sky, .snow }, 0.4),
    shaded("u", &.{ .ink, .wine, .rust, .rust, .orange }, 0.42),
    shaded("dune", &.{ .wine, .rust, .rust, .sand, .sand }, 0.4),
    shaded("bone", &.{ .wine, .rust, .sand, .snow }, 0.5),
    shaded("ivory", &.{ .wine, .rust, .sand, .snow, .snow }, 0.56),
};

pub const inked = [_][2][]const u8{};
