//! the rigs and canvas a form's strip is drawn with

const std = @import("std");
const Rig = @import("Rig.zig");
const Canvas = @import("Canvas.zig");

const Env = @This();

pub const make_command = "zig run agent/tools/kitframes.zig";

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
    const text = std.Io.Dir.cwd().readFileAlloc(env.io, file, env.arena, .unlimited) catch |e| {
        std.debug.print("px page: cannot read {s} ({t}); make the kit frames with: {s}\n", .{
            file, e, make_command,
        });
        std.process.exit(1);
    };
    return Rig.load(env.arena, text, spec);
}

pub fn canvas(env: Env, seed: usize) !Canvas {
    return Canvas.init_size(env.arena, seed, env.width, env.height);
}

// FIXME: dummy and put only pass env.arena on to Canvas and Rig: callers call those directly
pub fn dummy(env: Env, c: Canvas, x: f64, y: f64, how: Canvas.Dummy) !void {
    try c.dummy(env.arena, x, y, how);
}

pub fn put(env: Env, r: Rig, c: Canvas, frame: usize, cx: f64, gy: f64, how: Rig.Put) !void {
    try r.put(env.arena, c, frame, cx, gy, how);
}
