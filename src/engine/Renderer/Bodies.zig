//! the store's bodies on the gpu: those a frame shows are copied into the sheet's live rows

const std = @import("std");
const c = @import("c_vk_glfw");
const vk_result = @import("engine:Renderer/vk_result.zig");
const mem = @import("engine:Renderer/mem.zig");
const draw = @import("engine:draw.zig");
const layout = @import("engine:shader/layout.zig");
const Live = @import("engine:sheet/Live.zig");
const body_runs = @import("engine:sheet/body_runs.zig");

const Bodies = @This();

const texel_bytes = @sizeOf(u32);
const color_bytes = Live.color_texels * texel_bytes;
const material_bytes = Live.material_texels * texel_bytes;
// a frame's part of the buffer: every spot's colors, then every spot's material
const slot_bytes = Live.spots * (color_bytes + material_bytes);

/// px the sheet and its material are taller than the baked ones
pub const live_px = Live.tile_rows * layout.tile_px;

live: *Live,
buffer: mem.Buffer,
mapped: [*]align(texel_bytes) u8,
// px of the baked sheet over the live rows
baked_h: u32,

/// buffer regions of the bodies new in a frame, into the sheet and into the material
pub const Copies = struct {
    buffer: c.VkBuffer,
    sheet: []const c.VkBufferImageCopy,
    material: []const c.VkBufferImageCopy,
};
/// room for every region of a frame
pub const Regions = struct {
    sheet: [Live.spots]c.VkBufferImageCopy,
    material: [Live.spots]c.VkBufferImageCopy,
};

pub fn init(
    alloc: std.mem.Allocator,
    device: c.VkDevice,
    phys: c.VkPhysicalDevice,
    kept: body_runs.Kept,
    sheet: draw.Image,
    frames: u32,
) vk_result.Error!Bodies {
    const buffer = try mem.Buffer.init(
        device,
        phys,
        @as(u64, slot_bytes) * frames,
        c.VK_BUFFER_USAGE_TRANSFER_SRC_BIT,
        c.VK_MEMORY_PROPERTY_HOST_VISIBLE_BIT | c.VK_MEMORY_PROPERTY_HOST_COHERENT_BIT,
        0,
    );
    errdefer buffer.deinit(device);
    const live = alloc.create(Live) catch return error.ErrorOutOfHostMemory;
    errdefer alloc.destroy(live);
    live.* = .{ .kept = kept };
    return .{
        .live = live,
        .buffer = buffer,
        .mapped = @alignCast(try buffer.map(device)),
        .baked_h = sheet.h,
    };
}

pub fn deinit(bodies: Bodies, alloc: std.mem.Allocator, device: c.VkDevice) void {
    alloc.destroy(bodies.live);
    bodies.buffer.deinit(device);
}

/// other art: every spot is empty again
pub fn reload(bodies: *Bodies, kept: body_runs.Kept, sheet: draw.Image) void {
    bodies.live.* = .{ .kept = kept };
    bodies.baked_h = sheet.h;
}

/// the bodies among `sprites` named by their spots in `drawn`, a copy of them; what the frame must
/// copy before it draws, null: nothing new
pub fn place(
    bodies: *Bodies,
    frame_index: u32,
    sprites: []const layout.Sprite,
    drawn: []layout.Sprite,
    regions: *Regions,
) ?Copies {
    const slot = frame_index * slot_bytes;
    const colors = bodies.mapped[slot..][0 .. Live.spots * color_bytes];
    const material = bodies.mapped[slot + colors.len ..][0 .. Live.spots * material_bytes];
    const first_row = bodies.baked_h / layout.tile_px - layout.second_page_row;
    const copies = bodies.live.place(sprites, drawn, @intCast(first_row), .{
        .colors = @ptrCast(@alignCast(colors)),
        .material = @ptrCast(@alignCast(material)),
    });
    if (copies.len == 0) return null;
    const sheet = regions.sheet[0..copies.len];
    const relief = regions.material[0..copies.len];
    for (copies, sheet, relief, 0..) |copy, *in_sheet, *in_relief, i| {
        const relief_at = slot + colors.len + i * material_bytes;
        in_sheet.* = bodies.region(copy, slot + i * color_bytes, layout.color_px);
        in_relief.* = bodies.region(copy, relief_at, layout.material_px);
    }
    return .{ .buffer = bodies.buffer.buf, .sheet = sheet, .material = relief };
}

fn region(bodies: *const Bodies, copy: Live.Copy, offset: usize, px: u32) c.VkBufferImageCopy {
    const at = Live.corner(copy.spot);
    return .{
        .bufferOffset = offset,
        .imageSubresource = .{ .aspectMask = c.VK_IMAGE_ASPECT_COLOR_BIT, .layerCount = 1 },
        .imageOffset = .{
            .x = @intCast(at[0] * layout.tile_px / px),
            .y = @intCast(bodies.baked_h + at[1] * layout.tile_px),
        },
        .imageExtent = .{
            .width = @as(u32, copy.w) * layout.tile_px / px,
            .height = @as(u32, copy.h) * layout.tile_px,
            .depth = 1,
        },
    };
}
