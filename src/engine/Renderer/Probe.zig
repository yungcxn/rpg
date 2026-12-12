//! frame probe for tests: copies the next frame back and computes its stats

const c = @import("c_vk_glfw");
const std = @import("std");
const frame = @import("../frame.zig");
const frame_stats = @import("../dev/frame_stats.zig");
const mem = @import("mem.zig");
const vk_result = @import("vk_result.zig");

const alloc = std.heap.page_allocator;
const bytes_per_pixel = 4;

// frame probes for tests: copy the next frame back and compute stats on it
wanted: bool = false,
buffer: ?mem.Buffer = null,
buffer_bytes: usize = 0,
// FIXME: two hand kept history slots (prev_pixels, prev2_pixels, prev_cam, prev2_cam) shifted
// by a 12 line resize and swap in finish: one [2] ring of (pixels, cam), the newest first;
// the comment above restates the //! line
prev_pixels: []u8 = &.{},
prev2_pixels: []u8 = &.{},
prev_size: [2]u32 = .{ 0, 0 },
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

pub fn last_frame(self: *const @This()) frame.FramePixels {
    return .{ .bgra = self.prev_pixels, .w = self.prev_size[0], .h = self.prev_size[1] };
}

pub fn target(
    self: *@This(),
    device: c.VkDevice,
    phys_device: c.VkPhysicalDevice,
    bytes: usize,
) vk_result.Error!c.VkBuffer {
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

pub fn finish(
    self: *@This(),
    device: c.VkDevice,
    size: [2]u32,
    palette: *const [16]u32,
    cam: [2]f32,
    scale: f32,
) vk_result.Error!void {
    try vk_result.require_success(c.vkDeviceWaitIdle(device));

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

    if (self.prev_pixels.len != bytes) {
        alloc.free(self.prev2_pixels);
        self.prev2_pixels = &.{};
        alloc.free(self.prev_pixels);
        self.prev_pixels = alloc.alloc(u8, bytes) catch return vk_result.Error.ErrorOutOfHostMemory;
    } else {
        if (self.prev2_pixels.len != bytes) {
            alloc.free(self.prev2_pixels);
            self.prev2_pixels = alloc.alloc(
                u8,
                bytes,
            ) catch return vk_result.Error.ErrorOutOfHostMemory;
        }
        std.mem.swap([]u8, &self.prev_pixels, &self.prev2_pixels);
    }
    @memcpy(self.prev_pixels, pixels);
    self.prev_size = size;
    self.wanted = false;
}

fn shift_since(then: [2]f32, now: [2]f32) [2]i32 {
    return .{ @intFromFloat(@round(then[0] - now[0])), @intFromFloat(@round(then[1] - now[1])) };
}
