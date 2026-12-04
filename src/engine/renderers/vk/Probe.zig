const c = @import("c_vk_glfw");
const std = @import("std");
const Renderer = @import("../../Renderer.zig");
const frame_stats = @import("../../frame_stats.zig");
const mem = @import("mem.zig");
const vk_util = @import("util.zig");

const Error = vk_util.ZVkError;
const alloc = std.heap.page_allocator;
const bytes_per_pixel = 4;

// frame probes for tests: copy the next frame back and compute stats on it
wanted: bool = false,
buffer: ?mem.Buffer = null,
buffer_bytes: usize = 0,
prev_pixels: []u8 = &.{},
prev2_pixels: []u8 = &.{},
// size of the last probed frame
prev_size: [2]u32 = .{ 0, 0 },
// screen px offset of the camera at the last two probes, to undo scrolling for flicker
prev_cam: [2]f32 = .{ 0, 0 },
prev2_cam: [2]f32 = .{ 0, 0 },
stats: ?frame_stats.Stats = null,

pub fn deinit(self: *@This(), device: c.VkDevice) void {
    if (self.buffer) |buffer| buffer.deinit(device);
    alloc.free(self.prev_pixels);
    alloc.free(self.prev2_pixels);
}

pub fn request(self: *@This()) void {
    self.wanted = true;
}

pub fn take(self: *@This()) ?frame_stats.Stats {
    defer self.stats = null;
    return self.stats;
}

// the last probed frame: bgra rows, width, height (empty before the first probe)
pub fn last_frame(self: *const @This()) Renderer.Frame_pixels {
    return .{ .bgra = self.prev_pixels, .w = self.prev_size[0], .h = self.prev_size[1] };
}

// host buffer for one frame of bgra pixels, regrown when the window grew
pub fn target(
    self: *@This(),
    device: c.VkDevice,
    phys_device: c.VkPhysicalDevice,
    bytes: usize,
) Error!c.VkBuffer {
    if (self.buffer == null or self.buffer_bytes < bytes) {
        if (self.buffer) |buffer| buffer.deinit(device);
        self.buffer = null;
        self.buffer = try mem.Buffer.init(
            device,
            phys_device,
            bytes,
            c.VK_BUFFER_USAGE_TRANSFER_DST_BIT,
            c.VK_MEMORY_PROPERTY_HOST_VISIBLE_BIT | c.VK_MEMORY_PROPERTY_HOST_COHERENT_BIT,
        );
        self.buffer_bytes = bytes;
    }
    return self.buffer.?.buf;
}

// waits for the probed frame and turns its pixels into stats
pub fn finish(
    self: *@This(),
    device: c.VkDevice,
    size: [2]u32,
    palette: *const [16]u32,
    cam: [2]f32,
    scale: f32,
) Error!void {
    try vk_util.require_success(c.vkDeviceWaitIdle(device));

    const bytes = @as(usize, size[0]) * size[1] * bytes_per_pixel;
    const pixels = (try self.buffer.?.map(device))[0..bytes];
    defer c.vkUnmapMemory(device, self.buffer.?.mem);

    const cam_px = [2]f32{ cam[0] * scale, cam[1] * scale };
    const prev: ?frame_stats.Earlier = if (self.prev_pixels.len == bytes) .{
        .px = self.prev_pixels,
        .shift = shift_since(self.prev_cam, cam_px),
    } else null;
    const prev2: ?frame_stats.Earlier = if (self.prev2_pixels.len == bytes) .{
        .px = self.prev2_pixels,
        .shift = shift_since(self.prev2_cam, cam_px),
    } else null;
    self.stats = frame_stats.compute(pixels, size[0], size[1], palette, prev, prev2);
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
    self.wanted = false;
}

// how far the world moved on screen between two camera positions in screen px
fn shift_since(then: [2]f32, now: [2]f32) [2]i32 {
    return .{ @intFromFloat(@round(then[0] - now[0])), @intFromFloat(@round(then[1] - now[1])) };
}
