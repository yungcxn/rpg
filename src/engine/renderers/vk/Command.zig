const std = @import("std");
const c = @import("c_vk_glfw");
const util = @import("util.zig");
const req_vksuc = util.req_vksuc;
const ZVkError = util.ZVkError;
const QueueFamilyIds = @import("QueueFamilyIds.zig");
const L = @import("spirv/layout.zig");
const Resources = @import("Resources.zig");

pub const max_flightframes = 2;

cmd_pool: c.VkCommandPool,
cmd_bufs: [max_flightframes]c.VkCommandBuffer,
device: c.VkDevice,

pub fn init(
    device: c.VkDevice,
    qf_ids: QueueFamilyIds,
) ZVkError!@This() {
    const pool_ci = c.VkCommandPoolCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_COMMAND_POOL_CREATE_INFO,
        .flags = c.VK_COMMAND_POOL_CREATE_RESET_COMMAND_BUFFER_BIT,
        .queueFamilyIndex = qf_ids.graphics.?,
    };

    var cmd_pool: c.VkCommandPool = undefined;
    try req_vksuc(c.vkCreateCommandPool(device, &pool_ci, null, &cmd_pool));

    const alloc_info = c.VkCommandBufferAllocateInfo{
        .sType = c.VK_STRUCTURE_TYPE_COMMAND_BUFFER_ALLOCATE_INFO,
        .commandPool = cmd_pool,
        .level = c.VK_COMMAND_BUFFER_LEVEL_PRIMARY,
        .commandBufferCount = max_flightframes,
    };

    var cmd_bufs: [max_flightframes]c.VkCommandBuffer = undefined;
    try req_vksuc(c.vkAllocateCommandBuffers(device, &alloc_info, &cmd_bufs));
    return @This(){
        .cmd_pool = cmd_pool,
        .cmd_bufs = cmd_bufs,
        .device = device,
    };
}

pub fn deinit(self: @This()) void {
    // destroys the cmd_buf aswell
    c.vkDestroyCommandPool(self.device, self.cmd_pool, null);
}

pub const Pass = struct {
    pipeline: c.VkPipeline,
    layout: c.VkPipelineLayout,
};

pub const Draw = struct {
    shadow: Pass,
    scene: Pass,
    light: Pass,
    set: c.VkDescriptorSet,
    // dynamic ubo offsets in binding order: sprites, lights
    ubo_offsets: [2]u32,
    // map quad + sprites
    instances: u32,
    push: *const L.Push,
    // x and width in screen pixels, the height is the whole extent
    viewport: [2]f32,
    clear: [4]f32,
    targets: Resources.Targets,
    shadow_img: c.VkImage,
    shadow_view: c.VkImageView,
    // two timestamps per frame slot: frame start and end
    queries: c.VkQueryPool,
    query_first: u32,
    // copy the finished image into this buffer (bgra rows) before presenting
    readback: ?c.VkBuffer,
};

pub fn begin_one_shot(self: @This()) ZVkError!c.VkCommandBuffer {
    const alloc_info = c.VkCommandBufferAllocateInfo{
        .sType = c.VK_STRUCTURE_TYPE_COMMAND_BUFFER_ALLOCATE_INFO,
        .commandPool = self.cmd_pool,
        .level = c.VK_COMMAND_BUFFER_LEVEL_PRIMARY,
        .commandBufferCount = 1,
    };
    var cmd: c.VkCommandBuffer = null;
    try req_vksuc(c.vkAllocateCommandBuffers(self.device, &alloc_info, &cmd));
    const begin_info = c.VkCommandBufferBeginInfo{
        .sType = c.VK_STRUCTURE_TYPE_COMMAND_BUFFER_BEGIN_INFO,
        .flags = c.VK_COMMAND_BUFFER_USAGE_ONE_TIME_SUBMIT_BIT,
    };
    try req_vksuc(c.vkBeginCommandBuffer(cmd, &begin_info));
    return cmd;
}

pub fn end_one_shot(self: @This(), cmd: c.VkCommandBuffer, queue: c.VkQueue) ZVkError!void {
    defer c.vkFreeCommandBuffers(self.device, self.cmd_pool, 1, &cmd);
    try req_vksuc(c.vkEndCommandBuffer(cmd));
    const submit = c.VkSubmitInfo{
        .sType = c.VK_STRUCTURE_TYPE_SUBMIT_INFO,
        .commandBufferCount = 1,
        .pCommandBuffers = &cmd,
    };
    try req_vksuc(c.vkQueueSubmit(queue, 1, &submit, null));
    try req_vksuc(c.vkQueueWaitIdle(queue));
}

// shadow pass into the sun's shadow map, scene pass into albedo and gbuf, then the light pass
// onto the swapchain image
pub fn record_command_buffer(
    self: @This(),
    frame_idx: u32,
    img: c.VkImage,
    img_view: c.VkImageView,
    extent: c.VkExtent2D,
    draw: Draw,
) ZVkError!void {
    const cmd = self.cmd_bufs[frame_idx];
    const begin_info = c.VkCommandBufferBeginInfo{
        .sType = c.VK_STRUCTURE_TYPE_COMMAND_BUFFER_BEGIN_INFO,
    };
    try req_vksuc(c.vkBeginCommandBuffer(cmd, &begin_info));
    c.vkCmdResetQueryPool(cmd, draw.queries, draw.query_first, 2);
    c.vkCmdWriteTimestamp2(cmd, c.VK_PIPELINE_STAGE_2_NONE, draw.queries, draw.query_first);

    to_attachment(cmd, draw.shadow_img);
    const shadow_extent = c.VkExtent2D{ .width = L.shadow_w, .height = L.shadow_h };
    const none = [4]f32{ 0, 0, 0, 0 };
    const shadow_attachments = [_]c.VkRenderingAttachmentInfo{attachment(draw.shadow_view, none)};
    begin(cmd, shadow_extent, &shadow_attachments);
    bind(cmd, draw.shadow, draw, .{ 0, L.shadow_w }, shadow_extent);
    if (draw.instances > 1) c.vkCmdDraw(cmd, 6, draw.instances - 1, 0, 1);
    c.vkCmdEndRendering(cmd);
    to_sampled(cmd, draw.shadow_img);

    const t = draw.targets;
    for ([_]c.VkImage{ t.albedo.img, t.gbuf.img }) |target| to_attachment(cmd, target);
    const albedo_clear = draw.clear;
    const gbuf_clear = [4]f32{ 0, 0, 0, 0 };
    const scene_attachments = [_]c.VkRenderingAttachmentInfo{
        attachment(t.albedo.view, albedo_clear),
        attachment(t.gbuf.view, gbuf_clear),
    };
    begin(cmd, extent, &scene_attachments);
    bind(cmd, draw.scene, draw, draw.viewport, extent);
    c.vkCmdDraw(cmd, 6, draw.instances, 0, 0);
    c.vkCmdEndRendering(cmd);

    for ([_]c.VkImage{ t.albedo.img, t.gbuf.img }) |target| to_sampled(cmd, target);
    to_attachment(cmd, img);
    const light_attachments = [_]c.VkRenderingAttachmentInfo{attachment(img_view, draw.clear)};
    begin(cmd, extent, &light_attachments);
    bind(cmd, draw.light, draw, draw.viewport, extent);
    c.vkCmdDraw(cmd, 3, 1, 0, 0);
    c.vkCmdEndRendering(cmd);

    c.vkCmdWriteTimestamp2(
        cmd,
        c.VK_PIPELINE_STAGE_2_COLOR_ATTACHMENT_OUTPUT_BIT,
        draw.queries,
        draw.query_first + 1,
    );
    if (draw.readback) |buf| {
        copy_to_buffer(cmd, img, extent, buf);
    } else transition_image_layout(
        cmd,
        img,
        c.VK_IMAGE_LAYOUT_COLOR_ATTACHMENT_OPTIMAL,
        c.VK_IMAGE_LAYOUT_PRESENT_SRC_KHR,
        c.VK_ACCESS_2_COLOR_ATTACHMENT_WRITE_BIT,
        0,
        c.VK_PIPELINE_STAGE_2_COLOR_ATTACHMENT_OUTPUT_BIT,
        c.VK_PIPELINE_STAGE_2_BOTTOM_OF_PIPE_BIT,
    );
    try req_vksuc(c.vkEndCommandBuffer(cmd));
}

// previous contents are not needed: every frame clears its attachments
fn to_attachment(cmd: c.VkCommandBuffer, img: c.VkImage) void {
    transition_image_layout(
        cmd,
        img,
        c.VK_IMAGE_LAYOUT_UNDEFINED,
        c.VK_IMAGE_LAYOUT_COLOR_ATTACHMENT_OPTIMAL,
        c.VK_ACCESS_2_SHADER_SAMPLED_READ_BIT,
        c.VK_ACCESS_2_COLOR_ATTACHMENT_WRITE_BIT,
        c.VK_PIPELINE_STAGE_2_FRAGMENT_SHADER_BIT |
            c.VK_PIPELINE_STAGE_2_COLOR_ATTACHMENT_OUTPUT_BIT,
        c.VK_PIPELINE_STAGE_2_COLOR_ATTACHMENT_OUTPUT_BIT,
    );
}

fn to_sampled(cmd: c.VkCommandBuffer, img: c.VkImage) void {
    transition_image_layout(
        cmd,
        img,
        c.VK_IMAGE_LAYOUT_COLOR_ATTACHMENT_OPTIMAL,
        c.VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL,
        c.VK_ACCESS_2_COLOR_ATTACHMENT_WRITE_BIT,
        c.VK_ACCESS_2_SHADER_SAMPLED_READ_BIT,
        c.VK_PIPELINE_STAGE_2_COLOR_ATTACHMENT_OUTPUT_BIT,
        c.VK_PIPELINE_STAGE_2_FRAGMENT_SHADER_BIT,
    );
}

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
    atts: []const c.VkRenderingAttachmentInfo,
) void {
    const info = c.VkRenderingInfo{
        .sType = c.VK_STRUCTURE_TYPE_RENDERING_INFO,
        .renderArea = .{ .extent = extent },
        .layerCount = 1,
        .colorAttachmentCount = @intCast(atts.len),
        .pColorAttachments = atts.ptr,
    };
    c.vkCmdBeginRendering(cmd, &info);
}

// pipeline, the viewport (x, width; the art viewport keeps side bars in the clear color),
// descriptors, push constants
fn bind(
    cmd: c.VkCommandBuffer,
    pass: Pass,
    draw: Draw,
    vp: [2]f32,
    extent: c.VkExtent2D,
) void {
    c.vkCmdBindPipeline(cmd, c.VK_PIPELINE_BIND_POINT_GRAPHICS, pass.pipeline);
    const viewport = c.VkViewport{
        .x = vp[0],
        .width = vp[1],
        .height = @floatFromInt(extent.height),
        .maxDepth = 1.0,
    };
    c.vkCmdSetViewport(cmd, 0, 1, &viewport);
    const scissor = c.VkRect2D{
        .offset = .{ .x = @intFromFloat(@floor(vp[0])), .y = 0 },
        .extent = .{ .width = @intFromFloat(@ceil(vp[1])), .height = extent.height },
    };
    c.vkCmdSetScissor(cmd, 0, 1, &scissor);
    c.vkCmdBindDescriptorSets(
        cmd,
        c.VK_PIPELINE_BIND_POINT_GRAPHICS,
        pass.layout,
        0,
        1,
        &draw.set,
        draw.ubo_offsets.len,
        &draw.ubo_offsets,
    );
    const stages = c.VK_SHADER_STAGE_VERTEX_BIT | c.VK_SHADER_STAGE_FRAGMENT_BIT;
    c.vkCmdPushConstants(cmd, pass.layout, stages, 0, @sizeOf(L.Push), draw.push);
}

// finished color image -> buffer, then ready to present
fn copy_to_buffer(
    cmd_buf: c.VkCommandBuffer,
    img: c.VkImage,
    extent: c.VkExtent2D,
    buf: c.VkBuffer,
) void {
    transition_image_layout(
        cmd_buf,
        img,
        c.VK_IMAGE_LAYOUT_COLOR_ATTACHMENT_OPTIMAL,
        c.VK_IMAGE_LAYOUT_TRANSFER_SRC_OPTIMAL,
        c.VK_ACCESS_2_COLOR_ATTACHMENT_WRITE_BIT,
        c.VK_ACCESS_2_TRANSFER_READ_BIT,
        c.VK_PIPELINE_STAGE_2_COLOR_ATTACHMENT_OUTPUT_BIT,
        c.VK_PIPELINE_STAGE_2_TRANSFER_BIT,
    );
    const region = c.VkBufferImageCopy{
        .imageSubresource = .{ .aspectMask = c.VK_IMAGE_ASPECT_COLOR_BIT, .layerCount = 1 },
        .imageExtent = .{ .width = extent.width, .height = extent.height, .depth = 1 },
    };
    const src = c.VK_IMAGE_LAYOUT_TRANSFER_SRC_OPTIMAL;
    c.vkCmdCopyImageToBuffer(cmd_buf, img, src, buf, 1, &region);
    transition_image_layout(
        cmd_buf,
        img,
        c.VK_IMAGE_LAYOUT_TRANSFER_SRC_OPTIMAL,
        c.VK_IMAGE_LAYOUT_PRESENT_SRC_KHR,
        c.VK_ACCESS_2_TRANSFER_READ_BIT,
        0,
        c.VK_PIPELINE_STAGE_2_TRANSFER_BIT,
        c.VK_PIPELINE_STAGE_2_BOTTOM_OF_PIPE_BIT,
    );
}

pub fn transition_image_layout(
    cmd_buf: c.VkCommandBuffer,
    img: c.VkImage,
    old_layout: c.VkImageLayout,
    new_layout: c.VkImageLayout,
    src_access_mask: c.VkAccessFlags2,
    dst_access_mask: c.VkAccessFlags2,
    src_stage_mask: c.VkPipelineStageFlags2,
    dst_stage_mask: c.VkPipelineStageFlags2,
) void {
    const barrier = c.VkImageMemoryBarrier2{
        .sType = c.VK_STRUCTURE_TYPE_IMAGE_MEMORY_BARRIER_2,
        .pNext = null,
        .srcStageMask = src_stage_mask,
        .dstStageMask = dst_stage_mask,
        .srcAccessMask = src_access_mask,
        .dstAccessMask = dst_access_mask,
        .oldLayout = old_layout,
        .newLayout = new_layout,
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

    const dep_info = c.VkDependencyInfo{
        .sType = c.VK_STRUCTURE_TYPE_DEPENDENCY_INFO,
        .dependencyFlags = 0,
        .imageMemoryBarrierCount = 1,
        .pImageMemoryBarriers = &barrier,
    };

    c.vkCmdPipelineBarrier2(cmd_buf, &dep_info);
}
