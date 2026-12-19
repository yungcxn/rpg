//! a game library run from a link to its file (a build swaps in a new one), swapped as it changes

const std = @import("std");
const Host = @import("engine:Host.zig");

const Reload = @This();

// a rebuilt file counts once its time and size held this long (the linker writes in parts)
const settle_s = 0.3;
const check_every_s = 0.25;
const copies = ".zig-cache/reload";

path: []const u8,
lib: std.DynLib,
inode: std.Io.File.INode,
api: Host.Api,
// the file as loaded, and a newer one seen and since when (null: none)
loaded: Stamp,
seen: Stamp = .{},
seen_at: ?f64 = null,
checked_at: f64 = 0,
// a file whose swap was refused: tried again only once it changes
refused: Stamp = .{},

const Stamp = struct {
    mtime: i96 = 0,
    size: u64 = 0,

    fn eql(a: Stamp, b: Stamp) bool {
        return a.mtime == b.mtime and a.size == b.size;
    }
};

pub const Error = error{ NoLibrary, NoEntry, EngineChanged };

/// loads `path` from a hard link (an install writes a new file, so the link keeps this one), or
/// from a copy when the file is the one `running` loaded (glibc would hand back its handle);
/// `serial` names the link apart from earlier ones
pub fn init(io: std.Io, path: []const u8, serial: u32, running: ?*const Reload) Error!Reload {
    const cwd = std.Io.Dir.cwd();
    const stat = cwd.statFile(io, path, .{}) catch return error.NoLibrary;
    var name_buf: [128]u8 = undefined;
    const pid = std.c.getpid();
    const copy = std.fmt.bufPrint(&name_buf, copies ++ "/rpg_{d}_{d}.so", .{ pid, serial }) catch
        return error.NoLibrary;
    cwd.createDirPath(io, copies) catch return error.NoLibrary;
    const loaded_now = if (running) |now| now.inode == stat.inode else false;
    const linked = !loaded_now and if (cwd.hardLink(path, cwd, copy, io, .{})) true else |_| false;
    if (!linked) cwd.copyFile(path, cwd, copy, io, .{}) catch return error.NoLibrary;
    defer cwd.deleteFile(io, copy) catch {};
    var lib = std.DynLib.open(copy) catch |err| {
        std.log.err("reload: {s}: {s}", .{ path, @errorName(err) });
        return error.NoLibrary;
    };
    errdefer lib.close();

    var api: Host.Api = undefined;
    inline for (@typeInfo(Host.Api).@"struct".field_names) |name| {
        @field(api, name) = lib.lookup(@FieldType(Host.Api, name), "rpg_" ++ name) orelse {
            std.log.err("reload: {s} has no rpg_" ++ name, .{path});
            return error.NoEntry;
        };
    }
    if (api.stamp() != Host.stamp) return error.EngineChanged;

    return .{
        .path = path,
        .lib = lib,
        .api = api,
        .inode = stat.inode,
        .loaded = .{ .mtime = stat.mtime.nanoseconds, .size = stat.size },
    };
}

/// the file seen last was refused (engine changed, a bad state): no retry until it changes
pub fn refuse(self: *Reload) void {
    self.refused = self.seen;
    self.seen_at = null;
}

pub fn deinit(self: *Reload) void {
    self.lib.close();
}

/// the library file was rebuilt and has held still for settle_s since
pub fn changed(self: *Reload, io: std.Io, now: f64) bool {
    if (now - self.checked_at < check_every_s) return false;
    self.checked_at = now;
    const stat = std.Io.Dir.cwd().statFile(io, self.path, .{}) catch return false;
    const file: Stamp = .{ .mtime = stat.mtime.nanoseconds, .size = stat.size };
    if (file.eql(self.loaded) or file.eql(self.refused)) {
        self.seen_at = null;
        return false;
    }
    if (self.seen_at == null or !file.eql(self.seen)) {
        self.seen = file;
        self.seen_at = now;
        return false;
    }
    return now - self.seen_at.? >= settle_s;
}

test "a rewrite counts once it held still; a refused file waits for the next change" {
    const t = std.testing;
    const io = t.io;
    const cwd = std.Io.Dir.cwd();
    const path = ".zig-cache/reload_test.so";
    try cwd.createDirPath(io, ".zig-cache");
    try cwd.writeFile(io, .{ .sub_path = path, .data = "one" });
    defer cwd.deleteFile(io, path) catch {};
    const stat = try cwd.statFile(io, path, .{});
    var reload: Reload = .{
        .path = path,
        .lib = undefined,
        .api = undefined,
        .inode = stat.inode,
        .loaded = .{ .mtime = stat.mtime.nanoseconds, .size = stat.size },
    };
    try t.expect(!reload.changed(io, 1));
    try cwd.writeFile(io, .{ .sub_path = path, .data = "two!" });
    try t.expect(!reload.changed(io, 2));
    try t.expect(!reload.changed(io, 2.1));
    try t.expect(reload.changed(io, 2.4));
    reload.refuse();
    try t.expect(!reload.changed(io, 3));
    try cwd.writeFile(io, .{ .sub_path = path, .data = "three" });
    try t.expect(!reload.changed(io, 4));
    try t.expect(reload.changed(io, 4.5));
}
