//! gpu memory: buffer and image allocation helpers

const std = @import("std");
const c = @import("c_vk_glfw");
const vk_result = @import("vk_result.zig");

pub fn find_type(
    phys: c.VkPhysicalDevice,
    type_bits: u32,
    props: c.VkMemoryPropertyFlags,
) vk_result.Error!u32 {
    var mp: c.VkPhysicalDeviceMemoryProperties = undefined;
    c.vkGetPhysicalDeviceMemoryProperties(phys, &mp);
    for (0..mp.memoryTypeCount) |i| {
        const fits = type_bits & (@as(u32, 1) << @intCast(i)) != 0;
        if (fits and mp.memoryTypes[i].propertyFlags & props == props) return @intCast(i);
    }
    return vk_result.Error.ErrorOutOfDeviceMemory;
}

fn alloc_mem(
    device: c.VkDevice,
    phys: c.VkPhysicalDevice,
    req: c.VkMemoryRequirements,
    props: c.VkMemoryPropertyFlags,
) vk_result.Error!c.VkDeviceMemory {
    const alloc_info = c.VkMemoryAllocateInfo{
        .sType = c.VK_STRUCTURE_TYPE_MEMORY_ALLOCATE_INFO,
        .allocationSize = req.size,
        .memoryTypeIndex = try find_type(phys, req.memoryTypeBits, props),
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
        props: c.VkMemoryPropertyFlags,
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
        const mem = try alloc_mem(device, phys, req, props);
        errdefer c.vkFreeMemory(device, mem, null);
        try vk_result.require_success(c.vkBindBufferMemory(device, buf, mem, 0));
        return .{ .buf = buf, .mem = mem };
    }

    pub fn map(self: Buffer, device: c.VkDevice) vk_result.Error![*]u8 {
        var p: ?*anyopaque = null;
        try vk_result.require_success(c.vkMapMemory(device, self.mem, 0, c.VK_WHOLE_SIZE, 0, &p));
        return @ptrCast(p.?);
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
        const mem = try alloc_mem(device, phys, req, c.VK_MEMORY_PROPERTY_DEVICE_LOCAL_BIT);
        errdefer c.vkFreeMemory(device, mem, null);
        try vk_result.require_success(c.vkBindImageMemory(device, img, mem, 0));
        const vci = c.VkImageViewCreateInfo{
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
        try vk_result.require_success(c.vkCreateImageView(device, &vci, null, &view));
        return .{ .img = img, .mem = mem, .view = view };
    }

    pub fn deinit(self: Image, device: c.VkDevice) void {
        c.vkDestroyImageView(device, self.view, null);
        c.vkDestroyImage(device, self.img, null);
        c.vkFreeMemory(device, self.mem, null);
    }
};

// host visible ubo with one slot per frame in flight, bound with a dynamic offset
pub const FrameUbo = struct {
    buf: Buffer,
    mapped: [*]u8,
    // one frame's data, and the distance between frames: the data rounded up to the
    // device's dynamic offset alignment (a bad offset loses the device)
    size: u32,
    slot_bytes: u32,

    pub fn init(
        device: c.VkDevice,
        phys: c.VkPhysicalDevice,
        size: u32,
        frames: u32,
    ) vk_result.Error!FrameUbo {
        var props: c.VkPhysicalDeviceProperties = undefined;
        c.vkGetPhysicalDeviceProperties(phys, &props);
        const slot_bytes = aligned_up(size, @intCast(props.limits.minUniformBufferOffsetAlignment));
        const buf = try Buffer.init(
            device,
            phys,
            @as(u64, slot_bytes) * frames,
            c.VK_BUFFER_USAGE_UNIFORM_BUFFER_BIT,
            c.VK_MEMORY_PROPERTY_HOST_VISIBLE_BIT | c.VK_MEMORY_PROPERTY_HOST_COHERENT_BIT,
        );
        errdefer buf.deinit(device);
        const mapped = try buf.map(device);
        return .{ .buf = buf, .mapped = mapped, .size = size, .slot_bytes = slot_bytes };
    }

    // copies as many items as fit into the slot of `frame_idx`, returns offset and count
    pub fn write(self: FrameUbo, frame_idx: u32, comptime T: type, items: []const T) [2]u32 {
        const n = @min(items.len, self.size / @sizeOf(T));
        const off = frame_idx * self.slot_bytes;
        const bytes = std.mem.sliceAsBytes(items[0..n]);
        @memcpy(self.mapped[off..][0..bytes.len], bytes);
        return .{ off, @intCast(n) };
    }

    // raw bytes at an offset inside the frame's slot
    pub fn write_at(self: FrameUbo, frame_idx: u32, offset: usize, bytes: []const u8) void {
        std.debug.assert(offset + bytes.len <= self.size);
        @memcpy(self.mapped[frame_idx * self.slot_bytes + offset ..][0..bytes.len], bytes);
    }

    pub fn deinit(self: FrameUbo, device: c.VkDevice) void {
        self.buf.deinit(device);
    }
};

// FIXME: std.mem.alignForward does this (vulkan's offset alignment is a power of two): use it,
// the fn and its test go
fn aligned_up(n: u32, alignment: u32) u32 {
    const a = @max(alignment, 1);
    return (n + a - 1) / a * a;
}

test "frame slots round up to the offset alignment" {
    try std.testing.expectEqual(@as(u32, 576), aligned_up(528, 64));
    try std.testing.expectEqual(@as(u32, 512), aligned_up(512, 64));
    try std.testing.expectEqual(@as(u32, 528), aligned_up(528, 0));
}
