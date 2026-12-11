//! one graphics pipeline built from spirv shader modules

const std = @import("std");
const c = @import("c_vk_glfw");
const vk_result = @import("result.zig");
const require_success = vk_result.require_success;
const Error = vk_result.Error;
const L = @import("shaders/layout.zig");
const Command = @import("Command.zig");

// FIXME: each of the three pipelines makes its own pipeline layout from the same set layout and
// push range, so Command.Pass carries a layout per pass: one shared layout made once; and the
// formats slice and max_attachments serve a multi attachment case no pass has: one format
pub const max_attachments = 1;

pipeline_layout: c.VkPipelineLayout,
pipeline: c.VkPipeline,
device: c.VkDevice,

pub const Blend = enum { none, premultiplied, max };

// `blend`: plain writes, premultiplied alpha over the attachments, or the larger value
pub fn init(
    device: c.VkDevice,
    formats: []const c.VkFormat,
    set_layout: c.VkDescriptorSetLayout,
    vert_spv: []const u8,
    frag_spv: []const u8,
    blend: Blend,
) Error!@This() {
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
        .blendEnable = if (blend == .none) c.VK_FALSE else c.VK_TRUE,
        // premultiplied alpha, 0 or 1: clear art pixels keep what is below
        .srcColorBlendFactor = c.VK_BLEND_FACTOR_ONE,
        .dstColorBlendFactor = c.VK_BLEND_FACTOR_ONE_MINUS_SRC_ALPHA,
        .colorBlendOp = if (blend == .max) c.VK_BLEND_OP_MAX else c.VK_BLEND_OP_ADD,
        .srcAlphaBlendFactor = c.VK_BLEND_FACTOR_ONE,
        .dstAlphaBlendFactor = c.VK_BLEND_FACTOR_ONE_MINUS_SRC_ALPHA,
        .alphaBlendOp = if (blend == .max) c.VK_BLEND_OP_MAX else c.VK_BLEND_OP_ADD,
    };

    const blend_attachments: [max_attachments]c.VkPipelineColorBlendAttachmentState =
        @splat(color_blend_attachment);
    const color_blending = c.VkPipelineColorBlendStateCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_PIPELINE_COLOR_BLEND_STATE_CREATE_INFO,
        .logicOpEnable = c.VK_FALSE,
        .logicOp = c.VK_LOGIC_OP_COPY,
        .attachmentCount = @intCast(formats.len),
        .pAttachments = &blend_attachments,
    };

    const push_range = c.VkPushConstantRange{
        .stageFlags = c.VK_SHADER_STAGE_VERTEX_BIT | c.VK_SHADER_STAGE_FRAGMENT_BIT,
        .offset = 0,
        .size = @sizeOf(L.Push),
    };
    const pipeline_layout_ci = c.VkPipelineLayoutCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_PIPELINE_LAYOUT_CREATE_INFO,
        .setLayoutCount = 1,
        .pSetLayouts = &set_layout,
        .pushConstantRangeCount = 1,
        .pPushConstantRanges = &push_range,
    };
    var pipeline_layout: c.VkPipelineLayout = null;
    try require_success(
        c.vkCreatePipelineLayout(device, &pipeline_layout_ci, null, &pipeline_layout),
    );
    errdefer c.vkDestroyPipelineLayout(device, pipeline_layout, null);

    const pipeline_render_ci = c.VkPipelineRenderingCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_PIPELINE_RENDERING_CREATE_INFO,
        .colorAttachmentCount = @intCast(formats.len),
        .pColorAttachmentFormats = formats.ptr,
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
    try require_success(
        c.vkCreateGraphicsPipelines(device, null, 1, &pipeline_info, null, &graphics_pipeline),
    );

    return @This(){
        .pipeline_layout = pipeline_layout,
        .pipeline = graphics_pipeline,
        .device = device,
    };
}

pub fn pass(self: @This()) Command.Pass {
    return .{ .pipeline = self.pipeline, .layout = self.pipeline_layout };
}

pub fn deinit(self: @This()) void {
    c.vkDestroyPipeline(self.device, self.pipeline, null);
    c.vkDestroyPipelineLayout(self.device, self.pipeline_layout, null);
}

fn create_shader_mod(
    device: c.VkDevice,
    spv: []const u8,
) Error!c.VkShaderModule {
    const create_info = c.VkShaderModuleCreateInfo{
        .sType = c.VK_STRUCTURE_TYPE_SHADER_MODULE_CREATE_INFO,
        .pNext = null,
        .flags = 0,
        .codeSize = spv.len,
        .pCode = @ptrCast(@alignCast(spv.ptr)),
    };

    var shader_module: c.VkShaderModule = undefined;
    try require_success(
        c.vkCreateShaderModule(device, &create_info, null, &shader_module),
    );
    return shader_module;
}
