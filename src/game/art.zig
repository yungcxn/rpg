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
pub const chunk = @import("chunk.zig");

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
pub fn tile_empty(tx: usize, ty: usize) bool {
    const texels_per_row = tile_px / 8;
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
    const off = 8 + (y * sheet_w_texels + x / 8) * 4;
    const t = std.mem.readInt(u32, sheet_blob[off..][0..4], .little);
    return @intCast(t >> @intCast(x % 8 * 4) & 0xf);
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

// the wide road and the track (agent/art/ground2/recipe.txt): the user's path tiles with
// quadrants refilled by their own sand, found by the case of each quadrant (nw, ne, sw, se);
// the worn middle (their sparse sand rows) in three ways along x and along y
pub const way = struct {
    // grass on neither side, across y (an edge running along x), across x, both; inside:
    // the diagonal too is road, concave: only the diagonal is grass
    pub const Quad = enum(u8) { inside, along_x, along_y, convex, concave };
    pub const tiles = [_]struct { [4]Quad, u32 }{
        .{ .{ .along_x, .along_x, .inside, .inside }, cell(64, 33) },
        .{ .{ .inside, .inside, .along_x, .along_x }, cell(65, 33) },
        .{ .{ .along_y, .inside, .along_y, .inside }, cell(66, 33) },
        .{ .{ .inside, .along_y, .inside, .along_y }, cell(67, 33) },
        .{ .{ .along_x, .convex, .inside, .along_y }, cell(68, 33) },
        .{ .{ .inside, .along_y, .along_x, .convex }, cell(69, 33) },
        .{ .{ .along_y, .inside, .convex, .along_x }, cell(70, 33) },
        .{ .{ .convex, .along_x, .along_y, .inside }, cell(71, 33) },
        .{ .{ .concave, .inside, .inside, .inside }, cell(72, 33) },
        .{ .{ .inside, .concave, .inside, .inside }, cell(73, 33) },
        .{ .{ .inside, .inside, .concave, .inside }, cell(74, 33) },
        .{ .{ .inside, .inside, .inside, .concave }, cell(75, 33) },
    };
    pub const middle_x = [_]u32{ cell(76, 33), cell(77, 33), cell(78, 33) };
    pub const middle_y = [_]u32{ cell(79, 33), cell(80, 33), cell(81, 33) };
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

// flora from the user's pieces (agent/art/flora: recipe.txt, sheet.txt): their tree recombined
// and in whole ramp swaps, flower patches from their heads, tall plants from their tall grass
// mark that you walk through (flora.zig)
pub const flora = struct {
    pub const Ramp = enum { autumn, gold, blossom, dark };
    // the user's 2x4 tree with its crown in another ramp
    pub const trees = std.enums.EnumArray(Ramp, u32).init(.{
        .autumn = swaying(cell(40, 54)),
        .gold = swaying(cell(42, 54)),
        .blossom = swaying(cell(44, 54)),
        .dark = swaying(cell(46, 54)),
    });
    // their crown on the root flare (2x3), the same in gold; a tall one (2x5); a broad oak:
    // two trunks grown into one under three crowns (3x5)
    pub const short = swaying(cell(48, 54));
    pub const short_gold = swaying(cell(50, 54));
    pub const tall = swaying(cell(52, 54));
    pub const broad = swaying(cell(54, 54));

    pub const Mix = enum { meadow, poppy, buttercup, lavender };
    // per mix four patches lying flat, 2 tiles high: 4, 4, 3 and 2 wide
    pub const patch_w = [4]u8{ 4, 4, 3, 2 };
    pub fn patch(m: Mix, i: usize) u32 {
        const at = [4][2]u8{ .{ 35, 46 }, .{ 48, 46 }, .{ 61, 46 }, .{ 35, 48 } };
        const off = [4]u8{ 0, 4, 8, 11 };
        const base = at[@backingInt(m)];
        return swaying(cell(base[0] + off[i], base[1]));
    }

    pub const Plant = enum(u8) { none, wheat, reeds, foxglove };
    // a tall plant, 1x2 on its tile: standing variants, parted (someone in it), leaning
    // right (someone beside it; flipped for the left), the leg overlay's two step frames
    pub const Tall = struct { stand: []const u32, parted: u32, lean: u32, front: [2]u32 };
    pub const tall_plants = std.enums.EnumArray(Plant, Tall).init(.{
        .none = undefined,
        .wheat = plant(48, 3, 35),
        .reeds = plant(53, 2, 37),
        .foxglove = plant(57, 2, 39),
    });
    fn plant(comptime tx: u8, comptime n: u8, comptime front_tx: u8) Tall {
        const stand = comptime blk: {
            var s: [n]u32 = undefined;
            for (&s, 0..) |*c, i| c.* = swaying(cell(tx + i, 48));
            break :blk s;
        };
        return .{
            .stand = &stand,
            .parted = swaying(cell(tx + n, 48)),
            .lean = swaying(cell(tx + n + 1, 48)),
            .front = .{ swaying(cell(front_tx, 50)), swaying(cell(front_tx + 1, 50)) },
        };
    }
    // every tall plant cell lies in this sheet rect (tx0, ty0, tx1, ty1 inclusive)
    pub const tall_rect = [4]u8{ 48, 48, 60, 48 };
};

// big flowers at the user's sunflower size, standing and swaying as it does (agent/art/flora2):
// its stem and leaves under new heads, or its own head in another ramp; 3 frames each
pub const blooms = struct {
    pub const Kind = enum(u8) {
        marguerite,
        coneflower,
        poppy,
        allium,
        hollyhock,
        foxglove,
        lupin,
        iris,
    };
    pub fn of(k: Kind) u32 {
        return swaying(anim(20 + 3 * @backingInt(k), 58, 3, 30, false));
    }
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
// the player's blade arcs: a move's motion shows one (Player.poses), its body strips and blades
pub const Arc = enum { swing, back, chop, thrust, sweep, stab };

// a form's strips per facing (`swing`: its plain strike; Player.poses has the motions);
// `steps`: the walk and run frames a foot comes down on, the left foot first
pub const Look = struct {
    idle: Strips,
    move: Strips,
    run: Strips,
    roll: Strips,
    swing: Strips,
    hurt: Strips,
    hurt_flash: Strips,
    steps: [2]u8,
};

pub const player = struct {
    // 3d bodies with the drawn heads pasted on (agent/blender/player.py, rendered by `px
    // rasterize` from agent/art/player/sheet.txt); every facing has its own frames. strips
    // with poses past the 16 px cell sit in 48 px cells (`wide`, rows 11-18), the body in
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
    // the run (cmu 09_01): per step stance, push off, flight; leaning, the cape flaring
    pub const run = std.enums.EnumArray(Dir, Strip).init(.{
        .down = wide(10, 11, 6),
        .up = wide(28, 11, 6),
        .right = wide(46, 11, 6),
        .left = wide(64, 11, 6),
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
    // the user's tuck roll: crouch, the ball turning along the ground, unroll, rise; 9
    // frames at 3 ticks, drawn in 16 px cells (row 39); left is the mirrored right roll
    pub const roll = std.enums.EnumArray(Dir, Strip).init(.{
        .down = .{ .tx = 9, .ty = 39, .frames = 9 },
        .up = .{ .tx = 0, .ty = 39, .frames = 9 },
        .right = .{ .tx = 18, .ty = 39, .frames = 9 },
        .left = .{ .tx = 18, .ty = 39, .frames = 9, .flip = true },
    });
    // the other attack arcs, 4 frames like the swing (row 4, wide ones rows 13 and 17): a
    // backhand rising across, an overhead chop with a stride, a lunging thrust, the second
    // heavy's wide flat sweep, the saber's fencing stab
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
        .sweep = .init(.{
            .down = wide(8, 13, 4),
            .up = wide(20, 13, 4),
            .right = wide(32, 13, 4),
            .left = wide(44, 13, 4),
        }),
        .stab = .init(.{
            .down = wide(56, 13, 4),
            .up = wide(68, 13, 4),
            .right = wide(80, 13, 4),
            .left = wide(92, 13, 4),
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
        .run = run,
        .roll = roll,
        .swing = swing,
        .hurt = hurt,
        .hurt_flash = hurt_flash,
        // the weight coming down after each contact (player.py walk_pose "down", bob -0.6)
        .steps = .{ 1, 4 },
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
        .run = body(4, 4),
        .swing = body(12, 4),
        .roll = body(24, dash_frames),
        .hurt = body(28, 1),
        .hurt_flash = body(30, 1),
        // the lope's low frames, each lead paw down (wolf.py lope pose 0, bob -0.6)
        .steps = .{ 0, 2 },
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

// the one font (agent/art/ui/font_b.txt, baked by `px font`): mixed case, cap 7, x-height
// 5, descenders 2, one cell per glyph at the cell's top left, a row per face: plain, bold
// (agent/art/ui/font_b_bold.txt redraws the glyphs whose counters closed) and cursive
// (sheared, drawn `cursive_lead` px left of the pen) in snow with an ink shadow, gild
// (bold in sand) and dark (navy, no shadow, on sand labels and sky keys)
pub const font = struct {
    pub const chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789.,!?'-:+";
    pub const Face = enum { plain, bold, cursive, gild, dark };
    pub const rows = std.enums.EnumArray(Face, u8).init(.{
        .plain = 44,
        .bold = 19,
        .cursive = 20,
        .gild = 95,
        .dark = 94,
    });
    pub const line = 12;
    pub const cap = 7;
    pub const descender = 2;
    pub const space = 3;
    pub const cursive_lead = 1;
    // drawn px width of each glyph: upright (plain, dark, the cursive pen), bold (gild) and
    // cursive (with its lean)
    pub const upright = widths(.plain);
    pub const cursive = widths(.cursive);
    pub const bold = widths(.bold);

    fn widths(face: Face) [chars.len]u8 {
        @setEvalBranchQuota(1_000_000);
        var out: [chars.len]u8 = undefined;
        for (&out, 0..) |*w, i| {
            w.* = 0;
            for (0..tile_px) |y| for (0..tile_px) |x| {
                const p = pixel(i * tile_px + x, @as(usize, rows.get(face)) * tile_px + y);
                if (p > 1) w.* = @max(w.*, x + 1);
            };
        }
        return out;
    }
};

pub fn glyph_index(ch: u8) ?u8 {
    const i = std.mem.indexOfScalar(u8, font.chars, ch) orelse return null;
    return @intCast(i);
}

pub fn glyph(i: u8, face: font.Face) u32 {
    return cell(i, font.rows.get(face));
}

pub fn is_glyph(c: u32) bool {
    const at: Cell = @bitCast(c);
    for (font.rows.values) |row| if (at.ty == row and at.tx < font.chars.len) return true;
    return false;
}

// ui windows (agent/art/ui/pieces, row 45 from col 41): an enamel plate of any even size
// from overlapping pieces: a top band (rows 0-5; its rim glinting), a bottom band (rows
// 8-13 of its cells, a 2 px checker shadow below), the middle in rows of 16, 4 or 2 px
// (left edge, fill, right edge with the shadow); right pieces sit 14 px before the right
// edge. the signal line a window opens from, label tabs (sand, red for people) and
// keycaps from end pieces 4 px wide and middles 8 px wide.
pub const plate = struct {
    pub const top = row3(41);
    pub const glint = row3(44);
    pub const bottom = row3(47);
    pub const middle_px = [3]u8{ 16, 4, 2 };
    pub const middle = [3][3]u32{ row3(50), row3(53), row3(56) };
    pub const band = 6;
    pub const right_in = 14;
    pub const min_h = 2 * band;
    pub const line = row3(59);
    pub const tab = row3(62);
    pub const tab_red = row3(65);
    pub const key = row3(68);
    pub const end_px = 4;
    pub const mid_px = 8;
    pub const tab_h = 13;
    pub const key_h = 10;

    fn row3(tx: u8) [3]u32 {
        return .{ cell(tx, 45), cell(tx + 1, 45), cell(tx + 2, 45) };
    }
};
// the bag cursor's corner brackets (top left, top right, bottom left, bottom right), 5 px
pub const cursor = [4]u32{ cell(71, 45), cell(72, 45), cell(73, 45), cell(74, 45) };
pub const cursor_px = 5;
// machine static ahead of typed text, blue noise in the x-height rows
pub const static = [4]u32{ cell(75, 45), cell(76, 45), cell(77, 45), cell(78, 45) };
// a 1 px blue rule
pub const separator = cell(79, 45);
pub const heart_flash = cell(80, 45);
pub const heart_chips = [2]u32{ cell(81, 45), cell(82, 45) };
// the hud's weapon sign per class in `combat.Weapon` order (rusty, great, saber): the icon,
// half turned, edge on (the flip on a swap; agent/art/ui/pieces/weapon_*.txt)
pub const weapon_sign = [3][3]u32{
    .{ cell(83, 45), cell(84, 45), cell(85, 45) },
    .{ cell(86, 45), cell(87, 45), cell(88, 45) },
    .{ cell(89, 45), cell(90, 45), cell(91, 45) },
};
// pad glyphs (agent/art/ui/pieces/pad_*.txt; rows 84-85 from col 90): playstation buttons
// 9 px high like the keycaps, drawn from the cell's top left; named as pad.Control
pub const pad = struct {
    pub const cross = cell(90, 84);
    pub const circle = cell(91, 84);
    pub const square = cell(92, 84);
    pub const triangle = cell(93, 84);
    pub const l1 = cell(94, 84);
    pub const r1 = cell(95, 84);
    pub const l2 = cell(96, 84);
    pub const r2 = cell(97, 84);
    pub const share = cell(90, 85);
    pub const options = cell(91, 85);
    pub const stick = cell(92, 85);
    pub const dpad_up = cell(93, 85);
    pub const dpad_down = cell(94, 85);
    pub const dpad_left = cell(95, 85);
    pub const dpad_right = cell(96, 85);

    // drawn px width of a glyph
    pub fn width(c: u32) u8 {
        @setEvalBranchQuota(100_000);
        const at: Cell = @bitCast(c);
        var w: u8 = 0;
        for (0..tile_px) |y| for (0..tile_px) |x| {
            const p = pixel(@as(usize, at.tx) * tile_px + x, @as(usize, at.ty) * tile_px + y);
            if (p != 0) w = @max(w, @as(u8, @intCast(x + 1)));
        };
        return w;
    }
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
};

// houses rendered whole by agent/blender/house.py (px rasterize ... relief: their elevation
// and normals come from the render), placed as stamps; door: the door's column in the
// bottom row; windows: lit at night
pub const House = struct { stamp: Stamp, door: u8, windows: []const Window };
// a window's glass lit from inside (house.py LIT): a glowing overlay of `tiles` tiles high
// at sheet tile tx, ty, its top left x, y px in the stamp; its warm light stands on the
// wall's ground line light[0], light[1] (stamp px), light[2] px up (the glass's middle),
// reaching `radius` px (the light lifts every surface it reaches, the roof over it too: a
// low eave close above the glass wants a short reach)
pub const Window = struct {
    tx: u8,
    ty: u8,
    tiles: u8 = 1,
    x: u8,
    y: u8,
    light: [3]u8,
    radius: u8 = 26,
};
pub const houses = struct {
    // the thatched cottage over a timber frame and plaster, the dark straw
    pub const a: House = .{
        .stamp = .{ .tx = 80, .ty = 55, .w = 8, .h = 8 },
        .door = 4,
        .windows = &.{
            .{ .tx = 79, .ty = 3, .x = 27, .y = 100, .light = .{ 35, 127, 19 }, .radius = 14 },
            .{ .tx = 79, .ty = 3, .x = 87, .y = 100, .light = .{ 95, 127, 19 }, .radius = 14 },
        },
    };
    // the slate cottage over fieldstone, the user's cliff px on its stones and chimneys
    pub const b: House = .{
        .stamp = .{ .tx = 62, .ty = 54, .w = 7, .h = 8 },
        .door = 3,
        .windows = &.{
            .{ .tx = 76, .ty = 3, .tiles = 2, .x = 18, .y = 94, .light = .{ 26, 127, 16 } },
            .{ .tx = 76, .ty = 3, .tiles = 2, .x = 78, .y = 94, .light = .{ 86, 127, 16 } },
            .{ .tx = 77, .ty = 3, .x = 20, .y = 54, .light = .{ 28, 115, 53 } },
            .{ .tx = 77, .ty = 3, .x = 76, .y = 54, .light = .{ 84, 115, 53 } },
        },
    };
    // the farmhouse of old world parts: corrugated sheets, a solar panel, a stovepipe, a
    // woodshed
    pub const c: House = .{
        .stamp = .{ .tx = 69, .ty = 55, .w = 10, .h = 7 },
        .door = 3,
        .windows = &.{
            .{ .tx = 78, .ty = 3, .x = 18, .y = 85, .light = .{ 26, 111, 18 } },
            .{ .tx = 78, .ty = 3, .x = 78, .y = 85, .light = .{ 86, 111, 18 } },
        },
    };
    // the barn, its gable end to the viewer: boards on a stone plinth, a red double door, an
    // open hay loft, slates
    pub const barn: House = .{
        .stamp = .{ .tx = 89, .ty = 55, .w = 8, .h = 10 },
        .door = 4,
        .windows = &.{},
    };
};

// a sword in a swing, 3x3 overlays centered on the player sprite (it sits at 1,0.5 tiles):
// wind up, slash (crescent smear), contact, follow through, recover. left is the mirrored
// right. one block of 15 x 9 tiles (right, down, up strips 3 tiles apart) per weapon class
// in `combat.Weapon` order (rusty, great, saber, claws) and arc, from `px blade` specs
// (agent/art, agent/art/blades); the claws have one block for every arc, the pounce its own
// (agent/art/claws_*.txt, pounce_*.txt). the sweep is the sword's and greatsword's, the stab
// the saber's (no move of the others shows it: their thrust and swing blocks stand in)
pub const sword = struct {
    pub const frames = 5;
    const Blocks = std.enums.EnumArray(Arc, [2]u8);
    const classes = [_]Blocks{
        blade(0, .{ 36, 35 }, .{ 0, 85 }),
        blade(15, .{ 51, 35 }, .{ 15, 85 }),
        blade(30, .{ 30, 65 }, .{ 66, 35 }),
        .initFill(.{ 20, 46 }),
    };
    pub const pounce = [2]u8{ 74, 46 };

    fn blade(tx: u8, sweep: [2]u8, stab: [2]u8) Blocks {
        return .init(.{
            .swing = .{ tx, 65 },
            .back = .{ tx, 76 },
            .chop = .{ 45 + tx, 76 },
            .thrust = .{ tx, 85 },
            .sweep = sweep,
            .stab = stab,
        });
    }

    // top left tile of the block a weapon class (`combat.Weapon` as a number) swings in an arc
    pub fn block(class: u8, arc: Arc) [2]u8 {
        return classes[class].get(arc);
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
    // the stamina bar per px (agent/art/ui/pieces, row 44 from col 70): fill px per piece
    // (the left cap's starts 1 px in), the fill and the sand lag trail cut to their first
    // 1..n-1 px ([kind][px - 1]), the whole trail pieces, the capsule outlined red
    pub const fill_px = [3]u8{ 4, 3, 4 };
    pub const fill_in = [3]u8{ 1, 0, 0 };
    pub const fill_total = fill_px[0] + middles * fill_px[1] + fill_px[2];
    pub const fill_cut = cuts(70);
    pub const trail = [3]u32{ cell(78, 44), cell(79, 44), cell(80, 44) };
    pub const trail_cut = cuts(81);
    pub const red_box = [3]u32{ cell(89, 44), cell(90, 44), cell(91, 44) };

    fn cuts(tx: u8) [3][3]u32 {
        var out: [3][3]u32 = @splat(@splat(empty));
        var at = tx;
        for (&out, fill_px) |*kind, n| for (kind[0 .. n - 1]) |*c| {
            c.* = cell(at, 44);
            at += 1;
        };
        return out;
    }
};

// the training dummy (row 42, 1x2): a straw man on a post with a painted target, standing,
// leaning away from a hit, swinging back past upright (flip for the other side); straw bits
pub const dummy = struct {
    pub const stand = cell(0, 42);
    pub const lean = cell(1, 42);
    pub const lean_back = cell(2, 42);
    pub const straw = cell(3, 42);
};
// the rogue robot, a grazer (an old lawn bot gone wild; agent/blender/robot.py), facing
// right (flip for left): its lamp eye glows warm, hot before a lunge, dark when stunned or
// wrecked. every frame is 3x1 tiles centered on the robot (the snout and the wreck's feeler
// reach past one tile): the walk at 36,29, the rest in row 1 from 77
pub const robot = struct {
    pub const walk = [4]u32{ at(36, 29), at(39, 29), at(42, 29), at(45, 29) };
    pub const w = 3;
    pub const alert = at(77, 1);
    pub const windup = [2]u32{ at(80, 1), at(83, 1) };
    pub const lunge = at(86, 1);
    pub const recover = at(89, 1);
    pub const stagger = at(92, 1);
    pub const wreck = at(95, 1);

    fn at(tx: u8, ty: u8) u32 {
        return glowing(cell(tx, ty));
    }
};
// the wreck crab (agent/blender/crab.py, agent/art/crab/sheet.txt): 4x2 tile cells centered
// on its body, its feet `feet_up` px over the cell's bottom, its lamp eyes glowing; facings
// down, up, right (left mirrors right). per facing: walk 4, idle 2 (the alert too), jab 4,
// clamp 4 (one snap frame for both snaps), hurt 3 (the hit, a dazed sway); facing free: the
// spin 4 (tucked facing down, right, up, left: the guard), on its back 2, the death 3
pub const crab = struct {
    pub const w = 4;
    pub const feet_up = 7;
    pub const walk = strips(.{ .{ 48, 86 }, .{ 64, 86 }, .{ 80, 86 } }, 4);
    pub const idle = strips(.{ .{ 96, 86 }, .{ 96, 88 }, .{ 88, 92 } }, 2);
    pub const jab = strips(.{ .{ 48, 88 }, .{ 64, 88 }, .{ 80, 88 } }, 4);
    pub const clamp = strips(.{ .{ 48, 90 }, .{ 64, 90 }, .{ 48, 92 } }, 4);
    pub const hurt = strips(.{ .{ 80, 90 }, .{ 92, 90 }, .{ 64, 92 } }, 3);
    pub const spin = one(48, 33, 4);
    pub const back = one(96, 92, 2);
    pub const death = one(76, 92, 3);
    pub const Jab = enum(u8) { wind, shiver, snap, recover };
    pub const Clamp = enum(u8) { wind, snap, gap, recover };
    pub const Hurt = enum(u8) { hit, dazed };

    fn one(tx: u8, ty: u8, frames: u8) Strip {
        return .{ .tx = tx, .ty = ty, .frames = frames, .w = w, .glow = true };
    }

    fn strips(at: [3][2]u8, frames: u8) Strips {
        var out: Strips = undefined;
        for (std.enums.values(Dir)) |d| {
            const a = at[@min(@backingInt(d), 2)];
            var s = one(a[0], a[1], frames);
            s.flip = d == .left;
            out.set(d, s);
        }
        return out;
    }
};
// the collie (agent/blender/collie.py look b, agent/art/collie/sheet.txt): 4x2 tile cells as
// the crab's, its lamp glowing; facings down, up, right (left mirrors right). per facing: trot
// 4, the herding crouch 2 (the nip's tell, its shiver), the nip 2 (dart, recover), the drive 3
// (its roll only wind up, two gallop frames), hurt 2 (hit, dazed), the whistle 2 (lamp on,
// off: the alert and the call's blinks); facing free: the death 3
pub const collie = struct {
    pub const w = crab.w;
    pub const feet_up = 7;
    pub const trot = strips(.{ .{ 8, 22 }, .{ 68, 22 }, .{ 32, 24 } }, 4);
    pub const crouch = strips(.{ .{ 24, 22 }, .{ 96, 22 }, .{ 48, 24 } }, 2);
    pub const nip = strips(.{ .{ 32, 22 }, .{ 8, 24 }, .{ 56, 24 } }, 2);
    pub const drive = strips(.{ .{ 40, 22 }, .{ 84, 22 }, .{ 64, 24 } }, 3);
    pub const hurt = strips(.{ .{ 52, 22 }, .{ 16, 24 }, .{ 76, 24 } }, 2);
    pub const whistle = strips(.{ .{ 60, 22 }, .{ 24, 24 }, .{ 84, 24 } }, 2);
    pub const death = crab.one(92, 24, 3);
    pub const Nip = enum(u8) { dart, recover };
    pub const Drive = enum(u8) { wind, gallop };
    pub const Hurt = enum(u8) { hit, dazed };
    pub const Whistle = enum(u8) { lit, dark };
    const strips = crab.strips;
};

// the banger (agent/blender/banger.py look b, agent/art/banger/sheet.txt): the crab's cells,
// facings down, up, right (left mirrors right), the horn pointing the facing. per facing:
// walk 4, hiss 2 (braced: also its stand; the snow lamp), bang 2 (the bang; the vent: also
// its sleep), shove 2 (the cock, the kick), hurt 1; facing free: the quarter turn from down
// to right and from right to up 3 each (mirrored or reversed for the rest), toppled 2, the
// death 3 (cracked and hissing 2, the wreck)
pub const banger = struct {
    pub const w = crab.w;
    pub const feet_up = 4;
    pub const walk = crab.strips(.{ .{ 0, 74 }, .{ 16, 74 }, .{ 32, 74 } }, 4);
    pub const hiss = crab.strips(.{ .{ 48, 74 }, .{ 56, 74 }, .{ 64, 74 } }, 2);
    pub const bang = crab.strips(.{ .{ 48, 29 }, .{ 56, 29 }, .{ 64, 29 } }, 2);
    pub const shove = crab.strips(.{ .{ 72, 29 }, .{ 80, 29 }, .{ 88, 29 } }, 2);
    pub const hurt = crab.strips(.{ .{ 72, 74 }, .{ 96, 29 }, .{ 100, 29 } }, 1);
    pub const turn_down_right = crab.one(5, 33, 3);
    pub const turn_right_up = crab.one(17, 33, 3);
    pub const topple = crab.one(29, 33, 2);
    pub const death = crab.one(37, 33, 3);
    pub const Hiss = enum(u8) { braced, snow };
    pub const Bang = enum(u8) { bang, vent };
    pub const Shove = enum(u8) { cock, kick };
};
// the survey tripod (agent/blender/tripod.py, agent/art/tripod/sheet.txt): 3x3 tile cells, its
// feet 4 px over the cell's bottom. its legs are facing free: the walk 3 (the front, back right
// and back left leg swinging), planted 1, toppled 2, the death 3 and folded asleep 1 (these
// with the head); per facing the kick 2 (lift, stab) and the head drawn over the legs in the
// same cell 3 (idle, drooped cooling, hurt); left mirrors right. the lens core is the game's
// dot in the state's color
pub const tripod = struct {
    pub const w = 3;
    pub const feet_up = 4;
    pub const walk = one(60, 3, 3);
    pub const plant = one(82, 3, 1);
    // its stance is three quarter: the kick left is its own shot, not the right mirrored
    pub const kick = Strips.init(.{
        .down = one(85, 3, 2),
        .up = one(91, 3, 2),
        .right = one(97, 3, 2),
        .left = one(66, 7, 2),
    });
    pub const topple = one(73, 6, 2);
    pub const death = one(79, 6, 3);
    pub const fold = one(97, 6, 1);
    pub const head = strips(.{ .{ 88, 6 }, .{ 48, 7 }, .{ 57, 7 } }, 3);
    pub const Kick = enum(u8) { lift, stab };
    pub const Head = enum(u8) { idle, droop, hurt };

    fn one(tx: u8, ty: u8, frames: u8) Strip {
        return .{ .tx = tx, .ty = ty, .frames = frames, .w = w, .h = 3 };
    }

    fn strips(at: [3][2]u8, frames: u8) Strips {
        var out: Strips = undefined;
        for (std.enums.values(Dir)) |d| {
            const a = at[@min(@backingInt(d), 2)];
            var s = one(a[0], a[1], frames);
            s.flip = d == .left;
            out.set(d, s);
        }
        return out;
    }

    // the beam chunk of color `c` (chunk.colors) rising `r` (flat: down as x goes right;
    // steep: right as y goes down); flipped it rises the other way, glowing
    pub fn chunk_cell(c: usize, r: u32, steep: bool, flip: bool) u32 {
        const at = cell(@intCast(chunk.tx + r), @intCast(chunk.ty + 2 * c + @intFromBool(steep)));
        var out: Cell = @bitCast(glowing(at));
        out.flip = flip;
        return @bitCast(out);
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

// the debug view's lines (debug.zig), a cell per palette color: row 2 from col 64 a 16 px
// row along the cell's top, from col 80 a 16 px column along its left
pub fn debug_line(c: palette.Color, down: bool) u32 {
    const first: u8 = if (down) 80 else 64;
    return cell(first + @backingInt(c), 2);
}

pub fn strip_cell(s: Strip, frame: u32) u32 {
    const f: u8 = @intCast(frame % s.frames);
    const dx: u8 = if (s.axis_y) 0 else f * s.w;
    const dy: u8 = if (s.axis_y) f else 0;
    return @bitCast(Cell{ .tx = s.tx + dx, .ty = s.ty + dy, .flip = s.flip, .glow = s.glow });
}

test "sheet header and emptiness" {
    try std.testing.expectEqual(@as(u32, 208), sheet.w);
    try std.testing.expectEqual(@as(u32, 1536), sheet.h);
    try std.testing.expectEqual(@as(usize, 208 * 1536), sheet.texels.len);
    try std.testing.expectEqual(@as(u32, 1664 / 2), material.w);
    try std.testing.expectEqual(@as(usize, 832 * 1536), material.texels.len);
    comptime {
        std.debug.assert(!tile_empty(1, 0));
        std.debug.assert(tile_empty(14, 1));
        std.debug.assert(!tile_empty(9, 45));
    }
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
