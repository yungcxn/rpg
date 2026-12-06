//! the graphics and present queues of the device

const std = @import("std");
const c = @import("c_vk_glfw");
const Base = @import("Base.zig");
const QueueFamilyIds = @import("QueueFamilyIds.zig");
const util = @import("util.zig");
const require_success = util.require_success;
const ZVkError = util.ZVkError;

present: c.VkQueue,
graphics: c.VkQueue,

pub fn init(base: *const Base) ZVkError!@This() {
    const device = base.device;
    const qf_ids = base.qf_ids;
    var present_q: c.VkQueue = null;
    c.vkGetDeviceQueue(device, qf_ids.present.?, 0, &present_q);
    if (present_q == null) return ZVkError.ErrorInitializationFailed;

    var graphics_q: c.VkQueue = null;
    c.vkGetDeviceQueue(device, qf_ids.graphics.?, 0, &graphics_q);
    if (graphics_q == null) return ZVkError.ErrorInitializationFailed;

    return @This(){
        .present = present_q,
        .graphics = graphics_q,
    };
}
