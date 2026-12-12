//! the swap chain: support query, creation and recreation, image views

const std = @import("std");
const c = @import("c_vk_glfw");
const Base = @import("Base.zig");
const vk_result = @import("vk_result.zig");
const QueueFamilyIds = @import("QueueFamilyIds.zig");
const mem = @import("mem.zig");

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

const offscreen_format = c.VK_FORMAT_B8G8R8A8_UNORM;

// FIXME: Data is two things behind a len check: a real swap chain and the offscreen images
// (owned), each branch in deinit; and it copies device, phys_device, family_ids, surface, window
// from Base (offscreen even stores Base's undefined capabilities). The file is the swap chain
// type (zig rules), offscreen targets their own small type, both take *const Base
pub const Data = struct {
    swap_chain: c.VkSwapchainKHR,
    imgs: []c.VkImage,
    img_format: c.VkFormat = 0,
    readable: bool = false,
    extent: c.VkExtent2D = .{ .width = 0, .height = 0 },
    img_views: []c.VkImageView,
    device: c.VkDevice,
    support_details: SupportDetails,
    window: ?*c.GLFWwindow = null,
    surface: c.VkSurfaceKHR,
    family_ids: QueueFamilyIds,
    phys_device: c.VkPhysicalDevice,
    owned: []mem.Image = &.{},

    fn init_image_views(
        alloc: std.mem.Allocator,
        imgs: []c.VkImage,
        img_format: c.VkFormat,
        device: c.VkDevice,
    ) vk_result.Error![]c.VkImageView {
        var img_views = alloc.alloc(c.VkImageView, imgs.len) catch
            return vk_result.Error.ErrorOutOfHostMemory;

        for (imgs, 0..) |img, i| {
            const img_v_ci = c.VkImageViewCreateInfo{
                .sType = c.VK_STRUCTURE_TYPE_IMAGE_VIEW_CREATE_INFO,
                .image = img,
                .viewType = c.VK_IMAGE_VIEW_TYPE_2D,
                .format = img_format,
                .components = c.VkComponentMapping{
                    .r = c.VK_COMPONENT_SWIZZLE_IDENTITY,
                    .g = c.VK_COMPONENT_SWIZZLE_IDENTITY,
                    .b = c.VK_COMPONENT_SWIZZLE_IDENTITY,
                    .a = c.VK_COMPONENT_SWIZZLE_IDENTITY,
                },
                .subresourceRange = c.VkImageSubresourceRange{
                    .aspectMask = c.VK_IMAGE_ASPECT_COLOR_BIT,
                    .baseMipLevel = 0,
                    .levelCount = 1,
                    .baseArrayLayer = 0,
                    .layerCount = 1,
                },
            };

            try vk_result.require_success(
                c.vkCreateImageView(device, &img_v_ci, null, &img_views[i]),
            );

            // FIXME: bug: this errdefer sits after the last try of its iteration, so it never
            // runs; a failed view leaks the earlier ones: one errdefer before the loop over
            // the views made so far
            errdefer {
                for (img_views, 0..i) |iv, _| {
                    c.vkDestroyImageView(device, iv, null);
                }
                alloc.free(img_views);
            }
        }

        return img_views;
    }

    pub fn init(alloc: std.mem.Allocator, base: *const Base) vk_result.Error!@This() {
        return create(
            alloc,
            base.swap_support,
            base.window,
            base.surface,
            base.family_ids,
            base.device,
            base.phys_device,
        );
    }

    pub fn init_offscreen(
        alloc: std.mem.Allocator,
        base: *const Base,
        size: [2]u32,
        count: u32,
    ) vk_result.Error!@This() {
        const usage = c.VK_IMAGE_USAGE_COLOR_ATTACHMENT_BIT | c.VK_IMAGE_USAGE_TRANSFER_SRC_BIT;
        const owned = alloc.alloc(
            mem.Image,
            count,
        ) catch return vk_result.Error.ErrorOutOfHostMemory;
        const imgs = alloc.alloc(
            c.VkImage,
            count,
        ) catch return vk_result.Error.ErrorOutOfHostMemory;
        const img_views = alloc.alloc(c.VkImageView, count) catch
            return vk_result.Error.ErrorOutOfHostMemory;
        for (owned, imgs, img_views) |*image, *img, *img_view| {
            image.* = try mem.Image.init(
                base.device,
                base.phys_device,
                offscreen_format,
                size[0],
                size[1],
                usage,
            );
            img.* = image.img;
            img_view.* = image.view;
        }
        return .{
            .swap_chain = null,
            .imgs = imgs,
            .img_format = offscreen_format,
            .extent = .{ .width = size[0], .height = size[1] },
            .readable = true,
            .img_views = img_views,
            .device = base.device,
            .support_details = base.swap_support,
            .surface = null,
            .family_ids = base.family_ids,
            .phys_device = base.phys_device,
            .owned = owned,
        };
    }

    fn create(
        alloc: std.mem.Allocator,
        support_details: SupportDetails,
        window: ?*c.GLFWwindow,
        surface: c.VkSurfaceKHR,
        family_ids: QueueFamilyIds,
        device: c.VkDevice,
        physdevice: c.VkPhysicalDevice,
    ) vk_result.Error!@This() {
        const surface_format: c.VkSurfaceFormatKHR = choose_swap_surface_format(
            support_details.formats.?,
        );
        const present_mode = choose_present_mode(support_details.present_modes orelse &.{});

        const img_format = surface_format.format;
        const extent = choose_swap_extent(
            support_details.capabilities,
            window,
        );

        var image_count: u32 = support_details.capabilities.minImageCount + 1;
        if (support_details.capabilities.maxImageCount > 0 and
            image_count > support_details.capabilities.maxImageCount)
        {
            image_count = support_details.capabilities.maxImageCount;
        }

        const caps = support_details.capabilities;
        const readable = caps.supportedUsageFlags & c.VK_IMAGE_USAGE_TRANSFER_SRC_BIT != 0;
        const copy_src: c.VkImageUsageFlags = c.VK_IMAGE_USAGE_TRANSFER_SRC_BIT;
        const color: c.VkImageUsageFlags = c.VK_IMAGE_USAGE_COLOR_ATTACHMENT_BIT;
        const usage = color | if (readable) copy_src else 0;
        var swap_chain_ci = c.VkSwapchainCreateInfoKHR{
            .sType = c.VK_STRUCTURE_TYPE_SWAPCHAIN_CREATE_INFO_KHR,
            .surface = surface,
            .minImageCount = image_count,
            .imageFormat = surface_format.format,
            .imageColorSpace = surface_format.colorSpace,
            .imageExtent = extent,
            .imageArrayLayers = 1,
            .imageUsage = usage,
        };

        if (family_ids.graphics != family_ids.present) {
            swap_chain_ci.imageSharingMode = c.VK_SHARING_MODE_CONCURRENT;
            swap_chain_ci.queueFamilyIndexCount = 2;
            swap_chain_ci.pQueueFamilyIndices = &[2]u32{
                family_ids.graphics.?,
                family_ids.present.?,
            };
        } else {
            swap_chain_ci.imageSharingMode = c.VK_SHARING_MODE_EXCLUSIVE;
            swap_chain_ci.queueFamilyIndexCount = 0;
            swap_chain_ci.pQueueFamilyIndices = null;
        }

        swap_chain_ci.preTransform = support_details.capabilities.currentTransform;
        swap_chain_ci.compositeAlpha = c.VK_COMPOSITE_ALPHA_OPAQUE_BIT_KHR;
        swap_chain_ci.presentMode = present_mode;
        swap_chain_ci.clipped = c.VK_TRUE;
        swap_chain_ci.oldSwapchain = null;

        var swap_chain: c.VkSwapchainKHR = undefined;
        try vk_result.require_success(
            c.vkCreateSwapchainKHR(device, &swap_chain_ci, null, &swap_chain),
        );

        try vk_result.require_success(
            c.vkGetSwapchainImagesKHR(device, swap_chain, &image_count, null),
        );

        const imgs = alloc.alloc(
            c.VkImage,
            image_count,
        ) catch return vk_result.Error.ErrorOutOfHostMemory;
        errdefer alloc.free(imgs);
        try vk_result.require_success(
            c.vkGetSwapchainImagesKHR(device, swap_chain, &image_count, imgs.ptr),
        );

        const img_views = try init_image_views(
            alloc,
            imgs,
            img_format,
            device,
        );

        return @This(){
            .swap_chain = swap_chain,
            .imgs = imgs,
            .img_format = img_format,
            .extent = extent,
            .readable = readable,
            .img_views = img_views,
            .device = device,
            .support_details = support_details,
            .window = window,
            .surface = surface,
            .family_ids = family_ids,
            .phys_device = physdevice,
        };
    }

    pub fn reinit(
        self: *@This(),
        alloc: std.mem.Allocator,
        window: ?*c.GLFWwindow,
    ) vk_result.Error!void {
        while (true) {
            const wh = Base.framebuffer_size(window);
            if (wh[0] != 0 and wh[1] != 0) break;
            c.glfwWaitEvents();
        }

        try vk_result.require_success(c.vkDeviceWaitIdle(self.device));

        self.deinit(alloc);
        self.support_details.deinit(alloc);

        self.support_details = try SupportDetails.init(
            alloc,
            self.phys_device,
            self.surface,
        );

        self.* = try create(
            alloc,
            self.support_details,
            self.window,
            self.surface,
            self.family_ids,
            self.device,
            self.phys_device,
        );
    }

    pub fn destroy(self: *@This(), alloc: std.mem.Allocator) void {
        self.deinit(alloc);
        self.support_details.deinit(alloc);
    }

    pub fn deinit(
        self: *@This(),
        alloc: std.mem.Allocator,
    ) void {
        if (self.owned.len > 0) {
            for (self.owned) |image| image.deinit(self.device);
            alloc.free(self.owned);
            self.owned = &.{};
        } else {
            for (self.img_views) |iv| {
                c.vkDestroyImageView(self.device, iv, null);
            }
            c.vkDestroySwapchainKHR(self.device, self.swap_chain, null);
        }
        self.swap_chain = null;
        alloc.free(self.img_views);
        alloc.free(self.imgs);
    }
};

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
    try t.expectEqual(c.VK_PRESENT_MODE_MAILBOX_KHR, choose_present_mode(&all));
    try t.expectEqual(c.VK_PRESENT_MODE_IMMEDIATE_KHR, choose_present_mode(all[0..2]));
    try t.expectEqual(c.VK_PRESENT_MODE_FIFO_KHR, choose_present_mode(all[0..1]));
    try t.expectEqual(c.VK_PRESENT_MODE_FIFO_KHR, choose_present_mode(&.{}));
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
    window: ?*c.GLFWwindow,
) c.VkExtent2D {
    if (caps.currentExtent.width != std.math.maxInt(u32)) {
        return caps.currentExtent;
    } else {
        const framebuffer = Base.framebuffer_size(window);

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
