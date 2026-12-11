//! the graphics and present queues of the device

const std = @import("std");
const c = @import("c_vk_glfw");
const Base = @import("Base.zig");
const QueueFamilyIds = @import("QueueFamilyIds.zig");
const vk_result = @import("result.zig");
const require_success = vk_result.require_success;
const Error = vk_result.Error;

present: c.VkQueue,
graphics: c.VkQueue,

pub fn init(base: *const Base) Error!@This() {
    const device = base.device;
    const family_ids = base.family_ids;
    var present_q: c.VkQueue = null;
    c.vkGetDeviceQueue(device, family_ids.present.?, 0, &present_q);
    if (present_q == null) return Error.ErrorInitializationFailed;

    var graphics_q: c.VkQueue = null;
    c.vkGetDeviceQueue(device, family_ids.graphics.?, 0, &graphics_q);
    if (graphics_q == null) return Error.ErrorInitializationFailed;

    return @This(){
        .present = present_q,
        .graphics = graphics_q,
    };
}
