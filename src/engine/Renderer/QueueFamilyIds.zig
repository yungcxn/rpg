//! the queue family indices a device offers, and their unique set

const std = @import("std");
const c = @import("c_vk_glfw");
const vk_result = @import("engine:Renderer/vk_result.zig");

graphics: ?u32 = null,
present: ?u32 = null,

/// the distinct ids (graphics and present may share one family)
pub fn unique(self: @This(), out: *[2]u32) vk_result.Error![]const u32 {
    const graphics = self.graphics orelse return vk_result.Error.ErrorInitializationFailed;
    const present = self.present orelse return vk_result.Error.ErrorInitializationFailed;
    out.* = .{ graphics, present };
    return out[0 .. @as(usize, 1) + @intFromBool(graphics != present)];
}

fn find_ids(
    alloc: std.mem.Allocator,
    physdevice: c.VkPhysicalDevice,
    surface: c.VkSurfaceKHR,
) vk_result.Error!@This() {
    var queue_familyc: u32 = 0;
    _ = c.vkGetPhysicalDeviceQueueFamilyProperties(physdevice, &queue_familyc, null);

    const queue_families = alloc.alloc(
        c.VkQueueFamilyProperties,
        queue_familyc,
    ) catch return vk_result.Error.ErrorOutOfHostMemory;
    defer alloc.free(queue_families);

    _ = c.vkGetPhysicalDeviceQueueFamilyProperties(
        physdevice,
        &queue_familyc,
        queue_families.ptr,
    );

    var indices = @This(){};

    for (queue_families, 0..) |family, i| {
        const idx: u32 = @intCast(i);

        if ((family.queueFlags & c.VK_QUEUE_GRAPHICS_BIT) != 0) {
            indices.graphics = idx;
        }

        if (surface == null) {
            if (indices.graphics != null) indices.present = indices.graphics;
        } else {
            var present_support: c.VkBool32 = c.VK_FALSE;
            _ = c.vkGetPhysicalDeviceSurfaceSupportKHR(physdevice, idx, surface, &present_support);
            if (present_support == c.VK_TRUE) {
                indices.present = idx;
            }
        }

        if (indices.complete()) break;
    }

    return indices;
}

pub fn alloc_qf_slice(
    alloc: std.mem.Allocator,
    physdevices: []c.VkPhysicalDevice,
    surface: c.VkSurfaceKHR,
) vk_result.Error![]@This() {
    var family_lists = alloc.alloc(@This(), physdevices.len) catch
        return vk_result.Error.ErrorOutOfHostMemory;
    for (physdevices, 0..) |physdevice, i| {
        family_lists[i] = try find_ids(alloc, physdevice, surface);
    }
    return family_lists;
}

pub fn complete(self: @This()) bool {
    inline for (comptime std.meta.fieldNames(@This())) |name| {
        if (@field(self, name) == null) return false;
    }
    return true;
}
