const c = @import("c_vk_glfw");
const std = @import("std");
const Renderer = @import("../Renderer.zig");
const alloc = std.heap.page_allocator; // TODO: better allocator
const vk_util = @import("vk/util.zig");
const Base = @import("vk/Base.zig");
const Queue = @import("vk/Queue.zig");
const SwapChain = @import("vk/SwapChain.zig");
const Pipeline = @import("vk/Pipeline.zig");
const Sync = @import("vk/Sync.zig");
const Command = @import("vk/Command.zig");
const Resources = @import("vk/Resources.zig");
const L = @import("vk/spirv/layout.zig");
const mem = @import("vk/mem.zig");
const frame_stats = @import("../frame_stats.zig");
const io = @import("../util/io.zig");
const req_vksuc = vk_util.req_vksuc;

// this is used by Renderer as a subtrait
pub const Error = vk_util.ZVkError;

const scene_vert align(@alignOf(u32)) = @embedFile("scene_vertex_shader").*;
const scene_frag align(@alignOf(u32)) = @embedFile("scene_fragment_shader").*;
const light_vert align(@alignOf(u32)) = @embedFile("light_vertex_shader").*;
const light_frag align(@alignOf(u32)) = @embedFile("light_fragment_shader").*;
const shadow_vert align(@alignOf(u32)) = @embedFile("shadow_vertex_shader").*;
const shadow_frag align(@alignOf(u32)) = @embedFile("shadow_fragment_shader").*;

base: Base,
queue: Queue,
swap_chain_data: SwapChain.Data,
shadow_pipeline: Pipeline,
scene_pipeline: Pipeline,
light_pipeline: Pipeline,
command: Command,
sync: Sync,
res: Resources,
frame_counter: u32 = 0,
resized: bool = false,
view_h: u32,
max_aspect: [2]u32,
min_aspect: [2]u32,
// gpu timestamps, two per frame slot
queries: c.VkQueryPool,
ms_per_tick: f32,
gpu_ms: f32 = 0,
// frame probes for tests: copy the next frame back and compute stats on it
probe_wanted: bool = false,
probe_buf: ?mem.Buffer = null,
probe_bytes: usize = 0,
prev_pixels: []u8 = &.{},
prev2_pixels: []u8 = &.{},
// size of the last probed frame
prev_size: [2]u32 = .{ 0, 0 },
// screen px offset of the camera at the last two probes, to undo scrolling for flicker
prev_cam: [2]f32 = .{ 0, 0 },
prev2_cam: [2]f32 = .{ 0, 0 },
probe_stats: ?frame_stats.Stats = null,

pub fn init(config: Renderer.Config) Error!@This() {
    // the shadow map is sized for the widest view
    const widest = config.view_h * config.max_aspect[0] / config.max_aspect[1];
    if (config.view_h > L.max_view[1] or widest > L.max_view[0]) {
        std.log.err("view {d}x{d} exceeds the shadow map", .{ widest, config.view_h });
        return error.ErrorInitializationFailed;
    }
    const base = try Base.init(
        alloc,
        config.title,
        config.window,
        config.headless,
        config.quiet_window,
    );
    const queue = try Queue.init(base.device, base.qf_ids);

    const swap_chain_data = try SwapChain.Data.init(
        alloc,
        base.sc_sup,
        base.window,
        base.surface,
        base.qf_ids,
        base.device,
        base.phys_device,
    );

    const command = try Command.init(base.device, base.qf_ids);
    const res = try Resources.init(
        base.device,
        base.phys_device,
        queue.graphics,
        command,
        config.sheet,
        config.material,
        config.map,
        swap_chain_data.extent,
    );

    const shadow_pipeline = try Pipeline.init(
        base.device,
        &.{Resources.shadow_format},
        res.set_layout,
        &shadow_vert,
        &shadow_frag,
        .max,
    );
    const scene_formats = [_]c.VkFormat{Resources.gbuf_format};
    const scene_pipeline = try Pipeline.init(
        base.device,
        &scene_formats,
        res.set_layout,
        &scene_vert,
        &scene_frag,
        .premultiplied,
    );
    const light_pipeline = try Pipeline.init(
        base.device,
        &.{swap_chain_data.img_format},
        res.set_layout,
        &light_vert,
        &light_frag,
        .none,
    );

    const sync = try Sync.init(
        alloc,
        base.device,
        @intCast(swap_chain_data.imgs.len),
    );
    const queries = try init_queries(base.device, command, queue.graphics);
    var props: c.VkPhysicalDeviceProperties = undefined;
    c.vkGetPhysicalDeviceProperties(base.phys_device, &props);

    return @This(){
        .base = base,
        .queue = queue,
        .swap_chain_data = swap_chain_data,
        .shadow_pipeline = shadow_pipeline,
        .scene_pipeline = scene_pipeline,
        .light_pipeline = light_pipeline,
        .command = command,
        .sync = sync,
        .res = res,
        .view_h = config.view_h,
        .max_aspect = config.max_aspect,
        .min_aspect = config.min_aspect,
        .queries = queries,
        .ms_per_tick = props.limits.timestampPeriod / 1e6,
    };
}

pub fn deinit(self: *@This()) Error!void {
    // before deinit ANYTHING, sync with gpu
    try req_vksuc(c.vkDeviceWaitIdle(self.base.device));

    if (self.probe_buf) |b| b.deinit(self.base.device);
    alloc.free(self.prev_pixels);
    alloc.free(self.prev2_pixels);
    c.vkDestroyQueryPool(self.base.device, self.queries, null);
    self.sync.deinit(alloc);
    self.command.deinit();
    self.light_pipeline.deinit();
    self.scene_pipeline.deinit();
    self.shadow_pipeline.deinit();
    self.res.deinit();
    self.swap_chain_data.destroy(alloc);
    self.base.deinit();
}

fn init_queries(device: c.VkDevice, command: Command, queue: c.VkQueue) Error!c.VkQueryPool {
    const ci = c.VkQueryPoolCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_QUERY_POOL_CREATE_INFO,
        .queryType = c.VK_QUERY_TYPE_TIMESTAMP,
        .queryCount = 2 * Command.max_flightframes,
    };
    var pool: c.VkQueryPool = null;
    try req_vksuc(c.vkCreateQueryPool(device, &ci, null, &pool));
    errdefer c.vkDestroyQueryPool(device, pool, null);
    // reset once so reading slots that never ran yet is valid
    const cmd = try command.begin_one_shot();
    c.vkCmdResetQueryPool(cmd, pool, 0, ci.queryCount);
    try command.end_one_shot(cmd, queue);
    return pool;
}

// folds finished timestamp pairs into the smoothed gpu frame time
fn read_queries(self: *@This()) void {
    for (0..Command.max_flightframes) |slot| {
        var v: [4]u64 = undefined; // start, available, end, available
        const flags = c.VK_QUERY_RESULT_64_BIT | c.VK_QUERY_RESULT_WITH_AVAILABILITY_BIT;
        const first: u32 = @intCast(slot * 2);
        const r = c.vkGetQueryPoolResults(
            self.base.device,
            self.queries,
            first,
            2,
            @sizeOf(@TypeOf(v)),
            &v,
            2 * @sizeOf(u64),
            flags,
        );
        if (r != c.VK_SUCCESS or v[1] == 0 or v[3] == 0 or v[2] < v[0]) continue;
        const ms = @as(f32, @floatFromInt(v[2] - v[0])) * self.ms_per_tick;
        self.gpu_ms = if (self.gpu_ms == 0) ms else self.gpu_ms * 0.9 + ms * 0.1;
    }
}

pub fn request_probe(self: *@This()) void {
    self.probe_wanted = true;
}

pub fn take_probe(self: *@This()) ?frame_stats.Stats {
    defer self.probe_stats = null;
    return self.probe_stats;
}

// the last probed frame: bgra rows, width, height (empty before the first probe)
pub fn last_frame(self: *const @This()) Renderer.Frame_pixels {
    return .{ .bgra = self.prev_pixels, .w = self.prev_size[0], .h = self.prev_size[1] };
}

pub fn gpu_frame_ms(self: *const @This()) f32 {
    return self.gpu_ms;
}

// host buffer for one frame of bgra pixels, regrown when the window grew
fn probe_target(self: *@This(), bytes: usize) Error!c.VkBuffer {
    if (self.probe_buf == null or self.probe_bytes < bytes) {
        if (self.probe_buf) |b| b.deinit(self.base.device);
        self.probe_buf = null;
        self.probe_buf = try mem.Buffer.init(
            self.base.device,
            self.base.phys_device,
            bytes,
            c.VK_BUFFER_USAGE_TRANSFER_DST_BIT,
            c.VK_MEMORY_PROPERTY_HOST_VISIBLE_BIT | c.VK_MEMORY_PROPERTY_HOST_COHERENT_BIT,
        );
        self.probe_bytes = bytes;
    }
    return self.probe_buf.?.buf;
}

// waits for the probed frame and turns its pixels into stats
fn finish_probe(self: *@This(), size: [2]u32, palette: *const [16]u32, cam: [2]f32) Error!void {
    try req_vksuc(c.vkDeviceWaitIdle(self.base.device));
    const bytes = @as(usize, size[0]) * size[1] * 4;
    const pixels = (try self.probe_buf.?.map(self.base.device))[0..bytes];
    defer c.vkUnmapMemory(self.base.device, self.probe_buf.?.mem);
    const scale = self.fit().scale;
    const cam_px = [2]f32{ cam[0] * scale, cam[1] * scale };
    const prev: ?frame_stats.Earlier = if (self.prev_pixels.len == bytes) .{
        .px = self.prev_pixels,
        .shift = shift_since(self.prev_cam, cam_px),
    } else null;
    const prev2: ?frame_stats.Earlier = if (self.prev2_pixels.len == bytes) .{
        .px = self.prev2_pixels,
        .shift = shift_since(self.prev2_cam, cam_px),
    } else null;
    self.probe_stats = frame_stats.compute(pixels, size[0], size[1], palette, prev, prev2);
    self.prev2_cam = self.prev_cam;
    self.prev_cam = cam_px;
    // keep the last two frames: the older buffer becomes the newest
    if (self.prev_pixels.len != bytes) {
        alloc.free(self.prev2_pixels);
        self.prev2_pixels = &.{};
        alloc.free(self.prev_pixels);
        self.prev_pixels = alloc.alloc(u8, bytes) catch return Error.ErrorOutOfHostMemory;
    } else {
        if (self.prev2_pixels.len != bytes) {
            alloc.free(self.prev2_pixels);
            self.prev2_pixels = alloc.alloc(u8, bytes) catch return Error.ErrorOutOfHostMemory;
        }
        std.mem.swap([]u8, &self.prev_pixels, &self.prev2_pixels);
    }
    @memcpy(self.prev_pixels, pixels);
    self.prev_size = size;
    self.probe_wanted = false;
}

pub fn poll(self: *@This()) bool {
    if (self.base.window == null) return false;
    c.glfwPollEvents();
    return c.glfwWindowShouldClose(self.base.window) != 0;
}

fn extent(self: *const @This()) [2]u32 {
    const e = self.swap_chain_data.extent;
    return .{ e.width, e.height };
}

fn fit(self: *const @This()) Renderer.Fit {
    return Renderer.fit(self.extent(), self.view_h, self.min_aspect, self.max_aspect);
}

pub fn view(self: *const @This()) [2]f32 {
    return self.fit().view;
}

pub fn key_down(self: *const @This(), key: Renderer.Key) bool {
    if (self.base.window == null) return false;
    const code: c_int = switch (key) {
        .w => c.GLFW_KEY_W,
        .a => c.GLFW_KEY_A,
        .s => c.GLFW_KEY_S,
        .d => c.GLFW_KEY_D,
        .up => c.GLFW_KEY_UP,
        .down => c.GLFW_KEY_DOWN,
        .left => c.GLFW_KEY_LEFT,
        .right => c.GLFW_KEY_RIGHT,
        .left_control => c.GLFW_KEY_LEFT_CONTROL,
        .right_control => c.GLFW_KEY_RIGHT_CONTROL,
        .left_shift => c.GLFW_KEY_LEFT_SHIFT,
        .right_shift => c.GLFW_KEY_RIGHT_SHIFT,
        .f3 => c.GLFW_KEY_F3,
        .space => c.GLFW_KEY_SPACE,
        .escape => c.GLFW_KEY_ESCAPE,
        .e => c.GLFW_KEY_E,
        .enter => c.GLFW_KEY_ENTER,
        .q => c.GLFW_KEY_Q,
        .i => c.GLFW_KEY_I,
        .tab => c.GLFW_KEY_TAB,
        .f => c.GLFW_KEY_F,
        .j => c.GLFW_KEY_J,
        .r => c.GLFW_KEY_R,
        .k => c.GLFW_KEY_K,
        .c => c.GLFW_KEY_C,
        .l => c.GLFW_KEY_L,
        .g => c.GLFW_KEY_G,
        .h => c.GLFW_KEY_H,
        .v => c.GLFW_KEY_V,
        .n => c.GLFW_KEY_N,
        .t => c.GLFW_KEY_T,
        .u => c.GLFW_KEY_U,
    };
    return c.glfwGetKey(self.base.window, code) == c.GLFW_PRESS;
}

const pad_buttons = std.enums.EnumArray(Renderer.PadButton, c_int).init(.{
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
const pad_axes = std.enums.EnumArray(Renderer.PadAxis, c_int).init(.{
    .lx = c.GLFW_GAMEPAD_AXIS_LEFT_X,
    .ly = c.GLFW_GAMEPAD_AXIS_LEFT_Y,
    .rx = c.GLFW_GAMEPAD_AXIS_RIGHT_X,
    .ry = c.GLFW_GAMEPAD_AXIS_RIGHT_Y,
    .l2 = c.GLFW_GAMEPAD_AXIS_LEFT_TRIGGER,
    .r2 = c.GLFW_GAMEPAD_AXIS_RIGHT_TRIGGER,
});

// glfw finds pads plugged in or out while polling events; triggers come as -1..1
pub fn pad(self: *const @This()) ?Renderer.Pad {
    if (self.base.window == null) return null;
    var st: c.GLFWgamepadstate = undefined;
    for (c.GLFW_JOYSTICK_1..c.GLFW_JOYSTICK_LAST + 1) |jid| {
        if (c.glfwGetGamepadState(@intCast(jid), &st) != c.GLFW_TRUE) continue;
        var p: Renderer.Pad = .{};
        for (std.enums.values(Renderer.PadButton)) |b| {
            p.buttons.setPresent(b, st.buttons[@intCast(pad_buttons.get(b))] == c.GLFW_PRESS);
        }
        for (std.enums.values(Renderer.PadAxis)) |a| {
            const v = st.axes[@intCast(pad_axes.get(a))];
            p.axes.set(a, if (a == .l2 or a == .r2) (v + 1) / 2 else v);
        }
        return p;
    }
    return null;
}

pub fn seconds(self: *const @This()) f64 {
    if (self.base.window != null) return c.glfwGetTime();
    const ns = std.Io.Clock.awake.now(io.get()).nanoseconds;
    return @as(f64, @floatFromInt(ns)) / std.time.ns_per_s;
}

// must catch all errors, since this is a "subtrait" of Renderer.render
// and error union return is expensive for every loop it.
// how far the world moved on screen between two camera positions in screen px
fn shift_since(then: [2]f32, now: [2]f32) [2]i32 {
    return .{ @intFromFloat(@round(then[0] - now[0])), @intFromFloat(@round(then[1] - now[1])) };
}

// light 0..1 per channel as 0xRRGGBB, lights' color word (the shaders take its luma)
fn rgb_word(rgb: [3]f32) u32 {
    var w: u32 = 0;
    for (rgb) |v| w = w << 8 | @as(u32, @intFromFloat(@round(std.math.clamp(v, 0, 1) * 255)));
    return w;
}

pub fn render(self: *@This(), frame: Renderer.Frame) Renderer.RenderReturn {
    const fb = Base.framebuffer_size(self.base.window);
    const ext = self.extent();
    if (fb[0] != ext[0] or fb[1] != ext[1]) self.resized = true;

    self.read_queries();
    const f = self.fit();
    const probing = self.probe_wanted and self.swap_chain_data.readable;
    const readback: ?c.VkBuffer = if (probing)
        self.probe_target(@as(usize, ext[0]) * ext[1] * 4) catch return error.GenericError
    else
        null;
    var palette: [16]u32 = undefined;
    for (&palette, frame.palette, frame.ramps) |*p, rgb, ramp| {
        p.* = rgb & 0xffffff | @as(u32, @as(u8, @bitCast(ramp))) << L.ramp_shift;
    }
    var push = L.Push{
        .palette = palette,
        .cam = frame.cam,
        .view = f.view,
        .map_size = self.res.map_size,
        .time = frame.time,
        .scale = f.scale,
        .ambient = L.luma_of(rgb_word(frame.ambient)),
        .sun = L.luma_of(rgb_word(frame.sun)),
        .sun_shadow = frame.sun_shadow,
        .light_count = 0,
        .flags = @as(u32, frame.glow) << L.glow_mask_shift |
            @as(u32, frame.clear_color) << L.clear_shift |
            level(frame.fog, L.fog_levels) << L.fog_shift |
            level(frame.gust - 1, L.gust_levels) << L.gust_shift |
            (if (frame.shadows) 0 else L.flag_no_shadows) |
            (if (frame.normals) 0 else L.flag_no_normals) |
            (if (frame.clouds) 0 else L.flag_no_clouds) |
            (if (frame.wind) 0 else L.flag_no_wind) |
            (if (frame.impact) L.flag_impact else 0),
        .viewport_x = f.viewport[0],
        .viewport_y = f.viewport[1],
    };
    const bg = frame.palette[frame.clear_color];
    const clear = [4]f32{
        @as(f32, @floatFromInt(bg >> 16 & 255)) / 255.0,
        @as(f32, @floatFromInt(bg >> 8 & 255)) / 255.0,
        @as(f32, @floatFromInt(bg & 255)) / 255.0,
        1.0,
    };
    const submitted = vk_util.draw_frame(
        alloc,
        self.base.window,
        &self.sync,
        &self.swap_chain_data,
        self.command,
        self.shadow_pipeline.pass(),
        self.scene_pipeline.pass(),
        self.light_pipeline.pass(),
        self.queue,
        &self.frame_counter,
        &self.resized,
        &self.res,
        &push,
        frame.sprites,
        frame.lights,
        L.Warm.of(frame.warm),
        f.viewport,
        clear,
        self.queries,
        readback,
    ) catch return error.GenericError;
    if (probing and submitted)
        self.finish_probe(ext, frame.palette, frame.cam) catch return error.GenericError;
    return .Success;
}

test "rgb word" {
    try std.testing.expectEqual(@as(u32, 0xff8000), rgb_word(.{ 1, 0.502, 0 }));
    try std.testing.expectEqual(@as(u32, 0x0000ff), rgb_word(.{ -1, 0, 7 }));
}

// a 0..1 share as a whole level of `most`
fn level(share: f32, comptime most: u32) u32 {
    return @intFromFloat(@round(std.math.clamp(share, 0, 1) * most));
}
