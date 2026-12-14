//! ctl commands that look at frames: debug, probe, perf, shot, golden, expect, quit, help

const std = @import("std");
const Game = @import("../../Game.zig");
const debug = @import("../debug.zig");
const laps = @import("../../systems/laps.zig");

const Control = @import("../Control.zig");

pub fn cmd_debug(
    self: *Control,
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
        self.debug.on = Control.eql(word, "on");
        return "ok";
    }
    const layer = std.meta.stringToEnum(debug.Layer, word) orelse
        return "err debug on off all actors world";
    self.debug = .{ .on = true, .layer = layer };
    return "ok";
}

pub fn cmd_probe(
    self: *Control,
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
    self.probe = .{};
    return null;
}

pub fn cmd_perf(
    self: *Control,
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
    const word = it.next() orelse return laps.line(&self.perf_buf);
    if (Control.eql(word, "off")) {
        self.perf_on = false;
        return "ok";
    }
    self.perf_left = std.fmt.parseInt(u32, word, 10) catch return "err perf frames|off";
    if (self.perf_left == 0) return "err perf frames|off";
    self.perf_on = true;
    laps.laps.reset();
    return null;
}

pub fn cmd_shot(
    self: *Control,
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
    return probe_for(self, .shot, path) catch "err path too long";
}

pub fn cmd_golden(
    self: *Control,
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
    return probe_for(self, .golden, name) catch "err name too long";
}

fn probe_for(self: *Control, then: Control.Probe.Then, arg: []const u8) error{TooLong}!?[]const u8 {
    var probe: Control.Probe = .{ .then = then };
    if (arg.len > probe.arg_buf.len) return error.TooLong;
    @memcpy(probe.arg_buf[0..arg.len], arg);
    probe.arg_len = @intCast(arg.len);
    self.probe = probe;
    return null;
}

pub fn cmd_expect(
    self: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = cmd;
    var state_buf: [Control.max_state]u8 = undefined;
    const probe_line = self.probe_buf[0..self.probe_len];
    return Control.expect(it, Control.state_line(game, self, v, &state_buf), probe_line, buf);
}

pub fn cmd_quit(
    self: *Control,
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
    self.quit = true;
    return "bye";
}

pub fn cmd_help(
    self: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = self;
    _ = cmd;
    _ = it;
    _ = game;
    _ = v;
    _ = buf;
    return Control.help;
}
