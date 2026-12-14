//! one rendered frame as a pointer free little endian file, replayable by the renderer alone

const std = @import("std");
const builtin = @import("builtin");
const engine_frame = @import("../frame.zig");
const layout = @import("../Renderer/shaders/layout.zig");

pub const version: u32 = 4;
const magic = "rpgf".*;

comptime {
    // the file is the memory layout: sprites, lights and the head are written as they lie
    if (builtin.cpu.arch.endian() != .little) @compileError("capture files are little endian");
}

pub const Head = extern struct {
    magic: [4]u8 = magic,
    version: u32 = version,
    // wyhash of each atlas (engine_frame.Atlas)
    assets: Assets,
    view: [2]f32,
    cam: [2]f32,
    time: u32,
    palette: [16]u32,
    ambient: [3]f32,
    sun: [3]f32,
    sun_shadow: [2]f32,
    fog: f32,
    gust: f32,
    sprite_count: u32,
    light_count: u32,
    glow: u16,
    clear_color: u8,
    flags: Flags,
    ramps: [16]layout.Ramp,
    warm: [16]u8,
};

pub const Flags = packed struct(u8) {
    shadows: bool,
    normals: bool,
    clouds: bool,
    wind: bool,
    impact: bool,
    _: u3 = 0,
};

comptime {
    // every Frame field is captured: a Head or Flags field of its name, a slice by its count
    for (@typeInfo(engine_frame.Frame).@"struct".field_names) |name| {
        const count = name[0 .. name.len - 1] ++ "_count";
        const captured = @hasField(Head, name) or @hasField(Flags, name) or
            @hasField(Head, count);
        if (!captured) @compileError("the capture misses Frame." ++ name);
    }
}

comptime {
    // no padding: every byte of a file is defined
    var sum: usize = 0;
    for (@typeInfo(Head).@"struct".field_types) |T| sum += @sizeOf(T);
    if (sum != @sizeOf(Head)) @compileError("capture Head has padding");
}

pub const Capture = struct {
    head: Head,
    sprites: []const layout.Sprite,
    lights: []const layout.Light,
    warm: [16]u4,

    // the frame to render; points into `self`
    pub fn frame(self: *const Capture) engine_frame.Frame {
        const head = &self.head;
        return .{
            .cam = head.cam,
            .time = head.time,
            .palette = &head.palette,
            .ramps = &head.ramps,
            .glow = head.glow,
            .warm = &self.warm,
            .clear_color = @intCast(head.clear_color),
            .sprites = self.sprites,
            .ambient = head.ambient,
            .sun = head.sun,
            .sun_shadow = head.sun_shadow,
            .lights = self.lights,
            .shadows = head.flags.shadows,
            .normals = head.flags.normals,
            .clouds = head.flags.clouds,
            .wind = head.flags.wind,
            .impact = head.flags.impact,
            .fog = head.fog,
            .gust = head.gust,
        };
    }
};

pub const Assets = [engine_frame.Atlases.len]u64;

pub fn assets(atlases: *const engine_frame.Atlases) Assets {
    var out: Assets = undefined;
    for (&out, &atlases.values) |*hash, image| {
        var hasher = std.hash.Wyhash.init(0);
        hasher.update(std.mem.asBytes(&[2]u32{ image.w, image.h }));
        hasher.update(std.mem.sliceAsBytes(image.texels));
        hash.* = hasher.final();
    }
    return out;
}

pub fn encode(
    gpa: std.mem.Allocator,
    frame: engine_frame.Frame,
    view: [2]f32,
    hashes: Assets,
) ![]u8 {
    var head: Head = .{
        .assets = hashes,
        .view = view,
        .cam = frame.cam,
        .time = frame.time,
        .palette = frame.palette.*,
        .ambient = frame.ambient,
        .sun = frame.sun,
        .sun_shadow = frame.sun_shadow,
        .fog = frame.fog,
        .gust = frame.gust,
        .sprite_count = @intCast(frame.sprites.len),
        .light_count = @intCast(frame.lights.len),
        .glow = frame.glow,
        .clear_color = frame.clear_color,
        .flags = .{
            .shadows = frame.shadows,
            .normals = frame.normals,
            .clouds = frame.clouds,
            .wind = frame.wind,
            .impact = frame.impact,
        },
        .ramps = frame.ramps.*,
        .warm = undefined,
    };
    for (&head.warm, frame.warm) |*out, warm| out.* = warm;

    const sprites = std.mem.sliceAsBytes(frame.sprites);
    const lights = std.mem.sliceAsBytes(frame.lights);
    return std.mem.concat(gpa, u8, &.{ std.mem.asBytes(&head), sprites, lights });
}

pub const ReadError = error{ NotACapture, OtherVersion, BadCounts, BadLength };

// `bytes` must outlive the capture (sprites and lights are copied out, aligned)
pub fn decode(gpa: std.mem.Allocator, bytes: []const u8) !Capture {
    if (bytes.len < @sizeOf(Head)) return error.NotACapture;
    var head: Head = undefined;
    @memcpy(std.mem.asBytes(&head), bytes[0..@sizeOf(Head)]);
    if (!std.mem.eql(u8, &head.magic, &magic)) return error.NotACapture;
    if (head.version != version) return error.OtherVersion;
    if (head.sprite_count > layout.max_sprites or head.light_count > layout.max_lights)
        return error.BadCounts;

    const sprite_bytes = head.sprite_count * @sizeOf(layout.Sprite);
    const light_bytes = head.light_count * @sizeOf(layout.Light);
    if (bytes.len != @sizeOf(Head) + sprite_bytes + light_bytes) return error.BadLength;
    for (head.warm) |warm| if (warm > 15) return error.NotACapture;
    if (head.clear_color > 15) return error.NotACapture;

    const sprites = try gpa.alloc(layout.Sprite, head.sprite_count);
    const lights = try gpa.alloc(layout.Light, head.light_count);
    const rest = bytes[@sizeOf(Head)..];
    @memcpy(std.mem.sliceAsBytes(sprites), rest[0..sprite_bytes]);
    @memcpy(std.mem.sliceAsBytes(lights), rest[sprite_bytes..][0..light_bytes]);
    var warm: [16]u4 = undefined;
    for (&warm, head.warm) |*out, stored| out.* = @intCast(stored);
    return .{ .head = head, .sprites = sprites, .lights = lights, .warm = warm };
}

// names what differs between two captures, briefly: head fields, then per list its count
// and how many items differ, with the first differing item and its fields
pub fn diff(a: *const Capture, b: *const Capture, writer: *std.Io.Writer) !void {
    inline for (comptime std.meta.fieldNames(Head)) |name| {
        if (!bit_eql(@field(a.head, name), @field(b.head, name))) {
            try writer.print(" {s}", .{name});
        }
    }
    try list_diff("sprites", a.sprites, b.sprites, writer);
    try list_diff("lights", a.lights, b.lights, writer);
}

fn bit_eql(x: anytype, y: @TypeOf(x)) bool {
    return std.mem.eql(u8, std.mem.asBytes(&x), std.mem.asBytes(&y));
}

fn list_diff(comptime list: []const u8, a: anytype, b: @TypeOf(a), writer: *std.Io.Writer) !void {
    const shared = @min(a.len, b.len);
    var count: usize = 0;
    var first: ?usize = null;
    for (a[0..shared], b[0..shared], 0..) |x, y, i| {
        if (bit_eql(x, y)) continue;
        count += 1;
        if (first == null) first = i;
    }
    if (count == 0 and a.len == b.len) return;

    try writer.print(" " ++ list ++ "({d}->{d}, {d} differ", .{ a.len, b.len, count });
    if (first) |i| {
        try writer.print(", first #{d}:", .{i});
        const T = @TypeOf(a[0]);
        inline for (comptime std.meta.fieldNames(T)) |name| {
            if (!bit_eql(@field(a[i], name), @field(b[i], name))) {
                try writer.print(" {s}", .{name});
            }
        }
    }
    try writer.writeAll(")");
}

test "a capture reads back as the frame it was made of, diffs name the changed fields" {
    const t = std.testing;
    var arena_state: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    var palette: [16]u32 = undefined;
    var ramps: [16]layout.Ramp = undefined;
    var warm: [16]u4 = undefined;
    for (&palette, &ramps, &warm, 0..) |*color, *ramp, *warm_index, i| {
        color.* = @intCast(i * 0x10101);
        ramp.* = .{ .down = @intCast(i), .up = @intCast(15 - i) };
        warm_index.* = @intCast((i + 3) % 16);
    }
    const sprites = [_]layout.Sprite{
        .{ .x = 1.5, .y = 2, .cell = 7, .size = 9 },
        .{ .x = -3, .y = 4, .cell = 8, .size = 10 },
    };
    const lights = [_]layout.Light{.{ .x = 5, .y = 6, .radius = 40, .color = 0xffaa00 }};
    const made: engine_frame.Frame = .{
        .cam = .{ 10, 20 },
        .time = 77,
        .palette = &palette,
        .ramps = &ramps,
        .glow = 0x8001,
        .warm = &warm,
        .clear_color = 3,
        .sprites = &sprites,
        .lights = &lights,
        .fog = 0.5,
        .impact = true,
    };
    const bytes = try encode(arena, made, .{ 320, 180 }, .{ 1, 2, 3, 4 });
    try t.expectEqual(@sizeOf(Head) + 2 * 16 + 20, bytes.len);
    const decoded = try decode(arena, bytes);
    const back = decoded.frame();
    try t.expectEqualDeep(made.palette.*, back.palette.*);
    try t.expectEqualDeep(made.ramps.*, back.ramps.*);
    try t.expectEqualDeep(made.warm.*, back.warm.*);
    try t.expectEqualSlices(layout.Sprite, made.sprites, back.sprites);
    try t.expectEqualSlices(layout.Light, made.lights, back.lights);
    try t.expectEqual(made.cam, back.cam);
    try t.expect(back.impact and back.shadows and back.fog == 0.5 and back.clear_color == 3);
    try t.expectEqualSlices(u8, bytes, try encode(arena, back, .{ 320, 180 }, .{ 1, 2, 3, 4 }));

    try t.expectError(error.BadLength, decode(arena, bytes[0 .. bytes.len - 1]));
    try t.expectError(error.NotACapture, decode(arena, bytes[0..8]));
    var other = try arena.dupe(u8, bytes);
    other[4] = 9;
    try t.expectError(error.OtherVersion, decode(arena, other));

    var moved = sprites;
    moved[1].y += 1;
    var later = made;
    later.sprites = &moved;
    later.time = 78;
    const later_bytes = try encode(arena, later, .{ 320, 180 }, .{ 1, 2, 3, 4 });
    const decoded_later = try decode(arena, later_bytes);
    var buf: [256]u8 = undefined;
    var writer: std.Io.Writer = .fixed(&buf);
    try diff(&decoded, &decoded_later, &writer);
    try t.expectEqualStrings(" time sprites(2->2, 1 differ, first #1: y)", writer.buffered());
}

test "each atlas has its own hash: another menu image is another capture" {
    const a: [1]u32 = .{1};
    const b: [1]u32 = .{2};
    const image = engine_frame.Image{ .w = 1, .h = 1, .texels = &a };
    var atlases: engine_frame.Atlases = .initFill(image);
    const same = assets(&atlases);
    atlases.set(.menu, .{ .w = 1, .h = 1, .texels = &b });
    const changed = assets(&atlases);
    const map = @backingInt(engine_frame.Atlas.map);
    const menu = @backingInt(engine_frame.Atlas.menu);
    try std.testing.expectEqual(same[map], changed[map]);
    try std.testing.expect(same[menu] != changed[menu]);
}
