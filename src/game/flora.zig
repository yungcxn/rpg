// tall plants you walk through (wheat, reeds, foxgloves; kb/design.txt m6 world decisions):
// the plant each tile shows, and around the player wading in them the stalks part (the one
// they stand in bends apart behind them, its row neighbors bend away) while a low band of
// stalks hides their legs, stepping with the walk (alttp's tall grass).
const std = @import("std");
const art = @import("art.zig");

const Plant = art.flora.Plant;
const tile_px = art.tile_px;

// a plant stands 1x2 on its tile (its top tile over the row behind), whole px aside so a
// field breaks its grid (less than half a tile: the tile stays readable from the x)
const most_nudge = 2;

fn hash(tx: i32, ty: i32) u32 {
    var v = @as(u32, @bitCast(tx)) *% 374761393 +% @as(u32, @bitCast(ty)) *% 668265263;
    v = (v ^ (v >> 13)) *% 1274126177;
    return v ^ (v >> 16);
}

// the plant's sprite on tile tx, ty as the world places it
pub fn stand(kind: Plant, tx: i32, ty: i32) art.Sprite {
    const cells = art.flora.tall_plants.get(kind).stand;
    const r = hash(tx, ty);
    const nudge: i32 = @as(i32, @intCast(r % (2 * most_nudge + 1))) - most_nudge;
    const x: f32 = @floatFromInt(tx * tile_px + nudge);
    const y: f32 = @floatFromInt((ty - 1) * tile_px);
    return art.sprite(x, y, cells[(r >> 8) % cells.len], 1, 2);
}

// someone wading: the tile under their feet and what grows there
pub const Wade = struct {
    tx: i32,
    ty: i32,
    kind: Plant,

    pub const none: Wade = .{ .tx = -1, .ty = -1, .kind = .none };
};

pub fn wade_at(tall: []const Plant, map_w: usize, foot: [2]f32) Wade {
    if (foot[0] < 0 or foot[1] < 0) return .none;
    const tx: usize = @intFromFloat(foot[0] / tile_px);
    const ty: usize = @intFromFloat(foot[1] / tile_px);
    if (tx >= map_w or ty * map_w + tx >= tall.len) return .none;
    const kind = tall[ty * map_w + tx];
    if (kind == .none) return .none;
    return .{ .tx = @intCast(tx), .ty = @intCast(ty), .kind = kind };
}

fn is_tall(c: u32) bool {
    const cl: art.Cell = @bitCast(c);
    const r = art.flora.tall_rect;
    return cl.tx >= r[0] and cl.tx <= r[2] and cl.ty >= r[1] and cl.ty <= r[3];
}

// the tile a placed plant stands on (its nudge is under half a tile)
fn tile_of(s: art.Sprite) [2]i32 {
    const tx: i32 = @intFromFloat(@round(s.x / tile_px));
    const ty: i32 = @intFromFloat(@round(s.y / tile_px) + 1);
    return .{ tx, ty };
}

// a world prop as drawn while `w` wades: null for the plant they stand in (drawn parted
// behind them, `parted`), its row neighbors bent away from them, everything else as is
pub fn shown(prop: art.Sprite, w: Wade) ?art.Sprite {
    if (w.kind == .none or !is_tall(prop.cell)) return prop;
    const t = tile_of(prop);
    if (t[1] != w.ty) return prop;
    if (t[0] == w.tx) return null;
    if (@abs(t[0] - w.tx) != 1) return prop;
    var out = prop;
    var c: art.Cell = @bitCast(lean_of(prop.cell));
    c.flip = t[0] < w.tx;
    out.cell = @bitCast(c);
    return out;
}

fn lean_of(c: u32) u32 {
    for (std.enums.values(Plant)) |k| {
        if (k == .none) continue;
        const p = art.flora.tall_plants.get(k);
        for (p.stand) |s| if (s == c) return p.lean;
    }
    return c;
}

// the plant `w` stands in, bent apart around them
pub fn parted(w: Wade) art.Sprite {
    var s = stand(w.kind, w.tx, w.ty);
    s.cell = art.flora.tall_plants.get(w.kind).parted;
    return s;
}

// the band of stalks over the legs of a body `tiles` wide whose sprite's left edge is `x`
// and feet are at `feet_y`, frame `step` of the walk's two steps
pub fn front(w: Wade, x: f32, feet_y: f32, step: u1) art.Sprite {
    const c = art.flora.tall_plants.get(w.kind).front[step];
    return art.sprite(x, feet_y - tile_px, c, 1, 1);
}

test "the plant you stand in parts, its row neighbors lean away, the rest stands" {
    const t = std.testing;
    const w: Wade = .{ .tx = 10, .ty = 7, .kind = .wheat };
    try t.expect(shown(stand(.wheat, 10, 7), w) == null);
    const right = shown(stand(.wheat, 11, 7), w).?;
    const left = shown(stand(.wheat, 9, 7), w).?;
    const lean = art.flora.tall_plants.get(.wheat).lean;
    var rc: art.Cell = @bitCast(right.cell);
    const lc: art.Cell = @bitCast(left.cell);
    try t.expect(!rc.flip and lc.flip);
    rc.flip = false;
    try t.expectEqual(lean, @as(u32, @bitCast(rc)));
    const below = stand(.wheat, 10, 8);
    try t.expectEqual(below, shown(below, w).?);
    const far = stand(.wheat, 12, 7);
    try t.expectEqual(far, shown(far, w).?);
    // not wading: untouched
    try t.expectEqual(stand(.wheat, 10, 7), shown(stand(.wheat, 10, 7), .none).?);
}

test "every placed plant maps back to its tile, nudged at most 2 px" {
    for (0..40) |i| {
        const tx: i32 = @intCast(i * 7 % 96);
        const ty: i32 = @intCast(1 + i * 5 % 62);
        for ([_]Plant{ .wheat, .reeds, .foxglove }) |k| {
            const s = stand(k, tx, ty);
            try std.testing.expectEqual([2]i32{ tx, ty }, tile_of(s));
            try std.testing.expect(@abs(s.x - @as(f32, @floatFromInt(tx * tile_px))) <= most_nudge);
            try std.testing.expect(is_tall(s.cell));
        }
    }
}

// the lowest tile of a sprite cell `h` tiles high shows art
fn drawn(c: u32, h: u8) bool {
    const cl: art.Cell = @bitCast(c);
    return !art.tile_empty(cl.tx, cl.ty + h - 1);
}

test "every flora cell shows art" {
    const f = art.flora;
    for (f.trees.values) |c| try std.testing.expect(drawn(c, 4));
    for ([_]u32{ f.short, f.short_gold }) |c| try std.testing.expect(drawn(c, 3));
    for ([_]u32{ f.tall, f.broad }) |c| try std.testing.expect(drawn(c, 5));
    for (std.enums.values(f.Mix)) |m| for (0..f.patch_w.len) |i| {
        try std.testing.expect(drawn(f.patch(m, i), 2));
    };
    for ([_]Plant{ .wheat, .reeds, .foxglove }) |k| {
        const p = f.tall_plants.get(k);
        for (p.stand) |c| try std.testing.expect(drawn(c, 2));
        try std.testing.expect(drawn(p.parted, 2) and drawn(p.lean, 2));
        try std.testing.expect(drawn(p.front[0], 1) and drawn(p.front[1], 1));
    }
}
