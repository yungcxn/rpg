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
        if (@hasField(Head, name) or @hasField(Flags, name) or @hasField(Head, count)) continue;
        @compileError("the capture misses Frame." ++ name);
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
        const h = &self.head;
        return .{
            .cam = h.cam,
            .time = h.time,
            .palette = &h.palette,
            .ramps = &h.ramps,
            .glow = h.glow,
            .warm = &self.warm,
            .clear_color = @intCast(h.clear_color),
            .sprites = self.sprites,
            .ambient = h.ambient,
            .sun = h.sun,
            .sun_shadow = h.sun_shadow,
            .lights = self.lights,
            .shadows = h.flags.shadows,
            .normals = h.flags.normals,
            .clouds = h.flags.clouds,
            .wind = h.flags.wind,
            .impact = h.flags.impact,
            .fog = h.fog,
            .gust = h.gust,
        };
    }
};

pub const Assets = [engine_frame.Atlases.len]u64;

pub fn assets(atlases: *const engine_frame.Atlases) Assets {
    var out: Assets = undefined;
    for (&out, &atlases.values) |*o, img| {
        var h = std.hash.Wyhash.init(0);
        h.update(std.mem.asBytes(&[2]u32{ img.w, img.h }));
        h.update(std.mem.sliceAsBytes(img.texels));
        o.* = h.final();
    }
    return out;
}

pub fn encode(gpa: std.mem.Allocator, f: engine_frame.Frame, view: [2]f32, hashes: Assets) ![]u8 {
    var head: Head = .{
        .assets = hashes,
        .view = view,
        .cam = f.cam,
        .time = f.time,
        .palette = f.palette.*,
        .ambient = f.ambient,
        .sun = f.sun,
        .sun_shadow = f.sun_shadow,
        .fog = f.fog,
        .gust = f.gust,
        .sprite_count = @intCast(f.sprites.len),
        .light_count = @intCast(f.lights.len),
        .glow = f.glow,
        .clear_color = f.clear_color,
        .flags = .{
            .shadows = f.shadows,
            .normals = f.normals,
            .clouds = f.clouds,
            .wind = f.wind,
            .impact = f.impact,
        },
        .ramps = f.ramps.*,
        .warm = undefined,
    };
    for (&head.warm, f.warm) |*o, w| o.* = w;
    const sprites = std.mem.sliceAsBytes(f.sprites);
    const lights = std.mem.sliceAsBytes(f.lights);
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
    for (head.warm) |w| if (w > 15) return error.NotACapture;
    if (head.clear_color > 15) return error.NotACapture;
    const sprites = try gpa.alloc(layout.Sprite, head.sprite_count);
    const lights = try gpa.alloc(layout.Light, head.light_count);
    const rest = bytes[@sizeOf(Head)..];
    @memcpy(std.mem.sliceAsBytes(sprites), rest[0..sprite_bytes]);
    @memcpy(std.mem.sliceAsBytes(lights), rest[sprite_bytes..][0..light_bytes]);
    var warm: [16]u4 = undefined;
    for (&warm, head.warm) |*o, w| o.* = @intCast(w);
    return .{ .head = head, .sprites = sprites, .lights = lights, .warm = warm };
}

// names what differs between two captures, briefly: head fields, then per list its count
// and how many items differ, with the first differing item and its fields
pub fn diff(a: *const Capture, b: *const Capture, w: *std.Io.Writer) !void {
    inline for (comptime std.meta.fieldNames(Head)) |name| {
        if (!bit_eql(@field(a.head, name), @field(b.head, name))) try w.print(" {s}", .{name});
    }
    try list_diff("sprites", a.sprites, b.sprites, w);
    try list_diff("lights", a.lights, b.lights, w);
}

fn bit_eql(x: anytype, y: @TypeOf(x)) bool {
    return std.mem.eql(u8, std.mem.asBytes(&x), std.mem.asBytes(&y));
}

fn list_diff(comptime list: []const u8, a: anytype, b: @TypeOf(a), w: *std.Io.Writer) !void {
    var count: usize = 0;
    var first: ?usize = null;
    for (a[0..@min(a.len, b.len)], b[0..@min(a.len, b.len)], 0..) |x, y, i| {
        if (bit_eql(x, y)) continue;
        count += 1;
        if (first == null) first = i;
    }
    if (count == 0 and a.len == b.len) return;
    try w.print(" " ++ list ++ "({d}->{d}, {d} differ", .{ a.len, b.len, count });
    if (first) |i| {
        try w.print(", first #{d}:", .{i});
        const T = @TypeOf(a[0]);
        inline for (comptime std.meta.fieldNames(T)) |name| {
            if (!bit_eql(@field(a[i], name), @field(b[i], name))) try w.print(" {s}", .{name});
        }
    }
    try w.writeAll(")");
}

test "a capture reads back as the frame it was made of, diffs name the changed fields" {
    const t = std.testing;
    var arena_state: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    var palette: [16]u32 = undefined;
    var ramps: [16]layout.Ramp = undefined;
    var warm: [16]u4 = undefined;
    for (&palette, &ramps, &warm, 0..) |*p, *r, *wm, i| {
        p.* = @intCast(i * 0x10101);
        r.* = .{ .down = @intCast(i), .up = @intCast(15 - i) };
        wm.* = @intCast((i + 3) % 16);
    }
    const sprites = [_]layout.Sprite{
        .{ .x = 1.5, .y = 2, .cell = 7, .size = 9 },
        .{ .x = -3, .y = 4, .cell = 8, .size = 10 },
    };
    const lights = [_]layout.Light{.{ .x = 5, .y = 6, .radius = 40, .color = 0xffaa00 }};
    const f: engine_frame.Frame = .{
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
    const bytes = try encode(arena, f, .{ 320, 180 }, .{ 1, 2, 3, 4 });
    try t.expectEqual(@sizeOf(Head) + 2 * 16 + 20, bytes.len);
    const c = try decode(arena, bytes);
    const g = c.frame();
    try t.expectEqualDeep(f.palette.*, g.palette.*);
    try t.expectEqualDeep(f.ramps.*, g.ramps.*);
    try t.expectEqualDeep(f.warm.*, g.warm.*);
    try t.expectEqualSlices(layout.Sprite, f.sprites, g.sprites);
    try t.expectEqualSlices(layout.Light, f.lights, g.lights);
    try t.expectEqual(f.cam, g.cam);
    try t.expect(g.impact and g.shadows and g.fog == 0.5 and g.clear_color == 3);
    try t.expectEqualSlices(u8, bytes, try encode(arena, g, .{ 320, 180 }, .{ 1, 2, 3, 4 }));

    try t.expectError(error.BadLength, decode(arena, bytes[0 .. bytes.len - 1]));
    try t.expectError(error.NotACapture, decode(arena, bytes[0..8]));
    var other = try arena.dupe(u8, bytes);
    other[4] = 9;
    try t.expectError(error.OtherVersion, decode(arena, other));

    var moved = sprites;
    moved[1].y += 1;
    var f2 = f;
    f2.sprites = &moved;
    f2.time = 78;
    const c2 = try decode(arena, try encode(arena, f2, .{ 320, 180 }, .{ 1, 2, 3, 4 }));
    var buf: [256]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    try diff(&c, &c2, &w);
    try t.expectEqualStrings(" time sprites(2->2, 1 differ, first #1: y)", w.buffered());
}

test "each atlas has its own hash: another menu image is another capture" {
    const a: [1]u32 = .{1};
    const b: [1]u32 = .{2};
    const img = engine_frame.Image{ .w = 1, .h = 1, .texels = &a };
    var atlases: engine_frame.Atlases = .initFill(img);
    const same = assets(&atlases);
    atlases.set(.menu, .{ .w = 1, .h = 1, .texels = &b });
    const changed = assets(&atlases);
    const map = @backingInt(engine_frame.Atlas.map);
    const menu = @backingInt(engine_frame.Atlas.menu);
    try std.testing.expectEqual(same[map], changed[map]);
    try std.testing.expect(same[menu] != changed[menu]);
}
