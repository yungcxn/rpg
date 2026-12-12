//! the swap chain of a window or headless surface: support query, creation and recreation

const std = @import("std");
const c = @import("c_vk_glfw");
const Base = @import("Base.zig");
const vk_result = @import("vk_result.zig");
const Platform = @import("../Platform.zig");

const SwapChain = @This();

pub const SupportDetails = struct {
    capabilities: c.VkSurfaceCapabilitiesKHR,
    formats: ?[]c.VkSurfaceFormatKHR = null,
    present_modes: ?[]c.VkPresentModeKHR = null,

    pub fn init(
        alloc: std.mem.Allocator,
        physdevice: c.VkPhysicalDevice,
        surface: c.VkSurfaceKHR,
    ) vk_result.Error!@This() {
        var details = @This(){
            .capabilities = undefined,
        };

        try vk_result.require_success(
            c.vkGetPhysicalDeviceSurfaceCapabilitiesKHR(
                physdevice,
                surface,
                &details.capabilities,
            ),
        );
        var format_count: u32 = 0;

        try vk_result.require_success(
            c.vkGetPhysicalDeviceSurfaceFormatsKHR(
                physdevice,
                surface,
                &format_count,
                null,
            ),
        );

        if (format_count != 0) {
            details.formats = alloc.alloc(c.VkSurfaceFormatKHR, format_count) catch
                return vk_result.Error.ErrorOutOfHostMemory;
            errdefer alloc.free(details.formats.?);

            try vk_result.require_success(
                c.vkGetPhysicalDeviceSurfaceFormatsKHR(
                    physdevice,
                    surface,
                    &format_count,
                    details.formats.?.ptr,
                ),
            );
        }

        var present_modec: u32 = 0;
        try vk_result.require_success(
            c.vkGetPhysicalDeviceSurfacePresentModesKHR(
                physdevice,
                surface,
                &present_modec,
                null,
            ),
        );

        if (present_modec != 0) {
            details.present_modes = alloc.alloc(
                c.VkPresentModeKHR,
                present_modec,
            ) catch return vk_result.Error.ErrorOutOfHostMemory;
            errdefer alloc.free(details.present_modes.?);
            try vk_result.require_success(
                c.vkGetPhysicalDeviceSurfacePresentModesKHR(
                    physdevice,
                    surface,
                    &present_modec,
                    details.present_modes.?.ptr,
                ),
            );
        }

        return details;
    }

    pub fn deinit(self: *@This(), alloc: std.mem.Allocator) void {
        if (self.formats) |f| {
            alloc.free(f);
            self.formats = null;
        }

        if (self.present_modes) |pm| {
            alloc.free(pm);
            self.present_modes = null;
        }
    }

    pub fn adequate(self: @This()) bool {
        return self.formats != null and self.present_modes != null;
    }
};

/// what a frame draws into: the swap chain's images or the offscreen ones
pub const Images = struct {
    imgs: []c.VkImage,
    views: []c.VkImageView,
    format: c.VkFormat,
    extent: c.VkExtent2D,
    // copyable to a buffer (the probe reads frames back)
    readable: bool,
};

handle: c.VkSwapchainKHR,
images: Images,
support: SupportDetails,

pub fn init(alloc: std.mem.Allocator, base: *const Base) vk_result.Error!SwapChain {
    var support = try SupportDetails.init(alloc, base.phys_device, base.surface);
    errdefer support.deinit(alloc);
    const caps = support.capabilities;
    const surface_format = choose_swap_surface_format(support.formats.?);
    const extent = choose_swap_extent(caps, base.platform);

    var image_count: u32 = caps.minImageCount + 1;
    if (caps.maxImageCount > 0) image_count = @min(image_count, caps.maxImageCount);

    const readable = caps.supportedUsageFlags & c.VK_IMAGE_USAGE_TRANSFER_SRC_BIT != 0;
    const copy_src: c.VkImageUsageFlags = c.VK_IMAGE_USAGE_TRANSFER_SRC_BIT;
    const color: c.VkImageUsageFlags = c.VK_IMAGE_USAGE_COLOR_ATTACHMENT_BIT;
    const family_ids = base.family_ids;
    const shared = family_ids.graphics != family_ids.present;
    const both = [2]u32{ family_ids.graphics.?, family_ids.present.? };
    const create_info = c.VkSwapchainCreateInfoKHR{
        .sType = c.VK_STRUCTURE_TYPE_SWAPCHAIN_CREATE_INFO_KHR,
        .surface = base.surface,
        .minImageCount = image_count,
        .imageFormat = surface_format.format,
        .imageColorSpace = surface_format.colorSpace,
        .imageExtent = extent,
        .imageArrayLayers = 1,
        .imageUsage = color | if (readable) copy_src else 0,
        .imageSharingMode = if (shared)
            c.VK_SHARING_MODE_CONCURRENT
        else
            c.VK_SHARING_MODE_EXCLUSIVE,
        .queueFamilyIndexCount = if (shared) 2 else 0,
        .pQueueFamilyIndices = if (shared) &both else null,
        .preTransform = caps.currentTransform,
        .compositeAlpha = c.VK_COMPOSITE_ALPHA_OPAQUE_BIT_KHR,
        .presentMode = choose_present_mode(support.present_modes orelse &.{}),
        .clipped = c.VK_TRUE,
        .oldSwapchain = null,
    };

    const device = base.device;
    var handle: c.VkSwapchainKHR = undefined;
    try vk_result.require_success(c.vkCreateSwapchainKHR(device, &create_info, null, &handle));
    errdefer c.vkDestroySwapchainKHR(device, handle, null);

    try vk_result.require_success(c.vkGetSwapchainImagesKHR(device, handle, &image_count, null));
    const imgs = alloc.alloc(c.VkImage, image_count) catch
        return vk_result.Error.ErrorOutOfHostMemory;
    errdefer alloc.free(imgs);
    try vk_result.require_success(
        c.vkGetSwapchainImagesKHR(device, handle, &image_count, imgs.ptr),
    );

    return .{
        .handle = handle,
        .images = .{
            .imgs = imgs,
            .views = try init_views(alloc, imgs, surface_format.format, device),
            .format = surface_format.format,
            .extent = extent,
            .readable = readable,
        },
        .support = support,
    };
}

/// a new swap chain for the window's new size, once it is not minimized
pub fn reinit(self: *SwapChain, alloc: std.mem.Allocator, base: *const Base) vk_result.Error!void {
    base.platform.wait_while_minimized();
    try vk_result.require_success(c.vkDeviceWaitIdle(base.device));
    self.deinit(alloc, base.device);
    self.* = try init(alloc, base);
}

pub fn deinit(self: *SwapChain, alloc: std.mem.Allocator, device: c.VkDevice) void {
    for (self.images.views) |view| c.vkDestroyImageView(device, view, null);
    c.vkDestroySwapchainKHR(device, self.handle, null);
    alloc.free(self.images.views);
    alloc.free(self.images.imgs);
    self.support.deinit(alloc);
}

fn init_views(
    alloc: std.mem.Allocator,
    imgs: []const c.VkImage,
    format: c.VkFormat,
    device: c.VkDevice,
) vk_result.Error![]c.VkImageView {
    const views = alloc.alloc(c.VkImageView, imgs.len) catch
        return vk_result.Error.ErrorOutOfHostMemory;
    errdefer alloc.free(views);
    var made: usize = 0;
    errdefer for (views[0..made]) |view| c.vkDestroyImageView(device, view, null);

    for (imgs, views) |img, *view| {
        const create_info = c.VkImageViewCreateInfo{
            .sType = c.VK_STRUCTURE_TYPE_IMAGE_VIEW_CREATE_INFO,
            .image = img,
            .viewType = c.VK_IMAGE_VIEW_TYPE_2D,
            .format = format,
            .components = .{
                .r = c.VK_COMPONENT_SWIZZLE_IDENTITY,
                .g = c.VK_COMPONENT_SWIZZLE_IDENTITY,
                .b = c.VK_COMPONENT_SWIZZLE_IDENTITY,
                .a = c.VK_COMPONENT_SWIZZLE_IDENTITY,
            },
            .subresourceRange = .{
                .aspectMask = c.VK_IMAGE_ASPECT_COLOR_BIT,
                .baseMipLevel = 0,
                .levelCount = 1,
                .baseArrayLayer = 0,
                .layerCount = 1,
            },
        };
        try vk_result.require_success(c.vkCreateImageView(device, &create_info, null, view));
        made += 1;
    }
    return views;
}

// uncapped frames, the sim keeps its fixed ticks; mailbox does not tear, immediate may
fn choose_present_mode(available: []const c.VkPresentModeKHR) c.VkPresentModeKHR {
    for ([_]c.VkPresentModeKHR{
        c.VK_PRESENT_MODE_MAILBOX_KHR,
        c.VK_PRESENT_MODE_IMMEDIATE_KHR,
    }) |wanted| {
        if (std.mem.indexOfScalar(c.VkPresentModeKHR, available, wanted) != null) return wanted;
    }
    return c.VK_PRESENT_MODE_FIFO_KHR;
}

test "the present mode prefers mailbox, then immediate, and falls back to vsync" {
    const t = std.testing;
    const all = [_]c.VkPresentModeKHR{
        c.VK_PRESENT_MODE_FIFO_KHR,
        c.VK_PRESENT_MODE_IMMEDIATE_KHR,
        c.VK_PRESENT_MODE_MAILBOX_KHR,
    };
    const Mode = c.VkPresentModeKHR;
    const mailbox: Mode = c.VK_PRESENT_MODE_MAILBOX_KHR;
    const immediate: Mode = c.VK_PRESENT_MODE_IMMEDIATE_KHR;
    const vsync: Mode = c.VK_PRESENT_MODE_FIFO_KHR;
    try t.expectEqual(mailbox, choose_present_mode(&all));
    try t.expectEqual(immediate, choose_present_mode(all[0..2]));
    try t.expectEqual(vsync, choose_present_mode(all[0..1]));
    try t.expectEqual(vsync, choose_present_mode(&.{}));
}

fn choose_swap_surface_format(
    available_formats: []c.VkSurfaceFormatKHR,
) c.VkSurfaceFormatKHR {
    for (available_formats) |f| {
        if (f.format == c.VK_FORMAT_B8G8R8A8_UNORM and
            f.colorSpace == c.VK_COLOR_SPACE_SRGB_NONLINEAR_KHR)
        {
            return f;
        }
    }
    return available_formats[0];
}

fn choose_swap_extent(
    caps: c.VkSurfaceCapabilitiesKHR,
    platform: *const Platform,
) c.VkExtent2D {
    if (caps.currentExtent.width != std.math.maxInt(u32)) {
        return caps.currentExtent;
    } else {
        const framebuffer = platform.framebuffer_size();

        const actual_extent2d = c.VkExtent2D{
            .width = std.math.clamp(
                framebuffer[0],
                caps.minImageExtent.width,
                caps.maxImageExtent.width,
            ),
            .height = std.math.clamp(
                framebuffer[1],
                caps.minImageExtent.height,
                caps.maxImageExtent.height,
            ),
        };
        return actual_extent2d;
    }
}
