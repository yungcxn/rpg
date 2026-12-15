//! every strip an art file names shows art on every frame; no sprite bakes a ground shadow

const std = @import("std");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const art = @import("art");
const base_sheet = @import("base/sheet.zig");
const onlooker = @import("onlooker.zig");
const dummy = @import("dummy.zig");
const ground = @import("ground.zig");
const props = @import("props.zig");

const sheet_rows: u8 = @intCast(base_sheet.colors.h / engine_shaders_layout.tile_px);

const files = .{
    .{ "player", @import("player.zig") },
    .{ "ground", @import("ground.zig") },
    .{ "props", @import("props.zig") },
    .{ "hud", @import("hud.zig") },
    .{ "fx", @import("fx.zig") },
    .{ "onlooker", @import("onlooker.zig") },
    .{ "dummy", @import("dummy.zig") },
    .{ "mobs", @import("mobs.zig") },
    .{ "crab", @import("mobs/crab.zig") },
    .{ "collie", @import("mobs/collie.zig") },
    .{ "banger", @import("mobs/banger.zig") },
    .{ "pigeonhole", @import("mobs/pigeonhole.zig") },
    .{ "tripod", @import("mobs/tripod.zig") },
    .{ "kite", @import("mobs/kite.zig") },
    .{ "wolf", @import("forms/wolf.zig") },
    .{ "cyborg", @import("forms/cyborg.zig") },
    .{ "vampire", @import("forms/vampire.zig") },
    .{ "leopard", @import("forms/leopard.zig") },
};

fn check_strip(path: []const u8, strip: EngineSheetStrip) !void {
    for (0..strip.frames) |f| {
        const tx = strip.tx + f * strip.w;
        const ty: usize = strip.ty;
        if (base_sheet.block_drawn(tx, ty, strip.w, @min(strip.h, sheet_rows - ty))) continue;
        std.debug.print("{s}: frame {d} at {d},{d} is empty\n", .{ path, f, tx, ty });
        return error.EmptyFrame;
    }
}

const StripCheck = fn ([]const u8, EngineSheetStrip) anyerror!void;

fn check_catalog(comptime T: type, comptime path: []const u8, comptime check: StripCheck) !void {
    inline for (comptime std.meta.declarations(T)) |name| {
        const value = @field(T, name);
        const Value = @TypeOf(value);
        const decl_path = path ++ "." ++ name;
        if (Value == EngineSheetStrip) {
            try check(decl_path, value);
        } else if (Value == EngineSheetStrip.Strips) {
            for (std.enums.values(EngineSheetStrip.Dir)) |d| try check(decl_path, value.get(d));
        } else if (Value == std.enums.EnumArray(EngineSheetStrip.Arc, EngineSheetStrip.Strips)) {
            for (std.enums.values(
                EngineSheetStrip.Arc,
            )) |a| for (std.enums.values(EngineSheetStrip.Dir)) |d| {
                try check(decl_path, value.get(a).get(d));
            };
        } else if (Value == type and @typeInfo(value) == .@"struct") {
            const nested = value != EngineSheetStrip and value != engine_shaders_layout.Cell;
            if (nested) try check_catalog(value, decl_path, check);
        }
    }
}

test "every strip the art files name shows art on every frame" {
    inline for (files) |file| try check_catalog(file[1], "art." ++ file[0], check_strip);
}

// the sun and lights throw the shadows (shaders/sun.zig), a baked one doubles them
fn shadow_free(path: []const u8, tx: usize, ty: usize, w: usize, h: usize) !void {
    const gpa = std.testing.allocator;
    const tile_px = engine_shaders_layout.tile_px;
    var grid = try art.Grid.init(gpa, w * tile_px, h * tile_px);
    defer gpa.free(grid.px);
    for (0..grid.h) |y| for (0..grid.w) |x| {
        grid.px[y * grid.w + x] = base_sheet.pixel(tx * tile_px + x, ty * tile_px + y);
    };
    const mask = try gpa.alloc(bool, grid.px.len);
    defer gpa.free(mask);
    const shadow_px = try art.shadows.ground(gpa, grid, grid.w, grid.h, mask);
    if (shadow_px == 0) return;
    const message = "{s}: a baked ground shadow at {d},{d}: {d} px\n";
    std.debug.print(message, .{ path, tx, ty, shadow_px });
    return error.BakedShadow;
}

fn strip_shadow_free(path: []const u8, strip: EngineSheetStrip) !void {
    const h = @min(strip.h, sheet_rows - strip.ty);
    for (0..strip.frames) |f| try shadow_free(path, strip.tx + f * strip.w, strip.ty, strip.w, h);
}

// a single cell's size lives where it is drawn (view/, world/overworld/fields.zig)
const Sized = struct { name: []const u8, cell: u32, w: u8 = 1, h: u8 = 1 };

const sized_cells = [_]Sized{
    .{ .name = "onlooker.princess.down", .cell = onlooker.princess.get(.down), .h = 2 },
    .{ .name = "onlooker.princess.up", .cell = onlooker.princess.get(.up), .h = 2 },
    .{ .name = "onlooker.princess.right", .cell = onlooker.princess.get(.right), .h = 2 },
    .{ .name = "onlooker.princess.left", .cell = onlooker.princess.get(.left), .h = 2 },
    .{ .name = "dummy.stand", .cell = dummy.stand, .h = 2 },
    .{ .name = "dummy.lean", .cell = dummy.lean, .h = 2 },
    .{ .name = "dummy.lean_back", .cell = dummy.lean_back, .h = 2 },
    .{ .name = "ground.decor.tall_grass", .cell = ground.decor.tall_grass },
    .{ .name = "ground.decor.sprout", .cell = ground.decor.sprout },
    .{ .name = "ground.decor.flowers[0]", .cell = ground.decor.flowers[0] },
    .{ .name = "ground.decor.flowers[1]", .cell = ground.decor.flowers[1] },
    .{ .name = "ground.decor.flowers[2]", .cell = ground.decor.flowers[2] },
    .{ .name = "ground.props.sunflower", .cell = ground.props.sunflower, .h = 2 },
    .{ .name = "ground.props.tree", .cell = ground.props.tree, .w = 2, .h = 4 },
    .{ .name = "ground.props.forest", .cell = ground.props.forest, .w = 2, .h = 4 },
    .{ .name = "props.items.lantern", .cell = props.items.lantern },
    .{ .name = "props.items.apple", .cell = props.items.apple },
    .{ .name = "props.items.lantern_held", .cell = props.items.lantern_held },
    .{ .name = "props.items.soda", .cell = props.items.soda },
    .{ .name = "props.things.sign", .cell = props.things.sign },
    .{ .name = "props.things.chest", .cell = props.things.chest },
    .{ .name = "props.things.chest_open", .cell = props.things.chest_open },
    .{ .name = "props.things.thorns", .cell = props.things.thorns },
    .{ .name = "props.things.mushrooms", .cell = props.things.mushrooms },
    .{ .name = "props.things.firefly", .cell = props.things.firefly },
    .{ .name = "props.things.cable", .cell = props.things.cable },
    .{ .name = "props.things.lamp", .cell = props.things.lamp, .h = 3 },
    .{ .name = "props.things.vending", .cell = props.things.vending, .h = 2 },
    .{ .name = "props.things.pole", .cell = props.things.pole, .h = 4 },
    .{ .name = "props.things.car", .cell = props.things.car, .w = 3, .h = 2 },
    .{ .name = "props.objects.pot", .cell = props.objects.pot },
    .{ .name = "props.objects.rock", .cell = props.objects.rock },
    .{ .name = "props.objects.bush", .cell = props.objects.bush },
    .{ .name = "props.objects.fence[0]", .cell = props.objects.fence[0] },
    .{ .name = "props.objects.fence[1]", .cell = props.objects.fence[1] },
    .{ .name = "props.objects.fence[2]", .cell = props.objects.fence[2] },
    .{ .name = "props.objects.well", .cell = props.objects.well, .w = 2, .h = 2 },
    .{ .name = "props.objects.dish", .cell = props.objects.dish, .w = 2, .h = 2 },
};

test "no sprite an art file names bakes a ground shadow" {
    inline for (files) |file| try check_catalog(file[1], "art." ++ file[0], strip_shadow_free);
    for (sized_cells) |sized| {
        const cell: engine_shaders_layout.Cell = @bitCast(sized.cell);
        for (0..@as(usize, cell.frames_minus1) + 1) |f| {
            const tx = cell.tx + if (cell.axis_y) 0 else f * sized.w;
            const ty = cell.ty + if (cell.axis_y) f * sized.h else 0;
            try shadow_free(sized.name, tx, ty, sized.w, sized.h);
        }
    }
}
