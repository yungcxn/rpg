//! build helper: every *_vertex.zig and *_fragment.zig of the engine's shader/ dir to spirv

const std = @import("std");

const engine = @import("engine.zig");

// each embeddable as <name>_shader; host is the target-less engine table (tool/engine.zig)
pub fn build(
    b: *std.Build,
    files: []const engine.File,
    host: engine.Table,
    optimize: std.lang.Optimize,
) []const engine.Embed {
    const spirv_target = b.resolveTargetQuery(.{
        .cpu_arch = .spirv32,
        .cpu_model = .{ .explicit = &std.Target.spirv.cpu.vulkan_v1_2 },
        .cpu_features_add = std.Target.spirv.featureSet(&.{.demote_to_helper_invocation}),
        .os_tag = .vulkan,
        .ofmt = .spirv,
    });
    var embeds: std.ArrayList(engine.Embed) = .empty;
    for (files) |file| {
        if (!engine.shader_root(file.path)) continue;
        const name = std.fs.path.stem(file.path);
        const root_module = b.createModule(.{
            .root_source_file = b.path(b.fmt("src/engine/{s}", .{file.path})),
            .target = spirv_target,
            .optimize = optimize,
        });
        engine.link(root_module, file, host, .{});
        const obj = b.addObject(.{
            .name = name,
            .root_module = root_module,
            .use_llvm = false, // spir v backend does not support llvm currently
            .use_lld = false,
        });
        embeds.append(b.allocator, .{
            .name = b.fmt("{s}_shader", .{name}),
            .file = obj.getEmittedBin(),
        }) catch @panic("OOM");
    }
    return embeds.items;
}
