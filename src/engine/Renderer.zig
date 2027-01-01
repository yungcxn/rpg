//! the vulkan renderer: device, swap chain and the draw of one frame on the platform's window

const c = @import("c_vk_glfw");
const std = @import("std");
const draw = @import("engine:draw.zig");
const Platform = @import("engine:Platform.zig");
const alloc = std.heap.page_allocator;
const vk_result = @import("engine:Renderer/vk_result.zig");
const Base = @import("engine:Renderer/Base.zig");
const Queue = @import("engine:Renderer/Queue.zig");
const SwapChain = @import("engine:Renderer/SwapChain.zig");
const Offscreen = @import("engine:Renderer/Offscreen.zig");
const Pipeline = @import("engine:Renderer/Pipeline.zig");
const Sync = @import("engine:Renderer/Sync.zig");
const RendererCommand = @import("engine:Renderer/Command.zig");
const Resources = @import("engine:Renderer/Resources.zig");
const Bodies = @import("engine:Renderer/Bodies.zig");
const layout = @import("engine:shader/layout.zig");
const Probe = @import("engine:Renderer/Probe.zig");
const frame_stats = @import("engine:frame_stats.zig");
const engine_perf = @import("engine:perf.zig");

const channel_max = 255;
const rgb_mask = 0xffffff;
const ns_per_ms = 1e6;
const offscreen_frame_s = 1.0 / 60.0;
const max_queue_families = 16;
const passes = RendererCommand.stamps_per_frame - 1;

const scene_vert align(@alignOf(u32)) = @embedFile("scene_vertex_shader").*;
const scene_frag align(@alignOf(u32)) = @embedFile("scene_fragment_shader").*;
const shade_frag align(@alignOf(u32)) = @embedFile("shade_fragment_shader").*;
const fill_vert align(@alignOf(u32)) = @embedFile("fill_vertex_shader").*;
const light_frag align(@alignOf(u32)) = @embedFile("light_fragment_shader").*;
const stretch_frag align(@alignOf(u32)) = @embedFile("stretch_fragment_shader").*;
const ui_vert align(@alignOf(u32)) = @embedFile("ui_vertex_shader").*;
const ui_frag align(@alignOf(u32)) = @embedFile("ui_fragment_shader").*;
const shadow_vert align(@alignOf(u32)) = @embedFile("shadow_vertex_shader").*;
const shadow_frag align(@alignOf(u32)) = @embedFile("shadow_fragment_shader").*;

base: Base,
queue: Queue,
output: union(enum) { chain: SwapChain, offscreen: Offscreen },
shadow_pipeline: Pipeline,
scene_pipeline: Pipeline,
shade_pipeline: Pipeline,
light_pipeline: Pipeline,
stretch_pipeline: Pipeline,
ui_pipeline: Pipeline,
command: RendererCommand,
sync: Sync,
resources: Resources,
frame_counter: u32 = 0,
resized: bool = false,
next_frame_s: f64 = 0,
// null where the graphics queue counts no time (timestampValidBits 0)
timestamp_pool: c.VkQueryPool,
timestamp_mask: u64,
ms_per_timestamp_tick: f32,
gpu_ms: [passes]f32 = @splat(0),
timing: bool = false,
split: Split = .{},
probe: Probe = .{},
tints: [layout.tints_max][16]u4,
mix: [16]u4,
stiff: [16]u4,

/// validate: the vulkan validation layer, in a debug build only
pub fn init(
    config: *const draw.Config,
    platform: *const Platform,
    validate: bool,
) vk_result.Error!@This() {
    const base = try Base.init(alloc, platform, platform.title, validate);
    const queue = try Queue.init(&base);

    const output: @FieldType(@This(), "output") = if (platform.mode == .offscreen)
        .{ .offscreen = try Offscreen.init(alloc, &base, RendererCommand.max_flightframes) }
    else
        .{ .chain = try SwapChain.init(alloc, &base) };
    const out_images = switch (output) {
        inline else => |target| target.images,
    };

    const command = try RendererCommand.init(base.device, base.family_ids);
    const resources = try Resources.init(
        alloc,
        &base,
        queue.graphics,
        command,
        config,
    );

    const shadow_pipeline = try Pipeline.init(
        base.device,
        Resources.shadow_format,
        resources.pipeline_layout,
        &shadow_vert,
        &shadow_frag,
        .sprites,
        .max,
    );
    const scene_pipeline = try Pipeline.init(
        base.device,
        Resources.gbuf_format,
        resources.pipeline_layout,
        &scene_vert,
        &scene_frag,
        .sprites,
        .none,
    );
    const shade_pipeline = try Pipeline.init(
        base.device,
        Resources.gbuf_format,
        resources.pipeline_layout,
        &scene_vert,
        &shade_frag,
        .sprites,
        .bits,
    );
    const light_pipeline = try Pipeline.init(
        base.device,
        Resources.lit_format,
        resources.pipeline_layout,
        &fill_vert,
        &light_frag,
        .none,
        .none,
    );
    const stretch_pipeline = try Pipeline.init(
        base.device,
        out_images.format,
        resources.pipeline_layout,
        &fill_vert,
        &stretch_frag,
        .none,
        .none,
    );
    const ui_pipeline = try Pipeline.init(
        base.device,
        out_images.format,
        resources.pipeline_layout,
        &ui_vert,
        &ui_frag,
        .sprites,
        .premultiplied,
    );

    const sync = try Sync.init(
        alloc,
        base.device,
        @intCast(out_images.imgs.len),
    );
    const timestamp_mask = stamp_mask(base.phys_device, base.family_ids.graphics.?);
    const timestamp_pool: c.VkQueryPool = if (timestamp_mask == 0)
        null
    else
        try create_timestamp_pool(base.device, command, queue.graphics);
    var props: c.VkPhysicalDeviceProperties = undefined;
    c.vkGetPhysicalDeviceProperties(base.phys_device, &props);

    return @This(){
        .base = base,
        .queue = queue,
        .output = output,
        .shadow_pipeline = shadow_pipeline,
        .scene_pipeline = scene_pipeline,
        .shade_pipeline = shade_pipeline,
        .light_pipeline = light_pipeline,
        .stretch_pipeline = stretch_pipeline,
        .ui_pipeline = ui_pipeline,
        .command = command,
        .sync = sync,
        .resources = resources,
        .timestamp_pool = timestamp_pool,
        .timestamp_mask = timestamp_mask,
        .ms_per_timestamp_tick = props.limits.timestampPeriod / ns_per_ms,
        .tints = config.tints,
        .mix = config.mix,
        .stiff = config.stiff,
    };
}

pub fn deinit(self: *@This()) vk_result.Error!void {
    try vk_result.require_success(c.vkDeviceWaitIdle(self.base.device));

    self.probe.deinit(self.base.device);
    c.vkDestroyQueryPool(self.base.device, self.timestamp_pool, null);
    self.sync.deinit(alloc);
    self.command.deinit();
    self.ui_pipeline.deinit();
    self.stretch_pipeline.deinit();
    self.light_pipeline.deinit();
    self.shade_pipeline.deinit();
    self.scene_pipeline.deinit();
    self.shadow_pipeline.deinit();
    self.resources.deinit(alloc);
    switch (self.output) {
        inline else => |*target| target.deinit(alloc, self.base.device),
    }
    self.base.deinit();
}

/// a hot reload's new art: the atlases and tint maps change; device, targets and pipelines stay
pub fn reload_art(self: *@This(), config: draw.Config) vk_result.Error!void {
    try vk_result.require_success(c.vkDeviceWaitIdle(self.base.device));
    try self.resources.reload_art(self.queue.graphics, self.command, &config);
    self.tints = config.tints;
    self.mix = config.mix;
    self.stiff = config.stiff;
}

// the counter bits of the graphics queue's family, 0 for none
fn stamp_mask(phys_device: c.VkPhysicalDevice, graphics_family: u32) u64 {
    var families: [max_queue_families]c.VkQueueFamilyProperties = undefined;
    var count: u32 = families.len;
    c.vkGetPhysicalDeviceQueueFamilyProperties(phys_device, &count, &families);
    if (graphics_family >= count) return 0;
    const bits = families[graphics_family].timestampValidBits;
    if (bits >= 64) return std.math.maxInt(u64);
    return (@as(u64, 1) << @intCast(bits)) - 1;
}

fn create_timestamp_pool(
    device: c.VkDevice,
    command: RendererCommand,
    queue: c.VkQueue,
) vk_result.Error!c.VkQueryPool {
    const create_info = c.VkQueryPoolCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_QUERY_POOL_CREATE_INFO,
        .queryType = c.VK_QUERY_TYPE_TIMESTAMP,
        .queryCount = RendererCommand.stamps_per_frame * RendererCommand.max_flightframes,
    };
    var pool: c.VkQueryPool = null;
    try vk_result.require_success(c.vkCreateQueryPool(device, &create_info, null, &pool));
    errdefer c.vkDestroyQueryPool(device, pool, null);

    const cmd = try command.begin_one_shot();
    c.vkCmdResetQueryPool(cmd, pool, 0, create_info.queryCount);
    try command.end_one_shot(cmd, queue);
    return pool;
}

// right after the slot's fence wait, so its last frame is complete
fn read_stamps(self: *@This(), frame_index: u32) vk_result.Error!void {
    if (self.timestamp_pool == null) return;
    var stamps: [RendererCommand.stamps_per_frame]u64 = undefined;
    const read = c.vkGetQueryPoolResults(
        self.base.device,
        self.timestamp_pool,
        frame_index * RendererCommand.stamps_per_frame,
        stamps.len,
        @sizeOf(@TypeOf(stamps)),
        &stamps,
        @sizeOf(u64),
        c.VK_QUERY_RESULT_64_BIT,
    );
    // not ready: the slot ran no frame since the pool was reset
    if (try vk_result.check(read) != .Success) return;
    self.gpu_ms = pass_ms(stamps, self.timestamp_mask, self.ms_per_timestamp_tick);
}

// a counter narrower than 64 bits wraps; a step past half its range ran backwards: 0
fn pass_ms(
    stamps: [RendererCommand.stamps_per_frame]u64,
    mask: u64,
    ms_per_tick: f32,
) [passes]f32 {
    var ms: [passes]f32 = undefined;
    for (&ms, stamps[0 .. stamps.len - 1], stamps[1..]) |*pass, from, to| {
        const ticks = (to -% from) & mask;
        const forward = if (ticks > mask / 2) 0 else ticks;
        pass.* = @as(f32, @floatFromInt(forward)) * ms_per_tick;
    }
    return ms;
}

test "pass ms" {
    const all = std.math.maxInt(u64);
    try std.testing.expectEqual(
        [passes]f32{ 0.5, 2, 0.1, 0.2 },
        pass_ms(.{ 1000, 1500, 3500, 3600, 3800 }, all, 0.001),
    );
    try std.testing.expectEqual(
        [passes]f32{ 0, 0.5, 0, 0.001 },
        pass_ms(.{ 9, 3, 503, 7, 8 }, all, 0.001),
    );
    const bits_36 = (1 << 36) - 1;
    try std.testing.expectEqual(
        [passes]f32{ 0.5, 0.25, 0.25, 0.25 },
        pass_ms(.{ bits_36 - 249, 250, 500, 750, 1000 }, bits_36, 0.001),
    );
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

// shadow, scene, light and out pass of the newest completed frame, zeros until one completed
pub fn gpu_pass_ms(self: *const @This()) [passes]f32 {
    return self.gpu_ms;
}

pub fn gpu_frame_ms(self: *const @This()) f32 {
    var sum: f32 = 0;
    for (self.gpu_ms) |ms| sum += ms;
    return sum;
}

// cpu ns of render per segment since the last take; the fence, a blocked acquire and frame pacing
// count only in wait_ns
// shortcut: a block inside vkQueuePresentKHR (fifo, the fallback mode) counts as present_ns; split
// it once a fifo machine shows a big present_ns
const SubmitSplit = struct {
    record_ns: u64 = 0,
    acquire_ns: u64 = 0,
    queue_ns: u64 = 0,
    present_ns: u64 = 0,
    wait_ns: u64 = 0,
};

const Split = struct {
    spent: SubmitSplit = .{},
    mark: u64 = 0,

    fn lap(self: *Split, comptime segment: std.meta.FieldEnum(SubmitSplit), now_ns: u64) void {
        @field(self.spent, @tagName(segment)) += now_ns - self.mark;
        self.mark = now_ns;
    }
};

test "submit split" {
    var split: Split = .{ .mark = 100 };
    split.lap(.record_ns, 130);
    split.lap(.wait_ns, 1130);
    split.lap(.acquire_ns, 1140);
    split.lap(.record_ns, 1150);
    split.lap(.queue_ns, 1190);
    const spent = SubmitSplit{ .record_ns = 40, .acquire_ns = 10, .queue_ns = 40, .wait_ns = 1000 };
    try std.testing.expectEqual(spent, split.spent);
}

// no clock read while timing is off
fn lap(self: *@This(), comptime segment: std.meta.FieldEnum(SubmitSplit)) void {
    if (self.timing) self.split.lap(segment, engine_perf.now());
}

pub fn take_submit_split(self: *@This()) SubmitSplit {
    defer self.split.spent = .{};
    return if (self.timing) self.split.spent else .{};
}

fn images(self: *const @This()) *const SwapChain.Images {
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
    push: *layout.Push,
    sprites: []const layout.Sprite,
    lights: []const layout.Light,
    remaps: layout.Remaps,
    veil: layout.Veil,
    gloom: layout.Gloom,
    viewport: [4]f32,
    art: c.VkExtent2D,
    clear: [4]f32,
    readback: ?c.VkBuffer,
) vk_result.Error!bool {
    const frame_index = self.frame_counter;
    self.lap(.record_ns);
    try self.sync.draw_fence_wait(frame_index);
    self.lap(.wait_ns);
    try self.read_stamps(frame_index);

    const offscreen = self.output == .offscreen;
    var image_index: u32 = frame_index;
    if (!offscreen) {
        self.lap(.record_ns);
        var acquired = self.acquire(frame_index, 0, &image_index);
        self.lap(.acquire_ns);
        const blocked = acquired == c.VK_NOT_READY or acquired == c.VK_TIMEOUT;
        if (blocked) {
            acquired = self.acquire(frame_index, std.math.maxInt(u64), &image_index);
            self.lap(.wait_ns);
        }
        if (vk_result.check(acquired)) |ok| switch (ok) {
            .Success, .SuboptimalKHR => {},
            else => return vk_result.Error.Unhandled,
        } else |err| switch (err) {
            vk_result.Error.ErrorOutOfDateKHR => {
                std.log.debug("Swap chain out of date or surface lost - recreating", .{});
                try self.recreate_swap_chain();
                return false;
            },
            else => return err,
        }
    }

    try self.sync.draw_fence_reset(frame_index);

    const resources = &self.resources;
    const sprite_slot = resources.sprites.write(frame_index, layout.Sprite, sprites);
    const drawn = resources.sprites.written(layout.Sprite, sprite_slot);
    var regions: Bodies.Regions = undefined;
    const bodies = resources.bodies.place(frame_index, sprites[0..drawn.len], drawn, &regions);
    var packed_lights: [layout.max_lights]layout.PackedLight = undefined;
    const capped = packed_lights[0..@min(lights.len, layout.max_lights)];
    for (capped, lights[0..capped.len]) |*packed_light, light| packed_light.* = .of(light);
    const light_slot = resources.lights.write(frame_index, layout.PackedLight, capped);
    const remaps_at = @offsetOf(layout.Lights, "remaps");
    resources.lights.write_at(frame_index, remaps_at, std.mem.asBytes(&remaps));
    const veil_at = @offsetOf(layout.Lights, "veil");
    resources.lights.write_at(frame_index, veil_at, std.mem.asBytes(&veil));
    const gloom_at = @offsetOf(layout.Lights, "gloom");
    resources.lights.write_at(frame_index, gloom_at, std.mem.asBytes(&gloom));
    push.light_count = light_slot[1];

    try self.command.record_command_buffer(
        frame_index,
        self.images().imgs[image_index],
        self.images().views[image_index],
        self.images().extent,
        .{
            .shadow = self.shadow_pipeline.pipeline,
            .scene = self.scene_pipeline.pipeline,
            .shade = self.shade_pipeline.pipeline,
            .light = self.light_pipeline.pipeline,
            .stretch = self.stretch_pipeline.pipeline,
            .ui = self.ui_pipeline.pipeline,
            .pipeline_layout = resources.pipeline_layout,
            .set = resources.set,
            .lights_offset = light_slot[0],
            .sprites = resources.sprites.buf.buf,
            // the map is instance 0, the first sprite instance 1
            .sprites_offset = sprite_slot[0] - @sizeOf(layout.Sprite),
            .instances = 1 + sprite_slot[1],
            .shades = shades_in(sprites[0..drawn.len]),
            .push = push,
            .sheet = resources.atlases.get(.sheet).img,
            .material = resources.atlases.get(.material).img,
            .bodies = bodies,
            .viewport = viewport,
            .art = art,
            .clear = clear,
            .queries = self.timestamp_pool,
            .query_first = frame_index * RendererCommand.stamps_per_frame,
            .readback = readback,
            .present = !offscreen,
            .gbuf = resources.gbuf,
            .lit = resources.lit,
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
    self.lap(.record_ns);
    try vk_result.require_success(
        c.vkQueueSubmit(self.queue.graphics, 1, &submit_info, self.sync.draw_fences[frame_index]),
    );
    self.lap(.queue_ns);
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
    const presented = vk_result.check(c.vkQueuePresentKHR(
        self.queue.present,
        &present_info,
    ));
    self.lap(.present_ns);
    if (presented) |ok| switch (ok) {
        .SuboptimalKHR => {
            std.log.debug("Swap chain suboptimal - recreating", .{});
            resize = true;
        },
        .Success => {},
        else => return vk_result.Error.Unhandled,
    } else |err| switch (err) {
        vk_result.Error.ErrorOutOfDateKHR => {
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

// timeout 0 first: what the call costs goes to acquire, only a real block to wait
fn acquire(self: *const @This(), frame_index: u32, timeout: u64, image_index: *u32) c.VkResult {
    return c.vkAcquireNextImageKHR(
        self.sync.device,
        self.output.chain.handle,
        timeout,
        self.sync.present_complete_sems[frame_index],
        null,
        image_index,
    );
}

fn recreate_swap_chain(self: *@This()) vk_result.Error!void {
    try self.output.chain.reinit(alloc, &self.base);
    try self.sync.reinit(alloc, @intCast(self.images().imgs.len));
}

// a timed run waits awake like the player's uncapped loop: a slept core runs 6-16x slower
fn pace_offscreen(self: *@This()) void {
    const now = self.base.platform.seconds();
    if (now < self.next_frame_s) {
        const wait_ns: u64 = @intFromFloat((self.next_frame_s - now) * std.time.ns_per_s);
        self.lap(.record_ns);
        if (self.timing) {
            const until = engine_perf.now() + wait_ns;
            while (engine_perf.now() < until) std.atomic.spinLoopHint();
        } else {
            self.base.platform.io.sleep(.fromNanoseconds(wait_ns), .awake) catch {};
        }
        self.lap(.wait_ns);
    }
    self.next_frame_s = @max(self.next_frame_s + offscreen_frame_s, now);
}

pub fn render(self: *@This(), drawn: draw.Frame) vk_result.Error!void {
    if (self.timing) self.split.mark = engine_perf.now();
    defer self.lap(.record_ns);
    defer if (self.output == .offscreen) self.pace_offscreen();
    const framebuffer = self.base.platform.framebuffer_size();
    const swap_extent = self.extent();
    if (framebuffer[0] != swap_extent[0] or framebuffer[1] != swap_extent[1]) self.resized = true;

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
        entry.* = rgb & rgb_mask | @as(u32, @as(u8, @bitCast(ramp))) << layout.ramp_shift;
    }
    var push = layout.Push{
        .palette = palette,
        .cam = drawn.cam,
        .view = fit_now.view,
        .map_size = self.resources.map_size[0] | self.resources.map_size[1] << 16,
        .tide = drawn.tide,
        .time = drawn.time,
        .scale = fit_now.scale,
        .ambient = layout.luma_of(rgb_word(drawn.ambient)),
        .sun = layout.luma_of(rgb_word(drawn.sun)),
        .sun_shadow = drawn.sun_shadow,
        .light_count = 0,
        .flags = @bitCast(layout.Flags{
            .impact = drawn.impact,
            .no_shadows = !drawn.shadows,
            .no_normals = !drawn.normals,
            .no_clouds = !drawn.clouds,
            .no_wind = !drawn.wind,
            .gust = @intCast(level(drawn.gust - 1, layout.gust_levels)),
            .clear = drawn.clear_color,
            .fog = @intCast(level(drawn.fog, layout.fog_levels)),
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
        layout.Remaps.of(drawn.warm, &self.tints, &self.mix, &self.stiff),
        drawn.veil,
        drawn.gloom,
        fit_now.viewport,
        .{
            .width = @as(u32, @intFromFloat(fit_now.view[0])) + 1,
            .height = @as(u32, @intFromFloat(fit_now.view[1])) + 1,
        },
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

// the instances from the first sprite that shades to past the last (instance 0 is the map), of the
// flat ones on the ground and of those that stand. each comes in one run: what stands between two
// of them would lie over all of their shade
fn shades_in(sprites: []const layout.Sprite) [2][2]u32 {
    const stays: u32 = @as(u3, @bitCast(layout.Fade{ .stays = true }));
    const shimmer: u32 = 1 << @bitOffsetOf(layout.Cell, "shimmer");
    const keeps = stays << @bitOffsetOf(layout.Cell, "tint");
    var runs: [2][2]u32 = @splat(.{ 0, 0 });
    for (sprites, 1..) |one, instance| {
        if (one.cell & (shimmer | keeps) != shimmer) continue;
        const run = &runs[1 - layout.get(layout.Size, "flat", one.size)];
        if (run[0] == 0) run[0] = @intCast(instance);
        run[1] = @intCast(instance + 1);
    }
    return runs;
}

test "the runs of sprites that shade, on the ground and standing, none without one" {
    const t = std.testing;
    const still: layout.Cell = .{ .tx = 0, .ty = 0 };
    const plain: layout.Sprite = .{ .x = 0, .y = 0, .cell = @bitCast(still), .size = 0 };
    var fades = plain;
    fades.cell |= 1 << @bitOffsetOf(layout.Cell, "shimmer");
    const none = [2]u32{ 0, 0 };
    try t.expectEqual([2][2]u32{ none, none }, shades_in(&.{ plain, plain }));
    var thins = still;
    thins.shimmer = true;
    thins.tint = @bitCast(layout.Fade{ .thins = true, .stays = true });
    var trunk = plain;
    trunk.cell = @bitCast(thins);
    try t.expectEqual([2][2]u32{ none, .{ 2, 4 } }, shades_in(&.{ plain, fades, fades, trunk }));
    var lies = fades;
    lies.size = @bitCast(layout.Size{ .flat = true });
    const both = shades_in(&.{ lies, lies, plain, fades, trunk });
    try t.expectEqual([2][2]u32{ .{ 1, 3 }, .{ 4, 5 } }, both);
}

test "rgb word" {
    try std.testing.expectEqual(@as(u32, 0xff8000), rgb_word(.{ 1, 0.502, 0 }));
    try std.testing.expectEqual(@as(u32, 0x0000ff), rgb_word(.{ -1, 0, 7 }));
}

fn level(share: f32, comptime most: u32) u32 {
    return @intFromFloat(@round(std.math.clamp(share, 0, 1) * most));
}
