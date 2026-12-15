//! ctl commands that drive the input: state, hold, tap, release, pad, step, pause, resume

const std = @import("std");
const input_control = @import("../../input/control.zig");

const Control = @import("../Control.zig");
const engine_input = @import("engine:input.zig");

pub fn cmd_state(call: Control.Call) ?[]const u8 {
    return Control.state_line(call.game, call.control, call.view, call.buf);
}

pub fn cmd_hold(call: Control.Call) ?[]const u8 {
    const is_tap = Control.eql(call.name, "tap");
    const set: ?*input_control.Actions =
        if (Control.eql(call.name, "hold")) &call.control.held else null;
    var tap: input_control.Actions = .empty;
    var any = false;
    while (call.args.next()) |name| {
        any = true;
        const action = input_control.parse(name) orelse
            return Control.fmt(call.buf, "err unknown action {s}", .{name});
        if (is_tap) {
            tap.insert(action);
        } else if (set) |held| {
            held.insert(action);
        } else call.control.held.remove(action);
    }
    if (is_tap and any) {
        if (call.control.taps_len == Control.max_taps) return "err tap queue full";
        call.control.taps[call.control.taps_len] = tap;
        call.control.taps_len += 1;
    }
    if (set == null and !any) call.control.held = .empty;
    return "ok";
}

pub fn cmd_pad(call: Control.Call) ?[]const u8 {
    var pad: engine_input.Pad = .{};
    while (call.args.next()) |word| {
        if (Control.eql(word, "off")) {
            call.control.pad = null;
            return "ok";
        }
        if (std.mem.indexOfScalar(u8, word, '=')) |at| {
            const axis = std.meta.stringToEnum(engine_input.PadAxis, word[0..at]) orelse
                return Control.fmt(call.buf, "err unknown axis {s}", .{word[0..at]});
            const value = std.fmt.parseFloat(f32, word[at + 1 ..]) catch
                return "err bad axis value";
            if (std.math.isNan(value)) return "err bad axis value";
            const low: f32 = if (axis == .l2 or axis == .r2) 0 else -1;
            pad.axes.set(axis, std.math.clamp(value, low, 1));
        } else {
            const button = std.meta.stringToEnum(engine_input.PadButton, word) orelse
                return Control.fmt(call.buf, "err unknown pad button {s}", .{word});
            pad.buttons.insert(button);
        }
    }
    call.control.pad = pad;
    return "ok";
}

pub fn cmd_step(call: Control.Call) ?[]const u8 {
    const count = std.fmt.parseInt(u32, call.args.next() orelse "1", 10) catch
        return "err bad count";
    if (count == 0) return Control.state_line(call.game, call.control, call.view, call.buf);
    call.control.steps_left = count;
    return null;
}

pub fn cmd_pause(call: Control.Call) ?[]const u8 {
    call.control.paused = true;
    return "ok";
}

pub fn cmd_resume(call: Control.Call) ?[]const u8 {
    call.control.paused = false;
    return "ok";
}
