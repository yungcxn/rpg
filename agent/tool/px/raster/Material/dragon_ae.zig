//! materials of the body sets on review: dragon_ae; every name starts with set_dragon_ae_

const Material = @import("../Material.zig");
const palette = @import("palette");

fn shaded(comptime name: []const u8, comptime ramp: []const palette.Color, base: f32) Material {
    return .{ .name = "set_dragon_ae_" ++ name, .ramp = Material.tones(ramp), .base = base };
}

/// as shaded, with a line where it lies over another part
fn limb(comptime name: []const u8, comptime ramp: []const palette.Color, base: f32) Material {
    return .{
        .name = "set_dragon_ae_" ++ name,
        .ramp = Material.tones(ramp),
        .base = base,
        .seam = true,
    };
}

/// one tone whatever way it faces, ink where another part lies over it
fn flat(comptime tone: palette.Color) Material {
    return .{
        .name = "set_dragon_ae_flat_" ++ @tagName(tone),
        .ramp = Material.tones(&.{ .ink, tone }),
        .base = 1.4,
    };
}

pub const materials = [_]Material{
    shaded("red", &.{ .ink, .wine, .red, .red, .orange }, 0.4),
    limb("red_limb", &.{ .ink, .wine, .red, .red, .red }, 0.4),
    limb("red_far", &.{ .ink, .wine, .wine }, 0.5),
    shaded("purple", &.{ .ink, .wine, .purple, .purple }, 0.36),
    limb("purple_limb", &.{ .ink, .wine, .purple, .purple }, 0.36),
    limb("purple_far", &.{ .ink, .wine, .wine }, 0.5),
    shaded("navy", &.{ .ink, .navy, .blue, .blue, .sky }, 0.36),
    limb("navy_limb", &.{ .ink, .navy, .blue, .blue, .sky }, 0.36),
    limb("navy_far", &.{ .ink, .navy, .navy }, 0.5),
    shaded("bone", &.{ .ink, .rust, .sand, .sand, .snow }, 0.45),
    shaded("bone_dim", &.{ .ink, .rust, .sand, .sand }, 0.45),
    shaded("snowy", &.{ .ink, .sand, .snow, .snow }, 0.6),
    flat(.wine),
    flat(.red),
    flat(.rust),
    flat(.orange),
    flat(.sand),
    flat(.navy),
    flat(.blue),
    flat(.sky),
    flat(.purple),
    flat(.pink),
    flat(.ink),
    flat(.snow),
    flat(.peach),
};

pub const inked = [_][2][]const u8{};
