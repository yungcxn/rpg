//! gpu data of the renderer: atlases, scene and shadow targets, per frame ubos, descriptor set

const std = @import("std");
const c = @import("c_vk_glfw");
const vk_result = @import("vk_result.zig");
const mem = @import("mem.zig");
const layout = @import("shaders/layout.zig");
const Base = @import("Base.zig");
const Command = @import("Command.zig");
const frame = @import("../frame.zig");

pub const gbuf_format = c.VK_FORMAT_R16G16B16A16_UNORM;
pub const shadow_format = c.VK_FORMAT_R16G16_UNORM;

// both targets are blended into and sampled; vulkan does not promise that for every format
fn require_targets(phys: c.VkPhysicalDevice) vk_result.Error!void {
    const needs = c.VK_FORMAT_FEATURE_COLOR_ATTACHMENT_BLEND_BIT |
        c.VK_FORMAT_FEATURE_SAMPLED_IMAGE_BIT;
    for ([_]c.VkFormat{ gbuf_format, shadow_format }) |format| {
        var props: c.VkFormatProperties = undefined;
        c.vkGetPhysicalDeviceFormatProperties(phys, format, &props);
        if (props.optimalTilingFeatures & needs == needs) continue;
        std.log.err("the gpu cannot blend into format {d} (render target)", .{format});
        return error.ErrorFormatNotSupported;
    }
}

const dynamic_ubo = c.VK_DESCRIPTOR_TYPE_UNIFORM_BUFFER_DYNAMIC;

fn binding(
    slot: u32,
    kind: c.VkDescriptorType,
    stages: c.VkShaderStageFlags,
) c.VkDescriptorSetLayoutBinding {
    return .{ .binding = slot, .descriptorType = kind, .descriptorCount = 1, .stageFlags = stages };
}

const bindings = [_]c.VkDescriptorSetLayoutBinding{
    binding(
        layout.binding_sheet,
        c.VK_DESCRIPTOR_TYPE_SAMPLED_IMAGE,
        c.VK_SHADER_STAGE_FRAGMENT_BIT,
    ),
    binding(layout.binding_map, c.VK_DESCRIPTOR_TYPE_SAMPLED_IMAGE, c.VK_SHADER_STAGE_FRAGMENT_BIT),
    binding(layout.binding_sprites, dynamic_ubo, c.VK_SHADER_STAGE_VERTEX_BIT),
    binding(layout.binding_lights, dynamic_ubo, c.VK_SHADER_STAGE_FRAGMENT_BIT),
    binding(
        layout.binding_material,
        c.VK_DESCRIPTOR_TYPE_SAMPLED_IMAGE,
        c.VK_SHADER_STAGE_FRAGMENT_BIT,
    ),
    binding(
        layout.binding_gbuf,
        c.VK_DESCRIPTOR_TYPE_SAMPLED_IMAGE,
        c.VK_SHADER_STAGE_FRAGMENT_BIT,
    ),
    binding(
        layout.binding_shadow_map,
        c.VK_DESCRIPTOR_TYPE_SAMPLED_IMAGE,
        c.VK_SHADER_STAGE_FRAGMENT_BIT,
    ),
    binding(
        layout.binding_menu,
        c.VK_DESCRIPTOR_TYPE_SAMPLED_IMAGE,
        c.VK_SHADER_STAGE_FRAGMENT_BIT,
    ),
};

// FIXME: Targets, init_targets and deinit_targets wrap one image (gbuf) and an extent nobody
// reads from it: a leftover of several targets; a plain gbuf: mem.Image field
pub const Targets = struct {
    gbuf: mem.Image,
    extent: c.VkExtent2D,
};

// FIXME: the four atlases (sheet, material, map, menu) are listed by hand in Config, here
// (fields, init, errdefers, deinit, write_set), capture.assets and main (capture.zig even
// tests that its hash covers the menu). One Atlas enum with its format, and
// EnumArrays of images everywhere, makes a fifth atlas one line
sheet: mem.Image,
material: mem.Image,
map: mem.Image,
menu: mem.Image,
map_size: [2]u32,
targets: Targets,
shadow_map: mem.Image,
sprites: mem.FrameUbo,
lights: mem.FrameUbo,
set_layout: c.VkDescriptorSetLayout,
pool: c.VkDescriptorPool,
set: c.VkDescriptorSet,
device: c.VkDevice,
phys: c.VkPhysicalDevice,

pub fn init(
    base: *const Base,
    queue: c.VkQueue,
    command: Command,
    sheet: frame.Image,
    material: frame.Image,
    map: frame.Image,
    menu: frame.Image,
    extent: c.VkExtent2D,
) vk_result.Error!@This() {
    const device = base.device;
    const phys = base.phys_device;
    try require_targets(phys);
    const sheet_img = try static_image(device, phys, c.VK_FORMAT_R32_UINT, sheet);
    errdefer sheet_img.deinit(device);
    const mat_img = try static_image(device, phys, c.VK_FORMAT_R32_UINT, material);
    errdefer mat_img.deinit(device);
    const map_img = try static_image(device, phys, c.VK_FORMAT_R32G32_UINT, map);
    errdefer map_img.deinit(device);
    const menu_img = try static_image(device, phys, c.VK_FORMAT_R32_UINT, menu);
    errdefer menu_img.deinit(device);
    const imgs = [_]mem.Image{ sheet_img, mat_img, map_img, menu_img };
    try upload(device, phys, queue, command, &imgs, &.{ sheet, material, map, menu });

    const targets = try init_targets(device, phys, extent);
    errdefer deinit_targets(device, targets);
    const target_usage = c.VK_IMAGE_USAGE_COLOR_ATTACHMENT_BIT | c.VK_IMAGE_USAGE_SAMPLED_BIT;
    const shadow_w = layout.shadow_w;
    const shadow_h = layout.shadow_h;
    const shadow_map =
        try mem.Image.init(device, phys, shadow_format, shadow_w, shadow_h, target_usage);
    errdefer shadow_map.deinit(device);

    const frames = Command.max_flightframes;
    const sprites = try mem.FrameUbo.init(device, phys, @sizeOf(layout.Sprites), frames);
    errdefer sprites.deinit(device);
    const lights = try mem.FrameUbo.init(device, phys, @sizeOf(layout.Lights), frames);
    errdefer lights.deinit(device);

    const layout_info = c.VkDescriptorSetLayoutCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_DESCRIPTOR_SET_LAYOUT_CREATE_INFO,
        .bindingCount = bindings.len,
        .pBindings = &bindings,
    };
    var set_layout: c.VkDescriptorSetLayout = null;
    try vk_result.require_success(
        c.vkCreateDescriptorSetLayout(device, &layout_info, null, &set_layout),
    );
    errdefer c.vkDestroyDescriptorSetLayout(device, set_layout, null);

    const sizes = [_]c.VkDescriptorPoolSize{
        // FIXME: 6 and 2 must match the bindings table by hand: count them from bindings at
        // comptime, so a new binding cannot outgrow the pool
        .{ .type = c.VK_DESCRIPTOR_TYPE_SAMPLED_IMAGE, .descriptorCount = 6 },
        .{ .type = dynamic_ubo, .descriptorCount = 2 },
    };
    const pool_info = c.VkDescriptorPoolCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_DESCRIPTOR_POOL_CREATE_INFO,
        .maxSets = 1,
        .poolSizeCount = sizes.len,
        .pPoolSizes = &sizes,
    };
    var pool: c.VkDescriptorPool = null;
    try vk_result.require_success(c.vkCreateDescriptorPool(device, &pool_info, null, &pool));
    errdefer c.vkDestroyDescriptorPool(device, pool, null);

    const alloc_info = c.VkDescriptorSetAllocateInfo{
        .sType = c.VK_STRUCTURE_TYPE_DESCRIPTOR_SET_ALLOCATE_INFO,
        .descriptorPool = pool,
        .descriptorSetCount = 1,
        .pSetLayouts = &set_layout,
    };
    var set: c.VkDescriptorSet = null;
    try vk_result.require_success(c.vkAllocateDescriptorSets(device, &alloc_info, &set));

    const self: @This() = .{
        .sheet = sheet_img,
        .material = mat_img,
        .map = map_img,
        .menu = menu_img,
        .map_size = .{ map.w, map.h },
        .targets = targets,
        .shadow_map = shadow_map,
        .sprites = sprites,
        .lights = lights,
        .set_layout = set_layout,
        .pool = pool,
        .set = set,
        .device = device,
        .phys = phys,
    };
    self.write_set();
    return self;
}

pub fn deinit(self: @This()) void {
    c.vkDestroyDescriptorPool(self.device, self.pool, null);
    c.vkDestroyDescriptorSetLayout(self.device, self.set_layout, null);
    self.lights.deinit(self.device);
    self.sprites.deinit(self.device);
    self.shadow_map.deinit(self.device);
    deinit_targets(self.device, self.targets);
    self.menu.deinit(self.device);
    self.map.deinit(self.device);
    self.material.deinit(self.device);
    self.sheet.deinit(self.device);
}

// new targets for a new window size; call with the device idle
pub fn resize_targets(self: *@This(), extent: c.VkExtent2D) vk_result.Error!void {
    deinit_targets(self.device, self.targets);
    self.targets = try init_targets(self.device, self.phys, extent);
    self.write_set();
}

fn static_image(
    device: c.VkDevice,
    phys: c.VkPhysicalDevice,
    format: c.VkFormat,
    src: frame.Image,
) vk_result.Error!mem.Image {
    const usage = c.VK_IMAGE_USAGE_SAMPLED_BIT | c.VK_IMAGE_USAGE_TRANSFER_DST_BIT;
    return mem.Image.init(device, phys, format, src.w, src.h, usage);
}

fn init_targets(
    device: c.VkDevice,
    phys: c.VkPhysicalDevice,
    extent: c.VkExtent2D,
) vk_result.Error!Targets {
    const usage = c.VK_IMAGE_USAGE_COLOR_ATTACHMENT_BIT | c.VK_IMAGE_USAGE_SAMPLED_BIT;
    const w = extent.width;
    const h = extent.height;
    const gbuf = try mem.Image.init(device, phys, gbuf_format, w, h, usage);
    return .{ .gbuf = gbuf, .extent = extent };
}

fn deinit_targets(device: c.VkDevice, t: Targets) void {
    t.gbuf.deinit(device);
}

fn write_set(self: @This()) void {
    const ro = c.VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL;
    const images = [_]struct { u32, c.VkImageView }{
        .{ layout.binding_sheet, self.sheet.view },
        .{ layout.binding_map, self.map.view },
        .{ layout.binding_material, self.material.view },
        .{ layout.binding_gbuf, self.targets.gbuf.view },
        .{ layout.binding_shadow_map, self.shadow_map.view },
        .{ layout.binding_menu, self.menu.view },
    };
    var image_infos: [images.len]c.VkDescriptorImageInfo = undefined;
    var writes: [images.len + 2]c.VkWriteDescriptorSet = undefined;
    for (images, 0..) |img, i| {
        image_infos[i] = .{ .imageView = img[1], .imageLayout = ro };
        writes[i] = write(
            self.set,
            img[0],
            c.VK_DESCRIPTOR_TYPE_SAMPLED_IMAGE,
            &image_infos[i],
            null,
        );
    }
    const sprites_info = c.VkDescriptorBufferInfo{
        .buffer = self.sprites.buf.buf,
        .range = self.sprites.size,
    };
    const lights_info = c.VkDescriptorBufferInfo{
        .buffer = self.lights.buf.buf,
        .range = self.lights.size,
    };
    writes[images.len] = write(self.set, layout.binding_sprites, dynamic_ubo, null, &sprites_info);
    writes[images.len + 1] = write(
        self.set,
        layout.binding_lights,
        dynamic_ubo,
        null,
        &lights_info,
    );
    c.vkUpdateDescriptorSets(self.device, writes.len, &writes, 0, null);
}

fn write(
    set: c.VkDescriptorSet,
    slot: u32,
    kind: c.VkDescriptorType,
    img: ?*const c.VkDescriptorImageInfo,
    buf: ?*const c.VkDescriptorBufferInfo,
) c.VkWriteDescriptorSet {
    return .{
        .sType = c.VK_STRUCTURE_TYPE_WRITE_DESCRIPTOR_SET,
        .dstSet = set,
        .dstBinding = slot,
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
    srcs: []const frame.Image,
) vk_result.Error!void {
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
            .{
                .old_layout = c.VK_IMAGE_LAYOUT_UNDEFINED,
                .new_layout = c.VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL,
                .src_access = 0,
                .dst_access = c.VK_ACCESS_2_TRANSFER_WRITE_BIT,
                .src_stage = c.VK_PIPELINE_STAGE_2_NONE,
                .dst_stage = c.VK_PIPELINE_STAGE_2_TRANSFER_BIT,
            },
        );
        const region = c.VkBufferImageCopy{
            .bufferOffset = off,
            .imageSubresource = .{ .aspectMask = c.VK_IMAGE_ASPECT_COLOR_BIT, .layerCount = 1 },
            .imageExtent = .{ .width = s.w, .height = s.h, .depth = 1 },
        };
        const dst_layout = c.VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL;
        c.vkCmdCopyBufferToImage(cmd, staging.buf, img.img, dst_layout, 1, &region);
        Command.transition_image_layout(
            cmd,
            img.img,
            .{
                .old_layout = c.VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL,
                .new_layout = c.VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL,
                .src_access = c.VK_ACCESS_2_TRANSFER_WRITE_BIT,
                .dst_access = c.VK_ACCESS_2_SHADER_SAMPLED_READ_BIT,
                .src_stage = c.VK_PIPELINE_STAGE_2_TRANSFER_BIT,
                .dst_stage = c.VK_PIPELINE_STAGE_2_FRAGMENT_SHADER_BIT,
            },
        );
        off += s.texels.len * 4;
    }
    try command.end_one_shot(cmd, queue);
}
