//! build helper: a C dependency translated to a zig module
// FIXME: a struct, an option (link_libc, passed its default) and a function for one call in
// build.zig (vk_glfw.h): eight lines of addTranslateC inline in build.zig say it plainly;
// the name cdep_transl is an abbreviation a reader decodes

const std = @import("std");

pub const CDependency = struct {
    import_name: []const u8,
    path: []const u8,
    libs_to_link: []const []const u8,
    link_libc: bool = true,
};

pub fn add_cdep(
    b: *std.Build,
    root_mod: *std.Build.Module,
    cdep: CDependency,
    target: std.Build.ResolvedTarget,
    optimize: std.lang.Optimize,
) void {
    const mod = b.addTranslateC(.{
        .root_source_file = b.path(cdep.path),
        .target = target,
        .optimize = optimize,
        .link_libc = cdep.link_libc,
    });

    for (cdep.libs_to_link) |lib| {
        mod.linkSystemLibrary(lib, .{ .needed = true });
    }

    root_mod.addImport(cdep.import_name, mod.createModule());
}
