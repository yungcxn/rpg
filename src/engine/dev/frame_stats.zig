//! numbers about a rendered frame, so tests can check the look without screenshots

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
    fn index(e: Earlier, x: usize, y: usize, w: usize, h: usize) ?usize {
        const sx = @as(isize, @intCast(x)) - e.shift[0];
        const sy = @as(isize, @intCast(y)) - e.shift[1];
        if (sx < 0 or sy < 0 or sx >= w or sy >= h) return null;
        return (@as(usize, @intCast(sy)) * w + @as(usize, @intCast(sx))) * 4;
    }

    fn at(e: Earlier, x: usize, y: usize, w: usize, h: usize) ?*const [4]u8 {
        const i = e.index(x, y, w, h) orelse return null;
        return e.px[i..][0..4];
    }
};

// bgra pixels (vulkan B8G8R8A8), palette as 0xRRGGBB
pub fn compute(
    bgra: []const u8,
    w: usize,
    h: usize,
    palette: *const [16]u32,
    prev: ?Earlier,
    prev2: ?Earlier,
) Stats {
    var on_palette: usize = 0;
    var changed: usize = 0;
    var flickered: usize = 0;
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
        if (prev) |p| {
            if (!std.mem.eql(u8, p.px[i..][0..3], px[0..3])) changed += 1;
            const in_center = x >= cx0 and x < cx1 and y >= cy0 and y < cy1;
            // pixels fixed on screen over all three frames (the hud) are not world flicker
            const fixed = if (prev2) |q| std.mem.eql(u8, p.px[i..][0..3], px[0..3]) and
                std.mem.eql(u8, q.px[i..][0..3], px[0..3]) else false;
            const counted = !in_center and !fixed;
            if (counted) if (prev2) |q| if (p.index(x, y, w, h)) |bi| if (q.at(x, y, w, h)) |a| {
                const b = p.px[bi..][0..4];
                const back = std.mem.eql(u8, a[0..3], px[0..3]);
                // the world spot sat under a pixel fixed on screen (the hud) a frame ago
                const covered = std.mem.eql(u8, bgra[bi..][0..3], b[0..3]) and
                    std.mem.eql(u8, q.px[bi..][0..3], b[0..3]);
                if (back and !covered and !std.mem.eql(u8, b[0..3], px[0..3])) flickered += 1;
            };
        }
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
        .flicker = @floatCast(@as(f64, @floatFromInt(flickered)) * 100 / n),
    };
}

// FIXME: the same weights as shaders/layout.zig luma_of: one luma, the other calls it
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
    const s = compute(&a, w, h, &pal, null, null);
    try t.expectEqual(@as(f32, 100), s.palette);
    try t.expectApproxEqAbs(@as(f32, 4.0 / 100.0), s.luma, 1e-5);
    try t.expectApproxEqAbs(@as(f32, 1), s.center, 1e-5);
    try t.expectEqual(@as(f32, 0), s.edge);
    try t.expectEqual(@as(f32, 0), s.diff);

    var b = a;
    b[0] = 7; // one pixel off the palette and changed
    const d = compute(&b, w, h, &pal, .{ .px = &a }, null);
    try t.expectEqual(@as(f32, 99), d.palette);
    try t.expectEqual(@as(f32, 1), d.diff);
    // a -> b -> a: the pixel flickered; a -> b -> b: it changed once
    try t.expectEqual(@as(f32, 1), compute(&a, w, h, &pal, .{ .px = &b }, .{ .px = &a }).flicker);
    try t.expectEqual(@as(f32, 0), compute(&b, w, h, &pal, .{ .px = &b }, .{ .px = &a }).flicker);
    // a picture scrolling one pixel per frame does not flicker once the scroll is undone
    var stripes: [3][w * h * 4]u8 = undefined;
    for (&stripes, 0..) |*f, k| for (0..h) |y| for (0..w) |x| {
        const v: u8 = if ((x + k) % 2 == 0) 255 else 0;
        @memset(f[(y * w + x) * 4 ..][0..4], v);
    };
    const one_ago: Earlier = .{ .px = &stripes[1], .shift = .{ -1, 0 } };
    const two_ago: Earlier = .{ .px = &stripes[0], .shift = .{ -2, 0 } };
    const scrolled = compute(&stripes[2], w, h, &pal, one_ago, two_ago);
    try t.expectEqual(@as(f32, 0), scrolled.flicker);
    try t.expect(compute(&stripes[2], w, h, &pal, .{ .px = &stripes[1] }, .{ .px = &stripes[0] })
        .flicker > 50);
    // a striped hud fixed on screen while the world scrolls under it does not flicker
    const hud = compute(&stripes[2], w, h, &pal, .{
        .px = &stripes[2],
        .shift = .{ -1, 0 },
    }, .{ .px = &stripes[2], .shift = .{ -2, 0 } });
    try t.expectEqual(@as(f32, 0), hud.flicker);

    // a world scrolling under an opaque hud column: a spot that sat under the column for the
    // middle frame is covered, not world flicker
    var world: [3][w * h * 4]u8 = undefined;
    for (&world, 0..) |*f, k| for (0..h) |y| for (0..w) |x| {
        const v: u8 = if ((x + k) % 3 == 0) 200 else 40;
        @memset(f[(y * w + x) * 4 ..][0..4], v);
        if (x == 5) @memset(f[(y * w + x) * 4 ..][0..4], 99);
    };
    const under = compute(&world[2], w, h, &pal, .{ .px = &world[1], .shift = .{ -1, 0 } }, .{
        .px = &world[0],
        .shift = .{ -2, 0 },
    });
    try t.expectEqual(@as(f32, 0), under.flicker);
}
