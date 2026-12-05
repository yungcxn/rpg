const std = @import("std");
const Rig = @import("Rig.zig");
const Canvas = @import("Canvas.zig");

const Env = @This();

io: std.Io,
arena: std.mem.Allocator,
dir: []const u8,
width: usize = Canvas.width,
height: usize = Canvas.height,

pub const cyborg_spec: Rig.Spec = .{
    .frame_w = 48,
    .center = 24,
    .ground = 46,
    .mark_dx = 8,
    .mark_dy = 8,
};

pub const vampire_spec: Rig.Spec = .{
    .frame_w = 64,
    .center = 32,
    .ground = 46,
    .mark_dx = 16,
    .mark_dy = 8,
};

pub fn rig(env: Env, name: []const u8, spec: Rig.Spec) !Rig {
    const file = try std.fmt.allocPrint(env.arena, "{s}/r_{s}.txt", .{ env.dir, name });
    const text = try std.Io.Dir.cwd().readFileAlloc(env.io, file, env.arena, .unlimited);
    return Rig.load(env.arena, text, spec);
}

pub fn canvas(env: Env, seed: usize) !Canvas {
    return Canvas.init_size(env.arena, seed, env.width, env.height);
}

pub fn dummy(env: Env, c: Canvas, x: f64, y: f64, how: Canvas.Dummy) !void {
    try c.dummy(env.arena, x, y, how);
}

pub fn put(env: Env, r: Rig, c: Canvas, frame: usize, cx: f64, gy: f64, how: Rig.Put) !void {
    try r.put(env.arena, c, frame, cx, gy, how);
}
