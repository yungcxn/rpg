//! ctl commands that drive the input: state, hold, tap, release, pad, step, pause, resume

const std = @import("std");
const controls = @import("../../input/controls.zig");
const Game = @import("../../Game.zig");

const Control = @import("../Control.zig");
const engine = @import("engine");

pub fn cmd_state(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = cmd;
    _ = it;
    return Control.state_line(game, control, v, buf);
}

pub fn cmd_hold(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = game;
    _ = v;
    const is_tap = Control.eql(cmd, "tap");
    const set: ?*controls.Actions = if (Control.eql(cmd, "hold")) &control.held else null;
    var tap: controls.Actions = .empty;
    var any = false;
    while (it.next()) |name| {
        any = true;
        const a = controls.parse(name) orelse
            return Control.fmt(buf, "err unknown action {s}", .{name});
        if (is_tap) tap.insert(a) else if (set) |s| s.insert(a) else control.held.remove(a);
    }
    if (is_tap and any) {
        if (control.taps_len == Control.max_taps) return "err tap queue full";
        control.taps[control.taps_len] = tap;
        control.taps_len += 1;
    }
    if (set == null and !any) control.held = .empty;
    return "ok";
}

pub fn cmd_pad(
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
    var p: engine.input.Pad = .{};
    while (it.next()) |word| {
        if (Control.eql(word, "off")) {
            control.pad = null;
            return "ok";
        }
        if (std.mem.indexOfScalar(u8, word, '=')) |at| {
            const axis = std.meta.stringToEnum(engine.input.PadAxis, word[0..at]) orelse
                return Control.fmt(buf, "err unknown axis {s}", .{word[0..at]});
            const val = std.fmt.parseFloat(f32, word[at + 1 ..]) catch
                return "err bad axis value";
            if (std.math.isNan(val)) return "err bad axis value";
            const lo: f32 = if (axis == .l2 or axis == .r2) 0 else -1;
            p.axes.set(axis, std.math.clamp(val, lo, 1));
        } else {
            const b = std.meta.stringToEnum(engine.input.PadButton, word) orelse
                return Control.fmt(buf, "err unknown pad button {s}", .{word});
            p.buttons.insert(b);
        }
    }
    control.pad = p;
    return "ok";
}

pub fn cmd_step(
    control: *Control,
    cmd: []const u8,
    it: *Control.Args,
    game: *Game,
    v: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = cmd;
    const n = std.fmt.parseInt(u32, it.next() orelse "1", 10) catch return "err bad count";
    if (n == 0) return Control.state_line(game, control, v, buf);
    control.steps_left = n;
    return null;
}

pub fn cmd_pause(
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
    control.paused = true;
    return "ok";
}

pub fn cmd_resume(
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
    control.paused = false;
    return "ok";
}
