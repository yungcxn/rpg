// gpu data of the tile renderer: sheet and map images, per frame sprite ubo, descriptor set.
const std = @import("std");
const c = @import("c_vk_glfw");
const util = @import("util.zig");
const mem = @import("mem.zig");
const L = @import("spirv/layout.zig");
const Command = @import("Command.zig");
const Renderer = @import("../../Renderer.zig");
const req_vksuc = util.req_vksuc;
const ZVkError = util.ZVkError;

pub const sprite_bytes = @sizeOf(L.Sprites);

sheet: mem.Image,
map: mem.Image,
map_size: [2]u32,
sprites: mem.Buffer,
sprites_mapped: [*]u8,
set_layout: c.VkDescriptorSetLayout,
pool: c.VkDescriptorPool,
set: c.VkDescriptorSet,
device: c.VkDevice,

pub fn init(
    device: c.VkDevice,
    phys: c.VkPhysicalDevice,
    queue: c.VkQueue,
    command: Command,
    sheet: Renderer.Image,
    map: Renderer.Image,
) ZVkError!@This() {
    const sheet_img = try mem.Image.init(device, phys, c.VK_FORMAT_R32_UINT, sheet.w, sheet.h);
    errdefer sheet_img.deinit(device);
    const map_img = try mem.Image.init(device, phys, c.VK_FORMAT_R32G32_UINT, map.w, map.h);
    errdefer map_img.deinit(device);
    try upload(device, phys, queue, command, &.{ sheet_img, map_img }, &.{ sheet, map });

    const sprites = try mem.Buffer.init(
        device,
        phys,
        sprite_bytes * Command.max_flightframes,
        c.VK_BUFFER_USAGE_UNIFORM_BUFFER_BIT,
        c.VK_MEMORY_PROPERTY_HOST_VISIBLE_BIT | c.VK_MEMORY_PROPERTY_HOST_COHERENT_BIT,
    );
    errdefer sprites.deinit(device);
    const sprites_mapped = try sprites.map(device);

    const bindings = [_]c.VkDescriptorSetLayoutBinding{
        .{
            .binding = L.binding_sheet,
            .descriptorType = c.VK_DESCRIPTOR_TYPE_SAMPLED_IMAGE,
            .descriptorCount = 1,
            .stageFlags = c.VK_SHADER_STAGE_FRAGMENT_BIT,
        },
        .{
            .binding = L.binding_map,
            .descriptorType = c.VK_DESCRIPTOR_TYPE_SAMPLED_IMAGE,
            .descriptorCount = 1,
            .stageFlags = c.VK_SHADER_STAGE_FRAGMENT_BIT,
        },
        .{
            .binding = L.binding_sprites,
            .descriptorType = c.VK_DESCRIPTOR_TYPE_UNIFORM_BUFFER_DYNAMIC,
            .descriptorCount = 1,
            .stageFlags = c.VK_SHADER_STAGE_VERTEX_BIT,
        },
    };
    const lci = c.VkDescriptorSetLayoutCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_DESCRIPTOR_SET_LAYOUT_CREATE_INFO,
        .bindingCount = bindings.len,
        .pBindings = &bindings,
    };
    var set_layout: c.VkDescriptorSetLayout = null;
    try req_vksuc(c.vkCreateDescriptorSetLayout(device, &lci, null, &set_layout));
    errdefer c.vkDestroyDescriptorSetLayout(device, set_layout, null);

    const sizes = [_]c.VkDescriptorPoolSize{
        .{ .type = c.VK_DESCRIPTOR_TYPE_SAMPLED_IMAGE, .descriptorCount = 2 },
        .{ .type = c.VK_DESCRIPTOR_TYPE_UNIFORM_BUFFER_DYNAMIC, .descriptorCount = 1 },
    };
    const pci = c.VkDescriptorPoolCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_DESCRIPTOR_POOL_CREATE_INFO,
        .maxSets = 1,
        .poolSizeCount = sizes.len,
        .pPoolSizes = &sizes,
    };
    var pool: c.VkDescriptorPool = null;
    try req_vksuc(c.vkCreateDescriptorPool(device, &pci, null, &pool));
    errdefer c.vkDestroyDescriptorPool(device, pool, null);

    const ai = c.VkDescriptorSetAllocateInfo{
        .sType = c.VK_STRUCTURE_TYPE_DESCRIPTOR_SET_ALLOCATE_INFO,
        .descriptorPool = pool,
        .descriptorSetCount = 1,
        .pSetLayouts = &set_layout,
    };
    var set: c.VkDescriptorSet = null;
    try req_vksuc(c.vkAllocateDescriptorSets(device, &ai, &set));

    const ro = c.VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL;
    const sheet_info = c.VkDescriptorImageInfo{ .imageView = sheet_img.view, .imageLayout = ro };
    const map_info = c.VkDescriptorImageInfo{ .imageView = map_img.view, .imageLayout = ro };
    const buf_info = c.VkDescriptorBufferInfo{
        .buffer = sprites.buf,
        .offset = 0,
        .range = sprite_bytes,
    };
    const writes = [_]c.VkWriteDescriptorSet{
        write(set, L.binding_sheet, c.VK_DESCRIPTOR_TYPE_SAMPLED_IMAGE, &sheet_info, null),
        write(set, L.binding_map, c.VK_DESCRIPTOR_TYPE_SAMPLED_IMAGE, &map_info, null),
        write(set, L.binding_sprites, c.VK_DESCRIPTOR_TYPE_UNIFORM_BUFFER_DYNAMIC, null, &buf_info),
    };
    c.vkUpdateDescriptorSets(device, writes.len, &writes, 0, null);

    return .{
        .sheet = sheet_img,
        .map = map_img,
        .map_size = .{ map.w, map.h },
        .sprites = sprites,
        .sprites_mapped = sprites_mapped,
        .set_layout = set_layout,
        .pool = pool,
        .set = set,
        .device = device,
    };
}

pub fn deinit(self: @This()) void {
    c.vkDestroyDescriptorPool(self.device, self.pool, null);
    c.vkDestroyDescriptorSetLayout(self.device, self.set_layout, null);
    self.sprites.deinit(self.device);
    self.map.deinit(self.device);
    self.sheet.deinit(self.device);
}

// copies sprites into the ubo slot of `frame_idx`, returns the dynamic offset and count
pub fn write_sprites(self: @This(), frame_idx: u32, sprites: []const L.Sprite) struct { u32, u32 } {
    const n = @min(sprites.len, L.max_sprites);
    const off = frame_idx * sprite_bytes;
    const bytes = std.mem.sliceAsBytes(sprites[0..n]);
    @memcpy(self.sprites_mapped[off..][0..bytes.len], bytes);
    return .{ off, @intCast(n) };
}

fn write(
    set: c.VkDescriptorSet,
    binding: u32,
    kind: c.VkDescriptorType,
    img: ?*const c.VkDescriptorImageInfo,
    buf: ?*const c.VkDescriptorBufferInfo,
) c.VkWriteDescriptorSet {
    return .{
        .sType = c.VK_STRUCTURE_TYPE_WRITE_DESCRIPTOR_SET,
        .dstSet = set,
        .dstBinding = binding,
        .descriptorCount = 1,
        .descriptorType = kind,
        .pImageInfo = img,
        .pBufferInfo = buf,
    };
}

fn upload(
    device: c.VkDevice,
    phys: c.VkPhysicalDevice,
    queue: c.VkQueue,
    command: Command,
    imgs: []const mem.Image,
    srcs: []const Renderer.Image,
) ZVkError!void {
    var total: u64 = 0;
    for (srcs) |s| total += s.texels.len * 4;
    const staging = try mem.Buffer.init(
        device,
        phys,
        total,
        c.VK_BUFFER_USAGE_TRANSFER_SRC_BIT,
        c.VK_MEMORY_PROPERTY_HOST_VISIBLE_BIT | c.VK_MEMORY_PROPERTY_HOST_COHERENT_BIT,
    );
    defer staging.deinit(device);
    const dst = try staging.map(device);
    var off: u64 = 0;
    for (srcs) |s| {
        const bytes = std.mem.sliceAsBytes(s.texels);
        @memcpy(dst[off..][0..bytes.len], bytes);
        off += bytes.len;
    }

    const cmd = try command.begin_one_shot();
    off = 0;
    for (imgs, srcs) |img, s| {
        Command.transition_image_layout(
            cmd,
            img.img,
            c.VK_IMAGE_LAYOUT_UNDEFINED,
            c.VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL,
            0,
            c.VK_ACCESS_2_TRANSFER_WRITE_BIT,
            c.VK_PIPELINE_STAGE_2_NONE,
            c.VK_PIPELINE_STAGE_2_TRANSFER_BIT,
        );
        const region = c.VkBufferImageCopy{
            .bufferOffset = off,
            .imageSubresource = .{ .aspectMask = c.VK_IMAGE_ASPECT_COLOR_BIT, .layerCount = 1 },
            .imageExtent = .{ .width = s.w, .height = s.h, .depth = 1 },
        };
        c.vkCmdCopyBufferToImage(
            cmd,
            staging.buf,
            img.img,
            c.VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL,
            1,
            &region,
        );
        Command.transition_image_layout(
            cmd,
            img.img,
            c.VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL,
            c.VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL,
            c.VK_ACCESS_2_TRANSFER_WRITE_BIT,
            c.VK_ACCESS_2_SHADER_SAMPLED_READ_BIT,
            c.VK_PIPELINE_STAGE_2_TRANSFER_BIT,
            c.VK_PIPELINE_STAGE_2_FRAGMENT_SHADER_BIT,
        );
        off += s.texels.len * 4;
    }
    try command.end_one_shot(cmd, queue);
}
