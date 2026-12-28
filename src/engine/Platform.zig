//! the os side of the game: the window, its keys and pad, and the clock (glfw); the renderer draws

const std = @import("std");
const builtin = @import("builtin");
const c = @import("c_vk_glfw");
const engine_input = @import("engine:input.zig");

const Platform = @This();

pub const Mode = enum {
    window,
    headless_surface,
    offscreen,

    fn choose(headless: bool, offscreen: bool) Mode {
        if (offscreen) return .offscreen;
        return if (headless) .headless_surface else .window;
    }
};

pub const Options = struct {
    title: [:0]const u8,
    io: std.Io,
    size: [2]u32 = .{ 1280, 720 },
    headless: bool = false,
    offscreen: bool = false,
    // a test window: no focus taken, on the leftmost monitor
    quiet: bool = false,
};

mode: Mode,
title: [:0]const u8,
window: ?*c.GLFWwindow,
// the frame size of a windowless mode, the window's first size otherwise
size: [2]u32,
io: std.Io,
// the window's framebuffer as of the last poll (a glfw callback, no x11 round trip a frame)
framebuffer: [2]u32,
// focus and iconify as of the last poll (glfw callbacks); without focus the map state is read
// every hidden_check_s (an x11 round trip): i3 withdraws a window on another workspace, which
// glfw reports nowhere
focused: bool = true,
iconified: bool = false,
unmapped: bool = false,
checked_at: f64 = 0,

// a hidden window waits this long for events a frame (kb/design/game.txt): no frames nobody sees
const hidden_frame_s = 1.0 / 60.0;
const hidden_check_s = 0.25;

pub fn init(options: Options) error{WindowFailed}!Platform {
    const mode = Mode.choose(options.headless, options.offscreen);
    var platform: Platform = .{
        .mode = mode,
        .title = options.title,
        .window = if (mode == .window) try open_window(options) else null,
        .size = options.size,
        .io = options.io,
        .framebuffer = options.size,
        .focused = !options.quiet,
    };
    platform.framebuffer = platform.query_framebuffer_size();
    return platform;
}

pub fn deinit(self: *Platform) void {
    if (self.window == null) return;
    c.glfwDestroyWindow(self.window);
    c.glfwTerminate();
}

/// the events since the last call; true once the window asks to close
pub fn poll(self: *Platform) bool {
    if (self.window == null) return false;
    // here, not at init: the Platform moved since (returned by value)
    c.glfwSetWindowUserPointer(self.window, self);
    if (self.hidden()) c.glfwWaitEventsTimeout(hidden_frame_s) else c.glfwPollEvents();
    return c.glfwWindowShouldClose(self.window) != 0;
}

fn hidden(self: *Platform) bool {
    if (self.iconified) return true;
    if (self.focused) return false;
    const now = c.glfwGetTime();
    if (now - self.checked_at >= hidden_check_s) {
        self.checked_at = now;
        self.unmapped = unmapped_x11(self.window.?);
    }
    return self.unmapped;
}

fn unmapped_x11(window: *c.GLFWwindow) bool {
    if (builtin.os.tag != .linux) return false;
    if (c.glfwGetPlatform() != c.GLFW_PLATFORM_X11) return false;
    var attributes: c.XWindowAttributes = undefined;
    const display = c.glfwGetX11Display();
    if (c.XGetWindowAttributes(display, c.glfwGetX11Window(window), &attributes) == 0) return false;
    return attributes.map_state != c.IsViewable;
}

fn on_focus(window: ?*c.GLFWwindow, focused: c_int) callconv(.c) void {
    const pointer = c.glfwGetWindowUserPointer(window) orelse return;
    const self: *Platform = @ptrCast(@alignCast(pointer));
    self.focused = focused != 0;
    if (self.focused) self.unmapped = false;
}

fn on_iconify(window: ?*c.GLFWwindow, iconified: c_int) callconv(.c) void {
    const pointer = c.glfwGetWindowUserPointer(window) orelse return;
    const self: *Platform = @ptrCast(@alignCast(pointer));
    self.iconified = iconified != 0;
}

pub fn windowless(self: *const Platform) bool {
    return self.window == null;
}

/// the size as of the last poll, for every frame
pub fn framebuffer_size(self: *const Platform) [2]u32 {
    return if (self.window == null) self.size else self.framebuffer;
}

fn on_framebuffer_size(window: ?*c.GLFWwindow, w: c_int, h: c_int) callconv(.c) void {
    const pointer = c.glfwGetWindowUserPointer(window) orelse return;
    const self: *Platform = @ptrCast(@alignCast(pointer));
    self.framebuffer = .{ @intCast(w), @intCast(h) };
}

/// the size now: an x11 round trip, only for a swap chain made again
pub fn query_framebuffer_size(self: *const Platform) [2]u32 {
    if (self.window == null) return self.size;
    var size: [2]c_int = .{ 0, 0 };
    c.glfwGetFramebufferSize(self.window, &size[0], &size[1]);
    return .{ @intCast(size[0]), @intCast(size[1]) };
}

/// blocks while the window is minimized (a zero sized framebuffer)
pub fn wait_while_minimized(self: *const Platform) void {
    while (true) {
        const size = self.query_framebuffer_size();
        if (size[0] != 0 and size[1] != 0) return;
        c.glfwWaitEvents();
    }
}

pub fn seconds(self: *const Platform) f64 {
    if (self.window != null) return c.glfwGetTime();
    const awake_ns = std.Io.Clock.awake.now(self.io).nanoseconds;
    return @as(f64, @floatFromInt(awake_ns)) / std.time.ns_per_s;
}

const key_codes = blk: {
    var codes = std.enums.EnumArray(engine_input.Key, c_int).initUndefined();
    for (std.enums.values(engine_input.Key)) |key| {
        const name = @tagName(key);
        var upper: [name.len]u8 = undefined;
        for (&upper, name) |*out, char| out.* = std.ascii.toUpper(char);
        codes.set(key, @field(c, "GLFW_KEY_" ++ upper));
    }
    break :blk codes;
};

pub fn key_down(self: *const Platform, key: engine_input.Key) bool {
    if (self.window == null) return false;
    return c.glfwGetKey(self.window, key_codes.get(key)) == c.GLFW_PRESS;
}

const pad_buttons = std.enums.EnumArray(engine_input.PadButton, c_int).init(.{
    .cross = c.GLFW_GAMEPAD_BUTTON_CROSS,
    .circle = c.GLFW_GAMEPAD_BUTTON_CIRCLE,
    .square = c.GLFW_GAMEPAD_BUTTON_SQUARE,
    .triangle = c.GLFW_GAMEPAD_BUTTON_TRIANGLE,
    .l1 = c.GLFW_GAMEPAD_BUTTON_LEFT_BUMPER,
    .r1 = c.GLFW_GAMEPAD_BUTTON_RIGHT_BUMPER,
    .share = c.GLFW_GAMEPAD_BUTTON_BACK,
    .options = c.GLFW_GAMEPAD_BUTTON_START,
    .ps = c.GLFW_GAMEPAD_BUTTON_GUIDE,
    .l3 = c.GLFW_GAMEPAD_BUTTON_LEFT_THUMB,
    .r3 = c.GLFW_GAMEPAD_BUTTON_RIGHT_THUMB,
    .dpad_up = c.GLFW_GAMEPAD_BUTTON_DPAD_UP,
    .dpad_right = c.GLFW_GAMEPAD_BUTTON_DPAD_RIGHT,
    .dpad_down = c.GLFW_GAMEPAD_BUTTON_DPAD_DOWN,
    .dpad_left = c.GLFW_GAMEPAD_BUTTON_DPAD_LEFT,
});
const pad_axes = std.enums.EnumArray(engine_input.PadAxis, c_int).init(.{
    .lx = c.GLFW_GAMEPAD_AXIS_LEFT_X,
    .ly = c.GLFW_GAMEPAD_AXIS_LEFT_Y,
    .rx = c.GLFW_GAMEPAD_AXIS_RIGHT_X,
    .ry = c.GLFW_GAMEPAD_AXIS_RIGHT_Y,
    .l2 = c.GLFW_GAMEPAD_AXIS_LEFT_TRIGGER,
    .r2 = c.GLFW_GAMEPAD_AXIS_RIGHT_TRIGGER,
});

/// the first connected gamepad, triggers 0..1
// FIXME perf: with a pad connected glfw 3.4's linux poll reads one 24 B input_event per read()
//   until EAGAIN and on every SYN_REPORT runs ioctl(EVIOCGABS) per mapped axis (asm of
//   libglfw.so.3.4, probe/frame/glfw.asm near 0x30a20): a held pad at ~250 Hz is guessed at ~20
//   reads and ~30 ioctls a tick, 10-30 us against tick parts of 10-20 us; ctl perf is windowless
//   and never sees it
//   fix: measure first with a pad plugged in and the sticks moving (probe/frame/glfwcost.zig times
//   this loop); if it shows, an evdev reader in Platform (one read of up to 64 events a tick, axes
//   from the EV_ABS events, no ioctl) is the user's architecture call
pub fn pad(self: *const Platform) ?engine_input.Pad {
    if (self.window == null) return null;
    var state: c.GLFWgamepadstate = undefined;
    for (c.GLFW_JOYSTICK_1..c.GLFW_JOYSTICK_LAST + 1) |joystick| {
        if (c.glfwGetGamepadState(@intCast(joystick), &state) != c.GLFW_TRUE) continue;

        var read: engine_input.Pad = .{};
        for (std.enums.values(engine_input.PadButton)) |button| {
            const down = state.buttons[@intCast(pad_buttons.get(button))] == c.GLFW_PRESS;
            read.buttons.setPresent(button, down);
        }
        for (std.enums.values(engine_input.PadAxis)) |axis| {
            const value = state.axes[@intCast(pad_axes.get(axis))];
            const trigger = axis == .l2 or axis == .r2;
            read.axes.set(axis, if (trigger) (value + 1) / 2 else value);
        }
        return read;
    }
    return null;
}

fn open_window(options: Options) error{WindowFailed}!*c.GLFWwindow {
    if (c.glfwInit() == c.GLFW_FALSE) return error.WindowFailed;
    _ = c.glfwWindowHint(c.GLFW_CLIENT_API, c.GLFW_NO_API);
    _ = c.glfwWindowHint(c.GLFW_RESIZABLE, c.GLFW_TRUE);
    if (options.quiet) {
        _ = c.glfwWindowHint(c.GLFW_FOCUSED, c.GLFW_FALSE);
        _ = c.glfwWindowHint(c.GLFW_FOCUS_ON_SHOW, c.GLFW_FALSE);
    }

    const w: c_int = @intCast(options.size[0]);
    const h: c_int = @intCast(options.size[1]);
    const window = c.glfwCreateWindow(w, h, options.title.ptr, null, null) orelse {
        c.glfwTerminate();
        return error.WindowFailed;
    };
    if (options.quiet) place_leftmost(window, w, h);
    _ = c.glfwSetFramebufferSizeCallback(window, on_framebuffer_size);
    _ = c.glfwSetWindowFocusCallback(window, on_focus);
    _ = c.glfwSetWindowIconifyCallback(window, on_iconify);
    // glfw scans /dev/input on the first joystick call: at load, not in the first frame
    _ = c.glfwJoystickPresent(c.GLFW_JOYSTICK_1);
    return window;
}

fn place_leftmost(window: *c.GLFWwindow, w: c_int, h: c_int) void {
    var n: c_int = 0;
    const monitors = c.glfwGetMonitors(&n) orelse return;
    var best: ?[4]c_int = null;
    for (monitors[0..@intCast(n)]) |m| {
        var a: [4]c_int = undefined;
        c.glfwGetMonitorWorkarea(m, &a[0], &a[1], &a[2], &a[3]);
        if (best == null or a[0] < best.?[0]) best = a;
    }
    const a = best orelse return;
    c.glfwSetWindowPos(window, a[0] + @divTrunc(a[2] - w, 2), a[1] + @divTrunc(a[3] - h, 2));
}
