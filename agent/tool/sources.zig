//! sources: the .zig files under some roots (a folder or one file), read whole for the tokenizer

const std = @import("std");

pub const Source = struct { path: []const u8, text: [:0]const u8 };

/// every .zig file under each root (a root may be one file, as build.zig), sorted by path
pub fn read(io: std.Io, arena: std.mem.Allocator, roots: []const []const u8) ![]Source {
    const cwd = std.Io.Dir.cwd();
    var found: std.ArrayList(Source) = .empty;
    for (roots) |top| {
        var dir = cwd.openDir(io, top, .{ .iterate = true }) catch |err| switch (err) {
            error.NotDir => {
                try found.append(arena, .{ .path = top, .text = try load(io, arena, cwd, top) });
                continue;
            },
            else => return err,
        };
        defer dir.close(io);
        var walker = try dir.walk(arena);
        defer walker.deinit();
        while (try walker.next(io)) |entry| {
            if (entry.kind != .file or !std.mem.endsWith(u8, entry.basename, ".zig")) continue;
            try found.append(arena, .{
                .path = try std.fs.path.join(arena, &.{ top, entry.path }),
                .text = try load(io, arena, dir, entry.path),
            });
        }
    }
    std.mem.sort(Source, found.items, {}, by_path);
    return found.items;
}

fn load(io: std.Io, arena: std.mem.Allocator, dir: std.Io.Dir, path: []const u8) ![:0]const u8 {
    return dir.readFileAllocOptions(io, path, arena, .unlimited, .of(u8), 0);
}

fn by_path(_: void, a: Source, b: Source) bool {
    return std.mem.lessThan(u8, a.path, b.path);
}

/// the 1 based line of a byte offset
pub fn line_of(text: []const u8, offset: usize) usize {
    return std.mem.count(u8, text[0..offset], "\n") + 1;
}

/// a test file by its name (kb/design/code.txt tests)
pub fn is_test_file(path: []const u8) bool {
    return std.mem.startsWith(u8, std.fs.path.basename(path), "test_");
}
