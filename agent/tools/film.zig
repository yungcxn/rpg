// px film and grade: look at animation strips and score them before anyone else does.
// an area holds strips: each row of cells is one strip, frames left to right
const std = @import("std");
const png = @import("png");
const palette = @import("palette");
const grade = @import("grade.zig");

pub const Grid = struct { w: usize, h: usize, px: []const u8 };

const bg = [4]u8{ 90, 90, 90, 255 };
const gap_px = 2;

fn rgba(i: u8) [4]u8 {
    const c = palette.rgb[i];
    return .{ @truncate(c >> 16), @truncate(c >> 8), @truncate(c), 255 };
}

fn cell(gpa: std.mem.Allocator, g: Grid, cx: usize, cy: usize, cw: usize, ch: usize) ![]u8 {
    const px = try gpa.alloc(u8, cw * ch);
    for (0..ch) |y| for (0..cw) |x| {
        const v = g.px[(cy * ch + y) * g.w + cx * cw + x];
        px[y * cw + x] = if (v >= palette.rgb.len) 0 else v;
    };
    return px;
}

const Canvas = struct {
    img: png.Rgba,

    fn put(c: Canvas, x: usize, y: usize, v: [4]u8) void {
        if (x < c.img.w and y < c.img.h) c.img.at(x, y).* = v;
    }

    // a cell at scale; ghost: pixels of `under` show faintly where the cell is clear
    fn blit(
        c: Canvas,
        px: []const u8,
        under: ?[]const u8,
        ground: ?[]const u8,
        cw: usize,
        ch: usize,
        x0: usize,
        y0: usize,
        s: usize,
    ) void {
        for (0..ch * s) |y| for (0..cw * s) |x| {
            const i = y / s * cw + x / s;
            var v = bg;
            if (ground) |gr| v = rgba(gr[(y / s % 16) * 16 + x / s % 16]);
            if (under) |u| if (u[i] != 0) {
                const g = rgba(u[i]);
                for (0..3) |k| v[k] = @intCast((@as(u16, g[k]) + @as(u16, v[k]) * 3) / 4);
            };
            if (px[i] != 0) v = rgba(px[i]);
            c.put(x0 + x, y0 + y, v);
        };
    }
};

// rows per strip: frames big, onion skin (the previous frame faint underneath), then the
// strip at 2x and 1x on the ground tile, frames side by side as they play in place
pub fn film(
    gpa: std.mem.Allocator,
    g: Grid,
    cw: usize,
    ch: usize,
    ground: []const u8,
    s: usize,
) !png.Rgba {
    const nx = g.w / cw;
    const ny = g.h / ch;
    const band_w = nx * (cw * s + gap_px);
    const strip_h = 2 * (ch * s + gap_px) + ch * 2 + gap_px + ch + 3 * gap_px;
    const img: png.Rgba = .{
        .w = @intCast(band_w),
        .h = @intCast(ny * strip_h),
        .px = try gpa.alloc(u8, band_w * ny * strip_h * 4),
    };
    const c: Canvas = .{ .img = img };
    for (0..img.w * img.h) |i| img.px[i * 4 ..][0..4].* = .{ 40, 40, 48, 255 };
    for (0..ny) |sy| {
        const y0 = sy * strip_h;
        for (0..nx) |fx| {
            const cur = try cell(gpa, g, fx, sy, cw, ch);
            const prev = try cell(gpa, g, (fx + nx - 1) % nx, sy, cw, ch);
            const x0 = fx * (cw * s + gap_px);
            c.blit(cur, null, null, cw, ch, x0, y0, s);
            c.blit(cur, prev, null, cw, ch, x0, y0 + ch * s + gap_px, s);
            const yc = y0 + 2 * (ch * s + gap_px);
            c.blit(cur, null, ground, cw, ch, fx * cw * 2, yc, 2);
            c.blit(cur, null, ground, cw, ch, fx * cw, yc + ch * 2 + gap_px, 1);
        }
    }
    return img;
}

// anim: a strip of frames; props: separate things; fx: effects, no outline rules
pub const Mode = enum { anim, props, fx };

fn report_issue(out: *std.Io.Writer, i: grade.Issue) !void {
    try out.print("  -{d:<2} frame {d}: {s} ({d:.2})\n", .{ i.cost, i.frame, i.what, i.value });
}

// prints every strip's frame numbers, issues and a score; returns the lowest strip score
pub fn report(
    gpa: std.mem.Allocator,
    out: *std.Io.Writer,
    g: Grid,
    cw: usize,
    ch: usize,
    ground: u8,
    mode: Mode,
) !u8 {
    const lim: grade.Limits = if (mode == .fx) grade.fx_limits else .{};
    const nx = g.w / cw;
    const ny = g.h / ch;
    var lowest: u8 = 100;
    for (0..ny) |sy| {
        var frames: std.ArrayList(grade.Frame) = .empty;
        var changes: std.ArrayList(grade.Change) = .empty;
        var issues: std.ArrayList(grade.Issue) = .empty;
        var prev: ?[]u8 = null;
        try out.print("strip {d}\n", .{sy});
        for (0..nx) |fx| {
            const px = try cell(gpa, g, fx, sy, cw, ch);
            const img: grade.Image = .{ .w = cw, .h = ch, .px = px };
            const f = grade.frame(img);
            if (f.area == 0) continue;
            const st = try grade.still(gpa, img, ground);
            try out.print(
                "  f{d} px={d} colors={d} orphans={d} specks={d} edge_dark={d}/{d} " ++
                    "pillow={d:.2} lit={d:.2} contrast={d:.2} clusters={d} solid={d:.2} " ++
                    "jag={d} box={d},{d}..{d},{d} com={d:.1},{d:.1}",
                .{
                    fx,         st.pixels, st.colors, st.orphans,  st.specks,   st.edge_dark,
                    st.edge,    st.pillow, st.lit,    st.contrast, st.clusters, st.solidity,
                    st.jaggies, f.left,    f.top,     f.right,     f.foot,      f.cx,
                    f.cy,
                },
            );
            if (prev) |p| {
                const chg = grade.change(.{ .w = cw, .h = ch, .px = p }, img);
                try out.print(" change={d:.2} thirds={d:.2}/{d:.2}/{d:.2}", .{
                    chg.ratio, chg.thirds[0], chg.thirds[1], chg.thirds[2],
                });
                try changes.append(gpa, chg);
            }
            try out.writeByte('\n');
            try grade.issues_still(gpa, st, lim, fx, &issues);
            try frames.append(gpa, f);
            prev = px;
        }
        if (mode == .anim) try grade.issues_motion(gpa, frames.items, changes.items, lim, &issues);
        for (issues.items) |i| try report_issue(out, i);
        const sc = grade.score(issues.items);
        try out.print("  score {d}\n", .{sc});
        lowest = @min(lowest, sc);
    }
    return lowest;
}
