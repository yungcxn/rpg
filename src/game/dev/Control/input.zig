//! ctl commands that drive the input: state, hold, tap, release, pad, step, pause, resume

const std = @import("std");
const input_controls = @import("../../input/controls.zig");
const Game = @import("../../Game.zig");

const Control = @import("../Control.zig");
const engine_input = @import("engine:input.zig");

pub fn cmd_state(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = command_name;
    _ = args;
    return Control.state_line(game, control, view, buf);
}

pub fn cmd_hold(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = game;
    _ = view;
    const is_tap = Control.eql(command_name, "tap");
    const set: ?*input_controls.Actions =
        if (Control.eql(command_name, "hold")) &control.held else null;
    var tap: input_controls.Actions = .empty;
    var any = false;
    while (args.next()) |name| {
        any = true;
        const action = input_controls.parse(name) orelse
            return Control.fmt(buf, "err unknown action {s}", .{name});
        if (is_tap) {
            tap.insert(action);
        } else if (set) |held| {
            held.insert(action);
        } else control.held.remove(action);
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
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = command_name;
    _ = game;
    _ = view;
    var pad: engine_input.Pad = .{};
    while (args.next()) |word| {
        if (Control.eql(word, "off")) {
            control.pad = null;
            return "ok";
        }
        if (std.mem.indexOfScalar(u8, word, '=')) |at| {
            const axis = std.meta.stringToEnum(engine_input.PadAxis, word[0..at]) orelse
                return Control.fmt(buf, "err unknown axis {s}", .{word[0..at]});
            const value = std.fmt.parseFloat(f32, word[at + 1 ..]) catch
                return "err bad axis value";
            if (std.math.isNan(value)) return "err bad axis value";
            const low: f32 = if (axis == .l2 or axis == .r2) 0 else -1;
            pad.axes.set(axis, std.math.clamp(value, low, 1));
        } else {
            const button = std.meta.stringToEnum(engine_input.PadButton, word) orelse
                return Control.fmt(buf, "err unknown pad button {s}", .{word});
            pad.buttons.insert(button);
        }
    }
    control.pad = pad;
    return "ok";
}

pub fn cmd_step(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = command_name;
    const count = std.fmt.parseInt(u32, args.next() orelse "1", 10) catch return "err bad count";
    if (count == 0) return Control.state_line(game, control, view, buf);
    control.steps_left = count;
    return null;
}

pub fn cmd_pause(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = command_name;
    _ = args;
    _ = game;
    _ = view;
    _ = buf;
    control.paused = true;
    return "ok";
}

pub fn cmd_resume(
    control: *Control,
    command_name: []const u8,
    args: *Control.Args,
    game: *Game,
    view: Control.View,
    buf: []u8,
) ?[]const u8 {
    _ = command_name;
    _ = args;
    _ = game;
    _ = view;
    _ = buf;
    control.paused = false;
    return "ok";
}
