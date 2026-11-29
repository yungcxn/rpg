// everything the game uses from assets/sheet.png, by sheet tile coordinates.
const std = @import("std");
const engine = @import("engine");
const R = engine.Renderer;

pub const Cell = R.Cell;
pub const Size = R.Size;
pub const Block = R.Block;
pub const Sprite = R.Sprite;
pub const Light = R.Light;
pub const max_lights = R.max_lights;
pub const cast_reach = R.cast_reach;
pub const max_sun_shadow = R.max_sun_shadow;
pub const tile_px = R.tile_px;

const palette = @import("palette");

const sheet_blob align(@alignOf(u32)) = @embedFile("sheet").*;
const material_blob align(@alignOf(u32)) = @embedFile("material").*;
const sheet_w_texels = std.mem.readInt(u32, sheet_blob[0..4], .little);

// a build tool texel file: u32 width in texels, u32 height, then the texels
fn image_of(comptime blob: []align(@alignOf(u32)) const u8) R.Image {
    const words = std.mem.bytesAsSlice(u32, blob[0 .. blob.len / 4 * 4]);
    return .{ .w = words[0], .h = words[1], .texels = words[2..] };
}

pub const sheet = image_of(&sheet_blob);
pub const material = image_of(&material_blob);

const elevation_shift = 7;

// art px a sheet pixel stands above its ground point (plateau tops, cliffs; from
// assets/elevation.png)
pub fn elevation(x: u32, y: u32) u32 {
    const t = material.texels[y * material.w + x / 2];
    return t >> @intCast(x % 2 * 16 + elevation_shift) & 127;
}

// a terrain block: ground footprint w x h at x, y, its top `top` px up; never drawn, throws
// the sun shadow of the terrain
pub fn block(x: f32, y: f32, w: u12, h: u12, top: u8) Sprite {
    const b: R.Block = .{ .w = w, .h = h, .top = top };
    return .{ .x = x, .y = y, .cell = @bitCast(b), .size = @bitCast(Size{ .block = true }) };
}

pub const ramps: [16]R.Ramp = blk: {
    var out: [16]R.Ramp = undefined;
    for (&out, palette.ramps) |*o, r| {
        o.* = .{ .down = @backingInt(r.down), .up = @backingInt(r.up) };
    }
    break :blk out;
};

pub const warm: [16]u4 = blk: {
    var out: [16]u4 = undefined;
    for (&out, palette.warm) |*o, c| o.* = @backingInt(c);
    break :blk out;
};

pub const glow_mask: u16 = blk: {
    var m: u16 = 0;
    for (palette.glowing) |c| m |= @as(u16, 1) << @backingInt(c);
    break :blk m;
};

// true if the sheet tile has no visible pixel (comptime)
pub fn tile_empty(comptime tx: u8, comptime ty: u8) bool {
    const texels_per_row = tile_px / 8;
    for (0..tile_px) |row| {
        for (0..texels_per_row) |k| {
            const word = (@as(usize, ty) * tile_px + row) * sheet_w_texels +
                @as(usize, tx) * texels_per_row + k;
            const off = 8 + word * 4;
            if (std.mem.readInt(u32, sheet_blob[off..][0..4], .little) != 0) return false;
        }
    }
    return true;
}

pub fn cell(tx: u8, ty: u8) u32 {
    return @bitCast(Cell{ .tx = tx, .ty = ty });
}

pub const empty: u32 = @bitCast(Cell.empty);

// gpu animated cell: `frames` tiles along x (or y), `ticks` per frame
pub fn anim(tx: u8, ty: u8, frames: u3, ticks: u8, axis_y: bool) u32 {
    return @bitCast(Cell{
        .tx = tx,
        .ty = ty,
        .frames_minus1 = @intCast(frames - 1),
        .axis_y = axis_y,
        .ticks = ticks,
    });
}

pub fn glowing(c: u32) u32 {
    var cl: Cell = @bitCast(c);
    cl.glow = true;
    return @bitCast(cl);
}

pub fn swaying(c: u32) u32 {
    var cl: Cell = @bitCast(c);
    cl.sway = true;
    return @bitCast(cl);
}

pub fn shimmering(c: u32) u32 {
    var cl: Cell = @bitCast(c);
    cl.shimmer = true;
    return @bitCast(cl);
}

pub fn sprite(x: f32, y: f32, c: u32, w: u8, h: u8) Sprite {
    return .{ .x = x, .y = y, .cell = c, .size = @bitCast(Size{ .w = w, .h = h }) };
}

// a sprite lying flat on the ground (grass, flowers)
pub fn flat(s: Sprite) Sprite {
    var out = s;
    var size: Size = @bitCast(s.size);
    size.flat = true;
    out.size = @bitCast(size);
    return out;
}

pub fn hud(x: f32, y: f32, c: u32) Sprite {
    return .{ .x = x, .y = y, .cell = c, .size = @bitCast(Size{ .screen = true }) };
}

pub const ground = struct {
    pub const grass = cell(1, 0);
    pub const water = glowing(shimmering(anim(10, 1, 3, 18, true)));
};

// path tiles by open sides, index = n | e << 1 | s << 2 | w << 3
pub const path_by_sides = blk: {
    const n = 1;
    const e = 2;
    const s = 4;
    const w = 8;
    var t: [16]u32 = @splat(cell(3, 0));
    t[n | s] = cell(3, 0);
    t[n] = cell(3, 4);
    t[s] = cell(3, 2);
    t[e | w] = cell(3, 1);
    t[e] = cell(3, 5);
    t[w] = cell(3, 3);
    t[w | s] = cell(4, 0);
    t[n | w] = cell(4, 1);
    t[n | e] = cell(4, 2);
    t[e | s] = cell(4, 3);
    t[e | w | n] = cell(3, 1);
    t[e | w | s] = cell(3, 1);
    break :blk t;
};

// sand patch 9-slice, [row][col] with row/col 0 = top/left edge, 1 = inside, 2 = bottom/right
pub const sand = [3][3]u32{
    .{ cell(5, 0), cell(6, 0), cell(7, 0) },
    .{ cell(5, 1), cell(6, 1), cell(7, 1) },
    .{ cell(5, 2), cell(6, 2), cell(7, 2) },
};

// rectangles copied verbatim from the sheet onto the overlay layer
pub const Stamp = struct { tx: u8, ty: u8, w: u8, h: u8 };
pub const stamps = struct {
    pub const pond: Stamp = .{ .tx = 9, .ty = 0, .w = 3, .h = 6 };
    pub const puddle: Stamp = .{ .tx = 0, .ty = 57, .w = 4, .h = 2 };
    pub const ring: Stamp = .{ .tx = 13, .ty = 0, .w = 3, .h = 3 };
    pub const gorge: Stamp = .{ .tx = 21, .ty = 0, .w = 3, .h = 4 };
    pub const plateau_ramps: Stamp = .{ .tx = 46, .ty = 65, .w = 11, .h = 9 };
    pub const plateau_1: Stamp = .{ .tx = 59, .ty = 65, .w = 9, .h = 8 };
    pub const plateau_2: Stamp = .{ .tx = 68, .ty = 65, .w = 9, .h = 9 };
    pub const plateau_3: Stamp = .{ .tx = 77, .ty = 65, .w = 9, .h = 10 };
    pub const plateau_4: Stamp = .{ .tx = 86, .ty = 65, .w = 9, .h = 11 };
    pub const plateau_5: Stamp = .{ .tx = 95, .ty = 65, .w = 9, .h = 11 };
};
// the water column of the pond stamp, drawn animated instead of still
pub const pond_water = struct {
    pub const tx = 10;
    pub const ty_first = 1;
    pub const ty_last = 4;
};

// grass tufts, a sprout and flowers standing on grass tiles: 1x1 swaying sprites with a
// clear background, their lowest pixel on the bottom row
pub const decor = struct {
    pub const tall_grass = swaying(cell(0, 46));
    pub const sprout = swaying(cell(1, 46));
    pub const flowers = [_]u32{ swaying(cell(2, 46)), swaying(cell(3, 46)), swaying(cell(4, 46)) };
};

pub const props = struct {
    pub const tree = swaying(cell(4, 11));
    pub const forest = swaying(cell(6, 11));
    pub const sunflower = swaying(glowing(anim(0, 11, 3, 30, false)));
};

pub const Dir = enum(u2) { down, up, right, left };

// a run of animation frames, one tile apart along x (or y)
pub const Strip = struct { tx: u8, ty: u8, frames: u8, flip: bool = false, axis_y: bool = false };

pub const player = struct {
    pub const idle = std.enums.EnumArray(Dir, Strip).init(.{
        .down = .{ .tx = 0, .ty = 35, .frames = 2 },
        .up = .{ .tx = 2, .ty = 35, .frames = 1 },
        .right = .{ .tx = 3, .ty = 35, .frames = 1 },
        .left = .{ .tx = 4, .ty = 35, .frames = 1 },
    });
    pub const move = std.enums.EnumArray(Dir, Strip).init(.{
        .down = .{ .tx = 0, .ty = 37, .frames = 6 },
        .up = .{ .tx = 6, .ty = 37, .frames = 6 },
        .right = .{ .tx = 12, .ty = 37, .frames = 6 },
        .left = .{ .tx = 18, .ty = 37, .frames = 6 },
    });
    // a sword swing: wind up, strike, follow through (from the idle and stride frames: the
    // head leans back, then forward into the step)
    pub const swing = std.enums.EnumArray(Dir, Strip).init(.{
        .down = .{ .tx = 24, .ty = 63, .frames = 3 },
        .up = .{ .tx = 27, .ty = 63, .frames = 3 },
        .right = .{ .tx = 30, .ty = 63, .frames = 3 },
        .left = .{ .tx = 33, .ty = 63, .frames = 3 },
    });
    // the sheet only has right facing side rolls, left is the mirrored right roll
    pub const roll = std.enums.EnumArray(Dir, Strip).init(.{
        .down = .{ .tx = 9, .ty = 39, .frames = 9 },
        .up = .{ .tx = 0, .ty = 39, .frames = 9 },
        .right = .{ .tx = 18, .ty = 39, .frames = 9 },
        .left = .{ .tx = 18, .ty = 39, .frames = 9, .flip = true },
    });
};

pub const princess = std.enums.EnumArray(Dir, u32).init(.{
    .down = cell(0, 33),
    .up = cell(1, 33),
    .right = cell(2, 33),
    .left = cell(3, 33),
});

pub const heart_full = cell(0, 22);
pub const heart_half = cell(1, 22);
pub const heart_empty = cell(2, 22);

// 5x7 glyphs with a drop shadow in the top left of their cells, one cell per glyph
pub const font = struct {
    pub const chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,!?'-:";
    pub const ty = 44;
    pub const advance = 6;
    pub const line = 10;
};

pub fn glyph(ch: u8) ?u32 {
    const i = std.mem.indexOfScalar(u8, font.chars, ch) orelse return null;
    return cell(@intCast(i), font.ty);
}

// dialogue box 9-slice [row][col] (0 top/left edge, 1 inside, 2 bottom/right edge)
pub const box = [3][3]u32{
    .{ cell(0, 45), cell(1, 45), cell(2, 45) },
    .{ cell(3, 45), cell(4, 45), cell(5, 45) },
    .{ cell(6, 45), cell(7, 45), cell(8, 45) },
};
// items: icons (also how they lie in the world), the lantern in hand, an inventory slot
// rain: a tile with two falling streaks, a splash in two frames
pub const weather = struct {
    pub const drop = cell(5, 59);
    pub const splash = cell(6, 59);
    pub const splash_b = cell(7, 59);
    // sparkles like water
    pub const puddle: u32 = @bitCast(Cell{ .tx = 8, .ty = 59, .shimmer = true });
    pub const leaf = cell(9, 59);
    pub const leaf_b = cell(10, 59);
};

pub const items = struct {
    pub const lantern = glowing(cell(0, 47));
    pub const apple = cell(1, 47);
    pub const lantern_held = glowing(cell(2, 47));
    pub const slot = cell(3, 47);
    pub const soda = cell(4, 47);
};

// world pieces (rows 50-54): interactables, ruins, lights, hazards
// world pieces of the second batch (rows 55-58)
pub const objects = struct {
    pub const pot = cell(0, 55);
    pub const rock = cell(1, 55);
    pub const bush = swaying(cell(2, 55));
    pub const leaf = cell(3, 55);
    pub const shard = cell(4, 55);
    pub const ripple = anim(5, 55, 2, 10, false);
    pub const fence = cell(7, 55);
    pub const post = cell(8, 55);
    pub const ledge = [3]u32{ cell(0, 56), cell(1, 56), cell(2, 56) };
    pub const bridge = [3]u32{ cell(3, 56), cell(4, 56), cell(5, 56) };
    pub const well = cell(4, 57);
    pub const dish = glowing(cell(6, 57));
    // 5x4, drawn by `px shape agent/art/house.txt`
    pub const house = glowing(cell(0, 59));
};

// the rusty sword in a swing, 2x2 overlays: wind up, slash (wide smear), follow through,
// recover; right drawn, down and up turned from it, left is the mirrored right
pub const sword = struct {
    pub const right = [4]u32{ cell(0, 63), cell(2, 63), cell(4, 63), cell(6, 63) };
    pub const down = [4]u32{ cell(8, 63), cell(10, 63), cell(12, 63), cell(14, 63) };
    pub const up = [4]u32{ cell(16, 63), cell(18, 63), cell(20, 63), cell(22, 63) };
};
// stamina bar segments, 0..4 quarters filled
pub const stamina_bar = [5]u32{
    cell(14, 59),
    cell(15, 59),
    cell(16, 59),
    cell(17, 59),
    cell(18, 59),
};

// the training dummy: standing and leaning (flip for the other side), 1x2 each; straw bits
pub const dummy = struct {
    pub const stand = cell(11, 59);
    pub const lean = cell(12, 59);
    pub const straw = cell(13, 59);
};
// a rogue robot facing right (flip for left): walk 2 frames, wind up (eye blazing), lunge,
// stagger; the eye glows
pub const robot = struct {
    pub const walk = [2]u32{ glowing(cell(5, 61)), glowing(cell(6, 61)) };
    pub const windup = glowing(cell(7, 61));
    pub const lunge = glowing(cell(8, 61));
    pub const stagger = glowing(cell(9, 61));
};
// a spark off the blade on stone, shining in the dark
pub const spark = glowing(cell(19, 59));

pub const things = struct {
    pub const sign = cell(0, 50);
    pub const chest = cell(1, 50);
    pub const chest_open = cell(2, 50);
    pub const thorns = cell(3, 50);
    pub const mushrooms = glowing(cell(4, 50));
    pub const firefly = glowing(cell(5, 50));
    // a broken power cable, sparking: 2 frames along x
    pub const cable = glowing(anim(6, 50, 2, 6, false));
    pub const lamp = glowing(cell(0, 51));
    pub const vending = glowing(cell(1, 51));
    pub const pole = cell(2, 51);
    pub const car = cell(3, 51);
};

// blinks in the dialogue box when the next page waits
pub const next_arrow = cell(10, 45);
// "press E" bubble over someone you can talk to; snow glows so it reads at night
pub const talk_bubble = glowing(cell(9, 45));

pub fn strip_cell(s: Strip, frame: u32) u32 {
    const f: u8 = @intCast(frame % s.frames);
    const dx: u8 = if (s.axis_y) 0 else f;
    const dy: u8 = if (s.axis_y) f else 0;
    return @bitCast(Cell{ .tx = s.tx + dx, .ty = s.ty + dy, .flip = s.flip });
}

test "sheet header and emptiness" {
    try std.testing.expectEqual(@as(u32, 208), sheet.w);
    try std.testing.expectEqual(@as(u32, 1216), sheet.h);
    try std.testing.expectEqual(@as(usize, 208 * 1216), sheet.texels.len);
    try std.testing.expectEqual(@as(u32, 1664 / 2), material.w);
    try std.testing.expectEqual(@as(usize, 832 * 1216), material.texels.len);
    comptime {
        std.debug.assert(!tile_empty(1, 0));
        std.debug.assert(tile_empty(14, 1));
        for (0..font.chars.len) |i| std.debug.assert(!tile_empty(i, font.ty));
        std.debug.assert(!tile_empty(9, 45));
    }
}
