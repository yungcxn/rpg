//! ctl commands that drive the input: state, hold, tap, release, pad, step, pause, resume

const std = @import("std");
const controls = @import("../../input/controls.zig");
const Game = @import("../../Game.zig");
const engine_input = @import("engine").input;

const control = @import("../control.zig");
const Control = control.Control;
const Args = control.Args;
const View = control.View;
const max_taps = control.max_taps;
const fmt = control.fmt;
const state_line = control.state_line;
const eql = control.eql;

pub fn cmd_state(
    self: *Control,
    cmd: []const u8,
    it: *Args,
    game: *Game,
    v: View,
    buf: []u8,
) ?[]const u8 {
    _ = cmd;
    _ = it;
    return state_line(game, self, v, buf);
}

pub fn cmd_hold(
    self: *Control,
    cmd: []const u8,
    it: *Args,
    game: *Game,
    v: View,
    buf: []u8,
) ?[]const u8 {
    _ = game;
    _ = v;
    const is_tap = eql(cmd, "tap");
    const set: ?*controls.Actions = if (eql(cmd, "hold")) &self.held else null;
    var tap: controls.Actions = .empty;
    var any = false;
    while (it.next()) |name| {
        any = true;
        const a = controls.parse(name) orelse
            return fmt(buf, "err unknown action {s}", .{name});
        if (is_tap) tap.insert(a) else if (set) |s| s.insert(a) else self.held.remove(a);
    }
    if (is_tap and any) {
        if (self.taps_len == max_taps) return "err tap queue full";
        self.taps[self.taps_len] = tap;
        self.taps_len += 1;
    }
    if (set == null and !any) self.held = .empty;
    return "ok";
}

pub fn cmd_pad(
    self: *Control,
    cmd: []const u8,
    it: *Args,
    game: *Game,
    v: View,
    buf: []u8,
) ?[]const u8 {
    _ = cmd;
    _ = game;
    _ = v;
    var p: engine_input.Pad = .{};
    while (it.next()) |word| {
        if (eql(word, "off")) {
            self.pad = null;
            return "ok";
        }
        if (std.mem.indexOfScalar(u8, word, '=')) |at| {
            const axis = std.meta.stringToEnum(engine_input.PadAxis, word[0..at]) orelse
                return fmt(buf, "err unknown axis {s}", .{word[0..at]});
            const val = std.fmt.parseFloat(f32, word[at + 1 ..]) catch
                return "err bad axis value";
            if (std.math.isNan(val)) return "err bad axis value";
            const lo: f32 = if (axis == .l2 or axis == .r2) 0 else -1;
            p.axes.set(axis, std.math.clamp(val, lo, 1));
        } else {
            const b = std.meta.stringToEnum(engine_input.PadButton, word) orelse
                return fmt(buf, "err unknown pad button {s}", .{word});
            p.buttons.insert(b);
        }
    }
    self.pad = p;
    return "ok";
}

pub fn cmd_step(
    self: *Control,
    cmd: []const u8,
    it: *Args,
    game: *Game,
    v: View,
    buf: []u8,
) ?[]const u8 {
    _ = cmd;
    const n = std.fmt.parseInt(u32, it.next() orelse "1", 10) catch return "err bad count";
    if (n == 0) return state_line(game, self, v, buf);
    self.steps_left = n;
    return null;
}

pub fn cmd_pause(
    self: *Control,
    cmd: []const u8,
    it: *Args,
    game: *Game,
    v: View,
    buf: []u8,
) ?[]const u8 {
    _ = cmd;
    _ = it;
    _ = game;
    _ = v;
    _ = buf;
    self.paused = true;
    return "ok";
}

pub fn cmd_resume(
    self: *Control,
    cmd: []const u8,
    it: *Args,
    game: *Game,
    v: View,
    buf: []u8,
) ?[]const u8 {
    _ = cmd;
    _ = it;
    _ = game;
    _ = v;
    _ = buf;
    self.paused = false;
    return "ok";
}
