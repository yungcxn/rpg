//! gpu memory: buffer and image allocation helpers

const std = @import("std");
const c = @import("c_vk_glfw");
const vk_result = @import("engine:Renderer/vk_result.zig");
const layout = @import("engine:shader/layout.zig");

// what every vulkan gpu binds of a ubo at least
const ubo_most = 16384;
comptime {
    std.debug.assert(@sizeOf(layout.Lights) <= ubo_most);
}

// the first type with `need` and `prefer`, else the first with `need`
fn find_type(
    phys: c.VkPhysicalDevice,
    type_bits: u32,
    need: c.VkMemoryPropertyFlags,
    prefer: c.VkMemoryPropertyFlags,
) vk_result.Error!u32 {
    var memory: c.VkPhysicalDeviceMemoryProperties = undefined;
    c.vkGetPhysicalDeviceMemoryProperties(phys, &memory);
    for ([_]c.VkMemoryPropertyFlags{ need | prefer, need }) |props| {
        for (0..memory.memoryTypeCount) |i| {
            const fits = type_bits & (@as(u32, 1) << @intCast(i)) != 0;
            if (fits and memory.memoryTypes[i].propertyFlags & props == props) return @intCast(i);
        }
    }
    return vk_result.Error.ErrorOutOfDeviceMemory;
}

fn alloc_mem(
    device: c.VkDevice,
    phys: c.VkPhysicalDevice,
    req: c.VkMemoryRequirements,
    need: c.VkMemoryPropertyFlags,
    prefer: c.VkMemoryPropertyFlags,
) vk_result.Error!c.VkDeviceMemory {
    const alloc_info = c.VkMemoryAllocateInfo{
        .sType = c.VK_STRUCTURE_TYPE_MEMORY_ALLOCATE_INFO,
        .allocationSize = req.size,
        .memoryTypeIndex = try find_type(phys, req.memoryTypeBits, need, prefer),
    };
    var mem: c.VkDeviceMemory = null;
    try vk_result.require_success(c.vkAllocateMemory(device, &alloc_info, null, &mem));
    return mem;
}

pub const Buffer = struct {
    buf: c.VkBuffer,
    mem: c.VkDeviceMemory,

    pub fn init(
        device: c.VkDevice,
        phys: c.VkPhysicalDevice,
        size: u64,
        usage: c.VkBufferUsageFlags,
        need: c.VkMemoryPropertyFlags,
        prefer: c.VkMemoryPropertyFlags,
    ) vk_result.Error!Buffer {
        const create_info = c.VkBufferCreateInfo{
            .sType = c.VK_STRUCTURE_TYPE_BUFFER_CREATE_INFO,
            .size = size,
            .usage = usage,
            .sharingMode = c.VK_SHARING_MODE_EXCLUSIVE,
        };
        var buf: c.VkBuffer = null;
        try vk_result.require_success(c.vkCreateBuffer(device, &create_info, null, &buf));
        errdefer c.vkDestroyBuffer(device, buf, null);

        var req: c.VkMemoryRequirements = undefined;
        c.vkGetBufferMemoryRequirements(device, buf, &req);
        const mem = try alloc_mem(device, phys, req, need, prefer);
        errdefer c.vkFreeMemory(device, mem, null);
        try vk_result.require_success(c.vkBindBufferMemory(device, buf, mem, 0));
        return .{ .buf = buf, .mem = mem };
    }

    pub fn map(self: Buffer, device: c.VkDevice) vk_result.Error![*]u8 {
        var mapped: ?*anyopaque = null;
        const result = c.vkMapMemory(device, self.mem, 0, c.VK_WHOLE_SIZE, 0, &mapped);
        try vk_result.require_success(result);
        return @ptrCast(mapped.?);
    }

    pub fn deinit(self: Buffer, device: c.VkDevice) void {
        c.vkDestroyBuffer(device, self.buf, null);
        c.vkFreeMemory(device, self.mem, null);
    }
};

pub const Image = struct {
    img: c.VkImage,
    mem: c.VkDeviceMemory,
    view: c.VkImageView,

    pub fn init(
        device: c.VkDevice,
        phys: c.VkPhysicalDevice,
        format: c.VkFormat,
        w: u32,
        h: u32,
        usage: c.VkImageUsageFlags,
    ) vk_result.Error!Image {
        var props: c.VkPhysicalDeviceProperties = undefined;
        c.vkGetPhysicalDeviceProperties(phys, &props);
        const most = props.limits.maxImageDimension2D;
        if (@max(w, h) > most) {
            std.log.err("the gpu holds images up to {d} px a side, the game needs {d}", .{
                most, @max(w, h),
            });
            return error.ErrorFeatureNotPresent;
        }
        const create_info = c.VkImageCreateInfo{
            .sType = c.VK_STRUCTURE_TYPE_IMAGE_CREATE_INFO,
            .imageType = c.VK_IMAGE_TYPE_2D,
            .format = format,
            .extent = .{ .width = w, .height = h, .depth = 1 },
            .mipLevels = 1,
            .arrayLayers = 1,
            .samples = c.VK_SAMPLE_COUNT_1_BIT,
            .tiling = c.VK_IMAGE_TILING_OPTIMAL,
            .usage = usage,
            .sharingMode = c.VK_SHARING_MODE_EXCLUSIVE,
            .initialLayout = c.VK_IMAGE_LAYOUT_UNDEFINED,
        };
        var img: c.VkImage = null;
        try vk_result.require_success(c.vkCreateImage(device, &create_info, null, &img));
        errdefer c.vkDestroyImage(device, img, null);

        var req: c.VkMemoryRequirements = undefined;
        c.vkGetImageMemoryRequirements(device, img, &req);
        const mem = try alloc_mem(device, phys, req, c.VK_MEMORY_PROPERTY_DEVICE_LOCAL_BIT, 0);
        errdefer c.vkFreeMemory(device, mem, null);
        try vk_result.require_success(c.vkBindImageMemory(device, img, mem, 0));

        const view_info = c.VkImageViewCreateInfo{
            .sType = c.VK_STRUCTURE_TYPE_IMAGE_VIEW_CREATE_INFO,
            .image = img,
            .viewType = c.VK_IMAGE_VIEW_TYPE_2D,
            .format = format,
            .subresourceRange = .{
                .aspectMask = c.VK_IMAGE_ASPECT_COLOR_BIT,
                .levelCount = 1,
                .layerCount = 1,
            },
        };
        var view: c.VkImageView = null;
        try vk_result.require_success(c.vkCreateImageView(device, &view_info, null, &view));
        return .{ .img = img, .mem = mem, .view = view };
    }

    pub fn deinit(self: Image, device: c.VkDevice) void {
        c.vkDestroyImageView(device, self.view, null);
        c.vkDestroyImage(device, self.img, null);
        c.vkFreeMemory(device, self.mem, null);
    }
};

/// host visible, one slot per frame in flight: the lights' ubo, bound with a dynamic offset, or the
/// sprites, read an instance each
pub const FrameBuffer = struct {
    buf: Buffer,
    mapped: [*]u8,
    // one frame's data, and the distance between frames: the data rounded up to the
    // device's dynamic offset alignment (a bad offset loses the device)
    size: u32,
    slot_bytes: u32,
    // bytes before the first slot
    lead: u32,

    pub fn init(
        device: c.VkDevice,
        phys: c.VkPhysicalDevice,
        holds: enum { lights, sprites },
        frames: u32,
    ) vk_result.Error!FrameBuffer {
        const size: u32 = switch (holds) {
            .lights => @sizeOf(layout.Lights),
            .sprites => layout.max_sprites * @sizeOf(layout.Sprite),
        };
        var props: c.VkPhysicalDeviceProperties = undefined;
        c.vkGetPhysicalDeviceProperties(phys, &props);
        const alignment: u32 = @intCast(props.limits.minUniformBufferOffsetAlignment);
        const slot_bytes = std.mem.alignForward(u32, size, alignment);
        // the map is an instance before the first sprite, its place is in the buffer too
        const lead: u32 = switch (holds) {
            .lights => 0,
            .sprites => std.mem.alignForward(u32, @sizeOf(layout.Sprite), alignment),
        };
        const buf = try Buffer.init(
            device,
            phys,
            lead + @as(u64, slot_bytes) * frames,
            switch (holds) {
                .lights => c.VK_BUFFER_USAGE_UNIFORM_BUFFER_BIT,
                .sprites => c.VK_BUFFER_USAGE_VERTEX_BUFFER_BIT,
            },
            c.VK_MEMORY_PROPERTY_HOST_VISIBLE_BIT | c.VK_MEMORY_PROPERTY_HOST_COHERENT_BIT,
            // the bar: the passes read the instances from vram, not over pcie
            c.VK_MEMORY_PROPERTY_DEVICE_LOCAL_BIT,
        );
        errdefer buf.deinit(device);
        const mapped = try buf.map(device);
        // a page's first write faults: each is written once, here
        var at: usize = 0;
        while (at < lead + @as(usize, slot_bytes) * frames) : (at += std.heap.page_size_min)
            mapped[at] = 0;
        return .{
            .buf = buf,
            .mapped = mapped,
            .size = size,
            .slot_bytes = slot_bytes,
            .lead = lead,
        };
    }

    // copies as many items as fit into the slot of `frame_index`, returns offset and count
    pub fn write(self: FrameBuffer, frame_index: u32, comptime T: type, items: []const T) [2]u32 {
        const count = @min(items.len, self.size / @sizeOf(T));
        const offset = self.lead + frame_index * self.slot_bytes;
        const bytes = std.mem.sliceAsBytes(items[0..count]);
        @memcpy(self.mapped[offset..][0..bytes.len], bytes);
        return .{ offset, @intCast(count) };
    }

    // the items a write put at `slot`, as they lie there; only ever written: reading them is slow
    pub fn written(self: FrameBuffer, comptime T: type, slot: [2]u32) []T {
        const items: [*]T = @ptrCast(@alignCast(self.mapped + slot[0]));
        return items[0..slot[1]];
    }

    // raw bytes at an offset inside the frame's slot
    pub fn write_at(self: FrameBuffer, frame_index: u32, offset: usize, bytes: []const u8) void {
        std.debug.assert(offset + bytes.len <= self.size);
        const from = self.lead + frame_index * self.slot_bytes + offset;
        @memcpy(self.mapped[from..][0..bytes.len], bytes);
    }

    pub fn deinit(self: FrameBuffer, device: c.VkDevice) void {
        self.buf.deinit(device);
    }
};
