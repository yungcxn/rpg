//! the graphics and present queues of the device

const c = @import("c_vk_glfw");
const Base = @import("engine:Renderer/Base.zig");
const vk_result = @import("engine:Renderer/vk_result.zig");

present: c.VkQueue,
graphics: c.VkQueue,

pub fn init(base: *const Base) vk_result.Error!@This() {
    const device = base.device;
    const family_ids = base.family_ids;
    var present_q: c.VkQueue = null;
    c.vkGetDeviceQueue(device, family_ids.present.?, 0, &present_q);
    if (present_q == null) return vk_result.Error.ErrorInitializationFailed;

    var graphics_q: c.VkQueue = null;
    c.vkGetDeviceQueue(device, family_ids.graphics.?, 0, &graphics_q);
    if (graphics_q == null) return vk_result.Error.ErrorInitializationFailed;

    return @This(){
        .present = present_q,
        .graphics = graphics_q,
    };
}
