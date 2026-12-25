//! what a platform exe hands a game library on every call: window, renderer, sound, socket, ram

const std = @import("std");
const Platform = @import("engine:Platform.zig");
const Renderer = @import("engine:Renderer.zig");
const Audio = @import("engine:Audio.zig");
const Ctl = @import("engine:Ctl.zig");

const Host = @This();

/// what the exe writes of its stack at load; a frame that goes deeper faults in its pages
pub const stack_touched = 3 * 1024 * 1024;

platform: *Platform,
renderer: *Renderer,
audio: *Audio,
ctl: ?*Ctl,
io: std.Io,
gpa: std.mem.Allocator,
// the F1 slot lives with the exe, so a dump taken before a reload loads into the new code
slot: Bytes = .{},
// set by the library on a ctl `reload`; the exe reloads after the frame and replies
reload_asked: bool = false,

/// the game's entry points, each exported by its library as rpg_<name>; pointers to game types
/// pass as anyopaque, so every entry has the C calling convention
pub const Api = struct {
    stamp: *const fn () callconv(.c) u64,
    session_size: *const fn () callconv(.c) usize,
    // false: the options were refused (logged)
    init: *const fn (
        session: *anyopaque,
        host: *anyopaque,
        options: *const anyopaque,
    ) callconv(.c) bool,
    // false: the frame failed to render (logged)
    frame: *const fn (session: *anyopaque, host: *anyopaque) callconv(.c) bool,
    quit: *const fn (session: *const anyopaque) callconv(.c) bool,
    finish: *const fn (session: *anyopaque) callconv(.c) void,
    // the running state into `bytes` (a Bytes), false when out of memory
    keep: *const fn (session: *anyopaque, host: *anyopaque, bytes: *anyopaque) callconv(.c) bool,
    // `bytes` back into a session, its dump report (a dump.Report) filled; false on a bad dump
    put_back: *const fn (
        session: *anyopaque,
        host: *anyopaque,
        bytes: *const anyopaque,
        report: *anyopaque,
    ) callconv(.c) bool,
    // the renderer's draw.Config, the mixer's Mixer.Tables
    renderer_config: *const fn (out: *anyopaque) callconv(.c) void,
    mixer_tables: *const fn (out: *anyopaque) callconv(.c) void,
};

/// bytes in exe memory that outlive a library
pub const Bytes = struct {
    buf: []u8 = &.{},
    len: usize = 0,

    pub fn fit(b: *Bytes, gpa: std.mem.Allocator, size: usize) error{OutOfMemory}![]u8 {
        if (b.buf.len < size) {
            gpa.free(b.buf);
            b.buf = &.{};
            b.buf = try gpa.alloc(u8, size);
        }
        return b.buf[0..size];
    }

    pub fn deinit(b: *Bytes, gpa: std.mem.Allocator) void {
        gpa.free(b.buf);
        b.* = .{};
    }
};

/// the shape of every type crossing the exe and library line; a reload is refused when the
/// library's differs (exe side engine code changed: a restart)
pub const stamp: u64 = blk: {
    @setEvalBranchQuota(10_000_000);
    break :blk std.hash.Fnv1a_64.hash(layout(Host, &.{}));
};

// fields, widths and sizes, never type names: an anonymous type's name counts up per build
fn layout(comptime T: type, comptime seen: []const type) []const u8 {
    for (seen) |Seen| if (Seen == T) return "cycle";
    const more = seen ++ [_]type{T};
    const size = if (@typeInfo(T) == .@"opaque" or @typeInfo(T) == .@"fn")
        ""
    else
        std.fmt.comptimePrint("({d})", .{@sizeOf(T)});
    return size ++ switch (@typeInfo(T)) {
        .@"struct" => |info| blk: {
            var out: []const u8 = "{";
            for (info.field_names, info.field_types) |name, Field| {
                out = out ++ name ++ ":" ++ layout(Field, more) ++ ";";
            }
            break :blk out ++ "}";
        },
        .@"union" => |info| blk: {
            var out: []const u8 = "|";
            for (info.field_names, info.field_types) |name, Field| {
                out = out ++ name ++ ":" ++ layout(Field, more) ++ ";";
            }
            break :blk out ++ "|";
        },
        .@"enum" => |info| blk: {
            var out: []const u8 = "enum";
            for (info.field_names) |name| out = out ++ " " ++ name;
            break :blk out;
        },
        .pointer => |pointer| "*" ++ layout(pointer.child, more),
        .optional => |optional| "?" ++ layout(optional.child, more),
        .array => |array| std.fmt.comptimePrint("[{d}]", .{array.len}) ++ layout(array.child, more),
        .@"opaque" => "opaque",
        .@"fn" => "fn",
        else => @tagName(@typeInfo(T)),
    };
}

test "the stamp sees a field's width change" {
    const A = struct { x: u8, y: *const struct { z: u16 } };
    const B = struct { x: u8, y: *const struct { z: u32 } };
    try std.testing.expect(!std.mem.eql(u8, comptime layout(A, &.{}), comptime layout(B, &.{})));
    try std.testing.expect(stamp != 0);
}
