// numbers about a rendered frame, so tests can check the look without screenshots.
const std = @import("std");

pub const Stats = struct {
    // % of pixels exactly on a palette color (indices 1..15)
    palette: f32,
    // mean perceived brightness 0..1, whole frame, center box, left and right side strips
    luma: f32,
    center: f32,
    edge: f32,
    // % of pixels that changed since the previous frame of the same size, 0 without one
    diff: f32,
};

// bgra pixels (vulkan B8G8R8A8), palette as 0xRRGGBB
pub fn compute(
    bgra: []const u8,
    w: usize,
    h: usize,
    palette: *const [16]u32,
    prev: ?[]const u8,
) Stats {
    var on_palette: usize = 0;
    var changed: usize = 0;
    var luma_sum: f64 = 0;
    var center_sum: f64 = 0;
    var center_n: usize = 0;
    var edge_sum: f64 = 0;
    var edge_n: usize = 0;
    const cx0 = w * 2 / 5;
    const cx1 = w * 3 / 5;
    const cy0 = h * 2 / 5;
    const cy1 = h * 3 / 5;
    const side = w / 10;
    for (0..h) |y| for (0..w) |x| {
        const i = (y * w + x) * 4;
        const px = bgra[i..][0..4];
        const rgb = @as(u32, px[2]) << 16 | @as(u32, px[1]) << 8 | px[0];
        if (std.mem.indexOfScalar(u32, palette[1..], rgb) != null) on_palette += 1;
        if (prev) |p| if (!std.mem.eql(u8, p[i..][0..3], px[0..3])) {
            changed += 1;
        };
        const l = luma(px);
        luma_sum += l;
        if (x >= cx0 and x < cx1 and y >= cy0 and y < cy1) {
            center_sum += l;
            center_n += 1;
        }
        if (x < side or x >= w - side) {
            edge_sum += l;
            edge_n += 1;
        }
    };
    const n: f64 = @floatFromInt(@max(w * h, 1));
    return .{
        .palette = @floatCast(@as(f64, @floatFromInt(on_palette)) * 100 / n),
        .luma = @floatCast(luma_sum / n),
        .center = mean(center_sum, center_n),
        .edge = mean(edge_sum, edge_n),
        .diff = @floatCast(@as(f64, @floatFromInt(changed)) * 100 / n),
    };
}

fn luma(bgra: *const [4]u8) f64 {
    const r: f64 = @floatFromInt(bgra[2]);
    const g: f64 = @floatFromInt(bgra[1]);
    const b: f64 = @floatFromInt(bgra[0]);
    return (0.3 * r + 0.59 * g + 0.11 * b) / 255;
}

fn mean(sum: f64, n: usize) f32 {
    if (n == 0) return 0;
    return @floatCast(sum / @as(f64, @floatFromInt(n)));
}

test "palette share, brightness regions and diff" {
    const t = std.testing;
    var pal: [16]u32 = @splat(0);
    pal[1] = 0xffffff;
    pal[2] = 0x000000;
    const w = 10;
    const h = 10;
    var a: [w * h * 4]u8 = @splat(0);
    // a white center box, everything else black (both on the palette)
    for (4..6) |y| for (4..6) |x| @memset(a[(y * w + x) * 4 ..][0..3], 255);
    const s = compute(&a, w, h, &pal, null);
    try t.expectEqual(@as(f32, 100), s.palette);
    try t.expectApproxEqAbs(@as(f32, 4.0 / 100.0), s.luma, 1e-5);
    try t.expectApproxEqAbs(@as(f32, 1), s.center, 1e-5);
    try t.expectEqual(@as(f32, 0), s.edge);
    try t.expectEqual(@as(f32, 0), s.diff);

    var b = a;
    b[0] = 7; // one pixel off the palette and changed
    const d = compute(&b, w, h, &pal, &a);
    try t.expectEqual(@as(f32, 99), d.palette);
    try t.expectEqual(@as(f32, 1), d.diff);
}
