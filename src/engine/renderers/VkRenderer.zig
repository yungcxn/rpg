const c = @import("c_vk_glfw");
const std = @import("std");
const Renderer = @import("../Renderer.zig");
const alloc = std.heap.page_allocator;
const vk_util = @import("vk/util.zig");
const Base = @import("vk/Base.zig");
const Queue = @import("vk/Queue.zig");
const SwapChain = @import("vk/SwapChain.zig");
const Pipeline = @import("vk/Pipeline.zig");
const Sync = @import("vk/Sync.zig");
const Command = @import("vk/Command.zig");
const Resources = @import("vk/Resources.zig");
const layout = @import("vk/spirv/layout.zig");
const Probe = @import("vk/Probe.zig");
const frame_stats = @import("../frame_stats.zig");
const io = @import("../util/io.zig");
const require_success = vk_util.require_success;

pub const Error = vk_util.ZVkError;

const channel_max = 255;
const rgb_mask = 0xffffff;
const ns_per_ms = 1e6;
const timestamps_per_frame = 2;
const gpu_keep = 0.9;
const gpu_blend = 0.1;
const offscreen_frame_s = 1.0 / 60.0;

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
resources: Resources,
frame_counter: u32 = 0,
resized: bool = false,
next_frame_s: f64 = 0,
view_h: u32,
max_aspect: [2]u32,
min_aspect: [2]u32,
timestamp_pool: c.VkQueryPool,
ms_per_timestamp_tick: f32,
gpu_ms: f32 = 0,
probe: Probe = .{},

pub fn init(config: Renderer.Config) Error!@This() {
    const widest = config.view_h * config.max_aspect[0] / config.max_aspect[1];
    if (config.view_h > layout.max_view[1] or widest > layout.max_view[0]) {
        std.log.err("view {d}x{d} exceeds the shadow map", .{ widest, config.view_h });
        return error.ErrorInitializationFailed;
    }
    const base = try Base.init(
        alloc,
        config.title,
        config.window,
        Base.Mode.choose(config.headless, config.offscreen),
        config.quiet_window,
    );
    const queue = try Queue.init(&base);

    const swap_chain_data = if (base.mode == .offscreen)
        try SwapChain.Data.init_offscreen(alloc, &base, config.window, Command.max_flightframes)
    else
        try SwapChain.Data.init(alloc, &base);

    const command = try Command.init(base.device, base.qf_ids);
    const resources = try Resources.init(
        &base,
        queue.graphics,
        command,
        config.sheet,
        config.material,
        config.map,
        config.menu,
        swap_chain_data.extent,
    );

    const shadow_pipeline = try Pipeline.init(
        base.device,
        &.{Resources.shadow_format},
        resources.set_layout,
        &shadow_vert,
        &shadow_frag,
        .max,
    );
    const scene_formats = [_]c.VkFormat{Resources.gbuf_format};
    const scene_pipeline = try Pipeline.init(
        base.device,
        &scene_formats,
        resources.set_layout,
        &scene_vert,
        &scene_frag,
        .premultiplied,
    );
    const light_pipeline = try Pipeline.init(
        base.device,
        &.{swap_chain_data.img_format},
        resources.set_layout,
        &light_vert,
        &light_frag,
        .none,
    );

    const sync = try Sync.init(
        alloc,
        base.device,
        @intCast(swap_chain_data.imgs.len),
    );
    const timestamp_pool = try init_timestamp_pool(base.device, command, queue.graphics);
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
        .resources = resources,
        .view_h = config.view_h,
        .max_aspect = config.max_aspect,
        .min_aspect = config.min_aspect,
        .timestamp_pool = timestamp_pool,
        .ms_per_timestamp_tick = props.limits.timestampPeriod / ns_per_ms,
    };
}

pub fn deinit(self: *@This()) Error!void {
    try require_success(c.vkDeviceWaitIdle(self.base.device));

    self.probe.deinit(self.base.device);
    c.vkDestroyQueryPool(self.base.device, self.timestamp_pool, null);
    self.sync.deinit(alloc);
    self.command.deinit();
    self.light_pipeline.deinit();
    self.scene_pipeline.deinit();
    self.shadow_pipeline.deinit();
    self.resources.deinit();
    self.swap_chain_data.destroy(alloc);
    self.base.deinit();
}

fn init_timestamp_pool(device: c.VkDevice, command: Command, queue: c.VkQueue) Error!c.VkQueryPool {
    const create_info = c.VkQueryPoolCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_QUERY_POOL_CREATE_INFO,
        .queryType = c.VK_QUERY_TYPE_TIMESTAMP,
        .queryCount = timestamps_per_frame * Command.max_flightframes,
    };
    var pool: c.VkQueryPool = null;
    try require_success(c.vkCreateQueryPool(device, &create_info, null, &pool));
    errdefer c.vkDestroyQueryPool(device, pool, null);
    const cmd = try command.begin_one_shot();
    c.vkCmdResetQueryPool(cmd, pool, 0, create_info.queryCount);
    try command.end_one_shot(cmd, queue);
    return pool;
}

fn read_queries(self: *@This()) void {
    for (0..Command.max_flightframes) |slot| {
        var stamps: [4]u64 = undefined;
        const flags = c.VK_QUERY_RESULT_64_BIT | c.VK_QUERY_RESULT_WITH_AVAILABILITY_BIT;
        const first: u32 = @intCast(slot * timestamps_per_frame);
        const result = c.vkGetQueryPoolResults(
            self.base.device,
            self.timestamp_pool,
            first,
            timestamps_per_frame,
            @sizeOf(@TypeOf(stamps)),
            &stamps,
            timestamps_per_frame * @sizeOf(u64),
            flags,
        );
        if (result != c.VK_SUCCESS or stamps[1] == 0 or stamps[3] == 0) continue;
        if (stamps[2] < stamps[0]) continue;

        const ms = @as(f32, @floatFromInt(stamps[2] - stamps[0])) * self.ms_per_timestamp_tick;
        self.gpu_ms = if (self.gpu_ms == 0) ms else self.gpu_ms * gpu_keep + ms * gpu_blend;
    }
}

pub fn request_probe(self: *@This()) void {
    self.probe.request();
}

pub fn take_probe(self: *@This()) ?frame_stats.Stats {
    return self.probe.take();
}

pub fn last_frame(self: *const @This()) Renderer.FramePixels {
    return self.probe.last_frame();
}

pub fn gpu_frame_ms(self: *const @This()) f32 {
    return self.gpu_ms;
}

pub fn poll(self: *@This()) bool {
    if (self.base.window == null) return false;
    c.glfwPollEvents();
    return c.glfwWindowShouldClose(self.base.window) != 0;
}

fn extent(self: *const @This()) [2]u32 {
    const swap_extent = self.swap_chain_data.extent;
    return .{ swap_extent.width, swap_extent.height };
}

fn fit(self: *const @This()) Renderer.Fit {
    return Renderer.fit(self.extent(), self.view_h, self.min_aspect, self.max_aspect);
}

pub fn view(self: *const @This()) [2]f32 {
    return self.fit().view;
}

const key_codes = blk: {
    var codes = std.enums.EnumArray(Renderer.Key, c_int).initUndefined();
    for (std.enums.values(Renderer.Key)) |key| {
        const name = @tagName(key);
        var upper: [name.len]u8 = undefined;
        for (&upper, name) |*out, char| out.* = std.ascii.toUpper(char);
        codes.set(key, @field(c, "GLFW_KEY_" ++ upper));
    }
    break :blk codes;
};

pub fn key_down(self: *const @This(), key: Renderer.Key) bool {
    if (self.base.window == null) return false;
    return c.glfwGetKey(self.base.window, key_codes.get(key)) == c.GLFW_PRESS;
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

fn rgb_word(rgb: [3]f32) u32 {
    var word: u32 = 0;
    for (rgb) |channel| {
        const level_255: u32 = @intFromFloat(@round(std.math.clamp(channel, 0, 1) * channel_max));
        word = word << 8 | level_255;
    }
    return word;
}

fn draw_frame(
    self: *@This(),
    push: *layout.Push,
    sprites: []const layout.Sprite,
    lights: []const layout.Light,
    warm: layout.Warm,
    viewport: [4]f32,
    clear: [4]f32,
    readback: ?c.VkBuffer,
) Error!bool {
    const frame_idx = self.frame_counter;
    try self.sync.draw_fence_wait(frame_idx);

    const offscreen = self.base.mode == .offscreen;
    var img_idx: u32 = 0;
    if (offscreen) {
        img_idx = frame_idx;
    } else if (vk_util.check(c.vkAcquireNextImageKHR(
        self.sync.device,
        self.swap_chain_data.swap_chain,
        std.math.maxInt(u64),
        self.sync.present_complete_sems[frame_idx],
        null,
        &img_idx,
    ))) |ok| switch (ok) {
        .Success, .SuboptimalKHR => {},
        else => return Error.Unhandled,
    } else |err| switch (err) {
        Error.ErrorOutOfDateKHR => {
            std.log.debug("Swap chain out of date or surface lost - recreating", .{});
            try self.recreate_swap_chain();
            return false;
        },
        else => return err,
    }

    try self.sync.draw_fence_reset(frame_idx);

    const resources = &self.resources;
    const sprite_slot = resources.sprites.write(frame_idx, layout.Sprite, sprites);
    var packed_lights: [layout.max_lights]layout.PackedLight = undefined;
    const capped = packed_lights[0..@min(lights.len, layout.max_lights)];
    for (capped, lights[0..capped.len]) |*packed_light, light| packed_light.* = .of(light);
    const light_slot = resources.lights.write(frame_idx, layout.PackedLight, capped);
    resources.lights.write_at(frame_idx, @offsetOf(layout.Lights, "warm"), std.mem.asBytes(&warm));
    push.light_count = light_slot[1];

    try self.command.record_command_buffer(
        frame_idx,
        self.swap_chain_data.imgs[img_idx],
        self.swap_chain_data.img_views[img_idx],
        self.swap_chain_data.extent,
        .{
            .shadow = self.shadow_pipeline.pass(),
            .scene = self.scene_pipeline.pass(),
            .light = self.light_pipeline.pass(),
            .set = resources.set,
            .ubo_offsets = .{ sprite_slot[0], light_slot[0] },
            .instances = 1 + sprite_slot[1],
            .push = push,
            .viewport = viewport,
            .clear = clear,
            .queries = self.timestamp_pool,
            .query_first = frame_idx * timestamps_per_frame,
            .readback = readback,
            .present = !offscreen,
            .targets = resources.targets,
            .shadow_img = resources.shadow_map.img,
            .shadow_view = resources.shadow_map.view,
        },
    );

    const wait_mask: c.VkPipelineStageFlags = c.VK_PIPELINE_STAGE_COLOR_ATTACHMENT_OUTPUT_BIT;
    const submit_info = c.VkSubmitInfo{
        .sType = c.VK_STRUCTURE_TYPE_SUBMIT_INFO,
        .waitSemaphoreCount = @intFromBool(!offscreen),
        .pWaitSemaphores = &self.sync.present_complete_sems[frame_idx],
        .pWaitDstStageMask = &wait_mask,
        .commandBufferCount = 1,
        .pCommandBuffers = &self.command.cmd_bufs[frame_idx],
        .signalSemaphoreCount = @intFromBool(!offscreen),
        .pSignalSemaphores = &self.sync.render_finished_sems[img_idx],
    };
    try vk_util.require_success(
        c.vkQueueSubmit(self.queue.graphics, 1, &submit_info, self.sync.fences_d[frame_idx]),
    );
    if (offscreen) {
        self.frame_counter = (frame_idx + 1) % Command.max_flightframes;
        return true;
    }

    const present_info = c.VkPresentInfoKHR{
        .sType = c.VK_STRUCTURE_TYPE_PRESENT_INFO_KHR,
        .waitSemaphoreCount = 1,
        .pWaitSemaphores = &self.sync.render_finished_sems[img_idx],
        .swapchainCount = 1,
        .pSwapchains = &self.swap_chain_data.swap_chain,
        .pImageIndices = &img_idx,
    };

    var resize = self.resized;
    if (vk_util.check(c.vkQueuePresentKHR(self.queue.present, &present_info))) |ok| switch (ok) {
        .SuboptimalKHR => {
            std.log.debug("Swap chain suboptimal - recreating", .{});
            resize = true;
        },
        .Success => {},
        else => return Error.Unhandled,
    } else |err| switch (err) {
        Error.ErrorOutOfDateKHR => {
            std.log.debug("Swap chain out of date or surface lost - recreating", .{});
            resize = true;
        },
        else => return err,
    }

    if (resize) {
        self.resized = false;
        try self.recreate_swap_chain();
    }

    self.frame_counter = (frame_idx + 1) % Command.max_flightframes;
    return true;
}

fn recreate_swap_chain(self: *@This()) Error!void {
    try self.swap_chain_data.reinit(alloc, self.base.window);
    try self.sync.reinit(alloc, @intCast(self.swap_chain_data.imgs.len));
    try self.resources.resize_targets(self.swap_chain_data.extent);
}

fn pace_offscreen(self: *@This()) void {
    const now = self.seconds();
    if (now < self.next_frame_s) {
        const wait_ns: u64 = @intFromFloat((self.next_frame_s - now) * std.time.ns_per_s);
        io.get().sleep(.fromNanoseconds(wait_ns), .awake) catch {};
    }
    self.next_frame_s = @max(self.next_frame_s + offscreen_frame_s, now);
}

pub fn render(self: *@This(), frame: Renderer.Frame) Renderer.RenderReturn {
    defer if (self.base.mode == .offscreen) self.pace_offscreen();
    const framebuffer = Base.framebuffer_size(self.base.window);
    const swap_extent = self.extent();
    if (framebuffer[0] != swap_extent[0] or framebuffer[1] != swap_extent[1]) self.resized = true;

    self.read_queries();
    const fit_now = self.fit();
    const probing = self.probe.wanted and self.swap_chain_data.readable;
    const readback: ?c.VkBuffer = if (probing)
        self.probe.target(
            self.base.device,
            self.base.phys_device,
            @as(usize, swap_extent[0]) * swap_extent[1] * 4,
        ) catch
            return error.GenericError
    else
        null;
    var palette: [16]u32 = undefined;
    for (&palette, frame.palette, frame.ramps) |*entry, rgb, ramp| {
        entry.* = rgb & rgb_mask | @as(u32, @as(u8, @bitCast(ramp))) << layout.ramp_shift;
    }
    var push = layout.Push{
        .palette = palette,
        .cam = frame.cam,
        .view = fit_now.view,
        .map_size = self.resources.map_size,
        .time = frame.time,
        .scale = fit_now.scale,
        .ambient = layout.luma_of(rgb_word(frame.ambient)),
        .sun = layout.luma_of(rgb_word(frame.sun)),
        .sun_shadow = frame.sun_shadow,
        .light_count = 0,
        .flags = @as(u32, frame.glow) << layout.glow_mask_shift |
            @as(u32, frame.clear_color) << layout.clear_shift |
            level(frame.fog, layout.fog_levels) << layout.fog_shift |
            level(frame.gust - 1, layout.gust_levels) << layout.gust_shift |
            (if (frame.shadows) 0 else layout.flag_no_shadows) |
            (if (frame.normals) 0 else layout.flag_no_normals) |
            (if (frame.clouds) 0 else layout.flag_no_clouds) |
            (if (frame.wind) 0 else layout.flag_no_wind) |
            (if (frame.impact) layout.flag_impact else 0),
        .viewport_x = fit_now.viewport[0],
        .viewport_y = fit_now.viewport[1],
    };

    const background = frame.palette[frame.clear_color];
    const clear = [4]f32{
        @as(f32, @floatFromInt(background >> 16 & channel_max)) / channel_max,
        @as(f32, @floatFromInt(background >> 8 & channel_max)) / channel_max,
        @as(f32, @floatFromInt(background & channel_max)) / channel_max,
        1.0,
    };
    const submitted = self.draw_frame(
        &push,
        frame.sprites,
        frame.lights,
        layout.Warm.of(frame.warm),
        fit_now.viewport,
        clear,
        readback,
    ) catch return error.GenericError;
    if (probing and submitted)
        self.probe.finish(
            self.base.device,
            swap_extent,
            frame.palette,
            frame.cam,
            self.fit().scale,
        ) catch return error.GenericError;
    return .Success;
}

test "rgb word" {
    try std.testing.expectEqual(@as(u32, 0xff8000), rgb_word(.{ 1, 0.502, 0 }));
    try std.testing.expectEqual(@as(u32, 0x0000ff), rgb_word(.{ -1, 0, 7 }));
}

fn level(share: f32, comptime most: u32) u32 {
    return @intFromFloat(@round(std.math.clamp(share, 0, 1) * most));
}

test "key codes are the glfw codes" {
    const expected = .{
        .{ .w, c.GLFW_KEY_W },
        .{ .a, c.GLFW_KEY_A },
        .{ .s, c.GLFW_KEY_S },
        .{ .d, c.GLFW_KEY_D },
        .{ .up, c.GLFW_KEY_UP },
        .{ .down, c.GLFW_KEY_DOWN },
        .{ .left, c.GLFW_KEY_LEFT },
        .{ .right, c.GLFW_KEY_RIGHT },
        .{ .left_control, c.GLFW_KEY_LEFT_CONTROL },
        .{ .right_control, c.GLFW_KEY_RIGHT_CONTROL },
        .{ .left_shift, c.GLFW_KEY_LEFT_SHIFT },
        .{ .right_shift, c.GLFW_KEY_RIGHT_SHIFT },
        .{ .f3, c.GLFW_KEY_F3 },
        .{ .space, c.GLFW_KEY_SPACE },
        .{ .escape, c.GLFW_KEY_ESCAPE },
        .{ .e, c.GLFW_KEY_E },
        .{ .enter, c.GLFW_KEY_ENTER },
        .{ .q, c.GLFW_KEY_Q },
        .{ .i, c.GLFW_KEY_I },
        .{ .tab, c.GLFW_KEY_TAB },
        .{ .f, c.GLFW_KEY_F },
        .{ .j, c.GLFW_KEY_J },
        .{ .r, c.GLFW_KEY_R },
        .{ .k, c.GLFW_KEY_K },
        .{ .c, c.GLFW_KEY_C },
        .{ .l, c.GLFW_KEY_L },
        .{ .g, c.GLFW_KEY_G },
        .{ .h, c.GLFW_KEY_H },
        .{ .v, c.GLFW_KEY_V },
        .{ .n, c.GLFW_KEY_N },
        .{ .t, c.GLFW_KEY_T },
        .{ .u, c.GLFW_KEY_U },
        .{ .b, c.GLFW_KEY_B },
    };
    try std.testing.expectEqual(std.enums.values(Renderer.Key).len, expected.len);
    inline for (expected) |pair| {
        try std.testing.expectEqual(@as(c_int, pair[1]), key_codes.get(pair[0]));
    }
}
