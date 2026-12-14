//! ctl commands that look at frames: debug, probe, perf, shot, golden, expect, quit, help

const std = @import("std");
const Game = @import("../../Game.zig");
const debug = @import("../debug.zig");
const laps = @import("../../systems/laps.zig");

const Control = @import("../Control.zig");

pub fn cmd_debug(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = cmd;
    _ = game;
    _ = v;
    _ = buf;
    const word = it.next() orelse "on";
    if (Control.eql(word, "on") or Control.eql(word, "off")) {
        control.debug.on = Control.eql(word, "on");
        return "ok";
    }
    const layer = std.meta.stringToEnum(debug.Layer, word) orelse
        return "err debug on off all actors world";
    control.debug = .{ .on = true, .layer = layer };
    return "ok";
}

pub fn cmd_probe(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = cmd;
    _ = it;
    _ = game;
    _ = v;
    _ = buf;
    control.probe = .{};
    return null;
}

pub fn cmd_perf(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = cmd;
    _ = game;
    _ = v;
    _ = buf;
    const word = it.next() orelse return laps.line(&control.perf_buf);
    if (Control.eql(word, "off")) {
        control.perf_on = false;
        return "ok";
    }
    control.perf_left = std.fmt.parseInt(u32, word, 10) catch return "err perf frames|off";
    if (control.perf_left == 0) return "err perf frames|off";
    control.perf_on = true;
    laps.laps.reset();
    return null;
}

pub fn cmd_shot(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = cmd;
    _ = game;
    _ = v;
    _ = buf;
    const path = it.next() orelse return "err shot needs a path";
    return probe_for(control, .shot, path) catch "err path too long";
}

pub fn cmd_golden(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = cmd;
    _ = game;
    _ = v;
    _ = buf;
    const name = it.next() orelse return "err golden needs a name";
    for (name) |ch| if (!std.ascii.isAlphanumeric(ch) and ch != '_')
        return "err golden names are letters, digits and _";
    return probe_for(control, .golden, name) catch "err name too long";
}

fn probe_for(
    control: *Control,
    then: Control.Probe.Then,
    arg: []const u8,
) error{TooLong}!?[]const u8 {
    var probe: Control.Probe = .{ .then = then };
    if (arg.len > probe.arg_buf.len) return error.TooLong;
    @memcpy(probe.arg_buf[0..arg.len], arg);
    probe.arg_len = @intCast(arg.len);
    control.probe = probe;
    return null;
}

pub fn cmd_expect(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = cmd;
    var state_buf: [Control.max_state]u8 = undefined;
    const probe_line = control.probe_buf[0..control.probe_len];
    return Control.expect(it, Control.state_line(game, control, v, &state_buf), probe_line, buf);
}

pub fn cmd_quit(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = cmd;
    _ = it;
    _ = game;
    _ = v;
    _ = buf;
    control.quit = true;
    return "bye";
}

pub fn cmd_help(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = control;
    _ = cmd;
    _ = it;
    _ = game;
    _ = v;
    _ = buf;
    return Control.help;
}
