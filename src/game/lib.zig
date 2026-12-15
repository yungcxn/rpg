//! the game's entry points (EngineHost.Api): from librpg.so in a dev build, in place in a release

const std = @import("std");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const EngineHost = @import("engine:Host.zig");
const engine_dump = @import("engine:dump.zig");
const engine_draw = @import("engine:draw.zig");
const build_options = @import("build_options");
const Session = @import("Session.zig");
const Options = @import("Options.zig");

pub const api: EngineHost.Api = .{
    .stamp = &rpg_stamp,
    .session_size = &rpg_session_size,
    .init = &rpg_init,
    .frame = &rpg_frame,
    .quit = &rpg_quit,
    .finish = &rpg_finish,
    .keep = &rpg_keep,
    .put_back = &rpg_put_back,
    .renderer_config = &rpg_renderer_config,
    .mixer_tables = &rpg_mixer_tables,
};

pub const session_align = @alignOf(Session);

fn session(pointer: *anyopaque) *Session {
    return @ptrCast(@alignCast(pointer));
}

fn host(pointer: *anyopaque) *EngineHost {
    return @ptrCast(@alignCast(pointer));
}

pub export fn rpg_stamp() callconv(.c) u64 {
    return EngineHost.stamp;
}

pub export fn rpg_session_size() callconv(.c) usize {
    return @sizeOf(Session);
}

pub export fn rpg_init(
    session_ptr: *anyopaque,
    host_ptr: *anyopaque,
    options_ptr: *const anyopaque,
) callconv(.c) bool {
    const options: *const Options = @ptrCast(@alignCast(options_ptr));
    session(session_ptr).init(host(host_ptr), options) catch return false;
    return true;
}

pub export fn rpg_frame(session_ptr: *anyopaque, host_ptr: *anyopaque) callconv(.c) bool {
    session(session_ptr).frame(host(host_ptr)) catch return false;
    return true;
}

pub export fn rpg_quit(session_ptr: *const anyopaque) callconv(.c) bool {
    const running: *const Session = @ptrCast(@alignCast(session_ptr));
    return running.quit();
}

pub export fn rpg_finish(session_ptr: *anyopaque) callconv(.c) void {
    session(session_ptr).finish();
}

pub export fn rpg_keep(
    session_ptr: *anyopaque,
    host_ptr: *anyopaque,
    bytes: *anyopaque,
) callconv(.c) bool {
    if (!build_options.dev) return false; // a release never reloads, so no dump compiles in
    const out: *EngineHost.Bytes = @ptrCast(@alignCast(bytes));
    session(session_ptr).keep(host(host_ptr), out) catch return false;
    return true;
}

pub export fn rpg_put_back(
    session_ptr: *anyopaque,
    host_ptr: *anyopaque,
    bytes: *const anyopaque,
    report: *anyopaque,
) callconv(.c) bool {
    if (!build_options.dev) return false; // a release never reloads, so no dump compiles in
    const in: *const EngineHost.Bytes = @ptrCast(@alignCast(bytes));
    const out: *engine_dump.Report = @ptrCast(@alignCast(report));
    out.* = session(session_ptr).put_back(host(host_ptr), in) catch |err| {
        std.log.err("put back: {s}", .{@errorName(err)});
        return false;
    };
    return true;
}

pub export fn rpg_renderer_config(out: *anyopaque) callconv(.c) void {
    const config: *engine_draw.Config = @ptrCast(@alignCast(out));
    config.* = Session.renderer_config();
}

pub export fn rpg_mixer_tables(out: *anyopaque) callconv(.c) void {
    const tables: *EngineAudioMixer.Tables = @ptrCast(@alignCast(out));
    tables.* = Session.mixer_tables;
}
