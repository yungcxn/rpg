//! the process environment made global
// FIXME: a process global with one reader (Renderer's RPG_OFFSCREEN check): main reads the
// variable and passes it in Renderer.Config.offscreen, the file goes; its os guard and the
// "globafies" and "maybe wasi" notes go with it

const std = @import("std");
const builtin = @import("builtin");

// this module "globafies" the proc env

comptime {
    switch (builtin.os.tag) {
        // maybe wasi is supported with libc?
        .windows, .wasi => @compileError("env.zig requires a POSIX target"),
        else => {},
    }
}

var _map: *std.process.Environ.Map = undefined;

pub fn init(environ_map: *std.process.Environ.Map) void {
    _map = environ_map;
}

pub fn get(key: []const u8) ?[]const u8 {
    return _map.get(key);
}
