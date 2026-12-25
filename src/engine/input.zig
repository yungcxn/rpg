//! the keyboard keys and pad state the platform reports

const std = @import("std");

pub const Key = enum {
    w,
    a,
    s,
    d,
    up,
    down,
    left,
    right,
    left_control,
    right_control,
    left_shift,
    right_shift,
    f1,
    f2,
    f3,
    space,
    escape,
    e,
    enter,
    q,
    i,
    tab,
    f,
    j,
    r,
    k,
    c,
    l,
    g,
    h,
    v,
    n,
    t,
    u,
    b,
    m,
};

pub const PadButton = enum {
    cross,
    circle,
    square,
    triangle,
    l1,
    r1,
    share,
    options,
    ps,
    l3,
    r3,
    dpad_up,
    dpad_right,
    dpad_down,
    dpad_left,
};
pub const PadAxis = enum { lx, ly, rx, ry, l2, r2 };
pub const Pad = struct {
    buttons: std.EnumSet(PadButton) = .empty,
    axes: std.EnumArray(PadAxis, f32) = .initFill(0),

    /// a pad with these buttons down (tests and scripted play)
    pub fn of(buttons: []const PadButton) Pad {
        var p: Pad = .{};
        for (buttons) |b| p.buttons.insert(b);
        return p;
    }

    /// a pad with the left stick at x, y
    pub fn tilted(x: f32, y: f32) Pad {
        var p: Pad = .{};
        p.axes.set(.lx, x);
        p.axes.set(.ly, y);
        return p;
    }
};

const trigger_on = 0.4;
const trigger_off = 0.25;

/// an analog trigger as a button: on past 0.4 of its travel, off again under 0.25, so a
/// finger resting near the point does not flicker it
pub fn trigger(on: bool, travel: f32) bool {
    return travel >= @as(f32, if (on) trigger_off else trigger_on);
}
