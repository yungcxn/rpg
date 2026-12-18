//! command pool and per flight frame command buffers, recording of the passes

const c = @import("c_vk_glfw");
const std = @import("std");
const vk_result = @import("engine:Renderer/vk_result.zig");
const QueueFamilyIds = @import("engine:Renderer/QueueFamilyIds.zig");
const shader_layout = @import("engine:shader/layout.zig");
const mem = @import("engine:Renderer/mem.zig");

pub const max_flightframes = 2;

// a frame's gpu timestamps: its start and the end of each pass
pub const Stamp = enum(u32) { start, shadow, scene, light };
pub const stamps_per_frame: u32 = std.enums.values(Stamp).len;

cmd_pool: c.VkCommandPool,
cmd_bufs: [max_flightframes]c.VkCommandBuffer,
device: c.VkDevice,

pub fn init(
    device: c.VkDevice,
    family_ids: QueueFamilyIds,
) vk_result.Error!@This() {
    const pool_info = c.VkCommandPoolCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_COMMAND_POOL_CREATE_INFO,
        .flags = c.VK_COMMAND_POOL_CREATE_RESET_COMMAND_BUFFER_BIT,
        .queueFamilyIndex = family_ids.graphics.?,
    };

    var cmd_pool: c.VkCommandPool = undefined;
    try vk_result.require_success(c.vkCreateCommandPool(device, &pool_info, null, &cmd_pool));

    const alloc_info = c.VkCommandBufferAllocateInfo{
        .sType = c.VK_STRUCTURE_TYPE_COMMAND_BUFFER_ALLOCATE_INFO,
        .commandPool = cmd_pool,
        .level = c.VK_COMMAND_BUFFER_LEVEL_PRIMARY,
        .commandBufferCount = max_flightframes,
    };

    var cmd_bufs: [max_flightframes]c.VkCommandBuffer = undefined;
    try vk_result.require_success(c.vkAllocateCommandBuffers(device, &alloc_info, &cmd_bufs));
    return @This(){
        .cmd_pool = cmd_pool,
        .cmd_bufs = cmd_bufs,
        .device = device,
    };
}

pub fn deinit(self: @This()) void {
    c.vkDestroyCommandPool(self.device, self.cmd_pool, null);
}

const Draw = struct {
    shadow: c.VkPipeline,
    scene: c.VkPipeline,
    light: c.VkPipeline,
    pipeline_layout: c.VkPipelineLayout,
    set: c.VkDescriptorSet,
    ubo_offsets: [2]u32,
    instances: u32,
    push: *const shader_layout.Push,
    viewport: [4]f32,
    clear: [4]f32,
    gbuf: mem.Image,
    shadow_img: c.VkImage,
    shadow_view: c.VkImageView,
    queries: c.VkQueryPool,
    query_first: u32,
    readback: ?c.VkBuffer,
    present: bool,
};

pub fn begin_one_shot(self: @This()) vk_result.Error!c.VkCommandBuffer {
    const alloc_info = c.VkCommandBufferAllocateInfo{
        .sType = c.VK_STRUCTURE_TYPE_COMMAND_BUFFER_ALLOCATE_INFO,
        .commandPool = self.cmd_pool,
        .level = c.VK_COMMAND_BUFFER_LEVEL_PRIMARY,
        .commandBufferCount = 1,
    };
    var cmd: c.VkCommandBuffer = null;
    try vk_result.require_success(c.vkAllocateCommandBuffers(self.device, &alloc_info, &cmd));

    const begin_info = c.VkCommandBufferBeginInfo{
        .sType = c.VK_STRUCTURE_TYPE_COMMAND_BUFFER_BEGIN_INFO,
        .flags = c.VK_COMMAND_BUFFER_USAGE_ONE_TIME_SUBMIT_BIT,
    };
    try vk_result.require_success(c.vkBeginCommandBuffer(cmd, &begin_info));
    return cmd;
}

pub fn end_one_shot(self: @This(), cmd: c.VkCommandBuffer, queue: c.VkQueue) vk_result.Error!void {
    defer c.vkFreeCommandBuffers(self.device, self.cmd_pool, 1, &cmd);
    try vk_result.require_success(c.vkEndCommandBuffer(cmd));

    const submit = c.VkSubmitInfo{
        .sType = c.VK_STRUCTURE_TYPE_SUBMIT_INFO,
        .commandBufferCount = 1,
        .pCommandBuffers = &cmd,
    };
    try vk_result.require_success(c.vkQueueSubmit(queue, 1, &submit, null));
    try vk_result.require_success(c.vkQueueWaitIdle(queue));
}

pub fn record_command_buffer(
    self: @This(),
    frame_index: u32,
    img: c.VkImage,
    img_view: c.VkImageView,
    extent: c.VkExtent2D,
    draw: Draw,
) vk_result.Error!void {
    // FIXME perf: the per frame buffer is recorded fresh every frame but begins without
    //   VK_COMMAND_BUFFER_USAGE_ONE_TIME_SUBMIT_BIT (begin_one_shot above sets it)
    //   fix: .flags = c.VK_COMMAND_BUFFER_USAGE_ONE_TIME_SUBMIT_BIT
    //   gain: likely below noise on nvidia, free to take; submit lap min/p10
    const cmd = self.cmd_bufs[frame_index];
    const begin_info = c.VkCommandBufferBeginInfo{
        .sType = c.VK_STRUCTURE_TYPE_COMMAND_BUFFER_BEGIN_INFO,
    };
    try vk_result.require_success(c.vkBeginCommandBuffer(cmd, &begin_info));
    c.vkCmdResetQueryPool(cmd, draw.queries, draw.query_first, stamps_per_frame);
    stamp(cmd, draw, .start);
    const none = [4]f32{ 0, 0, 0, 0 };

    barriers(cmd, &.{image_barrier(draw.shadow_img, to_attachment)});
    const shadow_extent = c.VkExtent2D{
        .width = shader_layout.shadow_w,
        .height = shader_layout.shadow_h,
    };
    const shadow_attachments = [_]c.VkRenderingAttachmentInfo{attachment(draw.shadow_view, none)};
    begin(cmd, shadow_extent, &shadow_attachments);
    bind(cmd, draw.shadow, draw, .{ 0, 0, shader_layout.shadow_w, shader_layout.shadow_h });
    if (draw.instances > 1) c.vkCmdDraw(cmd, 6, draw.instances - 1, 0, 1);
    c.vkCmdEndRendering(cmd);
    stamp(cmd, draw, .shadow);

    barriers(cmd, &.{
        // FIXME perf: shadow to_sampled sits before the scene pass, but only the light pass samples
        //   the shadow map (neither scene shader binds it); with gbuf to_attachment (src stage
        //   color output) it drains the shadow pass before scene shading starts: 3 barriers a
        //   frame, one a needless wait
        //   fix: move gbuf to_attachment into the first barrier (beside the shadow map; it covers
        //   last frame's light pass read) and shadow to_sampled into the barrier before the light
        //   pass: 2 barriers, none between shadow and scene, so the two passes overlap; fewer lines
        //   gain: guess 5-20 us gpu; total gpu a/b once the per pass stamps are in (Renderer.zig)
        image_barrier(draw.shadow_img, to_sampled),
        image_barrier(draw.gbuf.img, to_attachment),
    });
    const scene_attachments = [_]c.VkRenderingAttachmentInfo{attachment(draw.gbuf.view, none)};
    begin(cmd, extent, &scene_attachments);
    bind(cmd, draw.scene, draw, draw.viewport);
    c.vkCmdDraw(cmd, 6, draw.instances, 0, 0);
    c.vkCmdEndRendering(cmd);
    stamp(cmd, draw, .scene);

    barriers(cmd, &.{
        image_barrier(draw.gbuf.img, to_sampled),
        image_barrier(img, to_attachment),
    });
    const light_attachments = [_]c.VkRenderingAttachmentInfo{attachment(img_view, draw.clear)};
    begin(cmd, extent, &light_attachments);
    bind(cmd, draw.light, draw, draw.viewport);
    c.vkCmdDraw(cmd, 3, 1, 0, 0);
    c.vkCmdEndRendering(cmd);
    stamp(cmd, draw, .light);

    if (draw.readback) |buf| {
        copy_to_buffer(cmd, img, extent, buf, draw.present);
    } else if (draw.present) {
        transition_image_layout(cmd, img, .{
            .old_layout = c.VK_IMAGE_LAYOUT_COLOR_ATTACHMENT_OPTIMAL,
            .new_layout = c.VK_IMAGE_LAYOUT_PRESENT_SRC_KHR,
            .src_access = c.VK_ACCESS_2_COLOR_ATTACHMENT_WRITE_BIT,
            .dst_access = 0,
            .src_stage = c.VK_PIPELINE_STAGE_2_COLOR_ATTACHMENT_OUTPUT_BIT,
            .dst_stage = c.VK_PIPELINE_STAGE_2_BOTTOM_OF_PIPE_BIT,
        });
    }
    try vk_result.require_success(c.vkEndCommandBuffer(cmd));
}

// all commands: a stamp waits for every earlier command, the last frame's tail included
fn stamp(cmd: c.VkCommandBuffer, draw: Draw, at: Stamp) void {
    const query = draw.query_first + @backingInt(at);
    c.vkCmdWriteTimestamp2(cmd, c.VK_PIPELINE_STAGE_2_ALL_COMMANDS_BIT, draw.queries, query);
}

// a target about to be drawn into; what it held is dropped
const to_attachment: Transition = .{
    .old_layout = c.VK_IMAGE_LAYOUT_UNDEFINED,
    .new_layout = c.VK_IMAGE_LAYOUT_COLOR_ATTACHMENT_OPTIMAL,
    .src_access = c.VK_ACCESS_2_SHADER_SAMPLED_READ_BIT,
    .dst_access = c.VK_ACCESS_2_COLOR_ATTACHMENT_WRITE_BIT,
    .src_stage = c.VK_PIPELINE_STAGE_2_FRAGMENT_SHADER_BIT |
        c.VK_PIPELINE_STAGE_2_COLOR_ATTACHMENT_OUTPUT_BIT,
    .dst_stage = c.VK_PIPELINE_STAGE_2_COLOR_ATTACHMENT_OUTPUT_BIT,
};

// a drawn target about to be read by the next pass
const to_sampled: Transition = .{
    .old_layout = c.VK_IMAGE_LAYOUT_COLOR_ATTACHMENT_OPTIMAL,
    .new_layout = c.VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL,
    .src_access = c.VK_ACCESS_2_COLOR_ATTACHMENT_WRITE_BIT,
    .dst_access = c.VK_ACCESS_2_SHADER_SAMPLED_READ_BIT,
    .src_stage = c.VK_PIPELINE_STAGE_2_COLOR_ATTACHMENT_OUTPUT_BIT,
    .dst_stage = c.VK_PIPELINE_STAGE_2_FRAGMENT_SHADER_BIT,
};

fn attachment(view: c.VkImageView, clear: [4]f32) c.VkRenderingAttachmentInfo {
    return .{
        .sType = c.VK_STRUCTURE_TYPE_RENDERING_ATTACHMENT_INFO,
        .imageView = view,
        .imageLayout = c.VK_IMAGE_LAYOUT_COLOR_ATTACHMENT_OPTIMAL,
        .loadOp = c.VK_ATTACHMENT_LOAD_OP_CLEAR,
        .storeOp = c.VK_ATTACHMENT_STORE_OP_STORE,
        .clearValue = .{ .color = .{ .float32 = clear } },
    };
}

fn begin(
    cmd: c.VkCommandBuffer,
    extent: c.VkExtent2D,
    attachments: []const c.VkRenderingAttachmentInfo,
) void {
    const info = c.VkRenderingInfo{
        .sType = c.VK_STRUCTURE_TYPE_RENDERING_INFO,
        .renderArea = .{ .extent = extent },
        .layerCount = 1,
        .colorAttachmentCount = @intCast(attachments.len),
        .pColorAttachments = attachments.ptr,
    };
    c.vkCmdBeginRendering(cmd, &info);
}

// FIXME perf: each of the 3 passes binds the same descriptor set with the same offsets and pushes
//   the same 128 B block again; both survive vkCmdBindPipeline because all three pipelines share
//   one layout
//   fix: bind the set and push the constants once after vkBeginCommandBuffer; bind keeps only the
//   pipeline, viewport and scissor (simpler code)
//   gain: 4 vk calls a frame, micro; take it for the simpler code
fn bind(cmd: c.VkCommandBuffer, pipeline: c.VkPipeline, draw: Draw, area: [4]f32) void {
    c.vkCmdBindPipeline(cmd, c.VK_PIPELINE_BIND_POINT_GRAPHICS, pipeline);
    const viewport = c.VkViewport{
        .x = area[0],
        .y = area[1],
        .width = area[2],
        .height = area[3],
        .maxDepth = 1.0,
    };
    c.vkCmdSetViewport(cmd, 0, 1, &viewport);

    const x = @max(area[0], 0);
    const y = @max(area[1], 0);
    const scissor = c.VkRect2D{
        .offset = .{ .x = @intFromFloat(x), .y = @intFromFloat(y) },
        .extent = .{
            .width = @intFromFloat(area[2] + area[0] - x),
            .height = @intFromFloat(area[3] + area[1] - y),
        },
    };
    c.vkCmdSetScissor(cmd, 0, 1, &scissor);

    c.vkCmdBindDescriptorSets(
        cmd,
        c.VK_PIPELINE_BIND_POINT_GRAPHICS,
        draw.pipeline_layout,
        0,
        1,
        &draw.set,
        draw.ubo_offsets.len,
        &draw.ubo_offsets,
    );
    const stages = c.VK_SHADER_STAGE_VERTEX_BIT | c.VK_SHADER_STAGE_FRAGMENT_BIT;
    c.vkCmdPushConstants(
        cmd,
        draw.pipeline_layout,
        stages,
        0,
        @sizeOf(shader_layout.Push),
        draw.push,
    );
}

fn copy_to_buffer(
    cmd: c.VkCommandBuffer,
    img: c.VkImage,
    extent: c.VkExtent2D,
    buf: c.VkBuffer,
    present: bool,
) void {
    transition_image_layout(cmd, img, .{
        .old_layout = c.VK_IMAGE_LAYOUT_COLOR_ATTACHMENT_OPTIMAL,
        .new_layout = c.VK_IMAGE_LAYOUT_TRANSFER_SRC_OPTIMAL,
        .src_access = c.VK_ACCESS_2_COLOR_ATTACHMENT_WRITE_BIT,
        .dst_access = c.VK_ACCESS_2_TRANSFER_READ_BIT,
        .src_stage = c.VK_PIPELINE_STAGE_2_COLOR_ATTACHMENT_OUTPUT_BIT,
        .dst_stage = c.VK_PIPELINE_STAGE_2_TRANSFER_BIT,
    });

    const region = c.VkBufferImageCopy{
        .imageSubresource = .{ .aspectMask = c.VK_IMAGE_ASPECT_COLOR_BIT, .layerCount = 1 },
        .imageExtent = .{ .width = extent.width, .height = extent.height, .depth = 1 },
    };
    const src_layout = c.VK_IMAGE_LAYOUT_TRANSFER_SRC_OPTIMAL;
    c.vkCmdCopyImageToBuffer(cmd, img, src_layout, buf, 1, &region);

    if (present) {
        transition_image_layout(cmd, img, .{
            .old_layout = c.VK_IMAGE_LAYOUT_TRANSFER_SRC_OPTIMAL,
            .new_layout = c.VK_IMAGE_LAYOUT_PRESENT_SRC_KHR,
            .src_access = c.VK_ACCESS_2_TRANSFER_READ_BIT,
            .dst_access = 0,
            .src_stage = c.VK_PIPELINE_STAGE_2_TRANSFER_BIT,
            .dst_stage = c.VK_PIPELINE_STAGE_2_BOTTOM_OF_PIPE_BIT,
        });
    }
}

const Transition = struct {
    old_layout: c.VkImageLayout,
    new_layout: c.VkImageLayout,
    src_access: c.VkAccessFlags2,
    dst_access: c.VkAccessFlags2,
    src_stage: c.VkPipelineStageFlags2,
    dst_stage: c.VkPipelineStageFlags2,
};

pub fn transition_image_layout(
    cmd: c.VkCommandBuffer,
    img: c.VkImage,
    transition: Transition,
) void {
    barriers(cmd, &.{image_barrier(img, transition)});
}

fn barriers(cmd: c.VkCommandBuffer, images: []const c.VkImageMemoryBarrier2) void {
    const dep_info = c.VkDependencyInfo{
        .sType = c.VK_STRUCTURE_TYPE_DEPENDENCY_INFO,
        .dependencyFlags = 0,
        .imageMemoryBarrierCount = @intCast(images.len),
        .pImageMemoryBarriers = images.ptr,
    };
    c.vkCmdPipelineBarrier2(cmd, &dep_info);
}

fn image_barrier(img: c.VkImage, transition: Transition) c.VkImageMemoryBarrier2 {
    return .{
        .sType = c.VK_STRUCTURE_TYPE_IMAGE_MEMORY_BARRIER_2,
        .pNext = null,
        .srcStageMask = transition.src_stage,
        .dstStageMask = transition.dst_stage,
        .srcAccessMask = transition.src_access,
        .dstAccessMask = transition.dst_access,
        .oldLayout = transition.old_layout,
        .newLayout = transition.new_layout,
        .srcQueueFamilyIndex = c.VK_QUEUE_FAMILY_IGNORED,
        .dstQueueFamilyIndex = c.VK_QUEUE_FAMILY_IGNORED,
        .image = img,
        .subresourceRange = c.VkImageSubresourceRange{
            .aspectMask = c.VK_IMAGE_ASPECT_COLOR_BIT,
            .baseMipLevel = 0,
            .levelCount = 1,
            .baseArrayLayer = 0,
            .layerCount = 1,
        },
    };
}
