//! numbers about a rendered frame, so tests can check the look without screenshots

const std = @import("std");
const shaders_layout = @import("engine:shaders/layout.zig");

pub const Stats = struct {
    // % of pixels exactly on a palette color (indices 1..15)
    palette: f32,
    // mean perceived brightness 0..1, whole frame, center box, left and right side strips
    luma: f32,
    center: f32,
    edge: f32,
    // % of pixels that changed since the previous frame of the same size, 0 without one
    diff: f32,
    // % of pixels that changed and changed back over the last three probed frames (a b a),
    // compared at the same world spot (camera moves undone): jitter, crawl, toggling sway
    // and shadows; outside the center box, where the followed player stays; 0 without two
    // earlier frames
    flicker: f32,
};

// an earlier frame and how far the world moved on screen since (screen px)
pub const Earlier = struct {
    px: []const u8,
    shift: [2]i32 = .{ 0, 0 },

    // the byte index of the pixel showing the same world spot as screen pixel x, y now
    fn index(self: Earlier, x: usize, y: usize, w: usize, h: usize) ?usize {
        const then_x = @as(isize, @intCast(x)) - self.shift[0];
        const then_y = @as(isize, @intCast(y)) - self.shift[1];
        if (then_x < 0 or then_y < 0 or then_x >= w or then_y >= h) return null;
        return (@as(usize, @intCast(then_y)) * w + @as(usize, @intCast(then_x))) * 4;
    }
};

// bgra pixels (vulkan B8G8R8A8), palette as 0xRRGGBB
pub fn compute(
    bgra: []const u8,
    w: usize,
    h: usize,
    palette: *const [16]u32,
    earlier: ?Earlier,
    earliest: ?Earlier,
) Stats {
    var on_palette: usize = 0;
    var changed: usize = 0;
    var flickered: usize = 0;
    var luma_sum: f64 = 0;
    var center_sum: f64 = 0;
    var center_count: usize = 0;
    var edge_sum: f64 = 0;
    var edge_count: usize = 0;
    const center_x0 = w * 2 / 5;
    const center_x1 = w * 3 / 5;
    const center_y0 = h * 2 / 5;
    const center_y1 = h * 3 / 5;
    const side = w / 10;
    for (0..h) |y| for (0..w) |x| {
        const i = (y * w + x) * 4;
        const px = bgra[i..][0..4];
        const rgb = @as(u32, px[2]) << 16 | @as(u32, px[1]) << 8 | px[0];
        if (std.mem.indexOfScalar(u32, palette[1..], rgb) != null) on_palette += 1;

        const in_center = x >= center_x0 and x < center_x1 and y >= center_y0 and y < center_y1;
        if (earlier) |one_ago| {
            if (!same_rgb(one_ago.px[i..], px)) changed += 1;
            if (earliest) |two_ago| {
                const flicker = !in_center and flickers(bgra, x, y, w, h, one_ago, two_ago);
                if (flicker) flickered += 1;
            }
        }

        const brightness = luma(px);
        luma_sum += brightness;
        if (in_center) {
            center_sum += brightness;
            center_count += 1;
        }
        if (x < side or x >= w - side) {
            edge_sum += brightness;
            edge_count += 1;
        }
    };

    const pixel_count: f64 = @floatFromInt(@max(w * h, 1));
    return .{
        .palette = @floatCast(@as(f64, @floatFromInt(on_palette)) * 100 / pixel_count),
        .luma = @floatCast(luma_sum / pixel_count),
        .center = mean(center_sum, center_count),
        .edge = mean(edge_sum, edge_count),
        .diff = @floatCast(@as(f64, @floatFromInt(changed)) * 100 / pixel_count),
        .flicker = @floatCast(@as(f64, @floatFromInt(flickered)) * 100 / pixel_count),
    };
}

// pixel x, y went a b a over the three frames at its world spot; neither fixed on screen over
// all three (the hud) nor at a spot that sat under such a pixel a frame ago
fn flickers(
    bgra: []const u8,
    x: usize,
    y: usize,
    w: usize,
    h: usize,
    one_ago: Earlier,
    two_ago: Earlier,
) bool {
    const i = (y * w + x) * 4;
    const now = bgra[i..];
    const fixed = same_rgb(one_ago.px[i..], now) and same_rgb(two_ago.px[i..], now);
    if (fixed) return false;

    const one_ago_at = one_ago.index(x, y, w, h) orelse return false;
    const two_ago_at = two_ago.index(x, y, w, h) orelse return false;
    const between = one_ago.px[one_ago_at..];
    const back = same_rgb(two_ago.px[two_ago_at..], now);
    const covered = same_rgb(bgra[one_ago_at..], between) and
        same_rgb(two_ago.px[one_ago_at..], between);
    return back and !covered and !same_rgb(between, now);
}

fn same_rgb(a: []const u8, b: []const u8) bool {
    return std.mem.eql(u8, a[0..3], b[0..3]);
}

fn luma(bgra: *const [4]u8) f64 {
    const rgb = @as(u32, bgra[2]) << 16 | @as(u32, bgra[1]) << 8 | bgra[0];
    return shaders_layout.luma_of(rgb);
}

fn mean(sum: f64, count: usize) f32 {
    if (count == 0) return 0;
    return @floatCast(sum / @as(f64, @floatFromInt(count)));
}

test "palette share, brightness regions and diff" {
    const t = std.testing;
    var palette: [16]u32 = @splat(0);
    palette[1] = 0xffffff;
    palette[2] = 0x000000;
    const w = 10;
    const h = 10;
    var a: [w * h * 4]u8 = @splat(0);
    // a white center box, everything else black (both on the palette)
    for (4..6) |y| for (4..6) |x| @memset(a[(y * w + x) * 4 ..][0..3], 255);
    const stats = compute(&a, w, h, &palette, null, null);
    try t.expectEqual(@as(f32, 100), stats.palette);
    try t.expectApproxEqAbs(@as(f32, 4.0 / 100.0), stats.luma, 1e-5);
    try t.expectApproxEqAbs(@as(f32, 1), stats.center, 1e-5);
    try t.expectEqual(@as(f32, 0), stats.edge);
    try t.expectEqual(@as(f32, 0), stats.diff);

    var b = a;
    b[0] = 7; // one pixel off the palette and changed
    const off = compute(&b, w, h, &palette, .{ .px = &a }, null);
    try t.expectEqual(@as(f32, 99), off.palette);
    try t.expectEqual(@as(f32, 1), off.diff);
    // a -> b -> a: the pixel flickered; a -> b -> b: it changed once
    const back = compute(&a, w, h, &palette, .{ .px = &b }, .{ .px = &a });
    try t.expectEqual(@as(f32, 1), back.flicker);
    const stayed = compute(&b, w, h, &palette, .{ .px = &b }, .{ .px = &a });
    try t.expectEqual(@as(f32, 0), stayed.flicker);
    // a picture scrolling one pixel per frame does not flicker once the scroll is undone
    var stripes: [3][w * h * 4]u8 = undefined;
    for (&stripes, 0..) |*picture, k| for (0..h) |y| for (0..w) |x| {
        const shade: u8 = if ((x + k) % 2 == 0) 255 else 0;
        @memset(picture[(y * w + x) * 4 ..][0..4], shade);
    };
    const one_ago: Earlier = .{ .px = &stripes[1], .shift = .{ -1, 0 } };
    const two_ago: Earlier = .{ .px = &stripes[0], .shift = .{ -2, 0 } };
    const scrolled = compute(&stripes[2], w, h, &palette, one_ago, two_ago);
    try t.expectEqual(@as(f32, 0), scrolled.flicker);
    const unshifted = compute(&stripes[2], w, h, &palette, .{ .px = &stripes[1] }, .{
        .px = &stripes[0],
    });
    try t.expect(unshifted.flicker > 50);
    // a striped hud fixed on screen while the world scrolls under it does not flicker
    const hud = compute(&stripes[2], w, h, &palette, .{
        .px = &stripes[2],
        .shift = .{ -1, 0 },
    }, .{ .px = &stripes[2], .shift = .{ -2, 0 } });
    try t.expectEqual(@as(f32, 0), hud.flicker);

    // a world scrolling under an opaque hud column: a spot that sat under the column for the
    // middle frame is covered, not world flicker
    var world: [3][w * h * 4]u8 = undefined;
    for (&world, 0..) |*picture, k| for (0..h) |y| for (0..w) |x| {
        const shade: u8 = if ((x + k) % 3 == 0) 200 else 40;
        @memset(picture[(y * w + x) * 4 ..][0..4], shade);
        if (x == 5) @memset(picture[(y * w + x) * 4 ..][0..4], 99);
    };
    const under = compute(&world[2], w, h, &palette, .{ .px = &world[1], .shift = .{ -1, 0 } }, .{
        .px = &world[0],
        .shift = .{ -2, 0 },
    });
    try t.expectEqual(@as(f32, 0), under.flicker);
}
