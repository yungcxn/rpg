//! build step: the art derived from the drawn pngs and from code, before anything reads them

// the beam chunks (derive/beam.zig), the hit number digits (derive/digits.zig), the fx layer's
// runs (derive/run.zig), the cyborg's afterimages (derive/afterimage.zig), flat normals under the
// rects of assets/derived.txt (derive/flat_normals.zig), the plateau stamps' elevation
// (src/game/art/base/Stamp.zig, derive/elevate.zig), the card binder (derive/card.zig) under the
// menu's drawn rows, the cyborg arms' bodies (derive/arm_bodies.zig, assets/cyborg) right of the
// sheet's drawn columns and under its rows, the blade pack (derive/blade_pack.zig, assets/blades)
// under those, the vampire's levels (derive/vampire_pack.zig, assets/vampire), then the mobs
// (derive/mob_pack.zig, assets/mobs) in the sheet's free tiles (derive/Free.zig); then the sheet's
// second page, the land's (derive/land.zig, assets/land.png), from tile row 256 on;
// each region is build output: the drawn pngs keep it empty, a drawn px there fails the build
// usage: derive --<path>=<file> for every field of Paths, --blade=<spec> per blade spec in
// blade_pack order, --bodies=<png> per arm of the cyborg that has one, --mob=<png> per packed mob,
// --vampire=<png> per body level in order
const std = @import("std");
const png = @import("png");
const art = @import("art");
const Stamp = @import("Stamp");
const cyborg_band = @import("cyborg_band");
const afterimage = @import("derive/afterimage.zig");
const arm_bodies = @import("derive/arm_bodies.zig");
const beam = @import("derive/beam.zig");
const derive_blade_pack = @import("derive/blade_pack.zig");
const derive_card = @import("derive/card.zig");
const derive_digits = @import("derive/digits.zig");
const elevate = @import("derive/elevate.zig");
const flat_normals = @import("derive/flat_normals.zig");
const mobs_free = @import("mob_pack").free;
const mob_pack = @import("derive/mob_pack.zig");
const Free = @import("derive/Free.zig");
const vampire_pack = @import("derive/vampire_pack.zig");
const derive_run = @import("derive/run.zig");
const land = @import("derive/land.zig");
const layout = @import("engine:shader/layout.zig");

const Paths = struct {
    sheet: []const u8,
    normals: []const u8,
    elevation: []const u8,
    menu: []const u8,
    land: []const u8,
    land_elevation: []const u8,
    derived: []const u8,
    out_sheet: []const u8,
    out_normals: []const u8,
    out_elevation: []const u8,
    out_menu: []const u8,
    out_blade_pack: []const u8,
    out_mob_pack: []const u8,
    vampire_marks: []const u8,
    out_vampire_pack: []const u8,
    blades: []const []const u8,
    bodies: []const []const u8,
    mobs: []const []const u8,
    vampire: []const []const u8,
};

const afterimage_rect = art.Rect.tiles(
    0,
    cyborg_band.afterimage_row,
    cyborg_band.afterimage_tiles,
    cyborg_band.cell_h,
);

const Plateau = struct { name: []const u8, rect: art.Rect };

const plateaus = blk: {
    var out: []const Plateau = &.{};
    for (std.meta.declarations(Stamp)) |name| {
        if (!std.mem.startsWith(u8, name, "plateau")) continue;
        const s = @field(Stamp, name);
        out = out ++ .{Plateau{ .name = name, .rect = .tiles(s.tx, s.ty, s.w, s.h) }};
    }
    break :blk out;
};

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    var bad: []const u8 = "";
    const paths = parse(arena, (try init.minimal.args.toSlice(arena))[1..], &bad) catch |err| {
        std.log.err("derive: {t}: {s}", .{ err, bad });
        return err;
    };
    const cwd = std.Io.Dir.cwd();
    var imgs: [6]png.Rgba = undefined;
    const drawn = [_][]const u8{
        paths.sheet, paths.normals, paths.elevation, paths.menu, paths.land, paths.land_elevation,
    };
    for (&imgs, drawn) |*img, path| {
        img.* = try png.decode(arena, try cwd.readFileAlloc(io, path, arena, .unlimited));
    }
    const sheet, const normals, const elevation, const menu, const land_art, const heights = imgs;
    const derived = try cwd.readFileAlloc(io, paths.derived, arena, .unlimited);
    const flats = try flat_normals.rects(arena, derived);

    for ([_]png.Rgba{ sheet, normals, elevation }, drawn[0..3]) |img, path| {
        try keep_empty(img, afterimage_rect, path, "the cyborg's afterimages");
    }
    try keep_empty(sheet, beam.rect, paths.sheet, "the beam chunks");
    try keep_empty(sheet, derive_digits.rect, paths.sheet, "the hit number digits");
    try keep_empty(sheet, derive_run.rect, paths.sheet, "the fx layer's runs");
    for (flats) |rect| {
        try keep_empty(normals, rect, paths.normals, "flat normals (assets/derived.txt)");
    }
    for (plateaus) |plateau| try keep_empty(elevation, plateau.rect, paths.elevation, plateau.name);

    beam.draw(sheet);
    derive_digits.draw(sheet);
    derive_run.draw(sheet);
    try afterimage.bake(arena, .{ sheet, normals, elevation });
    for (flats) |rect| flat_normals.flatten(sheet, normals, rect);
    for (plateaus) |plateau| try elevate.bake(arena, sheet, elevation, plateau.rect);
    const mobs = try arena.alloc(mob_pack.Source, paths.mobs.len);
    for (mobs, paths.mobs) |*mob, path| mob.* = .{
        .mob = mob_pack.mob_of(path) orelse {
            std.log.err("derive: {s}: no packed mob of that name (art/mob/pack.zig)", .{path});
            return error.UnknownMob;
        },
        .img = try png.decode(arena, try cwd.readFileAlloc(io, path, arena, .unlimited)),
    };
    const tile = art.Grid.tile_px;
    var free: Free = try .of(arena, sheet.w / tile, sheet.h / tile, &mobs_free);
    var vampire: [vampire_pack.levels]png.Rgba = undefined;
    if (paths.vampire.len != vampire.len) return error.VampireLevels;
    for (&vampire, paths.vampire) |*img, path| {
        img.* = try png.decode(arena, try cwd.readFileAlloc(io, path, arena, .unlimited));
    }
    const marks = try cwd.readFileAlloc(io, paths.vampire_marks, arena, .unlimited);
    const vampire_table =
        try vampire_pack.lay(arena, sheet, &free, &vampire, try vampire_pack.parse_marks(marks));
    const mob_table = try mob_pack.lay(arena, sheet, &free, mobs);
    const cards = try derive_card.draw(arena, menu);
    const above = try derive_blade_pack.under(
        arena,
        try arm_bodies.widened(arena, sheet),
        try arm_bodies.rows_under(arena),
    );
    for (paths.bodies) |path| {
        const bodies = try png.decode(arena, try cwd.readFileAlloc(io, path, arena, .unlimited));
        const band = arm_bodies.band_of(path) orelse {
            std.log.err("derive: {s}: no arm of that name (arm_band.zig)", .{path});
            return error.UnknownArm;
        };
        arm_bodies.lay(above, band, bodies) catch |err| {
            std.log.err("derive: {s}: {t} ({d}x{d} px)", .{ path, err, bodies.w, bodies.h });
            return err;
        };
    }
    const blades = try derive_blade_pack.pack_blades(arena, io, above.w, above.h, paths.blades);
    const first_page = try derive_blade_pack.under(arena, above, blades.img);
    const second_page = try land.draw(arena, land_art, heights);

    try cwd.writeFile(io, .{ .sub_path = paths.out_blade_pack, .data = blades.bin });
    try cwd.writeFile(io, .{ .sub_path = paths.out_mob_pack, .data = mob_table });
    try cwd.writeFile(io, .{ .sub_path = paths.out_vampire_pack, .data = vampire_table });
    const outs = [_]struct { png.Rgba, []const u8 }{
        .{ try paged(arena, first_page, second_page.sheet), paths.out_sheet },
        .{ try paged(arena, normals, second_page.normals), paths.out_normals },
        .{ try paged(arena, elevation, second_page.elevation), paths.out_elevation },
        .{ cards, paths.out_menu },
    };
    for (outs) |out| {
        const img, const path = out;
        try cwd.writeFile(io, .{ .sub_path = path, .data = try png.encode(arena, img) });
    }
}

// the first page's rows, clear ones down to the second page's first, then the second's
fn paged(arena: std.mem.Allocator, first: png.Rgba, second: png.Rgba) !png.Rgba {
    const second_y = layout.second_page_row * layout.tile_px;
    if (first.h > second_y) return error.FirstPageFull;
    if (first.w > second.w) return error.SizeMismatch;
    const px = try arena.alloc(u8, @as(usize, second.w) * (second_y + second.h) * 4);
    const row = @as(usize, second.w) * 4;
    @memset(px[0 .. second_y * row], 0);
    for (0..first.h) |y| {
        const from = first.px[y * first.w * 4 ..][0 .. first.w * 4];
        @memcpy(px[y * row ..][0..from.len], from);
    }
    @memcpy(px[second_y * row ..], second.px);
    return .{ .w = second.w, .h = second_y + second.h, .px = px };
}

test "the second page starts at its row, whatever the first page's height; a full one is refused" {
    const t = std.testing;
    var arena_state = std.heap.ArenaAllocator.init(t.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const second_y = layout.second_page_row * layout.tile_px;
    var top = [_]u8{ 1, 2, 3, 255 };
    var below = [_]u8{ 5, 6, 7, 255, 0, 0, 0, 0 };
    const second: png.Rgba = .{ .w = 2, .h = 1, .px = &below };
    const page = try paged(arena, .{ .w = 1, .h = 1, .px = &top }, second);
    try t.expectEqual([2]u32{ 2, second_y + 1 }, .{ page.w, page.h });
    try t.expectEqual(top, page.at(0, 0).*);
    try t.expectEqual([4]u8{ 0, 0, 0, 0 }, page.at(0, second_y - 1).*);
    try t.expectEqualSlices(u8, below[0..4], page.at(0, second_y));
    const tall: png.Rgba = .{ .w = 1, .h = second_y + 1, .px = &.{} };
    try t.expectError(error.FirstPageFull, paged(arena, tall, second));
}

// every path by name, so build.zig's argument order cannot swap two files; `bad` names the
// unknown argument or the missing path
fn parse(arena: std.mem.Allocator, args: []const []const u8, bad: *[]const u8) !Paths {
    const names = @typeInfo(Paths).@"struct".field_names;
    var found: [names.len - 4]?[]const u8 = @splat(null);
    var blades: std.ArrayList([]const u8) = .empty;
    var bodies: std.ArrayList([]const u8) = .empty;
    var mobs: std.ArrayList([]const u8) = .empty;
    var vampire: std.ArrayList([]const u8) = .empty;
    next: for (args) |arg| {
        if (std.mem.startsWith(u8, arg, "--blade=")) {
            try blades.append(arena, arg["--blade=".len..]);
            continue;
        }
        if (std.mem.startsWith(u8, arg, "--bodies=")) {
            try bodies.append(arena, arg["--bodies=".len..]);
            continue;
        }
        if (std.mem.startsWith(u8, arg, "--mob=")) {
            try mobs.append(arena, arg["--mob=".len..]);
            continue;
        }
        if (std.mem.startsWith(u8, arg, "--vampire=")) {
            try vampire.append(arena, arg["--vampire=".len..]);
            continue;
        }
        inline for (names[0..found.len], &found) |name, *path| {
            const prefix = "--" ++ name ++ "=";
            if (std.mem.startsWith(u8, arg, prefix)) {
                path.* = arg[prefix.len..];
                continue :next;
            }
        }
        bad.* = arg;
        return error.UnknownArgument;
    }
    var paths: Paths = undefined;
    inline for (names[0..found.len], found) |name, path| {
        @field(paths, name) = path orelse {
            bad.* = name;
            return error.MissingPath;
        };
    }
    paths.blades = blades.items;
    paths.bodies = bodies.items;
    paths.mobs = mobs.items;
    paths.vampire = vampire.items;
    return paths;
}

fn keep_empty(img: png.Rgba, rect: art.Rect, path: []const u8, what: []const u8) !void {
    const drawn = first_drawn(img, rect) orelse return;
    const t = [4]usize{
        rect.x / art.Grid.tile_px,
        rect.y / art.Grid.tile_px,
        rect.w / art.Grid.tile_px,
        rect.h / art.Grid.tile_px,
    };
    std.log.err("{s}: px {d},{d} is drawn where the build derives {s}: keep tiles {d},{d} " ++
        "{d}x{d} empty", .{ path, drawn[0], drawn[1], what, t[0], t[1], t[2], t[3] });
    return error.DerivedRegionDrawn;
}

fn first_drawn(img: png.Rgba, rect: art.Rect) ?[2]usize {
    for (rect.y..rect.y + rect.h) |y| for (rect.x..rect.x + rect.w) |x| {
        if (img.at(x, y)[3] != 0) return .{ x, y };
    };
    return null;
}

test "a drawn px in a derived region is refused; paths by name, blades in order" {
    var sheet_px = [_]u8{ 0, 0, 0, 0, 9, 9, 9, 255 };
    const sheet: png.Rgba = .{ .w = 2, .h = 1, .px = &sheet_px };
    const both: art.Rect = .{ .x = 0, .y = 0, .w = 2, .h = 1 };
    try std.testing.expectEqual([2]usize{ 1, 0 }, first_drawn(sheet, both).?);
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    var args: std.ArrayList([]const u8) = .empty;
    inline for (@typeInfo(Paths).@"struct".field_names[0..15]) |name| {
        try args.append(arena.allocator(), "--" ++ name ++ "=" ++ name ++ ".x");
    }
    try args.appendSlice(
        arena.allocator(),
        &.{ "--blade=a", "--bodies=c", "--blade=b", "--mob=d", "--vampire=e" },
    );
    var bad: []const u8 = "";
    const paths = try parse(arena.allocator(), args.items, &bad);
    try std.testing.expectEqualStrings("out_menu.x", paths.out_menu);
    try std.testing.expectEqualStrings("b", paths.blades[1]);
    try std.testing.expectEqualStrings("c", paths.bodies[0]);
    try std.testing.expectEqualStrings("d", paths.mobs[0]);
    try std.testing.expectEqualStrings("e", paths.vampire[0]);
    try std.testing.expectError(error.MissingPath, parse(arena.allocator(), args.items[1..], &bad));
    try std.testing.expectEqualStrings("sheet", bad);
}

test {
    _ = afterimage;
    _ = arm_bodies;
    _ = beam;
    _ = derive_blade_pack;
    _ = derive_run;
    _ = elevate;
    _ = flat_normals;
    _ = land;
    _ = mob_pack;
    _ = Free;
    _ = vampire_pack;
}
