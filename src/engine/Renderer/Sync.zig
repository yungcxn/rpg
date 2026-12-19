//! per frame fences and semaphores of the draw loop

const std = @import("std");
const c = @import("c_vk_glfw");
const vk_result = @import("engine:Renderer/vk_result.zig");
const RendererCommand = @import("engine:Renderer/Command.zig");

present_complete_sems: [RendererCommand.max_flightframes]c.VkSemaphore,
render_finished_sems: []c.VkSemaphore,
draw_fences: [RendererCommand.max_flightframes]c.VkFence,
device: c.VkDevice, // not needed inherently, but for helpers
swap_chain_image_count: u32,

pub fn draw_fence_wait(self: @This(), frame_index: u32) vk_result.Error!void {
    try vk_result.require_success(
        c.vkWaitForFences(
            self.device,
            1,
            &self.draw_fences[frame_index],
            c.VK_TRUE, // wait \forall
            std.math.maxInt(u64), // inf timeout
        ),
    );
}

pub fn draw_fence_reset(self: @This(), frame_index: u32) vk_result.Error!void {
    try vk_result.require_success(c.vkResetFences(self.device, 1, &self.draw_fences[frame_index]));
}

pub fn init(
    alloc: std.mem.Allocator,
    device: c.VkDevice,
    swap_chain_image_count: u32,
) vk_result.Error!@This() {
    const sem_info = c.VkSemaphoreCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_SEMAPHORE_CREATE_INFO,
    };
    const fence_info = c.VkFenceCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_FENCE_CREATE_INFO,
        .flags = c.VK_FENCE_CREATE_SIGNALED_BIT,
    };

    var present_complete_sems: [RendererCommand.max_flightframes]c.VkSemaphore = undefined;
    var draw_fences: [RendererCommand.max_flightframes]c.VkFence = undefined;
    var render_finished_sems: []c.VkSemaphore = alloc.alloc(
        c.VkSemaphore,
        swap_chain_image_count,
    ) catch return vk_result.Error.ErrorOutOfHostMemory;

    for (0..RendererCommand.max_flightframes) |i| {
        try vk_result.require_success(
            c.vkCreateSemaphore(device, &sem_info, null, &present_complete_sems[i]),
        );
        try vk_result.require_success(c.vkCreateFence(device, &fence_info, null, &draw_fences[i]));
    }

    for (0..swap_chain_image_count) |i| {
        try vk_result.require_success(
            c.vkCreateSemaphore(device, &sem_info, null, &render_finished_sems[i]),
        );
    }

    return @This(){
        .present_complete_sems = present_complete_sems,
        .render_finished_sems = render_finished_sems,
        .draw_fences = draw_fences,
        .device = device,
        .swap_chain_image_count = swap_chain_image_count,
    };
}

// fresh objects after a swapchain recreation: the image count may change, and a present
// that failed out of date may leave its semaphore signaled. call with the device idle
pub fn reinit(
    self: *@This(),
    alloc: std.mem.Allocator,
    swap_chain_image_count: u32,
) vk_result.Error!void {
    self.deinit(alloc);
    self.* = try init(alloc, self.device, swap_chain_image_count);
}

pub fn deinit(self: @This(), alloc: std.mem.Allocator) void {
    for (0..self.swap_chain_image_count) |i| {
        c.vkDestroySemaphore(self.device, self.render_finished_sems[i], null);
    }
    alloc.free(self.render_finished_sems);

    for (0..RendererCommand.max_flightframes) |i| {
        c.vkDestroyFence(self.device, self.draw_fences[i], null);
        c.vkDestroySemaphore(self.device, self.present_complete_sems[i], null);
    }
}
