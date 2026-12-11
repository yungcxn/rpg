//! the sheet's cells as the game names them: sprites, sizes and lights over the renderer

const std = @import("std");
const engine = @import("engine");

// FIXME: a facade of 102 one by one re-exports (Renderer's types, then cell, strip, sheet, ui
// and the actor files, flattened into art.X), so every new art name costs a line here too:
// export the files (art.cell.sprite, art.strip.Dir) and keep only what is art's own; the same
// pattern as tree.zig and cards.zig (their FIXMEs)
pub const Cell = engine.frame.Cell;
pub const Size = engine.frame.Size;
pub const Block = engine.frame.Block;
pub const Sprite = engine.frame.Sprite;
pub const Light = engine.frame.Light;
pub const max_lights = engine.frame.max_lights;
pub const cast_reach = engine.frame.cast_reach;
pub const max_sun_shadow = engine.frame.max_sun_shadow;
pub const tile_px = engine.frame.tile_px;

const palette = @import("palette");
pub const chunk = @import("chunk.zig");

const sheet_file = @import("sheet.zig");
const cell_file = @import("cell.zig");
const strip_file = @import("strip.zig");
const ground_file = @import("ground.zig");
const bodies_file = @import("bodies.zig");
const wolf_file = @import("wolf.zig");
const cyborg_file = @import("cyborg.zig");
const vampire_file = @import("vampire.zig");
const leopard_file = @import("leopard.zig");
const creatures_file = @import("creatures.zig");
const world_file = @import("world.zig");
const ui_file = @import("ui.zig");

pub const sheet = sheet_file.sheet;
pub const material = sheet_file.material;
pub const menu = sheet_file.menu;
pub const elevation = sheet_file.elevation;
pub const ramps = sheet_file.ramps;
pub const warm = sheet_file.warm;
pub const tints = sheet_file.tints;
pub const Tint = @import("palette").Tint;
pub const glow_mask = sheet_file.glow_mask;
pub const pixel = sheet_file.pixel;
pub const menu_pixel = sheet_file.menu_pixel;

pub const tile_empty = sheet_file.tile_empty;
pub const ink = @import("ink.zig");

pub const cell = cell_file.cell;
pub const empty = cell_file.empty;
pub const anim = cell_file.anim;
pub const glowing = cell_file.glowing;
pub const swaying = cell_file.swaying;
pub const shimmering = cell_file.shimmering;
pub const sprite = cell_file.sprite;
pub const feet_up = cell_file.feet_up;
pub const feet_x = cell_file.feet_x;
pub const flat = cell_file.flat;
pub const unlit = cell_file.unlit;
pub const hud = cell_file.hud;
pub const block = cell_file.block;
pub const menu_atlas = cell_file.menu_atlas;
pub const tree_parts = @import("tree_parts.zig");
pub const card_parts = @import("card_parts.zig");

pub const Dir = strip_file.Dir;
pub const facing = strip_file.facing;
pub const Strip = strip_file.Strip;
pub const Strips = strip_file.Strips;
pub const Beat = strip_file.Beat;
pub const ticks_of = strip_file.ticks_of;
pub const beat_at = strip_file.beat_at;
pub const start_of = strip_file.start_of;
pub const Arc = strip_file.Arc;
pub const Look = strip_file.Look;
pub const strip_cell = strip_file.strip_cell;

pub const heart_full = ui_file.heart_full;
pub const heart_half = ui_file.heart_half;
pub const heart_empty = ui_file.heart_empty;
pub const font = ui_file.font;
pub const glyph_index = ui_file.glyph_index;
pub const glyph = ui_file.glyph;
pub const is_glyph = ui_file.is_glyph;
pub const plate = ui_file.plate;
pub const cursor = ui_file.cursor;
pub const cursor_px = ui_file.cursor_px;
pub const static = ui_file.static;
pub const separator = ui_file.separator;
pub const heart_flash = ui_file.heart_flash;
pub const heart_chips = ui_file.heart_chips;
pub const weapon_sign = ui_file.weapon_sign;
pub const pad = ui_file.pad;
pub const stamina = ui_file.stamina;
pub const ground_shadow = ui_file.ground_shadow;
pub const next_arrow = ui_file.next_arrow;
pub const talk_bubble = ui_file.talk_bubble;

pub const weather = world_file.weather;
pub const items = world_file.items;
pub const objects = world_file.objects;
pub const House = world_file.House;
pub const Window = world_file.Window;
pub const houses = world_file.houses;
pub const things = world_file.things;

pub const princess = creatures_file.princess;
pub const dummy = creatures_file.dummy;
pub const robot = creatures_file.robot;
pub const crab = creatures_file.crab;
pub const collie = creatures_file.collie;
pub const banger = creatures_file.banger;
pub const pigeonhole = creatures_file.pigeonhole;
pub const tripod = creatures_file.tripod;
pub const kite = @import("kite.zig");
pub const oil = creatures_file.oil;
pub const scrap = creatures_file.scrap;
pub const inferno = creatures_file.inferno;
pub const fire_ball = creatures_file.fire_ball;
pub const flame = creatures_file.flame;
pub const moon_mist = creatures_file.moon_mist;
pub const moon_crescent = creatures_file.moon_crescent;
pub const nova = creatures_file.nova;
pub const howl = creatures_file.howl;

pub const player = bodies_file.player;
pub const wolf = wolf_file;
pub const cyborg = cyborg_file;
pub const vampire = vampire_file;
pub const leopard = leopard_file;
pub const sword = bodies_file.sword;

pub const ground = ground_file.ground;
pub const path_by_sides = ground_file.path_by_sides;
pub const way = ground_file.way;
pub const sand = ground_file.sand;
pub const Stamp = ground_file.Stamp;
pub const stamps = ground_file.stamps;
pub const pond_water = ground_file.pond_water;
pub const decor = ground_file.decor;
pub const props = ground_file.props;
pub const flora = ground_file.flora;
pub const blooms = ground_file.blooms;

// FIXME: the debug view's line cells are dev/debug.zig's own: there, beside its other cells
pub fn debug_line(c: palette.Color, down: bool) u32 {
    const first: u8 = if (down) 80 else 64;
    return cell(first + @backingInt(c), 2);
}

test "sheet header and emptiness" {
    try std.testing.expectEqual(@as(u32, 416), sheet.w);
    // the drawn 2560 rows, then the blade pack's (kb/blade-atlas.txt), in the u8 tile range
    try std.testing.expect(sheet.h > 2560 and sheet.h <= 256 * tile_px);
    try std.testing.expectEqual(@as(u32, 3328 / 2), material.w);
    try std.testing.expectEqual(sheet.h, material.h);
    comptime {
        std.debug.assert(!tile_empty(1, 0));
        std.debug.assert(tile_empty(14, 1));
        std.debug.assert(!tile_empty(9, 45));
    }
}

test "the blob reads match the texels views: every menu pixel, every elevation" {
    for (0..menu.h) |y| for (0..menu.w * 8) |x| {
        const word = menu.texels[y * menu.w + x / 8];
        try std.testing.expectEqual(word >> @intCast(x % 8 * 4) & 0xf, menu_pixel(x, y));
    };
    for (0..material.h) |y| for (0..material.w * 2) |x| {
        const word = material.texels[y * material.w + x / 2];
        const want = word >> @intCast(x % 2 * 16 + 7) & 0x7f;
        try std.testing.expectEqual(want, elevation(@intCast(x), @intCast(y)));
    };
}

test "the ink blob matches a pixel scan: every tile's box and width, every column top" {
    const tiles_w = sheet.w * 8 / tile_px;
    const tiles_h = sheet.h / tile_px;
    comptime std.debug.assert(ink.tile_px == tile_px);
    for (0..tiles_h) |ty| for (0..tiles_w) |tx| {
        var want: ink.Tile = .{ .x0 = tile_px, .x1 = 0, .y0 = tile_px, .y1 = 0, .bright_w = 0 };
        for (0..tile_px) |y| for (0..tile_px) |x| {
            const p = pixel(tx * tile_px + x, ty * tile_px + y);
            const xb: u8 = @intCast(x);
            const yb: u8 = @intCast(y);
            if (p > 1) want.bright_w = @max(want.bright_w, xb + 1);
            if (p == 0) continue;
            want.x0 = @min(want.x0, xb);
            want.x1 = @max(want.x1, xb + 1);
            want.y0 = @min(want.y0, yb);
            want.y1 = @max(want.y1, yb + 1);
        };
        try std.testing.expectEqual(want, ink.tile(tx, ty));
        for (0..tile_px) |x| {
            const col = tx * tile_px + x;
            const top: u8 = for (0..tile_px) |y| {
                if (pixel(col, ty * tile_px + y) != 0) break @intCast(y);
            } else ink.none;
            try std.testing.expectEqual(top, ink.column_top(col, ty));
        }
    };
}

test "every face draws every glyph, every ui piece is drawn" {
    @setEvalBranchQuota(1_000_000);
    for (std.enums.values(font.Face)) |f| for (0..font.chars.len) |i| {
        try std.testing.expect(!tile_empty(i, font.rows.get(f)));
    };
    for (41..92) |tx| try std.testing.expect(!tile_empty(tx, 45));
    for (70..92) |tx| try std.testing.expect(!tile_empty(tx, 44));
    inline for (comptime std.meta.declarations(pad)) |d| {
        const v = @field(pad, d);
        if (@TypeOf(v) == u32) try std.testing.expect(pad.width(v) >= 9);
    }
    for (font.upright, font.bold) |u, b| {
        try std.testing.expect(u >= 1 and u <= 5 and b > u and b <= 7);
    }
}

test "the debug lines: 16 px of one color along the cell's top or left, the rest clear" {
    for (1..16) |c| for ([_]bool{ false, true }) |down| {
        const at: Cell = @bitCast(debug_line(@fromBackingInt(@as(u4, @intCast(c))), down));
        for (0..tile_px) |y| for (0..tile_px) |x| {
            const on = if (down) x == 0 else y == 0;
            const px = pixel(@as(usize, at.tx) * tile_px + x, @as(usize, at.ty) * tile_px + y);
            try std.testing.expectEqual(if (on) c else 0, px);
        };
    };
}

test "the beam chunks: px k of a chunk rising r at its offset, the rest clear" {
    for (chunk.colors, 0..) |c, row| for ([_]bool{ false, true }) |steep| {
        for (0..chunk.rises) |r| {
            const at: Cell = @bitCast(tripod.chunk_cell(row, @intCast(r), steep, false));
            for (0..tile_px) |major| for (0..tile_px) |minor| {
                const o = chunk.offset(@intCast(major), @intCast(r));
                const x, const y = if (steep) .{ minor, major } else .{ major, minor };
                const p = pixel(@as(usize, at.tx) * tile_px + x, @as(usize, at.ty) * tile_px + y);
                try std.testing.expectEqual(if (minor == o) @as(u8, c) else 0, p);
            };
        }
    };
}

fn block_drawn(tx: usize, ty: usize, w: usize, h: usize) bool {
    for (0..w) |x| for (0..h) |y| if (!tile_empty(tx + x, ty + y)) return true;
    return false;
}

test "every arc has drawn bodies and blades for every facing and weapon" {
    for (std.enums.values(Arc)) |a| {
        for (std.enums.values(Dir)) |d| {
            const s = player.arcs.get(a).get(d);
            for (0..s.frames) |f| try std.testing.expect(block_drawn(s.tx + f * s.w, s.ty, s.w, 2));
        }
        for (0..3) |w| for (0..sword.looks) |look| for (std.enums.values(Dir)) |d| {
            for (0..sword.frames) |f| {
                const b = sword.block(@intCast(w), a);
                const shown = sword.frame(b, null, @intCast(look), d, @intCast(f)) orelse
                    return error.NoBlade;
                const c: Cell = @bitCast(shown.cell);
                try std.testing.expect(block_drawn(c.tx, c.ty, shown.w, shown.h));
            }
        };
    }
}

test "the wolf's claw blocks: marks on strike, contact and fade, clear on wind up and recover" {
    const claws = [_]sword.Source{ sword.block(sword.claws_class, .swing), sword.pounce };
    for (claws) |b| for (std.enums.values(Dir)) |d| {
        for (0..sword.frames) |f| {
            const drawn = sword.frame(b, null, 0, d, @intCast(f)) != null;
            try std.testing.expectEqual(f > 0 and f < sword.frames - 1, drawn);
        }
    };
}

const sheet_rows: u8 = @intCast(sheet.h / tile_px);

fn check_strip(path: []const u8, s: Strip) !void {
    for (0..s.frames) |f| {
        const tx = s.tx + f * s.w;
        const ty: usize = s.ty;
        if (block_drawn(tx, ty, s.w, @min(s.h, sheet_rows - ty))) continue;
        std.debug.print("{s}: frame {d} at {d},{d} is empty\n", .{ path, f, tx, ty });
        return error.EmptyFrame;
    }
}

fn check_catalog(comptime T: type, comptime path: []const u8) !void {
    inline for (comptime std.meta.declarations(T)) |name| {
        const v = @field(T, name);
        const V = @TypeOf(v);
        const at = path ++ "." ++ name;
        if (V == Strip) {
            try check_strip(at, v);
        } else if (V == Strips) {
            for (std.enums.values(Dir)) |d| try check_strip(at, v.get(d));
        } else if (V == std.enums.EnumArray(Arc, Strips)) {
            for (std.enums.values(Arc)) |a| for (std.enums.values(Dir)) |d| {
                try check_strip(at, v.get(a).get(d));
            };
        } else if (V == type and @typeInfo(v) == .@"struct" and v != Strip and v != Cell) {
            try check_catalog(v, at);
        }
    }
}

test "every strip the catalog names shows art on every frame" {
    try check_catalog(@This(), "art");
}
