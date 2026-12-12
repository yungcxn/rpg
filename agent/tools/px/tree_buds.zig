//! px treebuds: the skill tree's node sprites rendered into the menu atlas

const std = @import("std");
const palette = @import("palette");
const png = @import("png");
const Ctx = @import("Ctx.zig");
const image = @import("image");
const Shot = @import("raster/Shot.zig");
const render = @import("raster/render.zig");

// FIXME: the bud layout (first_row 45, rows_per_branch, slots, petal_tx 30, petal_tiles) is
// src/game/art/menu/skilltree.zig's again (tree_rows, node_rows, slots, petal_tx) and branches the
// game's branch list by name: import art/menu/skilltree.zig as derive.zig imports chunk; rimmed()
// is px/grid_ops.zig outline in one colour
const branches = [_][]const u8{
    "blade", "body", "signal", "hands", "forms", "cyborg", "vampire", "werewolf",
};
const first_row = 45;
const rows_per_branch = 3;
const slot_w = 32;
const slot_h = 48;
const slots = 15;
const petal_tx = 30;
const petal_tiles = 4;
const stages = 7;
const levels = 5;
const sand = @backingInt(palette.Color.sand);

const Cut = struct { x: usize, y: usize, w: usize, h: usize };
const slot_cut: Cut = .{ .x = 112, .y = 0, .w = slot_w, .h = slot_h };
const petal_cut: Cut = .{ .x = 120, .y = 28, .w = 16, .h = 16 };

const Frames = struct {
    px: []u8,
    cell_w: usize,
    row: usize,
    count: usize,

    fn cut(frames: Frames, gpa: std.mem.Allocator, frame: usize, c: Cut) ![]u8 {
        const out = try gpa.alloc(u8, c.w * c.h);
        for (0..c.h) |y| for (0..c.w) |x| {
            out[y * c.w + x] = frames.px[(c.y + y) * frames.row + frame * frames.cell_w + c.x + x];
        };
        return out;
    }
};

fn render_shot(ctx: *Ctx, shots: Shot.Shots, name: []const u8) !Frames {
    const shot = shots.get(name) orelse return error.NoSuchShot;
    const px = try render.render(ctx.arena, shot, .{});
    return .{ .px = px, .cell_w = shot.w, .row = shot.w * shot.tris.len, .count = shot.tris.len };
}

fn rimmed(gpa: std.mem.Allocator, sprite: []const u8) ![]u8 {
    const out = try gpa.dupe(u8, sprite);
    for (0..slot_h) |y| for (0..slot_w) |x| {
        if (sprite[y * slot_w + x] != 0) continue;
        const near = [_][2]isize{ .{ -1, 0 }, .{ 1, 0 }, .{ 0, -1 }, .{ 0, 1 } };
        for (near) |step| {
            const nx = @as(isize, @intCast(x)) + step[0];
            const ny = @as(isize, @intCast(y)) + step[1];
            if (nx < 0 or ny < 0 or nx >= slot_w or ny >= slot_h) continue;
            if (sprite[@as(usize, @intCast(ny)) * slot_w + @as(usize, @intCast(nx))] != 0) {
                out[y * slot_w + x] = sand;
                break;
            }
        }
    };
    return out;
}

fn set(img: png.Rgba, sprite: []const u8, w: usize, x0: usize, y0: usize) void {
    for (0..sprite.len / w) |y| for (0..w) |x| {
        img.at(x0 + x, y0 + y).* = image.palette.rgba_of(sprite[y * w + x]);
    };
}

fn shot_name(buf: []u8, kind: []const u8, branch: []const u8) ![]const u8 {
    return std.fmt.bufPrint(buf, "{s}_{s}", .{ kind, branch });
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) anyerror!void {
    if (words.len < 1) return error.Usage;
    const arena = ctx.arena;
    const text = try std.Io.Dir.cwd().readFileAlloc(ctx.io, words[0], arena, .unlimited);
    const shots = try Shot.parse_all(arena, text);
    const path = if (words.len > 1) words[1] else "assets/menu.png";
    const img = try image.file.read_png(ctx.io, arena, path);
    const locked = try render_shot(ctx, shots, "locked");
    const dear = try render_shot(ctx, shots, "dear");
    var name_buf: [24]u8 = undefined;
    const locked_px = try locked.cut(arena, 0, slot_cut);
    const dear_px = try dear.cut(arena, 0, slot_cut);

    for (branches, 0..) |name, b| {
        const y0 = (first_row + b * rows_per_branch) * 16;
        for (0..slot_h) |y| for (0..(petal_tx + petal_tiles) * 16) |x| {
            img.at(x, y0 + y).* = .{ 0, 0, 0, 0 };
        };
        set(img, locked_px, slot_w, 0, y0);
        set(img, dear_px, slot_w, 9 * slot_w, y0);

        const bloom = try render_shot(ctx, shots, try shot_name(&name_buf, "bloom", name));
        for (0..stages) |f| {
            set(img, try bloom.cut(arena, f, slot_cut), slot_w, (1 + f) * slot_w, y0);
        }
        const rim = try rimmed(arena, try bloom.cut(arena, 0, slot_cut));
        set(img, rim, slot_w, 8 * slot_w, y0);

        const level = try render_shot(ctx, shots, try shot_name(&name_buf, "level", name));
        for (0..levels) |f| {
            set(img, try level.cut(arena, f, slot_cut), slot_w, (10 + f) * slot_w, y0);
        }
        const burst = try render_shot(ctx, shots, try shot_name(&name_buf, "burst", name));
        for (0..petal_tiles) |f| {
            set(img, try burst.cut(arena, f, petal_cut), 16, (petal_tx + f) * 16, y0);
        }
    }
    try image.file.write_png(ctx.io, arena, path, img);
    try out.print("wrote {s}: {d} branches x {d} slots\n", .{ path, branches.len, slots });
}
