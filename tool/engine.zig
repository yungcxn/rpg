//! build helper: every src/engine file a module named engine:<path>, its imports read from its code

const std = @import("std");

const root = "src/engine/";
const prefix = "engine:";

pub const File = struct {
    // below src/engine
    path: []const u8,
    code: []const u8,
};

// every .zig file under src/engine, sorted by path; each folder and file a configure input, so
// a new, moved or changed engine file reconfigures the build (its modules and imports)
pub fn walk(b: *std.Build) []const File {
    const io = b.graph.io;
    var dir = b.root.openDir(io, root, .{ .iterate = true }) catch |err|
        std.debug.panic("{s}: {t}", .{ root, err });
    defer dir.close(io);
    var walker = dir.walk(b.allocator) catch @panic("OOM");
    defer walker.deinit();
    b.dependOnDirectoryContents(b.path(root));
    var files: std.ArrayList(File) = .empty;
    while (walker.next(io) catch |err| std.debug.panic("{s}: {t}", .{ root, err })) |entry| {
        const path = b.fmt("{s}{s}", .{ root, entry.path });
        if (entry.kind == .directory) b.dependOnDirectoryContents(b.path(path));
        if (entry.kind != .file or !std.mem.endsWith(u8, entry.basename, ".zig")) continue;
        b.dependOnFileContents(b.path(path));
        const code = dir.readFileAlloc(io, entry.path, b.allocator, .unlimited) catch |err|
            std.debug.panic("{s}{s}: {t}", .{ root, entry.path, err });
        // imports name files with '/', the walker yields the os separator
        const below = b.dupe(entry.path);
        std.mem.replaceScalar(u8, @constCast(below), '\\', '/');
        files.append(b.allocator, .{ .path = below, .code = code }) catch @panic("OOM");
    }
    std.mem.sort(File, files.items, {}, struct {
        fn less(_: void, x: File, y: File) bool {
            return std.mem.lessThan(u8, x.path, y.path);
        }
    }.less);
    return files.items;
}

// a shader's entry file roots its own spirv build (tool/shader.zig), never a table module
pub fn shader_root(path: []const u8) bool {
    return std.mem.endsWith(u8, path, "_vertex.zig") or std.mem.endsWith(u8, path, "_fragment.zig");
}

pub const Embed =
    struct { name: []const u8, file: std.Build.LazyPath };

pub const Options = struct {
    // null inherits the root compile's (the host tools, the spirv shaders)
    target: ?std.Build.ResolvedTarget = null,
    optimize: ?std.lang.Optimize = null,
    link_libc: ?bool = null,
    // module names an engine file may import or embed besides engine:<path>; a name a table
    // lacks is left out (analysis is lazy: the host table never reaches the vulkan code)
    imports: []const std.Build.Module.Import = &.{},
    embeds: []const Embed = &.{},
};

pub const Table = struct {
    // engine:<path> for every file but the shader entries
    imports: []const std.Build.Module.Import,
    // the modules of the files with a test block: each roots its own test binary, as a test
    // binary runs only its root module's tests (kb/design/code.txt engine)
    tested: []const *std.Build.Module,

    pub fn get(made: Table, path: []const u8) std.Build.Module.Import {
        for (made.imports) |import| {
            if (std.mem.eql(u8, import.name[prefix.len..], path)) return import;
        }
        std.debug.panic("no engine file {s}{s}", .{ root, path });
    }
};

// every engine:<path> name, for a root whose code may import any engine file
pub fn import_all(made: Table, module: *std.Build.Module) void {
    for (made.imports) |import| module.addImport(import.name, import.module);
}

pub fn table(b: *std.Build, files: []const File, options: Options) Table {
    var imports: std.ArrayList(std.Build.Module.Import) = .empty;
    var tested: std.ArrayList(*std.Build.Module) = .empty;
    for (files) |file| {
        if (shader_root(file.path)) continue;
        const module = b.createModule(.{
            .root_source_file = b.path(b.fmt("{s}{s}", .{ root, file.path })),
            .target = options.target,
            .optimize = options.optimize,
            .link_libc = options.link_libc,
        });
        const name = b.fmt("{s}{s}", .{ prefix, file.path });
        imports.append(b.allocator, .{ .name = name, .module = module }) catch @panic("OOM");
        if (std.mem.startsWith(u8, file.code, "test ") or
            std.mem.indexOf(u8, file.code, "\ntest ") != null)
        {
            tested.append(b.allocator, module) catch @panic("OOM");
        }
    }
    const made: Table = .{ .imports = imports.items, .tested = tested.items };
    var index: usize = 0;
    for (files) |file| {
        if (shader_root(file.path)) continue;
        link(made.imports[index].module, file, made, options);
        index += 1;
    }
    return made;
}

// adds what the file's @import and @embedFile names ask for; a relative import of a .zig file
// fails the build (one file in two modules: kb/design/code.txt engine)
pub fn link(module: *std.Build.Module, file: File, made: Table, options: Options) void {
    var rest = file.code;
    while (std.mem.indexOfScalar(u8, rest, '@')) |at| {
        rest = rest[at + 1 ..];
        const embed = std.mem.startsWith(u8, rest, "embedFile(\"");
        if (!embed and !std.mem.startsWith(u8, rest, "import(\"")) continue;
        const start = std.mem.indexOfScalar(u8, rest, '"').? + 1;
        const end = start + (std.mem.indexOfScalar(u8, rest[start..], '"') orelse continue);
        const name = rest[start..end];
        rest = rest[end..];
        if (embed) {
            for (options.embeds) |blob| if (std.mem.eql(u8, blob.name, name)) {
                module.addAnonymousImport(name, .{ .root_source_file = blob.file });
            };
        } else if (std.mem.startsWith(u8, name, prefix)) {
            const import = made.get(name[prefix.len..]);
            module.addImport(import.name, import.module);
        } else if (std.mem.endsWith(u8, name, ".zig")) {
            std.debug.panic("{s}{s}: @import(\"{s}\"): import engine files as engine:<path>", .{
                root, file.path, name,
            });
        } else {
            for (options.imports) |import| if (std.mem.eql(u8, import.name, name)) {
                module.addImport(name, import.module);
            };
        }
    }
}
