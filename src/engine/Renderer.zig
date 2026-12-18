//! the vulkan renderer: device, swap chain and the draw of one frame on the platform's window

const c = @import("c_vk_glfw");
const std = @import("std");
const draw = @import("engine:draw.zig");
const Platform = @import("engine:Platform.zig");
const alloc = std.heap.page_allocator;
const renderer_vk_result = @import("engine:Renderer/vk_result.zig");
const RendererBase = @import("engine:Renderer/Base.zig");
const RendererQueue = @import("engine:Renderer/Queue.zig");
const RendererSwapChain = @import("engine:Renderer/SwapChain.zig");
const RendererOffscreen = @import("engine:Renderer/Offscreen.zig");
const RendererPipeline = @import("engine:Renderer/Pipeline.zig");
const RendererSync = @import("engine:Renderer/Sync.zig");
const RendererCommand = @import("engine:Renderer/Command.zig");
const RendererResources = @import("engine:Renderer/Resources.zig");
const shader_layout = @import("engine:shader/layout.zig");
const RendererProbe = @import("engine:Renderer/Probe.zig");
const frame_stats = @import("engine:frame_stats.zig");
const perf = @import("engine:perf.zig");

const channel_max = 255;
const rgb_mask = 0xffffff;
const ns_per_ms = 1e6;
// FIXME perf: the gpu number cannot show the truth: 2 stamps a frame span shadow, scene and light
//   together (no time per pass, kb/perf.txt method); read_queries runs before the fence wait and
//   reads every flight slot each frame, so a finished frame is blended in about twice and a stale
//   slot is reread; then two ewmas (gpu_keep 0.9 here, 1/16 in system/lap.zig) and no max or p99,
//   so gpu spikes vanish; the start stamp at STAGE_2_NONE (Command.zig) can land while the previous
//   frame's light pass still runs (uncapped window frames count its tail)
//   fix: 4 stamps a slot (start, after the shadow, scene and light passes, all at
//   STAGE_2_ALL_COMMANDS), queryCount 4 x max_flightframes; read only slot frame_index right after
//   draw_fence_wait (known complete, no availability words); hand the raw per pass ms of each frame
//   to the laps (gpu_shadow, gpu_scene, gpu_light, avg/p99/max like the cpu parts, see
//   engine/perf.zig) and drop both ewmas; perf.zig's gpu limit can then go per pass
//   gain: no speed by itself; it makes every gpu lever measurable and the worst gpu frame visible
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

base: RendererBase,
queue: RendererQueue,
output: union(enum) { chain: RendererSwapChain, offscreen: RendererOffscreen },
shadow_pipeline: RendererPipeline,
scene_pipeline: RendererPipeline,
light_pipeline: RendererPipeline,
command: RendererCommand,
sync: RendererSync,
resources: RendererResources,
frame_counter: u32 = 0,
resized: bool = false,
next_frame_s: f64 = 0,
timestamp_pool: c.VkQueryPool,
ms_per_timestamp_tick: f32,
gpu_ms: f32 = 0,
probe: RendererProbe = .{},
tints: [shader_layout.tints_max][16]u4,

pub fn init(config: draw.Config, platform: *const Platform) renderer_vk_result.Error!@This() {
    const base = try RendererBase.init(alloc, platform, platform.title);
    const queue = try RendererQueue.init(&base);

    const output: @FieldType(@This(), "output") = if (platform.mode == .offscreen)
        .{ .offscreen = try RendererOffscreen.init(alloc, &base, RendererCommand.max_flightframes) }
    else
        .{ .chain = try RendererSwapChain.init(alloc, &base) };
    const out_images = switch (output) {
        inline else => |target| target.images,
    };

    const command = try RendererCommand.init(base.device, base.family_ids);
    const resources = try RendererResources.init(
        &base,
        queue.graphics,
        command,
        &config.atlases,
        out_images.extent,
    );

    const shadow_pipeline = try RendererPipeline.init(
        base.device,
        RendererResources.shadow_format,
        resources.pipeline_layout,
        &shadow_vert,
        &shadow_frag,
        .max,
    );
    const scene_pipeline = try RendererPipeline.init(
        base.device,
        RendererResources.gbuf_format,
        resources.pipeline_layout,
        &scene_vert,
        &scene_frag,
        // FIXME perf: the scene pass blends into the 64 bit gbuf though coverage is only 0 or 1
        //   (scene_fragment.zig; gbuf.encode multiplies the whole vector by it): every fragment of
        //   the full view map quad and of every sprite reads its destination, 64 bpp blending runs
        //   at half rop rate, and the blend forces the gbuf CLEAR (Command.zig attachment load op)
        //   fix: scene pipeline .none; scene_fragment discards coverage 0 sprite pixels (the map
        //   quad keeps writing its zeros, so nothing is left uncovered inside the viewport the
        //   light pass reads); gbuf load op DONT_CARE; the three land together; no depth buffer, so
        //   discard costs no early z; do it inside the art resolution change (FIXME at
        //   shader/layout.zig) if that lands first
        //   gain: guess 0.01-0.03 ms of 0.15 ms gpu at 1280x720 (~15 MB of reads a frame at 2x
        //   overdraw), more at 1440p; the per pass scene stamp shows it; same pixels, goldens
        //   unchanged
        .premultiplied,
    );
    const light_pipeline = try RendererPipeline.init(
        base.device,
        out_images.format,
        resources.pipeline_layout,
        &light_vert,
        &light_frag,
        .none,
    );

    const sync = try RendererSync.init(
        alloc,
        base.device,
        @intCast(out_images.imgs.len),
    );
    const timestamp_pool = try init_timestamp_pool(base.device, command, queue.graphics);
    var props: c.VkPhysicalDeviceProperties = undefined;
    c.vkGetPhysicalDeviceProperties(base.phys_device, &props);

    return @This(){
        .base = base,
        .queue = queue,
        .output = output,
        .shadow_pipeline = shadow_pipeline,
        .scene_pipeline = scene_pipeline,
        .light_pipeline = light_pipeline,
        .command = command,
        .sync = sync,
        .resources = resources,
        .timestamp_pool = timestamp_pool,
        .ms_per_timestamp_tick = props.limits.timestampPeriod / ns_per_ms,
        .tints = config.tints,
    };
}

pub fn deinit(self: *@This()) renderer_vk_result.Error!void {
    try renderer_vk_result.require_success(c.vkDeviceWaitIdle(self.base.device));

    self.probe.deinit(self.base.device);
    c.vkDestroyQueryPool(self.base.device, self.timestamp_pool, null);
    self.sync.deinit(alloc);
    self.command.deinit();
    self.light_pipeline.deinit();
    self.scene_pipeline.deinit();
    self.shadow_pipeline.deinit();
    self.resources.deinit();
    switch (self.output) {
        inline else => |*target| target.deinit(alloc, self.base.device),
    }
    self.base.deinit();
}

fn init_timestamp_pool(
    device: c.VkDevice,
    command: RendererCommand,
    queue: c.VkQueue,
) renderer_vk_result.Error!c.VkQueryPool {
    const create_info = c.VkQueryPoolCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_QUERY_POOL_CREATE_INFO,
        .queryType = c.VK_QUERY_TYPE_TIMESTAMP,
        .queryCount = timestamps_per_frame * RendererCommand.max_flightframes,
    };
    var pool: c.VkQueryPool = null;
    try renderer_vk_result.require_success(c.vkCreateQueryPool(device, &create_info, null, &pool));
    errdefer c.vkDestroyQueryPool(device, pool, null);

    const cmd = try command.begin_one_shot();
    c.vkCmdResetQueryPool(cmd, pool, 0, create_info.queryCount);
    try command.end_one_shot(cmd, queue);
    return pool;
}

fn read_queries(self: *@This()) void {
    for (0..RendererCommand.max_flightframes) |slot| {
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
        const available = result == c.VK_SUCCESS and stamps[1] != 0 and stamps[3] != 0;
        if (!available or stamps[2] < stamps[0]) continue;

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

pub fn last_frame(self: *const @This()) draw.Pixels {
    return self.probe.last_frame();
}

pub fn gpu_frame_ms(self: *const @This()) f32 {
    return self.gpu_ms;
}

fn images(self: *const @This()) *const RendererSwapChain.Images {
    return switch (self.output) {
        inline else => |*target| &target.images,
    };
}

fn extent(self: *const @This()) [2]u32 {
    const swap_extent = self.images().extent;
    return .{ swap_extent.width, swap_extent.height };
}

fn fit(self: *const @This()) draw.Fit {
    return draw.fit(self.extent());
}

pub fn view(self: *const @This()) [2]f32 {
    return self.fit().view;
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
    push: *shader_layout.Push,
    sprites: []const shader_layout.Sprite,
    lights: []const shader_layout.Light,
    remaps: shader_layout.Remaps,
    viewport: [4]f32,
    clear: [4]f32,
    readback: ?c.VkBuffer,
) renderer_vk_result.Error!bool {
    const frame_index = self.frame_counter;
    const fence_from = perf.now();
    try self.sync.draw_fence_wait(frame_index);
    perf.waited_since(fence_from);

    const offscreen = self.output == .offscreen;
    var image_index: u32 = 0;
    const acquire_from = perf.now();
    if (offscreen) {
        image_index = frame_index;
    } else if (renderer_vk_result.check(c.vkAcquireNextImageKHR(
        self.sync.device,
        self.output.chain.handle,
        std.math.maxInt(u64),
        self.sync.present_complete_sems[frame_index],
        null,
        &image_index,
    ))) |ok| switch (ok) {
        .Success, .SuboptimalKHR => {},
        else => return renderer_vk_result.Error.Unhandled,
    } else |err| switch (err) {
        renderer_vk_result.Error.ErrorOutOfDateKHR => {
            std.log.debug("Swap chain out of date or surface lost - recreating", .{});
            try self.recreate_swap_chain();
            return false;
        },
        else => return err,
    }

    perf.waited_since(acquire_from);
    try self.sync.draw_fence_reset(frame_index);

    const resources = &self.resources;
    const sprite_slot = resources.sprites.write(frame_index, shader_layout.Sprite, sprites);
    var packed_lights: [shader_layout.max_lights]shader_layout.PackedLight = undefined;
    const capped = packed_lights[0..@min(lights.len, shader_layout.max_lights)];
    for (capped, lights[0..capped.len]) |*packed_light, light| packed_light.* = .of(light);
    const light_slot = resources.lights.write(frame_index, shader_layout.PackedLight, capped);
    const remaps_at = @offsetOf(shader_layout.Lights, "remaps");
    resources.lights.write_at(frame_index, remaps_at, std.mem.asBytes(&remaps));
    push.light_count = light_slot[1];

    try self.command.record_command_buffer(
        frame_index,
        self.images().imgs[image_index],
        self.images().views[image_index],
        self.images().extent,
        .{
            .shadow = self.shadow_pipeline.pipeline,
            .scene = self.scene_pipeline.pipeline,
            .light = self.light_pipeline.pipeline,
            .pipeline_layout = resources.pipeline_layout,
            .set = resources.set,
            .ubo_offsets = .{ sprite_slot[0], light_slot[0] },
            .instances = 1 + sprite_slot[1],
            .push = push,
            .viewport = viewport,
            .clear = clear,
            .queries = self.timestamp_pool,
            .query_first = frame_index * timestamps_per_frame,
            .readback = readback,
            .present = !offscreen,
            .gbuf = resources.gbuf,
            .shadow_img = resources.shadow_map.img,
            .shadow_view = resources.shadow_map.view,
        },
    );

    const wait_mask: c.VkPipelineStageFlags = c.VK_PIPELINE_STAGE_COLOR_ATTACHMENT_OUTPUT_BIT;
    const submit_info = c.VkSubmitInfo{
        .sType = c.VK_STRUCTURE_TYPE_SUBMIT_INFO,
        .waitSemaphoreCount = @intFromBool(!offscreen),
        .pWaitSemaphores = &self.sync.present_complete_sems[frame_index],
        .pWaitDstStageMask = &wait_mask,
        .commandBufferCount = 1,
        .pCommandBuffers = &self.command.cmd_bufs[frame_index],
        .signalSemaphoreCount = @intFromBool(!offscreen),
        .pSignalSemaphores = &self.sync.render_finished_sems[image_index],
    };
    try renderer_vk_result.require_success(
        c.vkQueueSubmit(self.queue.graphics, 1, &submit_info, self.sync.draw_fences[frame_index]),
    );
    if (offscreen) {
        self.frame_counter = (frame_index + 1) % RendererCommand.max_flightframes;
        return true;
    }

    const present_info = c.VkPresentInfoKHR{
        .sType = c.VK_STRUCTURE_TYPE_PRESENT_INFO_KHR,
        .waitSemaphoreCount = 1,
        .pWaitSemaphores = &self.sync.render_finished_sems[image_index],
        .swapchainCount = 1,
        .pSwapchains = &self.output.chain.handle,
        .pImageIndices = &image_index,
    };

    var resize = self.resized;
    const present_from = perf.now();
    const presented = renderer_vk_result.check(c.vkQueuePresentKHR(
        self.queue.present,
        &present_info,
    ));
    perf.waited_since(present_from);
    if (presented) |ok| switch (ok) {
        .SuboptimalKHR => {
            std.log.debug("Swap chain suboptimal - recreating", .{});
            resize = true;
        },
        .Success => {},
        else => return renderer_vk_result.Error.Unhandled,
    } else |err| switch (err) {
        renderer_vk_result.Error.ErrorOutOfDateKHR => {
            std.log.debug("Swap chain out of date or surface lost - recreating", .{});
            resize = true;
        },
        else => return err,
    }

    if (resize) {
        self.resized = false;
        try self.recreate_swap_chain();
    }

    self.frame_counter = (frame_index + 1) % RendererCommand.max_flightframes;
    return true;
}

fn recreate_swap_chain(self: *@This()) renderer_vk_result.Error!void {
    try self.output.chain.reinit(alloc, &self.base);
    try self.sync.reinit(alloc, @intCast(self.images().imgs.len));
    try self.resources.resize_gbuf(self.images().extent);
}

fn pace_offscreen(self: *@This()) void {
    const now = self.base.platform.seconds();
    if (now < self.next_frame_s) {
        const wait_ns: u64 = @intFromFloat((self.next_frame_s - now) * std.time.ns_per_s);
        const from = perf.now();
        self.base.platform.io.sleep(.fromNanoseconds(wait_ns), .awake) catch {};
        perf.waited_since(from);
    }
    self.next_frame_s = @max(self.next_frame_s + offscreen_frame_s, now);
}

pub fn render(self: *@This(), drawn: draw.Frame) renderer_vk_result.Error!void {
    defer if (self.output == .offscreen) self.pace_offscreen();
    // FIXME perf: every windowed frame calls glfwGetFramebufferSize: on x11 an XGetWindowAttributes
    //   round trip to the server (syscalls and a wait); measured 2026-12-18 (probe/renderer/xrt.c,
    //   5000 calls, idle server): median 6 us, p99 21-36 us, max 0.3-0.42 ms, ~10 % of the release
    //   submit lap and a max of 3x the whole cpu frame; ctl perf runs offscreen, so no number shows
    //   it
    //   fix: Platform registers glfwSetFramebufferSizeCallback (glfw delivers ConfigureNotify
    //   inside glfwPollEvents at no extra round trip) and stores the size or a resized flag; render
    //   and SwapChain.zig read the stored size; keep it, do not lean on OUT_OF_DATE alone (nvidia
    //   on x11 does not always report it on a resize)
    //   gain: ~6 us median a windowed frame and the x server tail spikes; window mode submit p99
    const framebuffer = self.base.platform.framebuffer_size();
    const swap_extent = self.extent();
    if (framebuffer[0] != swap_extent[0] or framebuffer[1] != swap_extent[1]) self.resized = true;
    self.read_queries();

    const fit_now = self.fit();
    const probing = self.probe.wanted and self.images().readable;
    const readback: ?c.VkBuffer = if (probing)
        try self.probe.target(
            self.base.device,
            self.base.phys_device,
            @as(usize, swap_extent[0]) * swap_extent[1] * 4,
        )
    else
        null;

    var palette: [16]u32 = undefined;
    for (&palette, drawn.palette, drawn.ramps) |*entry, rgb, ramp| {
        entry.* = rgb & rgb_mask | @as(u32, @as(u8, @bitCast(ramp))) << shader_layout.ramp_shift;
    }
    var push = shader_layout.Push{
        .palette = palette,
        .cam = drawn.cam,
        .view = fit_now.view,
        .map_size = self.resources.map_size,
        .time = drawn.time,
        .scale = fit_now.scale,
        .ambient = shader_layout.luma_of(rgb_word(drawn.ambient)),
        .sun = shader_layout.luma_of(rgb_word(drawn.sun)),
        .sun_shadow = drawn.sun_shadow,
        .light_count = 0,
        .flags = @bitCast(shader_layout.Flags{
            .impact = drawn.impact,
            .no_shadows = !drawn.shadows,
            .no_normals = !drawn.normals,
            .no_clouds = !drawn.clouds,
            .no_wind = !drawn.wind,
            .gust = @intCast(level(drawn.gust - 1, shader_layout.gust_levels)),
            .clear = drawn.clear_color,
            .fog = @intCast(level(drawn.fog, shader_layout.fog_levels)),
            .glow = drawn.glow,
        }),
        .viewport_x = fit_now.viewport[0],
        .viewport_y = fit_now.viewport[1],
    };

    const background = drawn.palette[drawn.clear_color];
    const clear = [4]f32{
        @as(f32, @floatFromInt(background >> 16 & channel_max)) / channel_max,
        @as(f32, @floatFromInt(background >> 8 & channel_max)) / channel_max,
        @as(f32, @floatFromInt(background & channel_max)) / channel_max,
        1.0,
    };
    const submitted = try self.draw_frame(
        &push,
        drawn.sprites,
        drawn.lights,
        shader_layout.Remaps.of(drawn.warm, &self.tints),
        fit_now.viewport,
        clear,
        readback,
    );
    if (probing and submitted) {
        try self.probe.finish(
            self.base.device,
            swap_extent,
            drawn.palette,
            drawn.cam,
            fit_now.scale,
        );
    }
}

test "rgb word" {
    try std.testing.expectEqual(@as(u32, 0xff8000), rgb_word(.{ 1, 0.502, 0 }));
    try std.testing.expectEqual(@as(u32, 0x0000ff), rgb_word(.{ -1, 0, 7 }));
}

fn level(share: f32, comptime most: u32) u32 {
    return @intFromFloat(@round(std.math.clamp(share, 0, 1) * most));
}
