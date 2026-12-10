//! the std io instance made global
// FIXME: a process global (the "bad wrapper") for one user, VkRenderer's clock and pacing
// sleep: pass io in Renderer.Config like the rest of the setup and drop the file

const std = @import("std");

// "bad" wrapper to get io globally.

var _io: std.Io = undefined;

pub fn init(io: std.Io) void {
    _io = io;
}

pub inline fn get() std.Io {
    return _io;
}
