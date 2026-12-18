//! gpu data of the renderer: atlases, gbuffer and shadow map, per frame ubos, descriptor set

const std = @import("std");
const c = @import("c_vk_glfw");
const vk_result = @import("engine:Renderer/vk_result.zig");
const mem = @import("engine:Renderer/mem.zig");
const shader_layout = @import("engine:shader/layout.zig");
const Base = @import("engine:Renderer/Base.zig");
const Command = @import("engine:Renderer/Command.zig");
const draw = @import("engine:draw.zig");

// FIXME perf: 8 B a pixel for 34 used bits (Bits 16, Place 15, status tint 3); alpha exists only
//   for the blend (Renderer.zig .premultiplied); the light pass reads it per pixel and again at
//   neighbour texels in every light's march: 7.4 MB written and read a frame at 1280x720, 29.5 at
//   1440p
//   fix: the status tint moves into the scene pass (shader/gbuf.zig FIXME), 31 bits remain:
//   R32_UINT with a uint output once the blend goes, no unorm round trip in gbuf.word;
//   require_targets then needs the blend bit only for shadow_format; at art resolution (FIXME
//   at shader/layout.zig) the same 4 B texel holds and the count drops 9-64x
//   gain: half the gbuf traffic, guess 0.01-0.04 ms at 1280x720, more in the light march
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
const sampled = c.VK_DESCRIPTOR_TYPE_SAMPLED_IMAGE;
const fragment = c.VK_SHADER_STAGE_FRAGMENT_BIT;

const atlas_formats = std.EnumArray(draw.Atlas, c.VkFormat).init(.{
    .sheet = c.VK_FORMAT_R32_UINT,
    .material = c.VK_FORMAT_R32_UINT,
    .map = c.VK_FORMAT_R32G32_UINT,
    .menu = c.VK_FORMAT_R32_UINT,
});
const atlas_bindings = std.EnumArray(draw.Atlas, u32).init(.{
    .sheet = shader_layout.binding_sheet,
    .material = shader_layout.binding_material,
    .map = shader_layout.binding_map,
    .menu = shader_layout.binding_menu,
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
    for (&list, atlas_bindings.values) |*b, slot| b.* = binding(slot, sampled, fragment);
    break :blk list ++ [_]c.VkDescriptorSetLayoutBinding{
        binding(shader_layout.binding_sprites, dynamic_ubo, c.VK_SHADER_STAGE_VERTEX_BIT),
        binding(shader_layout.binding_lights, dynamic_ubo, fragment),
        binding(shader_layout.binding_gbuf, sampled, fragment),
        binding(shader_layout.binding_shadow_map, sampled, fragment),
    };
};

fn count_of(kind: c.VkDescriptorType) u32 {
    var n: u32 = 0;
    for (bindings) |b| n += @intFromBool(b.descriptorType == kind);
    return n;
}

atlases: std.EnumArray(draw.Atlas, mem.Image),
map_size: [2]u32,
gbuf: mem.Image,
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
    base: *const Base,
    queue: c.VkQueue,
    command: Command,
    sources: *const draw.Atlases,
    extent: c.VkExtent2D,
) vk_result.Error!@This() {
    const device = base.device;
    const phys = base.phys_device;
    try require_targets(phys);
    const atlases = try make_atlases(device, phys, queue, command, sources);
    errdefer for (atlases.values) |img| img.deinit(device);

    const gbuf = try init_gbuf(device, phys, extent);
    errdefer gbuf.deinit(device);
    const target_usage = c.VK_IMAGE_USAGE_COLOR_ATTACHMENT_BIT | c.VK_IMAGE_USAGE_SAMPLED_BIT;
    const shadow_w = shader_layout.shadow_w;
    const shadow_h = shader_layout.shadow_h;
    const shadow_map =
        try mem.Image.init(device, phys, shadow_format, shadow_w, shadow_h, target_usage);
    errdefer shadow_map.deinit(device);

    const frames = Command.max_flightframes;
    const sprites = try mem.FrameUbo.init(device, phys, @sizeOf(shader_layout.Sprites), frames);
    errdefer sprites.deinit(device);
    const lights = try mem.FrameUbo.init(device, phys, @sizeOf(shader_layout.Lights), frames);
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
        .size = @sizeOf(shader_layout.Push),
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
        .gbuf = gbuf,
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

pub fn deinit(self: @This()) void {
    c.vkDestroyDescriptorPool(self.device, self.pool, null);
    c.vkDestroyPipelineLayout(self.device, self.pipeline_layout, null);
    c.vkDestroyDescriptorSetLayout(self.device, self.set_layout, null);
    self.lights.deinit(self.device);
    self.sprites.deinit(self.device);
    self.shadow_map.deinit(self.device);
    self.gbuf.deinit(self.device);
    for (self.atlases.values) |img| img.deinit(self.device);
}

// call with the device idle: a hot reload's new art in place of the old, the rest kept
pub fn reload_atlases(
    self: *@This(),
    queue: c.VkQueue,
    command: Command,
    sources: *const draw.Atlases,
) vk_result.Error!void {
    const atlases = try make_atlases(self.device, self.phys, queue, command, sources);
    for (self.atlases.values) |img| img.deinit(self.device);
    self.atlases = atlases;
    const map = sources.get(.map);
    self.map_size = .{ map.w, map.h };
    self.write_set();
}

// call with the device idle
pub fn resize_gbuf(self: *@This(), extent: c.VkExtent2D) vk_result.Error!void {
    self.gbuf.deinit(self.device);
    self.gbuf = try init_gbuf(self.device, self.phys, extent);
    self.write_set();
}

fn make_atlases(
    device: c.VkDevice,
    phys: c.VkPhysicalDevice,
    queue: c.VkQueue,
    command: Command,
    sources: *const draw.Atlases,
) vk_result.Error!std.EnumArray(draw.Atlas, mem.Image) {
    var atlases: std.EnumArray(draw.Atlas, mem.Image) = undefined;
    var made: usize = 0;
    errdefer for (atlases.values[0..made]) |img| img.deinit(device);
    for (&atlases.values, sources.values, atlas_formats.values) |*img, src, format| {
        img.* = try static_image(device, phys, format, src);
        made += 1;
    }
    try upload(device, phys, queue, command, &atlases.values, &sources.values);
    return atlases;
}

fn static_image(
    device: c.VkDevice,
    phys: c.VkPhysicalDevice,
    format: c.VkFormat,
    src: draw.Image,
) vk_result.Error!mem.Image {
    const usage = c.VK_IMAGE_USAGE_SAMPLED_BIT | c.VK_IMAGE_USAGE_TRANSFER_DST_BIT;
    return mem.Image.init(device, phys, format, src.w, src.h, usage);
}

fn init_gbuf(
    device: c.VkDevice,
    phys: c.VkPhysicalDevice,
    extent: c.VkExtent2D,
) vk_result.Error!mem.Image {
    const usage = c.VK_IMAGE_USAGE_COLOR_ATTACHMENT_BIT | c.VK_IMAGE_USAGE_SAMPLED_BIT;
    return mem.Image.init(device, phys, gbuf_format, extent.width, extent.height, usage);
}

fn write_set(self: @This()) void {
    const read_only = c.VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL;
    var images: [atlas_bindings.values.len + 2]struct { u32, c.VkImageView } = undefined;
    for (images[0..atlas_bindings.values.len], atlas_bindings.values, self.atlases.values) |
        *entry,
        slot,
        img,
    | entry.* = .{ slot, img.view };
    images[atlas_bindings.values.len..].* = .{
        .{ shader_layout.binding_gbuf, self.gbuf.view },
        .{ shader_layout.binding_shadow_map, self.shadow_map.view },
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
        shader_layout.binding_sprites,
        dynamic_ubo,
        null,
        &sprites_info,
    );
    writes[images.len + 1] = write(
        self.set,
        shader_layout.binding_lights,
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
            .bufferOffset = offset,
            .imageSubresource = .{ .aspectMask = c.VK_IMAGE_ASPECT_COLOR_BIT, .layerCount = 1 },
            .imageExtent = .{ .width = source.w, .height = source.h, .depth = 1 },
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
        offset += source.texels.len * 4;
    }
    try command.end_one_shot(cmd, queue);
}
