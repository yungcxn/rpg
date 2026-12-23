//! materials of the body sets on review: r5_dragon; every name starts with set_r5_dragon_

const Material = @import("../Material.zig");
const palette = @import("palette");

fn shaded(comptime name: []const u8, comptime ramp: []const palette.Color, base: f32) Material {
    return .{ .name = "set_r5_dragon_" ++ name, .ramp = Material.tones(ramp), .base = base };
}

/// as shaded, with a line where it lies over another part
fn limb(comptime name: []const u8, comptime ramp: []const palette.Color, base: f32) Material {
    return .{
        .name = "set_r5_dragon_" ++ name,
        .ramp = Material.tones(ramp),
        .base = base,
        .seam = true,
    };
}

/// one tone whatever way it faces, ink where another part lies over it
fn flat(comptime tone: palette.Color) Material {
    return .{
        .name = "set_r5_dragon_flat_" ++ @tagName(tone),
        .ramp = Material.tones(&.{ .ink, tone }),
        .base = 1.4,
    };
}

pub const materials = [_]Material{
    shaded("hide_a", &.{ .ink, .wine, .purple, .purple }, 0.42),
    limb("limb_a", &.{ .ink, .wine, .purple, .purple }, 0.42),
    limb("far_a", &.{ .ink, .wine, .wine }, 1.0),
    shaded("claw_a", &.{ .ink, .rust, .sand, .sand }, 0.6),
    shaded("hide_b", &.{ .ink, .wine, .wine, .rust }, 0.42),
    limb("limb_b", &.{ .ink, .wine, .wine, .rust }, 0.42),
    limb("far_b", &.{ .ink, .wine, .wine }, 1.0),
    shaded("claw_b", &.{ .ink, .wine, .rust, .rust }, 0.6),
    shaded("hide_c", &.{ .ink, .blue, .sky, .sky, .snow }, 0.42),
    limb("limb_c", &.{ .ink, .blue, .sky, .sky, .snow }, 0.42),
    limb("far_c", &.{ .ink, .navy, .blue }, 1.0),
    shaded("claw_c", &.{ .ink, .sky, .snow, .snow }, 0.6),
    shaded("hide_c2", &.{ .ink, .blue, .sky, .sky }, 0.42),
    shaded("hide_d", &.{ .ink, .navy, .navy, .blue }, 0.42),
    limb("limb_d", &.{ .ink, .navy, .navy, .blue }, 0.42),
    limb("far_d", &.{ .ink, .navy, .navy }, 1.0),
    shaded("claw_d", &.{ .ink, .blue, .sky, .sky }, 0.6),
    shaded("hide_e", &.{ .ink, .wine, .rust, .rust, .orange }, 0.42),
    limb("limb_e", &.{ .ink, .wine, .rust, .rust, .orange }, 0.42),
    limb("far_e", &.{ .ink, .wine, .wine }, 1.0),
    shaded("claw_e", &.{ .ink, .rust, .sand, .sand }, 0.6),
    limb("plate_c", &.{ .ink, .sky, .snow, .snow }, 0.5),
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
