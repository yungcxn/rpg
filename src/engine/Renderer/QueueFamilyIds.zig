//! the queue family indices a device offers, and their unique set

const std = @import("std");
const c = @import("c_vk_glfw");
const vk_result = @import("vk_result.zig");

graphics: ?u32 = null,
present: ?u32 = null,

// FIXME: an allocated ArrayList for a set of at most two ids (graphics, present): return a
// fixed [2]u32 and a count, so FeatDeviceCreateInfo's alloc chain goes with it
pub fn alloc_unique_set(
    self: @This(),
    alloc: std.mem.Allocator,
) vk_result.Error!std.ArrayList(u32) {
    if (!self.complete()) return vk_result.Error.ErrorInitializationFailed;

    var set = std.ArrayList(u32).empty;

    inline for (comptime std.meta.fieldNames(@This())) |name| {
        const family_id = @field(self, name).?;
        var should_add = true;
        for (set.items) |id| {
            if (id == family_id) {
                should_add = false;
                break;
            }
        }
        if (should_add) set.append(alloc, family_id) catch
            return vk_result.Error.ErrorOutOfHostMemory;
    }
    return set;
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
