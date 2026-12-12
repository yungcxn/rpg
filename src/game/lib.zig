//! the game's entry points (engine.Host.Api): from librpg.so in a dev build, in place in a release

const std = @import("std");
const engine = @import("engine");
const Session = @import("Session.zig");
const Options = @import("Options.zig");

pub const api: engine.Host.Api = .{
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

fn session(p: *anyopaque) *Session {
    return @ptrCast(@alignCast(p));
}

fn host(p: *anyopaque) *engine.Host {
    return @ptrCast(@alignCast(p));
}

pub export fn rpg_stamp() callconv(.c) u64 {
    return engine.Host.stamp;
}

pub export fn rpg_session_size() callconv(.c) usize {
    return @sizeOf(Session);
}

pub export fn rpg_init(s: *anyopaque, h: *anyopaque, o: *const anyopaque) callconv(.c) bool {
    const options: *const Options = @ptrCast(@alignCast(o));
    session(s).init(host(h), options) catch return false;
    return true;
}

pub export fn rpg_frame(s: *anyopaque, h: *anyopaque) callconv(.c) bool {
    session(s).frame(host(h)) catch return false;
    return true;
}

pub export fn rpg_quit(s: *const anyopaque) callconv(.c) bool {
    const self: *const Session = @ptrCast(@alignCast(s));
    return self.quit();
}

pub export fn rpg_finish(s: *anyopaque) callconv(.c) void {
    session(s).finish();
}

pub export fn rpg_keep(s: *anyopaque, h: *anyopaque, bytes: *anyopaque) callconv(.c) bool {
    const out: *engine.Host.Bytes = @ptrCast(@alignCast(bytes));
    session(s).keep(host(h), out) catch return false;
    return true;
}

pub export fn rpg_put_back(
    s: *anyopaque,
    h: *anyopaque,
    bytes: *const anyopaque,
    report: *anyopaque,
) callconv(.c) bool {
    const in: *const engine.Host.Bytes = @ptrCast(@alignCast(bytes));
    const out: *engine.dump.Report = @ptrCast(@alignCast(report));
    out.* = session(s).put_back(host(h), in) catch |err| {
        std.log.err("put back: {s}", .{@errorName(err)});
        return false;
    };
    return true;
}

pub export fn rpg_renderer_config(out: *anyopaque) callconv(.c) void {
    const config: *engine.frame.Config = @ptrCast(@alignCast(out));
    config.* = Session.renderer_config();
}

pub export fn rpg_mixer_tables(out: *anyopaque) callconv(.c) void {
    const tables: *engine.Mixer.Tables = @ptrCast(@alignCast(out));
    tables.* = Session.mixer_tables;
}
