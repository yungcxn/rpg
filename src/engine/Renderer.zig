const std = @import("std");
const layout = @import("renderers/vk/spirv/layout.zig");
const frame_stats = @import("frame_stats.zig");

pub const Stats = frame_stats.Stats;

// chosen implementation; the forwarding functions below fail to compile when it lacks one
const Backend = @import("renderers/VkRenderer.zig");
const BackendError = Backend.Error;

pub const tile_px = layout.tile_px;
pub const max_sprites = layout.max_sprites;
pub const Cell = layout.Cell;
pub const Size = layout.Size;
pub const Block = layout.Block;
pub const Sprite = layout.Sprite;
pub const Light = layout.Light;
pub const Ramp = layout.Ramp;
pub const max_lights = layout.max_lights;
// sun shadows: sprites up to this far outside the view (x, y) may still shadow into it
pub const cast_reach = layout.cast_reach;
pub const max_lift = layout.max_lift;
pub const max_sprite_tiles = layout.max_sprite_tiles;
pub const max_sun_shadow = layout.max_sun_shadow;

// sheet: `w` in u32 texels of 8 pixels (4 bit palette indices each), `h` in pixels.
// map: `w`, `h` in tiles, two `Cell`s per tile (ground, overlay).
pub const Image = struct {
    w: u32,
    h: u32,
    texels: []const u32,
};

// material: like the sheet, 16 bits per pixel (normal index | height << 5 | elevation << 7),
// 2 pixels per u32
pub const Config = struct {
    title: [:0]const u8,
    sheet: Image,
    material: Image,
    map: Image,
    window: [2]u32 = .{ 1280, 720 },
    // no window: frames go to a VK_EXT_headless_surface of `window` size (tests on a
    // software driver like lavapipe); no keys, no window events
    headless: bool = false,
    // a test window: shown without taking focus, centered on the leftmost monitor
    quiet_window: bool = false,
    // art pixels shown vertically at most (taller windows get bars)
    view_h: u32 = 180,
    // widest and narrowest aspect shown, other windows get bars
    max_aspect: [2]u32 = .{ 21, 9 },
    min_aspect: [2]u32 = .{ 4, 3 },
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
    // per palette index the color it takes in warm light
    warm: *const [16]u4,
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
    // a big hit's flash: this frame in ink and snow only, split by brightness
    impact: bool = false,
    // weather: fog 0..1 (a haze toward the view's edges), gusts 1..2 times the usual wind
    fog: f32 = 0,
    gust: f32 = 1,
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
    left_shift,
    right_shift,
    f3,
    space,
    escape,
    e,
    enter,
    q,
    i,
    tab,
    f,
    j,
    r,
    k,
    c,
    l,
    g,
    h,
    v,
    n,
    t,
    u,
};

// a gamepad in the standard layout (glfw's built in mapping db), playstation names: cross is
// the bottom face button on any pad
pub const PadButton = enum {
    cross,
    circle,
    square,
    triangle,
    l1,
    r1,
    share,
    options,
    ps,
    l3,
    r3,
    dpad_up,
    dpad_right,
    dpad_down,
    dpad_left,
};
pub const PadAxis = enum { lx, ly, rx, ry, l2, r2 };
// sticks -1..1 (y down), triggers 0 (rest) to 1 (pulled in)
pub const Pad = struct {
    buttons: std.EnumSet(PadButton) = .empty,
    axes: std.EnumArray(PadAxis, f32) = .initFill(0),
};

backend: Backend,

pub const RenderReturn = error{
    GenericError,
}!enum {
    Success,
    ShouldClose,
};

pub fn init(config: Config) !@This() {
    return @This(){ .backend = try Backend.init(config) };
}

pub fn deinit(self: *@This()) BackendError!void {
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

// the first connected gamepad, null when none is (or no window); plugging in and out is seen
// at the next poll
pub fn pad(self: *const @This()) ?Pad {
    return self.backend.pad();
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

pub const Frame_pixels = struct { bgra: []const u8, w: u32, h: u32 };

// the frame the last probe copied back, for screenshots without the window manager
pub fn last_frame(self: *const @This()) Frame_pixels {
    return self.backend.last_frame();
}

// smoothed gpu time of one frame in milliseconds
pub fn gpu_frame_ms(self: *const @This()) f32 {
    return self.backend.gpu_frame_ms();
}

// how the art fits the window: a whole number of screen pixels per art pixel (every art
// pixel the same size, no shimmer), the view at most `view_height_max` high (rounded up to fill the
// window when that keeps at least `min_view_h` rows) and between min_aspect and max_aspect
// wide; what is left becomes bars around it
pub const Fit = struct {
    scale: f32,
    // art pixels visible
    view: [2]f32,
    // screen rect the art is drawn into: x, y, w, h
    viewport: [4]f32,
};

pub const min_view_h = 160;

pub fn fit(extent: [2]u32, view_height_max: u32, min_aspect: [2]u32, max_aspect: [2]u32) Fit {
    const width = extent[0];
    const height = @max(extent[1], 1);
    const min_width = view_height_max * min_aspect[0] / min_aspect[1];
    const max_width = view_height_max * max_aspect[0] / max_aspect[1];

    const scale_to_fill = (height + view_height_max - 1) / view_height_max;
    var scale_int = if (scale_to_fill > 0 and height / scale_to_fill >= min_view_h)
        scale_to_fill
    else
        @max(height / view_height_max, 1);
    if (width / scale_int < min_width) scale_int = @max(width / min_width, 1);

    const view_w = @min(width / scale_int, max_width);
    const view_h = @min(height / scale_int, view_height_max);
    const scale: f32 = @floatFromInt(scale_int);
    return .{
        .scale = scale,
        .view = .{ @floatFromInt(view_w), @floatFromInt(view_h) },
        .viewport = .{
            @floatFromInt((width - view_w * scale_int) / 2),
            @floatFromInt((height - view_h * scale_int) / 2),
            @floatFromInt(view_w * scale_int),
            @floatFromInt(view_h * scale_int),
        },
    };
}

test "fit: whole pixel scale, height first, width between the aspects, bars around" {
    const t = std.testing;
    const wide = [2]u32{ 21, 9 };
    const narrow = [2]u32{ 4, 3 };
    const a = fit(.{ 1920, 1080 }, 180, narrow, wide);
    try t.expectEqual(@as(f32, 6), a.scale);
    try t.expectEqual([2]f32{ 320, 180 }, a.view);
    try t.expectEqual([4]f32{ 0, 0, 1920, 1080 }, a.viewport);
    // 768 high: scale 4, 180 rows, 24 px bars top and bottom
    const b = fit(.{ 1366, 768 }, 180, narrow, wide);
    try t.expectEqual(@as(f32, 4), b.scale);
    try t.expectEqual([2]f32{ 341, 180 }, b.view);
    try t.expectEqual(@as(f32, 24), b.viewport[1]);
    const ultra = fit(.{ 5120, 1440 }, 180, narrow, wide);
    try t.expectEqual([2]f32{ 420, 180 }, ultra.view);
    try t.expectEqual(@as(f32, (5120 - 3360) / 2), ultra.viewport[0]);
    // a tall tiled window keeps 4:3: a smaller scale, bars top and bottom
    // 698 high (a window under a title bar): scale 4 fills it with 174 rows (2 px left over)
    const titled = fit(.{ 1276, 698 }, 180, narrow, wide);
    try t.expectEqual(@as(f32, 4), titled.scale);
    try t.expectEqual([2]f32{ 319, 174 }, titled.view);
    try t.expectEqual(@as(f32, 1), titled.viewport[1]);
    const tall = fit(.{ 1280, 1440 }, 180, narrow, wide);
    try t.expectEqual(@as(f32, 5), tall.scale);
    try t.expectEqual([2]f32{ 256, 180 }, tall.view);
    try t.expectEqual(@as(f32, (1440 - 900) / 2), tall.viewport[1]);
}
