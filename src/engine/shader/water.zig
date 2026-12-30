//! the tide over the ground: water, its foam and its colours where the sea stands over the floor

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const fetch = @import("engine:shader/fetch.zig");
const push = @import("engine:shader/push.zig");
const shader_hash = @import("engine:shader/hash.zig");
const ease = @import("engine:ease.zig");
const sprite = @import("engine:shader/sprite.zig");

const floor = @extern(*addrspace(.constant) fetch.Image(u32), .{
    .name = "floor",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = layout.binding_floor } },
});

// palette indices
const ink = 1;
const navy = 3;
const orange = 7;
const blue = 11;
const sky = 13;
const peach = 14;
const snow = 15;

// depths in `layout.Floor`'s unit. where the light water turns dark, and how far the spots of it
// stray from that
const dark_from = 30.0;
const dark_strays = 8.0;
// the ground just over the water is wet
const damp_to = -5.0;
// the ground is uneven by this much, so no shore is a drawn line
const uneven = 1.6;
const uneven_cell = 11.0;
const broad_cell = 90.0;
const fine_cell = 26.0;

// the swell: the water breathes up and down the shore
const swell_ticks = 106;
const swell_high = 0.6;
const swell_step = 6;

const foam_px = 2;
// a shore flatter than this shows no more foam than its line
const foam_deep = 4.0;

const roller_every = 14.0;
const roller_from = 6.0;
const roller_to = 75.0;
const roller_steep = 0.4;

const streak_rows = 3;
const streak_columns = 14;

// the drawn strokes repeat, each row of them moves at its own moment; how many of them show grows
// from the least to the whole share: over the sea with its depth, elsewhere with the px to the bank
const strokes_side = layout.strokes_tiles[1] * layout.tile_px;
const strokes_frames = layout.strokes_tiles[0] / layout.strokes_tiles[1];
const strokes_ranks = 5;
const strokes_ticks = 18;
const share_least = 0.02;
const sea_share = 0.74;
const sea_from = 2.0;
const sea_full = 40.0;
const still_share = 0.72;
const still_full = 44.0;
// the strokes run this far out over the edge of the dark water
const dark_reach = 7.0;

const Mark = enum(u32) { none, stroke, fleck, glint };

/// the corners of the tile a whole px lies in
pub fn corners_at(x: i32, y: i32) u32 {
    const w: i32 = @bitCast(push.pc.map_size & 0xffff);
    const h: i32 = @bitCast(push.pc.map_size >> 16);
    if (x < 0 or y < 0 or x >= w * layout.tile_px or y >= h * layout.tile_px) {
        return 0xffff_ffff;
    }
    const tx: u32 = @as(u32, @bitCast(x)) / layout.tile_px;
    const ty: u32 = @as(u32, @bitCast(y)) / layout.tile_px;
    return fetch.texel(u32, floor, .{ @bitCast(tx), @bitCast(ty) })[0];
}

/// what a px of a tile has of its corners' values: how high its ground stands
pub fn ground(corners: u32, lx: f32, ly: f32) f32 {
    const north_west: f32 = @floatFromInt(corners & 255);
    const north_east: f32 = @floatFromInt(corners >> 8 & 255);
    const south_west: f32 = @floatFromInt(corners >> 16 & 255);
    const south_east: f32 = @floatFromInt(corners >> 24);
    const across = (lx + 0.5) / layout.tile_px;
    const down = (ly + 0.5) / layout.tile_px;
    const north = ease.lerp(north_west, north_east, across);
    const south = ease.lerp(south_west, south_east, across);
    return ease.lerp(north, south, down);
}

fn in_tile(at: i32) f32 {
    return @floatFromInt(@as(u32, @bitCast(at)) % layout.tile_px);
}

/// how deep the water stands over a px of the ground, under 0 on dry land; no swell, no noise
pub fn depth_at(x: i32, y: i32) f32 {
    return push.pc.tide - ground(corners_at(x, y), in_tile(x), in_tile(y));
}

/// the px of a standing sprite that are under water, from its feet up
pub fn dip_of(s: layout.Sprite, shape: sprite.Shape) u32 {
    const at = sprite.at(s);
    const feet_up = layout.get_float(layout.Size, "feet_up", s.size);
    const feet_x = layout.get_float(layout.Size, "feet_x", s.size);
    const x: i32 = @intFromFloat(at[0] + shape.px[0] / 2 + feet_x);
    const y: i32 = @intFromFloat(at[1] + shape.px[1] - feet_up - 1);
    const sunk = depth_at(x, y) * layout.sunk_px;
    if (sunk <= 0) return 0;
    if (sunk > layout.max_dip) return layout.max_dip;
    return @intFromFloat(sunk);
}

fn unit(h: u32) f32 {
    return @as(f32, @floatFromInt(h & 0xffff)) / 0x1_0000;
}

fn knot(column: u32, row: u32) f32 {
    return unit(shader_hash.lowbias32(column *% 0x1F1F_1F1F ^ row *% shader_hash.golden));
}

// smooth spots, 0 to 1, `cell` px apart
fn spots(x: f32, y: f32, cell: f32) f32 {
    const column = @floor(x / cell);
    const row = @floor(y / cell);
    const across = ease.smoothstep(x / cell - column);
    const down = ease.smoothstep(y / cell - row);
    const c: u32 = @intFromFloat(column);
    const r: u32 = @intFromFloat(row);
    const north = ease.lerp(knot(c, r), knot(c + 1, r), across);
    const south = ease.lerp(knot(c, r + 1), knot(c + 1, r + 1), across);
    return ease.lerp(north, south, down);
}

// how far into its swell the water is, whole turns
fn swell_turn() f32 {
    const steps = push.pc.time / swell_step * swell_step;
    return @as(f32, @floatFromInt(steps % (swell_ticks * 1000))) / swell_ticks;
}

const Px = struct {
    corners: u32,
    lx: f32,
    ly: f32,
    x: f32,
    y: f32,
    swell: f32,

    // the depth `dx`, `dy` px beside it, by its own tile's ground
    fn depth(px: Px, dx: f32, dy: f32) f32 {
        const rough = (spots(px.x + dx, px.y + dy, uneven_cell) - 0.5) * 2 * uneven;
        return push.pc.tide + px.swell - rough - ground(px.corners, px.lx + dx, px.ly + dy);
    }

    fn is_foam(px: Px) bool {
        return px.depth(foam_px, 0) <= 0 or px.depth(-foam_px, 0) <= 0 or
            px.depth(0, foam_px) <= 0 or px.depth(0, -foam_px) <= 0;
    }
};

/// what `over` adds to the palette index of a px the tide stands over
pub const under = 16;

/// the palette index at a px of a tile the tide may reach: `index` where the ground lies dry; a
/// creek has its own shore, drawn: no second one inside it
pub fn over(index: u32, is_creek: bool, corners: u32, x: u32, y: u32) u32 {
    const turn = swell_turn();
    const fx: f32 = @floatFromInt(x);
    const fy: f32 = @floatFromInt(y);
    const px: Px = .{
        .corners = corners,
        .lx = @floatFromInt(x % layout.tile_px),
        .ly = @floatFromInt(y % layout.tile_px),
        .x = fx,
        .y = fy,
        .swell = swell_high * @sin(std.math.tau * turn + fx / 60 + fy / 90),
    };
    const depth = px.depth(0, 0);
    if (depth <= damp_to) return index;
    if (depth <= 0) {
        return if (index == peach and is_streak(x, y, depth)) orange else index;
    }
    if (depth < foam_deep and px.is_foam()) return under + if (is_creek) index else snow;

    const broad = spots(fx, fy, broad_cell);
    const fine = spots(fx, fy, fine_cell);
    const dark_at = dark_from + (broad + fine - 1) * dark_strays;
    if (depth > roller_from and depth < roller_to and is_roller(px, turn)) return under + snow;
    const deep = @min(1, @max(0, depth - sea_from) / sea_full);
    const is_dark = depth > dark_at;
    const shown: u32 = switch (mark_at(x, y, share_least + sea_share * deep)) {
        .none => if (is_dark) blue else sky,
        .stroke => if (depth > dark_at - dark_reach and depth >= dark_from - 1) navy else blue,
        .fleck => if (is_dark) ink else navy,
        .glint => if (is_dark) sky else snow,
    };
    return under + shown;
}

/// is a drawn px of a river, a lake or a creek water, its foam too, not its bank
pub fn is_drawn(index: u32) bool {
    return index == sky or index == blue or index == snow;
}

/// the palette index at a px of a river, a lake or a creek, `index` where its edge is drawn;
/// `bank`: how far its tile's corners are from dry land (layout.bank_most)
pub fn still(index: u32, bank: u32, x: u32, y: u32) u32 {
    if (index != sky and index != blue) return index;
    const lx: f32 = @floatFromInt(x % layout.tile_px);
    const ly: f32 = @floatFromInt(y % layout.tile_px);
    const deep = @min(1, ground(bank, lx, ly) / still_full);
    return switch (mark_at(x, y, share_least + still_share * deep)) {
        .none => sky,
        .stroke => blue,
        .fleck => navy,
        .glint => snow,
    };
}

// what of the drawn strokes lies at a px where `share` of them show: the drawing's colours are
// numbers, a run of ranks for each mark (layout.strokes_at)
fn mark_at(x: u32, y: u32, share: f32) Mark {
    const row = y % strokes_side;
    // each repeat down the map lies aside of the one over it: no columns show
    const across = (x + (shader_hash.lowbias32(y / strokes_side) & 0xffff)) % strokes_side;
    const late = shader_hash.lowbias32(row) % strokes_ticks;
    const frame = (push.pc.time + late) / strokes_ticks % strokes_frames;
    const drawn = sprite.sheet_index(
        layout.strokes_at[0] * layout.tile_px + frame * strokes_side + across,
        layout.strokes_at[1] * layout.tile_px + row,
    );
    if (drawn == 0) return .none;
    const rank: f32 = @floatFromInt((drawn - 1) % strokes_ranks);
    if (rank >= share * strokes_ranks) return .none;
    return @fromBackingInt(@intCast(1 + (drawn - 1) / strokes_ranks));
}

// wet sand: strokes as the dry sand has them, closer together towards the water
fn is_streak(x: u32, y: u32, depth: f32) bool {
    if (y % streak_rows != 1) return false;
    const row = y / streak_rows;
    const moved = x + row * 11;
    const h = shader_hash.lowbias32(row *% shader_hash.golden ^ moved / streak_columns);
    const share: u32 = @intFromFloat(8 * (1 - depth / damp_to));
    return h & 7 < share and moved % streak_columns < 4 + (h >> 3 & 7);
}

// long lines along the shore that come in with the swell, broken into stretches
fn is_roller(px: Px, turn: f32) bool {
    if (spots(px.x / 3, px.y, 22) < 0.62) return false;
    // only where the shore runs level: a steep line is a scratch
    const east = ground(px.corners, px.lx + 1, px.ly) - ground(px.corners, px.lx - 1, px.ly);
    const south = ground(px.corners, px.lx, px.ly + 1) - ground(px.corners, px.lx, px.ly - 1);
    if (@abs(east) > roller_steep * @abs(south)) return false;
    const smooth = push.pc.tide - ground(px.corners, px.lx, px.ly);
    const north = push.pc.tide - ground(px.corners, px.lx, px.ly - 1);
    return @floor(smooth / roller_every + turn) != @floor(north / roller_every + turn);
}
