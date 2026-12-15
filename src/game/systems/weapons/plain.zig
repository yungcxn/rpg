//! the classes with no system of their own (the form classes): every hook does nothing

const Bite = @import("Bite.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");

pub fn blade(_: *@This(), _: Context, box: ?[4]f32) ?[4]f32 {
    return box;
}
pub fn bite(_: *@This(), _: Context, base: u16, _: ?usize, _: @Vector(2, f32)) Bite {
    return .{ .damage = base };
}
pub fn cut(_: *@This(), _: Context, _: Blow) void {}
pub fn landed(_: *@This(), _: Context, _: [4]f32) void {}
pub fn step(_: *@This(), _: Context, _: ?[4]f32) void {}
pub fn after_mobs(_: *@This(), _: Context) void {}
pub fn reset(_: *@This(), _: Context) void {}
