const std = @import("std");
const hack = @import("util/hack.zig");
const layout = @import("renderers/vk/spirv/layout.zig");
const frame_stats = @import("frame_stats.zig");

pub const Stats = frame_stats.Stats;

// all implementations
const VKRenderer = @import("renderers/VkRenderer.zig");

// chosen implementation
const BackendT: type = VKRenderer;
const BackendErrorT: type = VKRenderer.Error;

pub const tile_px = layout.tile_px;
pub const max_sprites = layout.max_sprites;
pub const Cell = layout.Cell;
pub const Size = layout.Size;
pub const Sprite = layout.Sprite;
pub const Light = layout.Light;
pub const Ramp = layout.Ramp;
pub const max_lights = layout.max_lights;
// sun shadows: sprites up to this far outside the view (x, y) may still shadow into it
pub const cast_reach = layout.cast_reach;
pub const max_sun_shadow = layout.max_sun_shadow;

// sheet: `w` in u32 texels of 8 pixels (4 bit palette indices each), `h` in pixels.
// map: `w`, `h` in tiles, two `Cell`s per tile (ground, overlay).
pub const Image = struct {
    w: u32,
    h: u32,
    texels: []const u32,
};

// material: like the sheet, 8 bits per pixel (normal index | height << 5), 4 pixels per u32
pub const Config = struct {
    title: [:0]const u8,
    sheet: Image,
    material: Image,
    map: Image,
    window: [2]u32 = .{ 1280, 720 },
    // art pixels shown vertically, the height always fills the window
    view_h: u32 = 180,
    // widest aspect shown, wider windows get side bars
    max_aspect: [2]u32 = .{ 21, 9 },
};

pub const Frame = struct {
    // top left of the view in art pixels
    cam: [2]f32,
    time: u32,
    palette: *const [16]u32,
    // per palette index its darker and lighter neighbour: light moves colors along these
    ramps: *const [16]Ramp,
    // palette indices that glow in glowing cells (bit i = index i)
    glow: u16 = 0,
    clear_color: u4,
    sprites: []const Sprite,
    // sky light everywhere, 1 is unshaded
    ambient: [3]f32 = .{ 1, 1, 1 },
    // sunlight where nothing blocks it, added to the sky light
    sun: [3]f32 = .{ 0, 0, 0 },
    // ground offset of a shadow per art px of height (x, y in art px)
    sun_shadow: [2]f32 = .{ 0, 0 },
    lights: []const Light = &.{},
    // light effects, switchable for comparison and tests
    shadows: bool = true,
    normals: bool = true,
    clouds: bool = true,
    wind: bool = true,
};

pub const Key = enum {
    w,
    a,
    s,
    d,
    up,
    down,
    left,
    right,
    left_control,
    right_control,
    space,
    escape,
    e,
    enter,
};

backend: BackendT,

pub const RenderReturn = error{
    GenericError,
}!enum {
    Success,
    ShouldClose,
};

// funcs is an array or tuple of .{ string, fn }
fn validate_backend(comptime funcs: anytype) void {
    inline for (funcs) |func| {
        if (!hack.has_func(BackendT, func[0], func[1])) {
            @compileError(@typeName(BackendT) ++ " is missing function '" ++
                func[0] ++ "' with signature " ++ @typeName(func[1]));
        }
    }
}

pub fn init(config: Config) !@This() {
    comptime {
        validate_backend(.{
            .{ "init", fn (Config) BackendErrorT!BackendT },
            .{ "render", fn (*BackendT, Frame) RenderReturn },
            .{ "deinit", fn (*BackendT) BackendErrorT!void },
            .{ "poll", fn (*BackendT) bool },
            .{ "view", fn (*const BackendT) [2]f32 },
            .{ "key_down", fn (*const BackendT, Key) bool },
            .{ "seconds", fn (*const BackendT) f64 },
            .{ "request_probe", fn (*BackendT) void },
            .{ "take_probe", fn (*BackendT) ?Stats },
            .{ "gpu_frame_ms", fn (*const BackendT) f32 },
        });
    }

    return @This(){ .backend = try BackendT.init(config) };
}

pub fn deinit(self: *@This()) BackendErrorT!void {
    try self.backend.deinit();
}

// processes window events, true once the window should close
pub fn poll(self: *@This()) bool {
    return self.backend.poll();
}

pub fn render(self: *@This(), frame: Frame) RenderReturn {
    return self.backend.render(frame);
}

// visible area in art pixels
pub fn view(self: *const @This()) [2]f32 {
    return self.backend.view();
}

pub fn key_down(self: *const @This(), key: Key) bool {
    return self.backend.key_down(key);
}

pub fn seconds(self: *const @This()) f64 {
    return self.backend.seconds();
}

// asks for stats of the next rendered frame (pixels copied back from the gpu, for tests)
pub fn request_probe(self: *@This()) void {
    self.backend.request_probe();
}

// the stats once the probed frame is done, null until then
pub fn take_probe(self: *@This()) ?Stats {
    return self.backend.take_probe();
}

// smoothed gpu time of one frame in milliseconds
pub fn gpu_frame_ms(self: *const @This()) f32 {
    return self.backend.gpu_frame_ms();
}

// how the art fits the window: the height fills it, the width follows up to max_aspect
pub const Fit = struct {
    // screen pixels per art pixel
    scale: f32,
    // art pixels visible
    view: [2]f32,
    // screen rect the art is drawn into, x offset centers it between the side bars
    viewport_x: f32,
    viewport_w: f32,
};

pub fn fit(extent: [2]u32, view_h: u32, max_aspect: [2]u32) Fit {
    const w: f32 = @floatFromInt(extent[0]);
    const h: f32 = @floatFromInt(@max(extent[1], 1));
    const aspect = @as(f32, @floatFromInt(max_aspect[0])) / @as(f32, @floatFromInt(max_aspect[1]));
    const vw = @min(w, h * aspect);
    const scale = h / @as(f32, @floatFromInt(view_h));
    return .{
        .scale = scale,
        .view = .{ vw / scale, @floatFromInt(view_h) },
        .viewport_x = (w - vw) / 2,
        .viewport_w = vw,
    };
}

test "fit fills the height and caps the width" {
    const t = std.testing;
    const a = fit(.{ 1920, 1080 }, 180, .{ 21, 9 });
    try t.expectApproxEqAbs(@as(f32, 6), a.scale, 1e-5);
    try t.expectApproxEqAbs(@as(f32, 320), a.view[0], 1e-3);
    try t.expectEqual(@as(f32, 0), a.viewport_x);
    const b = fit(.{ 1366, 768 }, 180, .{ 21, 9 });
    try t.expectApproxEqAbs(@as(f32, 1366.0 / (768.0 / 180.0)), b.view[0], 1e-3);
    const ultra = fit(.{ 5120, 1440 }, 180, .{ 21, 9 });
    try t.expectApproxEqAbs(@as(f32, 420), ultra.view[0], 1e-3);
    try t.expectApproxEqAbs(@as(f32, (5120.0 - 3360.0) / 2), ultra.viewport_x, 1e-3);
}
