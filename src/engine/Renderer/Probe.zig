//! frame probe for tests: copies the next frame back and computes its stats

const c = @import("c_vk_glfw");
const std = @import("std");
const draw = @import("engine:draw.zig");
const frame_stats = @import("engine:frame_stats.zig");
const mem = @import("engine:Renderer/mem.zig");
const vk_result = @import("engine:Renderer/vk_result.zig");

const alloc = std.heap.page_allocator;
const bytes_per_pixel = 4;

// a probed frame kept for the next probes' diff and flicker, its camera in screen px
const Seen = struct { pixels: []u8 = &.{}, cam: [2]f32 = .{ 0, 0 } };

wanted: bool = false,
buffer: ?mem.Buffer = null,
buffer_bytes: usize = 0,
// the last two probed frames, the newest first, both of `size`
history: [2]Seen = @splat(.{}),
size: [2]u32 = .{ 0, 0 },
stats: ?frame_stats.Stats = null,

pub fn deinit(self: *@This(), device: c.VkDevice) void {
    if (self.buffer) |buffer| buffer.deinit(device);
    for (self.history) |seen| alloc.free(seen.pixels);
}

pub fn request(self: *@This()) void {
    self.wanted = true;
}

pub fn take(self: *@This()) ?frame_stats.Stats {
    defer self.stats = null;
    return self.stats;
}

pub fn last_frame(self: *const @This()) draw.Pixels {
    return .{ .bgra = self.history[0].pixels, .w = self.size[0], .h = self.size[1] };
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
            // cached: the stats read it byte by byte (uncached 265 ms a 1280x720 frame, 0.3 ms)
            c.VK_MEMORY_PROPERTY_HOST_CACHED_BIT,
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
    var earlier: [2]?frame_stats.Earlier = undefined;
    for (&earlier, self.history) |*slot, seen| {
        slot.* = if (seen.pixels.len == bytes)
            .{ .px = seen.pixels, .shift = shift_since(seen.cam, cam_px) }
        else
            null;
    }
    self.stats = frame_stats.compute(pixels, size[0], size[1], palette, earlier[0], earlier[1]);

    // the oldest slot takes this frame and moves to the front; a new size starts over
    std.mem.swap(Seen, &self.history[0], &self.history[1]);
    for (&self.history, [2]bool{ true, false }) |*seen, kept| if (seen.pixels.len != bytes) {
        alloc.free(seen.pixels);
        seen.pixels = if (kept)
            alloc.alloc(u8, bytes) catch return vk_result.Error.ErrorOutOfHostMemory
        else
            &.{};
    };
    @memcpy(self.history[0].pixels, pixels);
    self.history[0].cam = cam_px;
    self.size = size;
    self.wanted = false;
}

fn shift_since(then: [2]f32, now: [2]f32) [2]i32 {
    return image_offset(then) - image_offset(now);
}

/// where the stretch puts a camera's image in screen px: an art px starts at the first pixel
/// centre past it (stretch_fragment.zig), so a fraction rounds half up, never to even
fn image_offset(cam_px: @Vector(2, f32)) @Vector(2, i32) {
    return @intFromFloat(@floor(cam_px + @as(@Vector(2, f32), @splat(0.5))));
}

test "the image offset follows the stretch: a camera fraction rounds half up" {
    try std.testing.expectEqual(@Vector(2, i32){ 3, 2 }, image_offset(.{ 2.5, 1.6 }));
    try std.testing.expectEqual([2]i32{ -1, 0 }, shift_since(.{ 1.4, 0 }, .{ 1.6, 0 }));
}
