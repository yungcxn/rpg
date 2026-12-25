//! gpu data of the renderer: atlases, art images and shadow map, per frame ubos, descriptor set

const std = @import("std");
const c = @import("c_vk_glfw");
const vk_result = @import("engine:Renderer/vk_result.zig");
const mem = @import("engine:Renderer/mem.zig");
const layout = @import("engine:shader/layout.zig");
const Base = @import("engine:Renderer/Base.zig");
const RendererCommand = @import("engine:Renderer/Command.zig");
const Bodies = @import("engine:Renderer/Bodies.zig");
const draw = @import("engine:draw.zig");

pub const gbuf_format = c.VK_FORMAT_R32_UINT;
pub const shadow_format = c.VK_FORMAT_R16G16_UNORM;
// the light pass's colors per art px, stretched onto the screen (formats every gpu renders into
// and samples)
pub const lit_format = c.VK_FORMAT_R8G8B8A8_UNORM;

// the shadow map is blended into and sampled; vulkan does not promise that for every format
// (the gbuf's r32 uint it does)
fn require_targets(phys: c.VkPhysicalDevice) vk_result.Error!void {
    const needs = c.VK_FORMAT_FEATURE_COLOR_ATTACHMENT_BLEND_BIT |
        c.VK_FORMAT_FEATURE_SAMPLED_IMAGE_BIT;
    var props: c.VkFormatProperties = undefined;
    c.vkGetPhysicalDeviceFormatProperties(phys, shadow_format, &props);
    if (props.optimalTilingFeatures & needs == needs) return;
    std.log.err("the gpu cannot blend into format {d} (render target)", .{shadow_format});
    return error.ErrorFormatNotSupported;
}

const dynamic_ubo = c.VK_DESCRIPTOR_TYPE_UNIFORM_BUFFER_DYNAMIC;
const sampled = c.VK_DESCRIPTOR_TYPE_SAMPLED_IMAGE;
const fragment = c.VK_SHADER_STAGE_FRAGMENT_BIT;

// the vertex shader asks the floor how deep a sprite stands in the water
fn stages_of(slot: u32) c.VkShaderStageFlags {
    const asked_early = slot == layout.binding_floor;
    return if (asked_early) fragment | c.VK_SHADER_STAGE_VERTEX_BIT else fragment;
}

const atlas_formats = std.EnumArray(draw.Atlas, c.VkFormat).init(.{
    .sheet = c.VK_FORMAT_R32_UINT,
    .material = c.VK_FORMAT_R32_UINT,
    .map = c.VK_FORMAT_R32G32_UINT,
    .floor = c.VK_FORMAT_R32_UINT,
    .menu = c.VK_FORMAT_R32_UINT,
});
const atlas_bindings = std.EnumArray(draw.Atlas, u32).init(.{
    .sheet = layout.binding_sheet,
    .material = layout.binding_material,
    .map = layout.binding_map,
    .floor = layout.binding_floor,
    .menu = layout.binding_menu,
});

// px under an atlas's baked art: the live bodies' spots in the sheet and its material
const rows_under = std.EnumArray(draw.Atlas, u32).init(.{
    .sheet = Bodies.live_px,
    .material = Bodies.live_px,
    .map = 0,
    .floor = 0,
    .menu = 0,
});

fn binding(
    slot: u32,
    kind: c.VkDescriptorType,
    stages: c.VkShaderStageFlags,
) c.VkDescriptorSetLayoutBinding {
    return .{ .binding = slot, .descriptorType = kind, .descriptorCount = 1, .stageFlags = stages };
}

const bindings = blk: {
    var list: [atlas_bindings.values.len]c.VkDescriptorSetLayoutBinding = undefined;
    for (&list, atlas_bindings.values) |*b, slot| {
        b.* = binding(slot, sampled, stages_of(slot));
    }
    break :blk list ++ [_]c.VkDescriptorSetLayoutBinding{
        binding(layout.binding_sprites, dynamic_ubo, c.VK_SHADER_STAGE_VERTEX_BIT),
        binding(layout.binding_lights, dynamic_ubo, fragment),
        binding(layout.binding_gbuf, sampled, fragment),
        binding(layout.binding_shadow_map, sampled, fragment),
        binding(layout.binding_lit, sampled, fragment),
    };
};

fn count_of(kind: c.VkDescriptorType) u32 {
    var n: u32 = 0;
    for (bindings) |b| n += @intFromBool(b.descriptorType == kind);
    return n;
}

atlases: std.EnumArray(draw.Atlas, mem.Image),
map_size: [2]u32,
bodies: Bodies,
gbuf: mem.Image,
lit: mem.Image,
shadow_map: mem.Image,
sprites: mem.FrameUbo,
lights: mem.FrameUbo,
set_layout: c.VkDescriptorSetLayout,
// every pass's: the set and the push constants
pipeline_layout: c.VkPipelineLayout,
pool: c.VkDescriptorPool,
set: c.VkDescriptorSet,
device: c.VkDevice,
phys: c.VkPhysicalDevice,

pub fn init(
    alloc: std.mem.Allocator,
    base: *const Base,
    queue: c.VkQueue,
    command: RendererCommand,
    config: *const draw.Config,
) vk_result.Error!@This() {
    const device = base.device;
    const phys = base.phys_device;
    try require_targets(phys);
    const sources = &config.atlases;
    const atlases = try make_atlases(device, phys, queue, command, sources);
    errdefer for (atlases.values) |img| img.deinit(device);
    const frames = RendererCommand.max_flightframes;
    const sheet = sources.get(.sheet);
    const bodies = try Bodies.init(alloc, device, phys, config.bodies, sheet, frames);
    errdefer bodies.deinit(alloc, device);

    const target_usage = c.VK_IMAGE_USAGE_COLOR_ATTACHMENT_BIT | c.VK_IMAGE_USAGE_SAMPLED_BIT;
    const art_w = layout.max_art[0];
    const art_h = layout.max_art[1];
    const gbuf = try mem.Image.init(device, phys, gbuf_format, art_w, art_h, target_usage);
    errdefer gbuf.deinit(device);
    const lit = try mem.Image.init(device, phys, lit_format, art_w, art_h, target_usage);
    errdefer lit.deinit(device);
    const shadow_w = layout.shadow_w;
    const shadow_h = layout.shadow_h;
    const shadow_map =
        try mem.Image.init(device, phys, shadow_format, shadow_w, shadow_h, target_usage);
    errdefer shadow_map.deinit(device);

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

    const push_range = c.VkPushConstantRange{
        .stageFlags = c.VK_SHADER_STAGE_VERTEX_BIT | c.VK_SHADER_STAGE_FRAGMENT_BIT,
        .offset = 0,
        .size = @sizeOf(layout.Push),
    };
    const pipeline_layout_info = c.VkPipelineLayoutCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_PIPELINE_LAYOUT_CREATE_INFO,
        .setLayoutCount = 1,
        .pSetLayouts = &set_layout,
        .pushConstantRangeCount = 1,
        .pPushConstantRanges = &push_range,
    };
    var pipeline_layout: c.VkPipelineLayout = null;
    try vk_result.require_success(
        c.vkCreatePipelineLayout(device, &pipeline_layout_info, null, &pipeline_layout),
    );
    errdefer c.vkDestroyPipelineLayout(device, pipeline_layout, null);

    const sizes = comptime [_]c.VkDescriptorPoolSize{
        .{ .type = sampled, .descriptorCount = count_of(sampled) },
        .{ .type = dynamic_ubo, .descriptorCount = count_of(dynamic_ubo) },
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

    const map = sources.get(.map);
    const self: @This() = .{
        .atlases = atlases,
        .map_size = .{ map.w, map.h },
        .bodies = bodies,
        .gbuf = gbuf,
        .lit = lit,
        .shadow_map = shadow_map,
        .sprites = sprites,
        .lights = lights,
        .set_layout = set_layout,
        .pipeline_layout = pipeline_layout,
        .pool = pool,
        .set = set,
        .device = device,
        .phys = phys,
    };
    self.write_set();
    return self;
}

pub fn deinit(self: @This(), alloc: std.mem.Allocator) void {
    c.vkDestroyDescriptorPool(self.device, self.pool, null);
    c.vkDestroyPipelineLayout(self.device, self.pipeline_layout, null);
    c.vkDestroyDescriptorSetLayout(self.device, self.set_layout, null);
    self.lights.deinit(self.device);
    self.sprites.deinit(self.device);
    self.shadow_map.deinit(self.device);
    self.lit.deinit(self.device);
    self.gbuf.deinit(self.device);
    self.bodies.deinit(alloc, self.device);
    for (self.atlases.values) |img| img.deinit(self.device);
}

// call with the device idle: a hot reload's new art in place of the old, the rest kept
pub fn reload_art(
    self: *@This(),
    queue: c.VkQueue,
    command: RendererCommand,
    config: *const draw.Config,
) vk_result.Error!void {
    const sources = &config.atlases;
    const atlases = try make_atlases(self.device, self.phys, queue, command, sources);
    for (self.atlases.values) |img| img.deinit(self.device);
    self.atlases = atlases;
    self.bodies.reload(config.bodies, sources.get(.sheet));
    const map = sources.get(.map);
    self.map_size = .{ map.w, map.h };
    self.write_set();
}

fn make_atlases(
    device: c.VkDevice,
    phys: c.VkPhysicalDevice,
    queue: c.VkQueue,
    command: RendererCommand,
    sources: *const draw.Atlases,
) vk_result.Error!std.EnumArray(draw.Atlas, mem.Image) {
    var atlases: std.EnumArray(draw.Atlas, mem.Image) = undefined;
    var made: usize = 0;
    errdefer for (atlases.values[0..made]) |img| img.deinit(device);
    for (
        &atlases.values,
        sources.values,
        atlas_formats.values,
        rows_under.values,
    ) |*img, src, format, under| {
        img.* = try static_image(device, phys, format, src.w, src.h + under);
        made += 1;
    }
    try upload(device, phys, queue, command, &atlases.values, &sources.values);
    return atlases;
}

fn static_image(
    device: c.VkDevice,
    phys: c.VkPhysicalDevice,
    format: c.VkFormat,
    w: u32,
    h: u32,
) vk_result.Error!mem.Image {
    const usage = c.VK_IMAGE_USAGE_SAMPLED_BIT | c.VK_IMAGE_USAGE_TRANSFER_DST_BIT;
    return mem.Image.init(device, phys, format, w, h, usage);
}

fn write_set(self: @This()) void {
    const read_only = c.VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL;
    var images: [atlas_bindings.values.len + 3]struct { u32, c.VkImageView } = undefined;
    for (images[0..atlas_bindings.values.len], atlas_bindings.values, self.atlases.values) |
        *entry,
        slot,
        img,
    | entry.* = .{ slot, img.view };
    images[atlas_bindings.values.len..].* = .{
        .{ layout.binding_gbuf, self.gbuf.view },
        .{ layout.binding_shadow_map, self.shadow_map.view },
        .{ layout.binding_lit, self.lit.view },
    };

    var image_infos: [images.len]c.VkDescriptorImageInfo = undefined;
    var writes: [images.len + 2]c.VkWriteDescriptorSet = undefined;
    for (images, 0..) |image, i| {
        const slot, const view = image;
        image_infos[i] = .{ .imageView = view, .imageLayout = read_only };
        writes[i] = write(self.set, slot, sampled, &image_infos[i], null);
    }

    const sprites_info = c.VkDescriptorBufferInfo{
        .buffer = self.sprites.buf.buf,
        .range = self.sprites.size,
    };
    const lights_info = c.VkDescriptorBufferInfo{
        .buffer = self.lights.buf.buf,
        .range = self.lights.size,
    };
    writes[images.len] = write(
        self.set,
        layout.binding_sprites,
        dynamic_ubo,
        null,
        &sprites_info,
    );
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
    command: RendererCommand,
    images: []const mem.Image,
    sources: []const draw.Image,
) vk_result.Error!void {
    var total: u64 = 0;
    for (sources) |source| total += source.texels.len * 4;
    const staging = try mem.Buffer.init(
        device,
        phys,
        total,
        c.VK_BUFFER_USAGE_TRANSFER_SRC_BIT,
        c.VK_MEMORY_PROPERTY_HOST_VISIBLE_BIT | c.VK_MEMORY_PROPERTY_HOST_COHERENT_BIT,
        0,
    );
    defer staging.deinit(device);

    const mapped = try staging.map(device);
    var offset: u64 = 0;
    for (sources) |source| {
        const bytes = std.mem.sliceAsBytes(source.texels);
        @memcpy(mapped[offset..][0..bytes.len], bytes);
        offset += bytes.len;
    }

    const cmd = try command.begin_one_shot();
    offset = 0;
    for (images, sources) |img, source| {
        RendererCommand.transition_image_layout(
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
            .bufferOffset = offset,
            .imageSubresource = .{ .aspectMask = c.VK_IMAGE_ASPECT_COLOR_BIT, .layerCount = 1 },
            .imageExtent = .{ .width = source.w, .height = source.h, .depth = 1 },
        };
        const dst_layout = c.VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL;
        c.vkCmdCopyBufferToImage(cmd, staging.buf, img.img, dst_layout, 1, &region);
        RendererCommand.transition_image_layout(cmd, img.img, RendererCommand.copy_to_sampled);
        offset += source.texels.len * 4;
    }
    try command.end_one_shot(cmd, queue);
}
