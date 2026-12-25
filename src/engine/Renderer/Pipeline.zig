//! one graphics pipeline built from spirv shader modules, drawing into one attachment

const std = @import("std");
const c = @import("c_vk_glfw");
const vk_result = @import("engine:Renderer/vk_result.zig");
const layout = @import("engine:shader/layout.zig");

pipeline: c.VkPipeline,
device: c.VkDevice,

// a sprite an instance, read as it lies
const sprite_input = c.VkVertexInputBindingDescription{
    .binding = 0,
    .stride = @sizeOf(layout.Sprite),
    .inputRate = c.VK_VERTEX_INPUT_RATE_INSTANCE,
};
const sprite_halves = [_]c.VkVertexInputAttributeDescription{
    .{
        .location = layout.location_place,
        .format = c.VK_FORMAT_R32G32_SFLOAT,
        .offset = @offsetOf(layout.Sprite, "x"),
    },
    .{
        .location = layout.location_words,
        .format = c.VK_FORMAT_R32G32_UINT,
        .offset = @offsetOf(layout.Sprite, "cell"),
    },
};

comptime {
    // each half is two words side by side
    std.debug.assert(@offsetOf(layout.Sprite, "y") == @offsetOf(layout.Sprite, "x") + 4);
    std.debug.assert(@offsetOf(layout.Sprite, "size") == @offsetOf(layout.Sprite, "cell") + 4);
}

/// what the vertex shader reads: a sprite an instance, or nothing (one triangle over all)
const Input = enum { sprites, none };
const Blend = enum { none, premultiplied, max, bits };

// `blend`: plain writes, premultiplied alpha over the attachments, the larger value, or bits set in
// an integer attachment and none cleared
pub fn init(
    device: c.VkDevice,
    format: c.VkFormat,
    pipeline_layout: c.VkPipelineLayout,
    vert_spv: []const u8,
    frag_spv: []const u8,
    input: Input,
    blend: Blend,
) vk_result.Error!@This() {
    const vert_module = try create_shader_mod(device, vert_spv);
    defer c.vkDestroyShaderModule(device, vert_module, null);
    const frag_module = try create_shader_mod(device, frag_spv);
    defer c.vkDestroyShaderModule(device, frag_module, null);

    const shader_stages = [2]c.VkPipelineShaderStageCreateInfo{
        .{
            .sType = c.VK_STRUCTURE_TYPE_PIPELINE_SHADER_STAGE_CREATE_INFO,
            .pNext = null,
            .flags = 0,
            .stage = c.VK_SHADER_STAGE_VERTEX_BIT,
            .module = vert_module,
            .pName = "main", // matches `export fn main()` in vertex-zig-file
            .pSpecializationInfo = null,
        },
        .{
            .sType = c.VK_STRUCTURE_TYPE_PIPELINE_SHADER_STAGE_CREATE_INFO,
            .pNext = null,
            .flags = 0,
            .stage = c.VK_SHADER_STAGE_FRAGMENT_BIT,
            .module = frag_module,
            .pName = "main", // same for fragment-zig-file
            .pSpecializationInfo = null,
        },
    };

    const vertex_ii = c.VkPipelineVertexInputStateCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_PIPELINE_VERTEX_INPUT_STATE_CREATE_INFO,
        .vertexBindingDescriptionCount = @intFromBool(input == .sprites),
        .pVertexBindingDescriptions = &sprite_input,
        .vertexAttributeDescriptionCount = if (input == .sprites) sprite_halves.len else 0,
        .pVertexAttributeDescriptions = &sprite_halves,
    };

    const input_assembly = c.VkPipelineInputAssemblyStateCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_PIPELINE_INPUT_ASSEMBLY_STATE_CREATE_INFO,
        .topology = c.VK_PRIMITIVE_TOPOLOGY_TRIANGLE_LIST,
        .primitiveRestartEnable = c.VK_FALSE,
    };

    // both are dynamic state, set while recording
    const viewport = c.VkViewport{ .width = 1, .height = 1, .maxDepth = 1 };
    const scissor = c.VkRect2D{ .extent = .{ .width = 1, .height = 1 } };

    const dyn_states = [_]c.VkDynamicState{
        c.VK_DYNAMIC_STATE_VIEWPORT,
        c.VK_DYNAMIC_STATE_SCISSOR,
    };
    const dyn_state_ci = c.VkPipelineDynamicStateCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_PIPELINE_DYNAMIC_STATE_CREATE_INFO,
        .dynamicStateCount = @intCast(dyn_states.len),
        .pDynamicStates = &dyn_states,
    };

    const viewport_state = c.VkPipelineViewportStateCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_PIPELINE_VIEWPORT_STATE_CREATE_INFO,
        .viewportCount = 1,
        .pViewports = &viewport,
        .scissorCount = 1,
        .pScissors = &scissor,
    };

    const rasterizer = c.VkPipelineRasterizationStateCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_PIPELINE_RASTERIZATION_STATE_CREATE_INFO,
        .depthClampEnable = c.VK_FALSE,
        .rasterizerDiscardEnable = c.VK_FALSE,
        .polygonMode = c.VK_POLYGON_MODE_FILL,
        .lineWidth = 1.0,
        .cullMode = c.VK_CULL_MODE_NONE,
        .frontFace = c.VK_FRONT_FACE_CLOCKWISE,
        .depthBiasEnable = c.VK_FALSE,
    };

    const multisampling = c.VkPipelineMultisampleStateCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_PIPELINE_MULTISAMPLE_STATE_CREATE_INFO,
        .sampleShadingEnable = c.VK_FALSE,
        .rasterizationSamples = c.VK_SAMPLE_COUNT_1_BIT,
    };

    const color_blend_attachment = c.VkPipelineColorBlendAttachmentState{
        .colorWriteMask = c.VK_COLOR_COMPONENT_R_BIT |
            c.VK_COLOR_COMPONENT_G_BIT |
            c.VK_COLOR_COMPONENT_B_BIT |
            c.VK_COLOR_COMPONENT_A_BIT,
        .blendEnable = @intFromBool(blend == .premultiplied or blend == .max),
        // premultiplied alpha, 0 or 1: clear art pixels keep what is below
        .srcColorBlendFactor = c.VK_BLEND_FACTOR_ONE,
        .dstColorBlendFactor = c.VK_BLEND_FACTOR_ONE_MINUS_SRC_ALPHA,
        .colorBlendOp = if (blend == .max) c.VK_BLEND_OP_MAX else c.VK_BLEND_OP_ADD,
        .srcAlphaBlendFactor = c.VK_BLEND_FACTOR_ONE,
        .dstAlphaBlendFactor = c.VK_BLEND_FACTOR_ONE_MINUS_SRC_ALPHA,
        .alphaBlendOp = if (blend == .max) c.VK_BLEND_OP_MAX else c.VK_BLEND_OP_ADD,
    };

    const color_blending = c.VkPipelineColorBlendStateCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_PIPELINE_COLOR_BLEND_STATE_CREATE_INFO,
        .logicOpEnable = @intFromBool(blend == .bits),
        .logicOp = c.VK_LOGIC_OP_OR,
        .attachmentCount = 1,
        .pAttachments = &color_blend_attachment,
    };

    const pipeline_render_ci = c.VkPipelineRenderingCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_PIPELINE_RENDERING_CREATE_INFO,
        .colorAttachmentCount = 1,
        .pColorAttachmentFormats = &format,
    };

    const pipeline_info = c.VkGraphicsPipelineCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_GRAPHICS_PIPELINE_CREATE_INFO,
        .pNext = &pipeline_render_ci,
        .stageCount = @intCast(shader_stages.len),
        .pStages = &shader_stages,
        .pVertexInputState = &vertex_ii,
        .pInputAssemblyState = &input_assembly,
        .pViewportState = &viewport_state,
        .pRasterizationState = &rasterizer,
        .pMultisampleState = &multisampling,
        .pDepthStencilState = null,
        .pColorBlendState = &color_blending,
        .pDynamicState = &dyn_state_ci,
        .layout = pipeline_layout,
        .renderPass = null,
        .basePipelineHandle = null,
        .basePipelineIndex = -1,
        .subpass = 0,
    };

    var graphics_pipeline: c.VkPipeline = null;
    try vk_result.require_success(
        c.vkCreateGraphicsPipelines(device, null, 1, &pipeline_info, null, &graphics_pipeline),
    );

    return @This(){ .pipeline = graphics_pipeline, .device = device };
}

pub fn deinit(self: @This()) void {
    c.vkDestroyPipeline(self.device, self.pipeline, null);
}

fn create_shader_mod(
    device: c.VkDevice,
    spv: []const u8,
) vk_result.Error!c.VkShaderModule {
    const create_info = c.VkShaderModuleCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_SHADER_MODULE_CREATE_INFO,
        .pNext = null,
        .flags = 0,
        .codeSize = spv.len,
        .pCode = @ptrCast(@alignCast(spv.ptr)),
    };

    var shader_module: c.VkShaderModule = undefined;
    try vk_result.require_success(
        c.vkCreateShaderModule(device, &create_info, null, &shader_module),
    );
    return shader_module;
}
