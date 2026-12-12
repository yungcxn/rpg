//! build helper: every *_vertex.zig and *_fragment.zig of the shaders/ dir to spirv

const std = @import("std");

const dir = "src/engine/Renderer/shaders/";
// each importable as <name>_shader
const stages = [_][]const u8{ "_vertex.zig", "_fragment.zig" };

pub fn build(
    b: *std.Build,
    root_mod: *std.Build.Module,
    optimize: std.lang.Optimize,
) void {
    const spirv_target = b.resolveTargetQuery(.{
        .cpu_arch = .spirv32,
        .cpu_model = .{ .explicit = &std.Target.spirv.cpu.vulkan_v1_2 },
        .os_tag = .vulkan,
        .ofmt = .spirv,
    });
    var shaders = b.root.openDir(b.graph.io, dir, .{ .iterate = true }) catch
        @panic("no " ++ dir);
    defer shaders.close(b.graph.io);
    var files = shaders.iterate();
    while (files.next(b.graph.io) catch @panic(dir)) |file| {
        const entry = for (stages) |stage| {
            if (std.mem.endsWith(u8, file.name, stage)) break true;
        } else false;
        if (!entry) continue;
        const name = b.dupe(file.name[0 .. file.name.len - ".zig".len]);
        const obj = b.addObject(.{
            .name = name,
            .root_module = b.createModule(.{
                .root_source_file = b.path(b.fmt("{s}{s}", .{ dir, file.name })),
                .target = spirv_target,
                .optimize = optimize,
            }),
            .use_llvm = false, // spir v backend does not support llvm currently
            .use_lld = false,
        });
        const spv = obj.getEmittedBin();
        root_mod.addAnonymousImport(b.fmt("{s}_shader", .{name}), .{ .root_source_file = spv });
    }
}
