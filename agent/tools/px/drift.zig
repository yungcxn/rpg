//! px drift: which assets' png tiles changed since the agent's last paste (agent/temp/drift.txt)

const std = @import("std");
const art = @import("art");
const png = @import("png");
const Ctx = @import("Ctx.zig");

const image_file = art.image_file;
const tile_px = art.Grid.tile_px;

pub const manifest_path = "agent/temp/drift.txt";
const art_dir = "agent/temp/art/";
const head =
    \\# drift: per asset folder of agent/temp/art, the png tiles its recipes write (tx ty w h)
    \\# and their hash at its last paste; px drift lists the changed ones, px drift mark restamps
    \\
;

const Png = enum { sheet, menu };

const png_paths = std.enums.EnumArray(Png, []const u8).init(.{
    .sheet = "assets/sheet.png",
    .menu = "assets/menu.png",
});

const Rect = struct { png: Png, tx: usize, ty: usize, w: usize, h: usize };

const Asset = struct {
    name: []const u8,
    rects: std.ArrayList(Rect) = .empty,
    hash: ?u64 = null,
};

const Manifest = struct {
    assets: std.ArrayList(Asset) = .empty,

    fn find(m: *Manifest, gpa: std.mem.Allocator, name: []const u8) !*Asset {
        for (m.assets.items) |*a| if (std.mem.eql(u8, a.name, name)) return a;
        try m.assets.append(gpa, .{ .name = name });
        return &m.assets.items[m.assets.items.len - 1];
    }
};

fn parse(gpa: std.mem.Allocator, text: []const u8) !Manifest {
    var m: Manifest = .{};
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |line| {
        if (line.len == 0 or line[0] == '#') continue;
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        const asset = try m.find(gpa, words.next() orelse return error.BadManifest);
        const kind = words.next() orelse return error.BadManifest;
        if (std.mem.eql(u8, kind, "hash")) {
            const hex = words.next() orelse return error.BadManifest;
            asset.hash = try std.fmt.parseInt(u64, hex, 16);
            continue;
        }
        var rect: Rect = .{
            .png = std.meta.stringToEnum(Png, kind) orelse return error.BadManifest,
            .tx = 0,
            .ty = 0,
            .w = 0,
            .h = 0,
        };
        inline for (.{ "tx", "ty", "w", "h" }) |field| {
            @field(rect, field) = try std.fmt.parseInt(usize, words.next() orelse
                return error.BadManifest, 10);
        }
        try asset.rects.append(gpa, rect);
    }
    return m;
}

fn print(out: *std.Io.Writer, m: Manifest) !void {
    try out.writeAll(head);
    for (m.assets.items) |a| {
        for (a.rects.items) |r| {
            try out.print("{s} {t} {d} {d} {d} {d}\n", .{ a.name, r.png, r.tx, r.ty, r.w, r.h });
        }
        if (a.hash) |h| try out.print("{s} hash {x:0>16}\n", .{ a.name, h });
    }
}

const Images = std.enums.EnumArray(Png, ?png.Rgba);

fn image(io: std.Io, gpa: std.mem.Allocator, images: *Images, which: Png) !png.Rgba {
    if (images.get(which)) |img| return img;
    const img = try image_file.read_png(io, gpa, png_paths.get(which));
    images.set(which, img);
    return img;
}

fn hash_of(io: std.Io, gpa: std.mem.Allocator, images: *Images, asset: Asset) !u64 {
    var h = std.hash.Wyhash.init(0);
    for (asset.rects.items) |r| {
        const img = try image(io, gpa, images, r.png);
        const x0 = @min(r.tx * tile_px, img.w);
        const x1 = @min((r.tx + r.w) * tile_px, img.w);
        for (r.ty * tile_px..@min((r.ty + r.h) * tile_px, img.h)) |y| {
            h.update(img.px[(y * img.w + x0) * 4 ..][0 .. (x1 - x0) * 4]);
        }
    }
    return h.final();
}

fn load(ctx: *Ctx) !Manifest {
    const cwd = std.Io.Dir.cwd();
    const text = cwd.readFileAlloc(ctx.io, manifest_path, ctx.arena, .unlimited) catch |err|
        switch (err) {
            error.FileNotFound => return .{},
            else => return err,
        };
    return parse(ctx.arena, text);
}

fn save(ctx: *Ctx, m: Manifest) !void {
    var data: std.Io.Writer.Allocating = .init(ctx.arena);
    try print(&data.writer, m);
    try std.Io.Dir.cwd().writeFile(ctx.io, .{ .sub_path = manifest_path, .data = data.written() });
}

// [check] | mark <asset>... | rect <asset> <sheet|menu> <tx> <ty> <w> <h>
pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    var m = try load(ctx);
    var images: Images = .initFill(null);
    if (words.len == 0 or std.mem.eql(u8, words[0], "check")) {
        var changed: usize = 0;
        for (m.assets.items) |a| {
            const now = try hash_of(ctx.io, ctx.arena, &images, a);
            if (a.hash != null and a.hash.? == now) continue;
            changed += 1;
            const why = if (a.hash == null) "never stamped" else "changed since its last paste";
            try out.print("drift {s}: {s}\n", .{ a.name, why });
        }
        try out.print("drift: {d} of {d} assets changed (a rerun must keep the hand edits: " ++
            "px patch)\n", .{ changed, m.assets.items.len });
        return;
    }
    if (std.mem.eql(u8, words[0], "rect")) {
        if (words.len != 7) return error.Usage;
        const asset = try m.find(ctx.arena, words[1]);
        var rect: Rect = .{
            .png = std.meta.stringToEnum(Png, words[2]) orelse return error.Usage,
            .tx = 0,
            .ty = 0,
            .w = 0,
            .h = 0,
        };
        inline for (.{ "tx", "ty", "w", "h" }, 3..) |field, i| {
            @field(rect, field) = try std.fmt.parseInt(usize, words[i], 10);
        }
        try add(ctx.arena, asset, rect);
        asset.hash = try hash_of(ctx.io, ctx.arena, &images, asset.*);
        return save(ctx, m);
    }
    if (!std.mem.eql(u8, words[0], "mark") or words.len < 2) return error.Usage;
    for (words[1..]) |name| {
        const asset = try m.find(ctx.arena, name);
        if (asset.rects.items.len == 0) return error.NoRects;
        asset.hash = try hash_of(ctx.io, ctx.arena, &images, asset.*);
        try out.print("drift {s}: stamped\n", .{name});
    }
    try save(ctx, m);
}

// a rect inside one the asset has adds nothing
fn add(gpa: std.mem.Allocator, asset: *Asset, rect: Rect) !void {
    for (asset.rects.items) |r| {
        const inside = r.png == rect.png and rect.tx >= r.tx and rect.ty >= r.ty and
            rect.tx + rect.w <= r.tx + r.w and rect.ty + rect.h <= r.ty + r.h;
        if (inside) return;
    }
    try asset.rects.append(gpa, rect);
}

/// after a paste into the real sheet: the spec's asset (its folder under agent/temp/art) takes
/// the pasted px rects and a new stamp
pub fn record(ctx: *Ctx, spec_path: []const u8, px_rects: []const [4]usize) !void {
    if (!std.mem.eql(u8, ctx.sheet_path, png_paths.get(.sheet))) return;
    const at = std.mem.indexOf(u8, spec_path, art_dir) orelse return;
    const rest = spec_path[at + art_dir.len ..];
    const name = rest[0 .. std.mem.indexOfScalar(u8, rest, '/') orelse return];
    var m = try load(ctx);
    const asset = try m.find(ctx.arena, name);
    for (px_rects) |r| try add(ctx.arena, asset, .{
        .png = .sheet,
        .tx = r[0] / tile_px,
        .ty = r[1] / tile_px,
        .w = std.math.divCeil(usize, r[0] % tile_px + r[2], tile_px) catch unreachable,
        .h = std.math.divCeil(usize, r[1] % tile_px + r[3], tile_px) catch unreachable,
    });
    var images: Images = .initFill(null);
    images.set(.sheet, try ctx.sheet());
    asset.hash = try hash_of(ctx.io, ctx.arena, &images, asset.*);
    try save(ctx, m);
}

test "the manifest prints as it parses; a rect inside another adds nothing" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const text = head ++
        \\wolf sheet 0 96 32 3
        \\wolf hash 00000000000000ff
        \\tree menu 0 0 60 45
        \\
    ;
    var m = try parse(arena, text);
    try add(arena, &m.assets.items[0], .{ .png = .sheet, .tx = 4, .ty = 96, .w = 8, .h = 3 });
    try add(arena, &m.assets.items[1], .{ .png = .sheet, .tx = 4, .ty = 96, .w = 8, .h = 3 });
    var data: std.Io.Writer.Allocating = .init(arena);
    try print(&data.writer, m);
    try std.testing.expectEqualStrings(head ++
        \\wolf sheet 0 96 32 3
        \\wolf hash 00000000000000ff
        \\tree menu 0 0 60 45
        \\tree sheet 4 96 8 3
        \\
    , data.written());
}

test "the hash sees a px inside a rect and nothing outside it" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const px = try arena.alloc(u8, 32 * 32 * 4);
    @memset(px, 0);
    var images: Images = .initFill(null);
    images.set(.sheet, .{ .w = 32, .h = 32, .px = px });
    var asset: Asset = .{ .name = "a" };
    try asset.rects.append(arena, .{ .png = .sheet, .tx = 0, .ty = 0, .w = 1, .h = 1 });
    const before = try hash_of(std.testing.io, arena, &images, asset);
    px[(20 * 32 + 20) * 4] = 9;
    try std.testing.expectEqual(before, try hash_of(std.testing.io, arena, &images, asset));
    px[(3 * 32 + 5) * 4] = 9;
    try std.testing.expect(before != try hash_of(std.testing.io, arena, &images, asset));
}
