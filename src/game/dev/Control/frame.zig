//! ctl commands that look at frames: debug, probe, perf, shot, golden, expect, quit, help

const std = @import("std");
const debug = @import("../debug.zig");
const system_lap = @import("../../system/lap.zig");

const Control = @import("../Control.zig");

pub fn cmd_debug(call: Control.Call) ?[]const u8 {
    const word = call.args.next() orelse "on";
    if (Control.eql(word, "on") or Control.eql(word, "off")) {
        call.control.debug.on = Control.eql(word, "on");
        return "ok";
    }
    const layer = std.meta.stringToEnum(debug.Layer, word) orelse
        return "err debug on off all actors world";
    call.control.debug = .{ .on = true, .layer = layer };
    return "ok";
}

pub fn cmd_probe(call: Control.Call) ?[]const u8 {
    call.control.probe = .{};
    return null;
}

pub fn cmd_perf(call: Control.Call) ?[]const u8 {
    const control = call.control;
    const word = call.args.next() orelse return system_lap.line(&control.perf_buf);
    if (Control.eql(word, "close")) {
        if (!control.perf_open) return "err no perf window open";
        control.perf_open = false;
        system_lap.end_run();
        return system_lap.line(&control.perf_buf);
    }
    if (control.perf_open) return "err a perf window is open: perf close";
    if (Control.eql(word, "off")) {
        control.perf_on = false;
        return "ok";
    }
    if (Control.eql(word, "open")) {
        control.perf_open = true;
        control.perf_on = true;
        system_lap.start_run();
        return "ok";
    }
    const usage = "err perf frames|open|close|off";
    control.perf_left = std.fmt.parseInt(u32, word, 10) catch return usage;
    if (control.perf_left == 0) return usage;
    control.perf_on = true;
    system_lap.start_run();
    return null;
}

pub fn cmd_shot(call: Control.Call) ?[]const u8 {
    const path = call.args.next() orelse return "err shot needs a path";
    return probe_for(call.control, .shot, path) catch "err path too long";
}

pub fn cmd_golden(call: Control.Call) ?[]const u8 {
    const name = call.args.next() orelse return "err golden needs a name";
    for (name) |char| if (!std.ascii.isAlphanumeric(char) and char != '_')
        return "err golden names are letters, digits and _";
    return probe_for(call.control, .golden, name) catch "err name too long";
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

pub fn cmd_expect(call: Control.Call) ?[]const u8 {
    var state_buf: [Control.max_state]u8 = undefined;
    const probe_line = call.control.probe_buf[0..call.control.probe_len];
    const state = Control.state_line(call.game, call.control, call.view, &state_buf);
    return Control.expect(call.args, state, probe_line, call.buf);
}

pub fn cmd_quit(call: Control.Call) ?[]const u8 {
    call.control.quit = true;
    return "bye";
}

pub fn cmd_help(_: Control.Call) ?[]const u8 {
    return Control.help;
}
