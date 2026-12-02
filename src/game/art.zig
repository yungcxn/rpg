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

comptime {
    if (palette.rgb.len != R.colors) @compileError("the palette and the engine differ in size");
}

pub const ramps: [R.colors]R.Ramp = blk: {
    var out: [R.colors]R.Ramp = undefined;
    for (&out, palette.ramps) |*o, r| {
        o.* = .{ .down = @backingInt(r.down), .up = @backingInt(r.up) };
    }
    break :blk out;
};

pub const warm: [R.colors]R.Index = blk: {
    var out: [R.colors]R.Index = undefined;
    for (&out, palette.warm) |*o, c| o.* = @backingInt(c);
    break :blk out;
};

pub const glow_mask: R.GlowMask = blk: {
    var m: R.GlowMask = 0;
    for (palette.glowing) |c| m |= @as(R.GlowMask, 1) << @backingInt(c);
    break :blk m;
};

// the color modes (key p, ctl colors): the full palette, clamped to the user's 16, to 8.
// each is a palette, ramp and warm table the renderer gets per frame, glow stays per index
pub const Colors = enum(u2) { @"32", @"16", @"8" };
pub const Tables = struct {
    rgb: [R.colors]u32,
    ramps: [R.colors]R.Ramp,
    warm: [R.colors]R.Index,
};
pub const tables = std.enums.EnumArray(Colors, Tables).init(.{
    .@"32" = clamped(clamp_map(.@"32")),
    .@"16" = clamped(clamp_map(.@"16")),
    .@"8" = clamped(clamp_map(.@"8")),
});

// per palette index the index it shows as in mode `c`
fn clamp_map(comptime c: Colors) [R.colors]R.Index {
    var m: [R.colors]R.Index = undefined;
    for (&m, 0..) |*o, i| o.* = @intCast(i);
    if (c == .@"32") return m;
    for (palette.clamp16, 16..) |to, i| m[i] = @backingInt(to);
    if (c == .@"8") for (&m) |*o| {
        o.* = @backingInt(palette.clamp8[o.*]);
    };
    return m;
}

// a color steps down to the first darker color that clamps to another one; warm light gives
// the clamped color's warm look
fn clamped(m: [R.colors]R.Index) Tables {
    var t: Tables = undefined;
    for (0..R.colors) |i| {
        const b = m[i];
        var d = ramps[b].down;
        while (m[d] == b and ramps[d].down != d) d = ramps[d].down;
        t.rgb[i] = palette.rgb[b];
        t.ramps[i] = .{ .down = m[d], .up = m[ramps[b].up] };
        t.warm[i] = m[warm[b]];
    }
    return t;
}

const px_per_texel = R.sheet_px_per_texel;

// true if the sheet tile has no visible pixel (comptime)
pub fn tile_empty(tx: usize, ty: usize) bool {
    if (tile_px % px_per_texel != 0) {
        for (0..tile_px) |y| for (0..tile_px) |x| {
            if (pixel(tx * tile_px + x, ty * tile_px + y) != 0) return false;
        };
        return true;
    }
    const texels_per_row = tile_px / px_per_texel;
    for (0..tile_px) |row| {
        for (0..texels_per_row) |k| {
            const word = (ty * tile_px + row) * sheet_w_texels + tx * texels_per_row + k;
            const off = 8 + word * 4;
            if (std.mem.readInt(u32, sheet_blob[off..][0..4], .little) != 0) return false;
        }
    }
    return true;
}

// the palette index of a sheet pixel, 0 clear
pub fn pixel(x: usize, y: usize) u8 {
    const off = 8 + (y * sheet_w_texels + x / px_per_texel) * 4;
    const t = std.mem.readInt(u32, sheet_blob[off..][0..4], .little);
    const mask = (1 << R.sheet_bits) - 1;
    return @intCast(t >> @intCast(x % px_per_texel * R.sheet_bits) & mask);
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
    std.debug.assert(w <= R.max_sprite_tiles and h <= R.max_sprite_tiles);
    return .{ .x = x, .y = y, .cell = c, .size = @bitCast(Size{ .w = w, .h = h }) };
}

// a sprite whose feet stand `px` above its bottom edge (an overlay hanging below its holder)
pub fn feet_up(s: Sprite, px: u4) Sprite {
    var out = s;
    var size: Size = @bitCast(s.size);
    size.feet_up = px;
    out.size = @bitCast(size);
    return out;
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
// frames side by side (or down with `axis_y`), `w` tiles apart
pub const Strip = struct {
    tx: u8,
    ty: u8,
    frames: u8,
    flip: bool = false,
    axis_y: bool = false,
    w: u8 = 1,
    // tiles high, on the feet of a body 2 tiles high (taller cells give room above it)
    h: u8 = 2,
    // the frames' glowing colors shine at night (the werewolf's eyes)
    glow: bool = false,
};
pub const Strips = std.enums.EnumArray(Dir, Strip);
// the player's attack arcs: each move shows one (Player.arc), its body strips and blades
pub const Arc = enum { swing, back, chop, thrust };

// a character's strips per facing; the player and the werewolf each have one
pub const Look = struct {
    idle: Strips,
    move: Strips,
    roll: Strips,
    swing: Strips,
    hurt: Strips,
    hurt_flash: Strips,
};

pub const player = struct {
    // 3d bodies with the drawn heads pasted on (agent/blender/player.py, rendered by `px
    // rasterize` from agent/art/player/sheet.txt); every facing has its own frames. strips
    // with poses past the 16 px cell sit in 48 px cells (`wide`, rows 15-19), the body in
    // the middle tile: the sprite spreads to both sides of the feet (Player.body)
    pub const idle = std.enums.EnumArray(Dir, Strip).init(.{
        .down = .{ .tx = 57, .ty = 0, .frames = 2 },
        .up = .{ .tx = 59, .ty = 0, .frames = 2 },
        .right = .{ .tx = 61, .ty = 0, .frames = 2 },
        .left = .{ .tx = 63, .ty = 0, .frames = 2 },
    });
    pub const move = std.enums.EnumArray(Dir, Strip).init(.{
        .down = .{ .tx = 33, .ty = 0, .frames = 6 },
        .up = .{ .tx = 39, .ty = 0, .frames = 6 },
        .right = .{ .tx = 45, .ty = 0, .frames = 6 },
        .left = .{ .tx = 51, .ty = 0, .frames = 6 },
    });
    // a sword swing: wind up (crouch, arm back), slash (stride, arm out, the cape trailing),
    // follow through (arm low across), recover
    pub const swing = std.enums.EnumArray(Dir, Strip).init(.{
        .down = wide(0, 15, 4),
        .up = wide(12, 15, 4),
        .right = wide(24, 15, 4),
        .left = wide(36, 15, 4),
    });
    // a flinch while a hit pushes the player back: leaning back, arms up, eyes shut
    pub const hurt = std.enums.EnumArray(Dir, Strip).init(.{
        .down = .{ .tx = 65, .ty = 0, .frames = 1 },
        .up = .{ .tx = 66, .ty = 0, .frames = 1 },
        .right = .{ .tx = 67, .ty = 0, .frames = 1 },
        .left = .{ .tx = 68, .ty = 0, .frames = 1 },
    });
    // the same poses flashing white the moment the hit lands
    pub const hurt_flash = std.enums.EnumArray(Dir, Strip).init(.{
        .down = .{ .tx = 69, .ty = 0, .frames = 1 },
        .up = .{ .tx = 70, .ty = 0, .frames = 1 },
        .right = .{ .tx = 71, .ty = 0, .frames = 1 },
        .left = .{ .tx = 72, .ty = 0, .frames = 1 },
    });
    // the dive roll: launch crouch, a dive head first, over the shoulder, landing crouch,
    // rising (Player.roll_slots holds them); row 19, wide: the dive leaves the 16 px cell
    pub const roll = std.enums.EnumArray(Dir, Strip).init(.{
        .down = wide(0, 19, 5),
        .up = wide(15, 19, 5),
        .right = wide(30, 19, 5),
        .left = wide(45, 19, 5),
    });
    // the other attack arcs, 4 frames like the swing (row 4, wide ones row 17): a backhand
    // rising across, an overhead chop with a stride, a lunging thrust
    pub const arcs = std.enums.EnumArray(Arc, Strips).init(.{
        .swing = swing,
        .back = .init(.{
            .down = wide(0, 17, 4),
            .up = wide(12, 17, 4),
            .right = row4(41),
            .left = row4(45),
        }),
        .chop = .init(.{
            .down = row4(49),
            .up = row4(53),
            .right = wide(24, 17, 4),
            .left = wide(36, 17, 4),
        }),
        .thrust = .init(.{
            .down = wide(48, 17, 4),
            .up = row4(69),
            .right = wide(60, 17, 4),
            .left = wide(72, 17, 4),
        }),
    });

    fn row4(tx: u8) Strip {
        return .{ .tx = tx, .ty = 4, .frames = 4 };
    }

    fn wide(tx: u8, ty: u8, frames: u8) Strip {
        return .{ .tx = tx, .ty = ty, .frames = frames, .w = 3 };
    }

    pub const look: Look = .{
        .idle = idle,
        .move = move,
        .roll = roll,
        .swing = swing,
        .hurt = hurt,
        .hurt_flash = hurt_flash,
    };
};

// the werewolf on the player's feet, centered on the player's sprite: 2x3 tile frames (the
// 2x2 body with room for the ears), rows 26..28 per facing (down 0, up 32, right 64; left
// mirrors right); the pounce leap is wider, 4x3 in rows 29..31 (down 0, up 12, right 24);
// the change 2x2 at 36,52. per facing: idle 2, lope 4, claws 4 (wind up, swipe, follow,
// recover), howl 2 (rear, howl), dash 2, hurt, hurt flash; pounce 3 (crouch, leap, land)
pub const wolf = struct {
    fn strips(at: [3]u8, ty: u8, frames: u8, w: u8) Strips {
        var out: Strips = undefined;
        for (std.enums.values(Dir)) |d| {
            const tx = switch (d) {
                .down => at[0],
                .up => at[1],
                .right, .left => at[2],
            };
            var s: Strip = .{ .tx = tx, .ty = ty, .frames = frames, .w = w, .h = 3, .glow = true };
            s.flip = d == .left;
            out.set(d, s);
        }
        return out;
    }

    fn body(tx: u8, frames: u8) Strips {
        return strips(.{ tx, 32 + tx, 64 + tx }, 26, frames, 2);
    }

    pub const look: Look = .{
        .idle = body(0, 2),
        .move = body(4, 4),
        .swing = body(12, 4),
        .roll = body(24, dash_frames),
        .hurt = body(28, 1),
        .hurt_flash = body(30, 1),
    };
    pub const pounce = strips(.{ 0, 12, 24 }, 29, 3, 4);
    pub const howl = body(20, 2);
    pub const dash_frames = 2;
    // the change, facing down: the player hunching, bulking, fur, the snout, the wolf
    pub const morph = glowing_strip(.{ .tx = 36, .ty = 52, .frames = 5, .w = 2 });

    fn glowing_strip(s: Strip) Strip {
        var out = s;
        out.glow = true;
        return out;
    }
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
// weather (row 43): a tile with two falling streaks; a splash: crown, ring, the ring breaking
// with droplets; two puddle shapes that sparkle like water; leaves (green, rust) tumbling in
// 4 frames: face, turning, edge on, back
pub const weather = struct {
    pub const drop = cell(3, 43);
    pub const splash = [3]u32{ cell(4, 43), cell(5, 43), cell(6, 43) };
    pub const puddle = [2]u32{ shimmering(cell(7, 43)), shimmering(cell(8, 43)) };
    pub const leaf_frames = 4;
    pub const leaf = [2]u8{ 9, 13 };
    pub const leaf_ty = 43;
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
    // left end, middle, right end: a post on each tile, rails joining them
    pub const fence = [3]u32{ cell(7, 55), cell(8, 55), cell(9, 55) };
    pub const ledge = [3]u32{ cell(0, 56), cell(1, 56), cell(2, 56) };
    pub const bridge = [3]u32{ cell(3, 56), cell(4, 56), cell(5, 56) };
    pub const well = cell(4, 57);
    pub const dish = glowing(cell(6, 57));
    // 5x4, drawn by `px shape agent/art/house.txt`
    pub const house = glowing(cell(0, 59));
};

// a sword in a swing, 3x3 overlays centered on the player sprite (it sits at 1,0.5 tiles):
// wind up, slash (crescent smear), contact, follow through, recover. left is the mirrored
// right. one block of 15 x 9 tiles (right, down, up strips 3 tiles apart) per weapon in
// `combat.Weapon` order (rusty, great, saber) and arc, from `px blade` specs (agent/art,
// agent/art/blades); the wolf's claws have one block for every move but the pounce, which
// has its own (agent/art/claws_*.txt, pounce_*.txt)
pub const sword = struct {
    pub const frames = 5;
    const arcs = std.enums.EnumArray(Arc, [3][2]u8).init(.{
        .swing = .{ .{ 0, 65 }, .{ 15, 65 }, .{ 30, 65 } },
        .back = .{ .{ 0, 76 }, .{ 15, 76 }, .{ 30, 76 } },
        .chop = .{ .{ 45, 76 }, .{ 60, 76 }, .{ 75, 76 } },
        .thrust = .{ .{ 0, 85 }, .{ 15, 85 }, .{ 30, 85 } },
    });
    const claws = [2]u8{ 20, 46 };
    pub const pounce = [2]u8{ 74, 46 };

    // top left tile of the block a fighter (`combat.Weapon` as a number) swings in an arc
    pub fn block(fighter: u8, arc: Arc) [2]u8 {
        return if (fighter < 3) arcs.get(arc)[fighter] else claws;
    }

    pub fn right(b: [2]u8) [frames]u32 {
        return strip3(b[0], b[1]);
    }

    pub fn down(b: [2]u8) [frames]u32 {
        return strip3(b[0], b[1] + 3);
    }

    pub fn up(b: [2]u8) [frames]u32 {
        return strip3(b[0], b[1] + 6);
    }

    fn strip3(tx: u8, ty: u8) [frames]u32 {
        var out: [frames]u32 = undefined;
        for (&out, 0..) |*c, i| c.* = glowing(cell(tx + 3 * @as(u8, @intCast(i)), ty));
        return out;
    }
};
// the stamina gauge from the user's capsule pieces (sheet 0,25, copied apart): left cap,
// middles, right cap; the green fill draws over the empty box piece by piece
pub const stamina = struct {
    pub const box = [3]u32{ cell(5, 42), cell(6, 42), cell(7, 42) };
    pub const fill = [3]u32{ cell(8, 42), cell(9, 42), cell(10, 42) };
    // the mana gauge: the same capsule, the fill recolored blue
    pub const mana_fill = [3]u32{ cell(11, 42), cell(12, 42), cell(13, 42) };
    // the wolf gauge: a brown capsule, a red fill shaded purple
    pub const wolf_box = [3]u32{ cell(18, 42), cell(19, 42), cell(20, 42) };
    pub const wolf_fill = [3]u32{ cell(21, 42), cell(22, 42), cell(23, 42) };
    // px each piece takes along the bar
    pub const width = [3]u8{ 5, 3, 5 };
    pub const middles = 8;
    pub const pieces = middles + 2;
};

// the training dummy (row 42, 1x2): a straw man on a post with a painted target, standing,
// leaning away from a hit, swinging back past upright (flip for the other side); straw bits
pub const dummy = struct {
    pub const stand = cell(0, 42);
    pub const lean = cell(1, 42);
    pub const lean_back = cell(2, 42);
    pub const straw = cell(3, 42);
};
// a rogue robot facing right (flip for left), row 41: walk 4 frames (contact, passing with
// the antenna lagging, contact, passing), alert (jolts up, lens wide), wind up 2 frames
// (squashed, leaning back, lens squinting and charging), lunge (stretched, speed lines),
// recover (sunk, lens dim, steam), stagger (knocked back, lens flashing), wreck (on its
// back). the lens and antenna glow
// the rogue robot, a grazer (an old lawn bot gone wild; agent/blender/robot.py): its lamp
// eye glows warm, hot before a lunge, dark when stunned or wrecked
pub const robot = struct {
    // 3x1 tiles at 36,29 (the snout reaches past one tile), centered on the robot
    pub const walk = [4]u32{ wide(36), wide(39), wide(42), wide(45) };
    pub const walk_w = 3;
    pub const alert = r(77);
    pub const windup = [2]u32{ r(78), r(79) };
    pub const lunge = r(80);
    pub const recover = r(81);
    pub const stagger = r(82);
    pub const wreck = r(83);

    fn r(tx: u8) u32 {
        return glowing(cell(tx, 0));
    }

    fn wide(tx: u8) u32 {
        return glowing(cell(tx, 29));
    }
};
// robot innards flying off a hit: a glossy oil drop, a piece of blue shell
pub const oil = cell(14, 42);
pub const scrap = cell(15, 42);
// a spell bolt (2 frames of a shimmering orb) and the nova's ring growing (3x3, 3 frames,
// centered on the caster's middle); the howl's ring the same in red
pub const bolt = [2]u32{ glowing(cell(16, 42)), glowing(cell(17, 42)) };
pub const nova = [3]u32{ glowing(cell(11, 45)), glowing(cell(14, 45)), glowing(cell(17, 45)) };
pub const howl = [3]u32{ cell(11, 55), cell(14, 55), cell(17, 55) };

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
    const dx: u8 = if (s.axis_y) 0 else f * s.w;
    const dy: u8 = if (s.axis_y) f else 0;
    return @bitCast(Cell{ .tx = s.tx + dx, .ty = s.ty + dy, .flip = s.flip, .glow = s.glow });
}

test "sheet header and emptiness" {
    const w_texels: usize = (1664 + px_per_texel - 1) / px_per_texel;
    try std.testing.expectEqual(@as(u32, w_texels), sheet.w);
    try std.testing.expectEqual(@as(u32, 1536), sheet.h);
    try std.testing.expectEqual(@as(usize, w_texels * 1536), sheet.texels.len);
    try std.testing.expectEqual(@as(u32, 1664 / 2), material.w);
    try std.testing.expectEqual(@as(usize, 832 * 1536), material.texels.len);
    comptime {
        @setEvalBranchQuota(100_000);
        std.debug.assert(!tile_empty(1, 0));
        std.debug.assert(tile_empty(14, 1));
        for (0..font.chars.len) |i| std.debug.assert(!tile_empty(i, font.ty));
        std.debug.assert(!tile_empty(9, 45));
    }
}

test "a color mode shows at most its count of colors and steps down only into them" {
    const t = std.testing;
    for (std.enums.values(Colors)) |c| {
        const tb = tables.getPtrConst(c);
        const count = try std.fmt.parseInt(usize, @tagName(c), 10);
        var seen: [R.colors]u32 = undefined;
        var n: usize = 0;
        for (tb.rgb[1..]) |rgb| {
            if (std.mem.indexOfScalar(u32, seen[0..n], rgb) != null) continue;
            seen[n] = rgb;
            n += 1;
        }
        try t.expect(n <= count);
        for (tb.ramps, tb.warm, 0..) |r, w, i| {
            for ([_]usize{ r.down, r.up, w }) |to| try t.expectEqual(tb.rgb[to], palette.rgb[to]);
            if (i > 1) try t.expect(tb.rgb[r.down] != tb.rgb[i] or r.down == i);
        }
    }
    try t.expectEqualSlices(u32, &palette.rgb, &tables.get(.@"32").rgb);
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
        for (0..3) |w| {
            const b = sword.block(@intCast(w), a);
            for (0..sword.frames) |f| for (0..3) |strip| {
                try std.testing.expect(block_drawn(b[0] + 3 * f, b[1] + 3 * strip, 3, 3));
            };
        }
    }
}

test "the wolf's claw blocks: marks on strike, contact and fade, clear on wind up and recover" {
    for ([_][2]u8{ sword.block(3, .swing), sword.pounce }) |b| for (0..3) |strip| {
        for (0..sword.frames) |f| {
            const drawn = block_drawn(b[0] + 3 * f, b[1] + 3 * strip, 3, 3);
            try std.testing.expectEqual(f > 0 and f < sword.frames - 1, drawn);
        }
    };
}

const sheet_rows: u8 = @intCast(1536 / tile_px);

// a frame shows art somewhere in its w x h tiles
fn check_strip(path: []const u8, s: Strip) !void {
    for (0..s.frames) |f| {
        const dx: usize = if (s.axis_y) 0 else f * s.w;
        const dy: usize = if (s.axis_y) f else 0;
        const tx = s.tx + dx;
        const ty = s.ty + dy;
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
