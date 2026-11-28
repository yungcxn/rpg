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
const req_vksuc = vk_util.req_vksuc;

// this is used by Renderer as a subtrait
pub const Error = vk_util.ZVkError;

base: Base,
queue: Queue,
swap_chain_data: SwapChain.Data,
pipeline: Pipeline,
command: Command,
sync: Sync,
res: Resources,
frame_counter: u32 = 0,
resized: bool = false,
view_h: u32,
max_aspect: [2]u32,
palette_lock: bool,

pub fn init(config: Renderer.Config) Error!@This() {
    const base = try Base.init(alloc, config.title, config.window);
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
        config.map,
    );

    const pipeline = try Pipeline.init(
        base.device,
        swap_chain_data.extent,
        swap_chain_data.img_format,
        res.set_layout,
    );

    const sync = try Sync.init(
        alloc,
        base.device,
        @intCast(swap_chain_data.imgs.len),
    );

    return @This(){
        .base = base,
        .queue = queue,
        .swap_chain_data = swap_chain_data,
        .pipeline = pipeline,
        .command = command,
        .sync = sync,
        .res = res,
        .view_h = config.view_h,
        .max_aspect = config.max_aspect,
        .palette_lock = config.palette_lock,
    };
}

pub fn deinit(self: *@This()) Error!void {
    // before deinit ANYTHING, sync with gpu
    try req_vksuc(c.vkDeviceWaitIdle(self.base.device));

    self.sync.deinit(alloc);
    self.command.deinit();
    self.pipeline.deinit();
    self.res.deinit();
    self.swap_chain_data.destroy(alloc);
    self.base.deinit();
}

pub fn poll(self: *@This()) bool {
    c.glfwPollEvents();
    return c.glfwWindowShouldClose(self.base.window) != 0;
}

fn extent(self: *const @This()) [2]u32 {
    const e = self.swap_chain_data.extent;
    return .{ e.width, e.height };
}

fn fit(self: *const @This()) Renderer.Fit {
    return Renderer.fit(self.extent(), self.view_h, self.max_aspect);
}

pub fn view(self: *const @This()) [2]f32 {
    return self.fit().view;
}

pub fn key_down(self: *const @This(), key: Renderer.Key) bool {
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
        .space => c.GLFW_KEY_SPACE,
        .escape => c.GLFW_KEY_ESCAPE,
    };
    return c.glfwGetKey(self.base.window, code) == c.GLFW_PRESS;
}

pub fn seconds(self: *const @This()) f64 {
    _ = self;
    return c.glfwGetTime();
}

// must catch all errors, since this is a "subtrait" of Renderer.render
// and error union return is expensive for every loop it.
pub fn render(self: *@This(), frame: Renderer.Frame) Renderer.RenderReturn {
    var fb: [2]c_int = .{ 0, 0 };
    c.glfwGetFramebufferSize(self.base.window, &fb[0], &fb[1]);
    const ext = self.extent();
    if (fb[0] != ext[0] or fb[1] != ext[1]) self.resized = true;

    const f = self.fit();
    var push = L.Push{
        .palette = frame.palette.*,
        .cam = frame.cam,
        .view = f.view,
        .map_size = self.res.map_size,
        .time = frame.time,
        .scale = f.scale,
        .ambient = frame.ambient,
        .light_count = 0,
        .flags = if (self.palette_lock) L.flag_palette_lock else 0,
    };
    const bg = frame.palette[frame.clear_color];
    const clear = [4]f32{
        @as(f32, @floatFromInt(bg >> 16 & 255)) / 255.0,
        @as(f32, @floatFromInt(bg >> 8 & 255)) / 255.0,
        @as(f32, @floatFromInt(bg & 255)) / 255.0,
        1.0,
    };
    vk_util.draw_frame(
        alloc,
        self.base.window,
        &self.sync,
        &self.swap_chain_data,
        self.command,
        self.pipeline,
        self.queue,
        &self.frame_counter,
        &self.resized,
        self.res,
        &push,
        frame.sprites,
        frame.lights,
        .{ f.viewport_x, f.viewport_w },
        clear,
    ) catch return error.GenericError;
    return .Success;
}
