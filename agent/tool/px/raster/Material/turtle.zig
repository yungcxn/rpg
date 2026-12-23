//! materials of the body sets on review: the turtle; every name starts with set_turtle_

const Material = @import("../Material.zig");
const Color = @import("palette").Color;

fn of(comptime name: []const u8, comptime ramp: []const Color, base: f32) Material {
    return .{ .name = "set_turtle_" ++ name, .ramp = Material.tones(ramp), .base = base };
}

fn plated(comptime name: []const u8, comptime ramp: []const Color, base: f32) Material {
    var m = of(name, ramp, base);
    m.seam = true;
    return m;
}

fn light(comptime name: []const u8, comptime color: Color) Material {
    var m = of(name, &.{color}, 0.5);
    m.detail = true;
    return m;
}

pub const materials = [_]Material{
    light("claw", .sand),
    of("far", &.{ .ink, .ink, .navy }, 0.5),
    of("hide1", &.{ .ink, .navy, .navy, .blue, .blue }, 0.42),
    of("hide2", &.{ .ink, .navy, .navy, .blue, .blue }, 0.42),
    of("hide3", &.{ .ink, .navy, .navy, .blue }, 0.42),
    of("bronze1", &.{ .ink, .wine, .rust, .rust }, 0.5),
    of("bronze2", &.{ .ink, .wine, .rust, .orange }, 0.42),
    of("bronze3", &.{ .ink, .wine, .wine, .rust }, 0.46),
    of("lip1", &.{ .ink, .wine, .rust, .orange }, 0.5),
    of("lip2", &.{ .ink, .wine, .rust, .orange }, 0.5),
    of("lip3", &.{ .ink, .rust, .orange, .sand }, 0.5),
    plated("belly1", &.{ .wine, .rust, .rust, .sand }, 0.5),
    plated("belly2", &.{ .wine, .rust, .rust, .sand }, 0.5),
    plated("belly3", &.{ .ink, .wine, .rust, .sand }, 0.5),
};

pub const inked = [_][2][]const u8{};
