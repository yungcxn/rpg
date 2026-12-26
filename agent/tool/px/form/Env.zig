//! the rigs and canvas a form's strip is drawn with

const std = @import("std");
const FormRig = @import("Rig.zig");
const Canvas = @import("Canvas.zig");

const Env = @This();

pub const make_command = "zig build px -- kitframes";

io: std.Io,
arena: std.mem.Allocator,
dir: []const u8,
width: usize = Canvas.width,
height: usize = Canvas.height,

pub const cyborg_spec: FormRig.Spec = .{
    .frame_w = 48,
    .center = 24,
    .ground = 46,
    .mark_dx = 8,
    .mark_dy = 8,
};

pub const vampire_spec: FormRig.Spec = .{
    .frame_w = 64,
    .center = 32,
    .ground = 46,
    .mark_dx = 16,
    .mark_dy = 8,
};

pub fn rig(env: Env, name: []const u8, spec: FormRig.Spec) !FormRig {
    const file = try std.fmt.allocPrint(env.arena, "{s}/r_{s}.txt", .{ env.dir, name });
    const text = std.Io.Dir.cwd().readFileAlloc(env.io, file, env.arena, .unlimited) catch |e| {
        std.debug.print("px page: cannot read {s} ({t}); make the kit frames with: {s}\n", .{
            file, e, make_command,
        });
        return error.Failed;
    };
    return FormRig.load(env.arena, text, spec);
}

pub fn canvas(env: Env, seed: usize) !Canvas {
    return Canvas.init_size(env.arena, seed, env.width, env.height);
}
