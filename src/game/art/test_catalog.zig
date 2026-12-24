//! the art files' strips: art on every frame, tiles of their own, no baked ground shadow

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");
const art = @import("art");
const base_sheet = @import("base/sheet.zig");
const mob_pack = @import("mob/pack.zig");
const art_catalog = @import("catalog.zig");
const art_onlooker = @import("onlooker.zig");
const dummy = @import("dummy.zig");
const art_ground = @import("ground.zig");
const prop = @import("prop.zig");

// a strip's cells end with the sheet's first page
const sheet_rows: u16 = layout.second_page_row;

const files = art_catalog.sprites ++ art_catalog.scenery;

fn check_strip(_: void, path: []const u8, strip: SheetStrip) !void {
    for (0..strip.frames) |f| {
        const tx = strip.tx + f * strip.w;
        const ty: usize = strip.ty;
        if (base_sheet.block_drawn(tx, ty, strip.w, @min(strip.h, sheet_rows - ty))) continue;
        std.debug.print("{s}: frame {d} at {d},{d} is empty\n", .{ path, f, tx, ty });
        return error.EmptyFrame;
    }
}

// an array's length, 0 for what is none
fn value_len(comptime value: anytype) usize {
    return if (@typeInfo(@TypeOf(value)) == .array) value.len else 0;
}

fn check_catalog(
    comptime T: type,
    comptime path: []const u8,
    context: anytype,
    comptime check: fn (@TypeOf(context), []const u8, SheetStrip) anyerror!void,
) !void {
    inline for (comptime std.meta.declarations(T)) |name| {
        const value = @field(T, name);
        const Value = @TypeOf(value);
        const decl_path = path ++ "." ++ name;
        if (Value == SheetStrip) {
            try check(context, decl_path, value);
        } else if (Value == SheetStrip.Strips) {
            for (std.enums.values(SheetStrip.Dir)) |d| try check(context, decl_path, value.get(d));
        } else if (Value == [value_len(value)]SheetStrip.Strips) {
            for (value) |strips| for (std.enums.values(SheetStrip.Dir)) |d| {
                try check(context, decl_path, strips.get(d));
            };
        } else if (Value == std.enums.EnumArray(SheetStrip.Arc, SheetStrip.Strips)) {
            for (std.enums.values(
                SheetStrip.Arc,
            )) |a| for (std.enums.values(SheetStrip.Dir)) |d| {
                try check(context, decl_path, value.get(a).get(d));
            };
        } else if (Value == type and @typeInfo(value) == .@"struct") {
            const nested = value != SheetStrip and value != layout.Cell;
            if (nested) try check_catalog(value, decl_path, context, check);
        }
    }
}

test "every strip the art files name shows art on every frame" {
    inline for (files) |file| try check_catalog(file[1], "art." ++ file[0], {}, check_strip);
}

// the tiles a strip's cells cover: px free sees only clear px, yet an empty corner of a cell is
// still its strip's; tiles two strips share count once drawn
const Claim = struct { path: []const u8, tx: u16, ty: u16, w: u16, h: u16 };

fn claim(claims: *std.ArrayList(Claim), path: []const u8, strip: SheetStrip) !void {
    const w = @as(u16, strip.frames) * strip.w;
    try claims.append(std.testing.allocator, .{
        .path = path,
        .tx = strip.tx,
        .ty = strip.ty,
        .w = w,
        .h = strip.h,
    });
}

test "no two strips the art files name draw into the same tiles, unless they are one strip" {
    var claims: std.ArrayList(Claim) = .empty;
    defer claims.deinit(std.testing.allocator);
    inline for (files) |file| try check_catalog(file[1], "art." ++ file[0], &claims, claim);
    var clashes: usize = 0;
    for (claims.items, 0..) |a, i| for (claims.items[i + 1 ..]) |b| {
        const same = a.tx == b.tx and a.ty == b.ty and a.w == b.w and a.h == b.h;
        const apart_x = a.tx + a.w <= b.tx or b.tx + b.w <= a.tx;
        const apart_y = a.ty + a.h <= b.ty or b.ty + b.h <= a.ty;
        if (same or apart_x or apart_y) continue;
        const x = @max(a.tx, b.tx);
        const y = @max(a.ty, b.ty);
        const w = @min(a.tx + a.w, b.tx + b.w) - x;
        const h = @min(a.ty + a.h, b.ty + b.h, sheet_rows) - y;
        if (y >= sheet_rows or !base_sheet.block_drawn(x, y, w, h)) continue;
        const message = "{s} and {s} draw into tiles {d},{d} {d}x{d}\n";
        std.debug.print(message, .{ a.path, b.path, x, y, w, h });
        clashes += 1;
    };
    try std.testing.expectEqual(0, clashes);
}

test "the packed mobs fill no tile a strip's cells cover" {
    var claims: std.ArrayList(Claim) = .empty;
    defer claims.deinit(std.testing.allocator);
    inline for (files) |file| try check_catalog(file[1], "art." ++ file[0], &claims, claim);
    var clashes: usize = 0;
    for (claims.items) |of| for (mob_pack.free) |free| {
        const x, const y, const w, const h = free;
        const apart_x = of.tx + of.w <= x or @as(u16, x) + w <= of.tx;
        const apart_y = of.ty + of.h <= y or @as(u16, y) + h <= of.ty;
        if (apart_x or apart_y) continue;
        const message = "{s}: {d},{d} {d}x{d} lies in the mobs' free {d},{d} {d}x{d}\n";
        std.debug.print(message, .{ of.path, of.tx, of.ty, of.w, of.h, x, y, w, h });
        clashes += 1;
    };
    try std.testing.expectEqual(0, clashes);
}

// the sun and lights throw the shadows (shader/sun.zig), a baked one doubles them
fn shadow_free(path: []const u8, tx: usize, ty: usize, w: usize, h: usize) !void {
    const gpa = std.testing.allocator;
    const tile_px = layout.tile_px;
    var grid = try art.Grid.init(gpa, w * tile_px, h * tile_px);
    defer gpa.free(grid.px);
    for (0..grid.h) |y| for (0..grid.w) |x| {
        grid.px[y * grid.w + x] = base_sheet.pixel(tx * tile_px + x, ty * tile_px + y);
    };
    const mask = try gpa.alloc(bool, grid.px.len);
    defer gpa.free(mask);
    const shadow_px = try art.shadow.ground(gpa, grid, grid.w, grid.h, mask);
    if (shadow_px == 0) return;
    const message = "{s}: a baked ground shadow at {d},{d}: {d} px\n";
    std.debug.print(message, .{ path, tx, ty, shadow_px });
    return error.BakedShadow;
}

fn strip_shadow_free(_: void, path: []const u8, strip: SheetStrip) !void {
    const h = @min(strip.h, sheet_rows - strip.ty);
    for (0..strip.frames) |f| try shadow_free(path, strip.tx + f * strip.w, strip.ty, strip.w, h);
}

// a single cell's size lives where it is drawn (view/, world/overworld/fields.zig)
const Sized = struct { name: []const u8, cell: u32, w: u8 = 1, h: u8 = 1 };

const sized_cells = [_]Sized{
    .{ .name = "onlooker.princess.down", .cell = art_onlooker.princess.get(.down), .h = 2 },
    .{ .name = "onlooker.princess.up", .cell = art_onlooker.princess.get(.up), .h = 2 },
    .{ .name = "onlooker.princess.right", .cell = art_onlooker.princess.get(.right), .h = 2 },
    .{ .name = "onlooker.princess.left", .cell = art_onlooker.princess.get(.left), .h = 2 },
    .{ .name = "dummy.stand", .cell = dummy.stand, .h = 2 },
    .{ .name = "dummy.lean", .cell = dummy.lean, .h = 2 },
    .{ .name = "dummy.lean_back", .cell = dummy.lean_back, .h = 2 },
    .{ .name = "ground.decor.tall_grass", .cell = art_ground.decor.tall_grass },
    .{ .name = "ground.decor.sprout", .cell = art_ground.decor.sprout },
    .{ .name = "ground.decor.flowers[0]", .cell = art_ground.decor.flowers[0] },
    .{ .name = "ground.decor.flowers[1]", .cell = art_ground.decor.flowers[1] },
    .{ .name = "ground.decor.flowers[2]", .cell = art_ground.decor.flowers[2] },
    .{ .name = "ground.props.sunflower", .cell = art_ground.props.sunflower, .h = 2 },
    .{ .name = "ground.props.tree", .cell = art_ground.props.tree, .w = 2, .h = 4 },
    .{ .name = "ground.props.forest", .cell = art_ground.props.forest, .w = 2, .h = 4 },
    .{ .name = "props.items.lantern", .cell = prop.items.lantern },
    .{ .name = "props.items.apple", .cell = prop.items.apple },
    .{ .name = "props.items.lantern_held", .cell = prop.items.lantern_held },
    .{ .name = "props.items.soda", .cell = prop.items.soda },
    .{ .name = "props.things.sign", .cell = prop.things.sign },
    .{ .name = "props.things.chest", .cell = prop.things.chest },
    .{ .name = "props.things.chest_open", .cell = prop.things.chest_open },
    .{ .name = "props.things.thorns", .cell = prop.things.thorns },
    .{ .name = "props.things.mushrooms", .cell = prop.things.mushrooms },
    .{ .name = "props.things.firefly", .cell = prop.things.firefly },
    .{ .name = "props.things.cable", .cell = prop.things.cable },
    .{ .name = "props.things.lamp", .cell = prop.things.lamp, .h = 3 },
    .{ .name = "props.things.vending", .cell = prop.things.vending, .h = 2 },
    .{ .name = "props.things.pole", .cell = prop.things.pole, .h = 4 },
    .{ .name = "props.things.car", .cell = prop.things.car, .w = 3, .h = 2 },
    .{ .name = "props.objects.pot", .cell = prop.objects.pot },
    .{ .name = "props.objects.rock", .cell = prop.objects.rock },
    .{ .name = "props.objects.bush", .cell = prop.objects.bush },
    .{ .name = "props.objects.fence[0]", .cell = prop.objects.fence[0] },
    .{ .name = "props.objects.fence[1]", .cell = prop.objects.fence[1] },
    .{ .name = "props.objects.fence[2]", .cell = prop.objects.fence[2] },
    .{ .name = "props.objects.well", .cell = prop.objects.well, .w = 2, .h = 2 },
    .{ .name = "props.objects.dish", .cell = prop.objects.dish, .w = 2, .h = 2 },
};

test "no sprite an art file names bakes a ground shadow" {
    inline for (files) |file| try check_catalog(file[1], "art." ++ file[0], {}, strip_shadow_free);
    for (sized_cells) |sized| {
        const cell: layout.Cell = @bitCast(sized.cell);
        for (0..@as(usize, cell.frames_minus1) + 1) |f| {
            const tx = cell.tx + if (cell.axis_y) 0 else f * sized.w;
            const ty = cell.ty + if (cell.axis_y) f * sized.h else 0;
            try shadow_free(sized.name, tx, ty, sized.w, sized.h);
        }
    }
}
