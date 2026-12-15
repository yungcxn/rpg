//! the images an offscreen frame draws into in place of a swap chain: owned and readable

const std = @import("std");
const c = @import("c_vk_glfw");
const Base = @import("engine:Renderer/Base.zig");
const SwapChain = @import("engine:Renderer/SwapChain.zig");
const vk_result = @import("engine:Renderer/vk_result.zig");
const mem = @import("engine:Renderer/mem.zig");

const Offscreen = @This();

const format = c.VK_FORMAT_B8G8R8A8_UNORM;

owned: []mem.Image,
images: SwapChain.Images,

pub fn init(alloc: std.mem.Allocator, base: *const Base, count: u32) vk_result.Error!Offscreen {
    const size = base.platform.size;
    const usage = c.VK_IMAGE_USAGE_COLOR_ATTACHMENT_BIT | c.VK_IMAGE_USAGE_TRANSFER_SRC_BIT;
    const owned = alloc.alloc(mem.Image, count) catch return vk_result.Error.ErrorOutOfHostMemory;
    errdefer alloc.free(owned);
    const imgs = alloc.alloc(c.VkImage, count) catch return vk_result.Error.ErrorOutOfHostMemory;
    errdefer alloc.free(imgs);
    const views = alloc.alloc(c.VkImageView, count) catch
        return vk_result.Error.ErrorOutOfHostMemory;
    errdefer alloc.free(views);

    var made: usize = 0;
    errdefer for (owned[0..made]) |image| image.deinit(base.device);
    for (owned, imgs, views) |*image, *img, *view| {
        image.* = try mem.Image.init(
            base.device,
            base.phys_device,
            format,
            size[0],
            size[1],
            usage,
        );
        made += 1;
        img.* = image.img;
        view.* = image.view;
    }
    return .{
        .owned = owned,
        .images = .{
            .imgs = imgs,
            .views = views,
            .format = format,
            .extent = .{ .width = size[0], .height = size[1] },
            .readable = true,
        },
    };
}

pub fn deinit(self: *Offscreen, alloc: std.mem.Allocator, device: c.VkDevice) void {
    for (self.owned) |image| image.deinit(device);
    alloc.free(self.owned);
    alloc.free(self.images.imgs);
    alloc.free(self.images.views);
}
