//! build helper: compiles the shader files to spirv, each importable as <name>_shader

const std = @import("std");

// shaders in src/engine/renderers/vk/spirv/, each becomes the import "<name>_shader"
const shaders = [_][]const u8{
    "scene_vertex",
    "scene_fragment",
    "light_vertex",
    "light_fragment",
    "shadow_vertex",
    "shadow_fragment",
};
const dir = "src/engine/renderers/vk/spirv/";

// to be used by main `build.zig`, before installing the artifact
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
    inline for (shaders) |name| {
        const obj = b.addObject(.{
            .name = name,
            .root_module = b.createModule(.{
                .root_source_file = b.path(dir ++ name ++ ".zig"),
                .target = spirv_target,
                .optimize = optimize,
            }),
            .use_llvm = false, // spir v backend does not support llvm currently
            .use_lld = false,
        });
        const spv = obj.getEmittedBin();
        root_mod.addAnonymousImport(name ++ "_shader", .{ .root_source_file = spv });
    }
}
