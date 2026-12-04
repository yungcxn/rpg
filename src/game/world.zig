// the overworld, built at comptime: gpu map cells, collision grid and y sorted props.
const std = @import("std");
const engine = @import("engine");
const art = @import("art.zig");
const items = @import("items.zig");
const robots = @import("robots.zig");
const flora = @import("flora.zig");

pub const w = 96;
pub const h = 64;
const tile_px = art.tile_px;
pub const forest_band = 4;
const max_props = 2048;
const max_stamps = 32;
pub const max_blocks = 1024;
const max_robots = robots.max;
// one road tile in this many gets a puddle spot; the first fill at this wetness
const puddle_every = 9;
const first_fill = 0.25;
// flower fields: patches 2 tiles high, a row every `patch_rows` px, overlapping
// `patch_overlap` px along it
const patch_h = 2 * tile_px;
const patch_rows = 18;
const patch_overlap = tile_px;

// the hatch (ground2): a cluster in `hatch_chance` % of the cells of `hatch_cell` tiles, its
// radius and lattice gap in px picked from these (gaps over the sprite's 16 px plus the
// jitter: copies never overlap into a smudge), `hatch_rim_thin` % fewer at its rim than in
// its middle; lone ones on `hatch_lone` % of free grass tiles
const hatch_cell = 7;
const hatch_chance = 40;
const hatch_radius = [_]i32{ 18, 30, 44, 60 };
const hatch_gap = [_]i32{ 18, 20, 23 };
const hatch_rim_thin = 75;
const hatch_lone = 2;

fn is_ramp_tree(c: u32) bool {
    for (art.flora.trees.values) |t| if (t == c) return true;
    return false;
}

// coarse: a rendered stamp (a house) whose heights change every row and column: its blocks
// span `coarse_px` columns at the highest of them, heights floored to `coarse_step`
pub const Placed = struct { stamp: art.Stamp, x: i32, y: i32, coarse: bool = false };
pub const PlacedHouse = struct { at: [2]f32, windows: []const art.Window };
const max_houses = 8;
const coarse_px = 4;
const coarse_step = 4;

// a house's blocks rise at most 1 px per row northward: a noon ray (2 px up per row) from its
// roof or a dormer's face clears every block north of it, so the render's own light stays
// and the house does not shade itself; the ground still gets the front and the envelope
fn coarse_profile(col: []u8) void {
    var i = col.len;
    while (i > 1) {
        i -= 1;
        if (col[i] > 0 and col[i - 1] > col[i] + 1) col[i - 1] = col[i] + 1;
    }
    for (col) |*c| c.* = c.* / coarse_step * coarse_step;
}

// the raised pixels of the placed stamps as terrain blocks: per pixel column the height of
// each footprint row (the highest raised pixel standing on it, gaps inside closed with the
// lower side), rows of equal height one block, equal neighbour columns merged.
// runs once at start (too slow at comptime)
pub fn terrain_blocks(world: *const World, out: *[max_blocks]art.Sprite) []art.Sprite {
    var n: usize = 0;
    for (world.stamps) |p| {
        const s = p.stamp;
        const group: u32 = if (p.coarse) coarse_px else 1;
        const cols = @as(u32, s.w) * tile_px / group;
        const rows = @as(u32, s.h) * tile_px;
        std.debug.assert(rows <= max_stamp_rows);
        var run: [max_stamp_rows]u8 = undefined;
        var run_x0: u32 = 0;
        var run_w: u32 = 0;
        for (0..cols + 1) |i| {
            var col: [max_stamp_rows]u8 = @splat(0);
            if (i < cols) for (0..group) |k| {
                var one: [max_stamp_rows]u8 = @splat(0);
                const sx = @as(u32, s.tx) * tile_px + @as(u32, @intCast(i)) * group + k;
                column_heights(one[0..rows], @intCast(sx), @as(u32, s.ty) * tile_px);
                for (col[0..rows], one[0..rows]) |*c, o| c.* = @max(c.*, o);
            };
            if (p.coarse) coarse_profile(col[0..rows]);
            const raised = std.mem.indexOfNone(u8, col[0..rows], &.{0}) != null;
            if (run_w > 0 and raised and std.mem.eql(u8, run[0..rows], col[0..rows])) {
                run_w += group;
                continue;
            }
            if (run_w > 0) {
                const x0 = p.x * tile_px + @as(i32, @intCast(run_x0));
                n += emit_column(out[n..], run[0..rows], x0, p.y * tile_px, run_w);
                if (n == out.len) return out;
            }
            run_w = 0;
            if (!raised) continue;
            run = col;
            run_x0 = @as(u32, @intCast(i)) * group;
            run_w = group;
        }
    }
    return out[0..n];
}

const max_stamp_rows = 256;

// the height of each footprint row of the sheet column at sx, stamp rows from sy on
fn column_heights(heights: []u8, sx: u32, sy: u32) void {
    for (0..heights.len) |row| {
        const j: u32 = @intCast(row);
        const e = art.elevation(sx, sy + j);
        if (e == 0 or j + e >= heights.len) continue;
        heights[j + e] = @max(heights[j + e], @as(u8, @intCast(e)));
    }
    var last: ?usize = null;
    for (heights, 0..) |v, r| {
        if (v == 0) continue;
        if (last) |l| if (r > l + 1) @memset(heights[l + 1 .. r], @min(heights[l], v));
        last = r;
    }
}

// one block per run of equal height rows; returns how many fit in `out`
fn emit_column(out: []art.Sprite, heights: []const u8, x0: i32, y0: i32, cols: u32) usize {
    var n: usize = 0;
    var r: usize = 0;
    while (r < heights.len and n < out.len) {
        const top = heights[r];
        var end = r + 1;
        while (end < heights.len and heights[end] == top) end += 1;
        if (top > 0) {
            const y = y0 + @as(i32, @intCast(r));
            const size = .{ @as(u12, @intCast(cols)), @as(u12, @intCast(end - r)) };
            out[n] = art.block(@floatFromInt(x0), @floatFromInt(y), size[0], size[1], top);
            n += 1;
        }
        r = end;
    }
    return n;
}

pub const max_pickups = 32;
pub const max_things = 32;
// the streetlamp's glass above its base
pub const lamp_height = 41;
const max_lamps = 16;
const max_buzz = 8;
// a hazard reaches this far past its tile, so touching the edge hurts
const hazard_pad = 2;

// what you can use with E
pub const Thing = enum(u8) { sign, chest, vending, well, dish, door };

// the tiles you face to use a thing, from its top left: x, y, w, h in world px
pub fn thing_foot(kind: Thing, pos: [2]f32) [4]f32 {
    return switch (kind) {
        .sign, .chest, .door => .{ pos[0], pos[1], tile_px, tile_px },
        .vending => .{ pos[0], pos[1] + tile_px, tile_px, tile_px },
        .well, .dish => .{ pos[0], pos[1] + tile_px, 2 * tile_px, tile_px },
    };
}

// what the ground under the feet is made of (for footsteps)
pub const Surface = enum(u8) { grass, path, sand, wood };
// places sound tells apart: the forest band, the pond, cliffs of the plateaus (and the ring
// and gorge), relics of the old world (lamps, the pole, the vending machine, the wreck, the
// dish)
pub const Place = enum(u8) { forest, water, cliff, relic };
pub const places = std.enums.values(Place).len;
// tiles to the nearest tile of each place (0 on it), capped
pub const Near = [places]u8;
pub const far = 255;

// things you lift (pots, rocks) or cut by rolling into them (bushes)
pub const Object = enum(u8) {
    pot,
    rock,
    bush,

    pub fn liftable(o: Object) bool {
        return o != .bush;
    }
};
pub const max_objects = 64;
const max_hazards = 64;

pub const World = struct {
    // ground and overlay cell per tile, row major
    cells: [w * h][2]u32,
    solid: Solid,
    // what blocks sight: the solid tiles but the low ones (pond water, ledges, fences, signs,
    // chests, streetlamps, the pole, the dummy, the princess, thorns); pots, rocks, bushes and
    // machines never do
    cover: Solid,
    // static sprites sorted by their bottom edge
    props: []const art.Sprite,
    // stamps placed on the map, for their terrain (`terrain_blocks`)
    stamps: []const Placed,
    // houses on the map: the stamp's top left in world px, their windows (lit at night)
    houses: []const PlacedHouse,
    spawn: [2]f32,
    princess: [2]f32,
    // things you use with E, struct of arrays: sprite top left in world px, kind, argument
    // (sign text index, chest apple count)
    thing_pos: []const [2]f32,
    thing_kind: []const Thing,
    thing_arg: []const u8,
    // pots, rocks, bushes, struct of arrays: tile top left in world px, kind (they block their
    // tile until lifted or cut, the game keeps track)
    obj_pos: []const [2]f32,
    obj_kind: []const Object,
    // ledges you hop down from the north, shallow water you wade through
    ledge: [w * h]bool,
    shallow: [w * h]bool,
    surface: [w * h]Surface,
    near: [w * h]Near,
    // streetlamp bases (their light shines from `lamp_height` above) and buzzing cables,
    // world px
    lamps: []const [2]f32,
    buzz: []const [2]f32,
    // firefly anchors (they come out at night), world px
    fireflies: []const [2]f32,
    // top left of each lone 2x4 tree (wet crowns drip), world px
    trees: []const [2]f32,
    // the tall plant growing on each tile (you wade through them, flora.zig)
    tall: [w * h]art.flora.Plant,
    // what hurts on touch: world px rects x, y, w, h
    hazards: []const [4]f32,
    // the training dummy: top left of its 1x2 sprite in world px (its foot tile is solid)
    dummy: [2]f32,
    // where rogue robots live: top left of their sprite box in world px, and their kinds
    robot_homes: []const [2]f32,
    robot_kinds: []const robots.Kind,
    // centers of pond water tiles in world px (water and frogs are heard from there)
    water: []const [2]f32,
    // puddles on the road after rain, struct of arrays: top left in world px, the wetness
    // (0..1) at which each one fills
    puddle_pos: []const [2]f32,
    puddle_fill: []const f32,
    // items lying around, struct of arrays: top left of their tile, what they are
    pickup_pos: []const [2]f32,
    pickup_item: []const items.Item,

    pub fn map_image(self: *const World) engine.Renderer.Image {
        const flat: [*]const u32 = @ptrCast(&self.cells);
        return .{ .w = w, .h = h, .texels = flat[0 .. w * h * 2] };
    }

    pub fn first_solid(self: *const World, box: [4]f32) ?[2]i32 {
        return first_solid_in(&self.solid, box);
    }

    pub fn is_solid(self: *const World, tx: i32, ty: i32) bool {
        return is_solid_in(&self.solid, tx, ty);
    }
};

// a collision grid: the world's static one, or the game's with movable objects in it
pub const Solid = [w * h]bool;

// first solid tile under a box (x, y, w, h in world pixels), row by row
pub fn first_solid_in(solid: *const Solid, box: [4]f32) ?[2]i32 {
    const tx0 = tile_of(box[0]);
    const ty0 = tile_of(box[1]);
    // the far edge is exclusive: a box ending exactly on a tile border does not touch it
    const tx1 = tile_of(box[0] + box[2] - edge_epsilon);
    const ty1 = tile_of(box[1] + box[3] - edge_epsilon);
    var ty = ty0;
    while (ty <= ty1) : (ty += 1) {
        var tx = tx0;
        while (tx <= tx1) : (tx += 1) if (is_solid_in(solid, tx, ty)) return .{ tx, ty };
    }
    return null;
}

// outside the map counts as solid
pub fn is_solid_in(solid: *const Solid, tx: i32, ty: i32) bool {
    if (tx < 0 or ty < 0 or tx >= w or ty >= h) return true;
    return solid[@as(usize, @intCast(ty)) * w + @as(usize, @intCast(tx))];
}

pub const overworld: World = build();

const edge_epsilon = 0.001;

fn tile_of(px: f32) i32 {
    return @intFromFloat(@floor(px / tile_px));
}

const Kind = enum(u8) { grass, path, sand };

const Builder = struct {
    kind: [h][w]Kind = @splat(@splat(.grass)),
    over: [h][w]u32 = @splat(@splat(art.empty)),
    solid: [h][w]bool = @splat(@splat(false)),
    low: [h][w]bool = @splat(@splat(false)),
    props: [max_props]art.Sprite = undefined,
    n_props: usize = 0,
    stamps: [max_stamps]Placed = undefined,
    n_stamps: usize = 0,
    houses: [max_houses]PlacedHouse = undefined,
    n_houses: usize = 0,
    dummy_at: [2]i32 = .{ 0, 0 },
    robot_at: [max_robots][2]f32 = undefined,
    robot_kind: [max_robots]robots.Kind = undefined,
    n_robots: usize = 0,
    obj_pos: [max_objects][2]f32 = undefined,
    obj_kind: [max_objects]Object = undefined,
    n_objs: usize = 0,
    ledge: [h][w]bool = @splat(@splat(false)),
    shallow: [h][w]bool = @splat(@splat(false)),
    wood: [h][w]bool = @splat(@splat(false)),
    thing_pos: [max_things][2]f32 = undefined,
    thing_kind: [max_things]Thing = undefined,
    thing_arg: [max_things]u8 = undefined,
    n_things: usize = 0,
    lamp: [max_lamps][2]f32 = undefined,
    n_lamps: usize = 0,
    buzz: [max_buzz][2]f32 = undefined,
    n_buzz: usize = 0,
    hazard: [max_hazards][4]f32 = undefined,
    n_hazards: usize = 0,
    pickup_tile: [max_pickups][2]i32 = undefined,
    pickup_item: [max_pickups]items.Item = undefined,
    n_pickups: usize = 0,
    cliff: [h][w]bool = @splat(@splat(false)),
    relic: [h][w]bool = @splat(@splat(false)),
    tall: [h][w]art.flora.Plant = @splat(@splat(.none)),

    fn mark_relic(b: *Builder, x: i32, y: i32) void {
        b.relic[@intCast(y)][@intCast(x)] = true;
    }

    fn require_free(b: *Builder, x: i32, y: i32) void {
        if (x < 0 or y < 0 or x >= w or y >= h) return;
        const ux: usize = @intCast(x);
        const uy: usize = @intCast(y);
        if (b.kind[uy][ux] != .grass or b.solid[uy][ux] or b.over[uy][ux] != art.empty)
            @compileError(std.fmt.comptimePrint("map: tile {d},{d} is taken", .{ x, y }));
    }

    fn set_solid(b: *Builder, x: i32, y: i32) void {
        if (x < 0 or y < 0 or x >= w or y >= h) return;
        b.solid[@intCast(y)][@intCast(x)] = true;
    }

    // solid, but low: sight passes over it (World.cover)
    fn set_low(b: *Builder, x: i32, y: i32) void {
        b.set_solid(x, y);
        b.low[@intCast(y)][@intCast(x)] = true;
    }

    fn area(b: *Builder, x0: i32, y0: i32, x1: i32, y1: i32, k: Kind) void {
        var y = y0;
        while (y <= y1) : (y += 1) {
            var x = x0;
            while (x <= x1) : (x += 1) {
                b.require_free(x, y);
                b.kind[@intCast(y)][@intCast(x)] = k;
            }
        }
    }

    fn stamp(b: *Builder, comptime s: art.Stamp, x: i32, y: i32) void {
        for (0..s.h) |j| for (0..s.w) |i| {
            const tx = s.tx + i;
            const ty = s.ty + j;
            if (art.tile_empty(tx, ty)) continue;
            const mx = x + @as(i32, @intCast(i));
            const my = y + @as(i32, @intCast(j));
            b.require_free(mx, my);
            const pond_water = s.tx == art.stamps.pond.tx and tx == art.pond_water.tx and
                ty >= art.pond_water.ty_first and ty <= art.pond_water.ty_last;
            const c = if (pond_water) art.ground.water else art.cell(tx, ty);
            b.over[@intCast(my)][@intCast(mx)] = c;
            b.set_solid(mx, my);
            // every terrain stamp but the pond is rock (reading elevation here would cost
            // minutes of comptime)
            b.cliff[@intCast(my)][@intCast(mx)] = s.tx != art.stamps.pond.tx;
        };
        if (b.n_stamps == max_stamps) @compileError("map: too many stamps");
        b.stamps[b.n_stamps] = .{ .stamp = s, .x = x, .y = y };
        b.n_stamps += 1;
    }

    fn prop(b: *Builder, x: i32, y: i32, c: u32, sw: u8, sh: u8) void {
        if (b.n_props == max_props) @compileError("map: too many props");
        b.props[b.n_props] = art.sprite(tile_pos(x), tile_pos(y), c, sw, sh);
        b.n_props += 1;
    }

    // a 2x4 tree, its trunk row blocks
    fn tree(b: *Builder, x: i32, y: i32) void {
        for (0..2) |i| for (0..4) |j| b.require_free(x + i, y + j);
        b.prop(x, y, art.props.tree, 2, 4);
        b.set_solid(x, y + 3);
        b.set_solid(x + 1, y + 3);
    }

    fn sunflower(b: *Builder, x: i32, y: i32) void {
        b.require_free(x, y);
        b.require_free(x, y + 1);
        b.prop(x, y, art.props.sunflower, 1, 2);
    }

    fn bloom(b: *Builder, x: i32, y: i32, k: art.blooms.Kind) void {
        b.require_free(x, y);
        b.require_free(x, y + 1);
        b.prop(x, y, art.blooms.of(k), 1, 2);
    }

    // flora (agent/art/flora): the user's tree in another ramp and their recombined trees,
    // flower fields lying flat, tall plants you wade through (flora.zig)
    fn ramp_tree(b: *Builder, x: i32, y: i32, r: art.flora.Ramp) void {
        b.rooted(x, y, art.flora.trees.get(r), 2, 4);
    }

    // a tree tw x th tiles whose lowest row (the trunk's foot) blocks
    fn rooted(b: *Builder, x: i32, y: i32, c: u32, tw: u8, th: u8) void {
        for (0..tw) |i| for (0..th) |j| {
            b.require_free(x + @as(i32, @intCast(i)), y + @as(i32, @intCast(j)));
        };
        b.prop(x, y, c, tw, th);
        for (0..tw) |i| b.set_solid(x + @as(i32, @intCast(i)), y + th - 1);
    }

    // a flower field on tiles x0..x1, y0..y1: the mix's patches flat in staggered rows,
    // overlapping, whole px off the grid (hashed); their rims thin the field out
    fn flower_field(b: *Builder, x0: i32, y0: i32, x1: i32, y1: i32, m: art.flora.Mix) void {
        var ty = y0;
        while (ty <= y1) : (ty += 1) {
            var tx = x0;
            while (tx <= x1) : (tx += 1) b.require_free(tx, ty);
        }
        const left = x0 * tile_px;
        const right = (x1 + 1) * tile_px;
        const bottom_px = (y1 + 1) * tile_px;
        var y = y0 * tile_px;
        var row: u32 = 0;
        while (y + patch_h <= bottom_px) : ({
            y += patch_rows;
            row += 1;
        }) {
            var x = left - @as(i32, @intCast(row % 2)) * tile_px;
            while (x < right) {
                const r = hash(@bitCast(x), @bitCast(y));
                const i = r % art.flora.patch_w.len;
                const pw = @as(i32, art.flora.patch_w[i]) * tile_px;
                const jx = @as(i32, @intCast(r / 4 % 9)) - 4;
                const jy = @as(i32, @intCast(r / 36 % 5)) - 2;
                const px = std.math.clamp(x + jx, left, right - pw);
                const py = std.math.clamp(y + jy, y0 * tile_px, bottom_px - patch_h);
                if (pw <= right - left) {
                    b.prop(0, 0, art.flora.patch(m, i), @intCast(pw / tile_px), 2);
                    b.props[b.n_props - 1] = art.flat(b.props[b.n_props - 1]);
                    b.props[b.n_props - 1].x = @floatFromInt(px);
                    b.props[b.n_props - 1].y = @floatFromInt(py);
                }
                x += pw - patch_overlap;
            }
        }
    }

    // tall plants on every tile of x0..x1, y0..y1
    fn tall_field(b: *Builder, x0: i32, y0: i32, x1: i32, y1: i32, kind: art.flora.Plant) void {
        var y = y0;
        while (y <= y1) : (y += 1) {
            var x = x0;
            while (x <= x1) : (x += 1) b.tall_plant(x, y, kind);
        }
    }

    fn tall_plant(b: *Builder, x: i32, y: i32, kind: art.flora.Plant) void {
        b.require_free(x, y);
        b.tall[@intCast(y)][@intCast(x)] = kind;
        if (b.n_props == max_props) @compileError("map: too many props");
        b.props[b.n_props] = flora.stand(kind, x, y);
        b.n_props += 1;
    }

    // dense forest along the map edge, 2x4 crowns stacked every 2 tiles so rows overlap
    fn forest(b: *Builder) void {
        for (0..h) |y| for (0..w) |x| {
            const edge = x < forest_band or y < forest_band or
                x >= w - forest_band or y >= h - forest_band;
            if (edge) b.solid[y][x] = true;
        };
        var y: i32 = -2;
        while (y + 3 < h) : (y += 2) {
            var x: i32 = 0;
            while (x < w) : (x += 2) {
                const trunk = y + 3;
                const edge = x < forest_band or trunk < forest_band or
                    x >= w - forest_band or trunk >= h - forest_band;
                // the south band shows its crowns' tops: whole trees there, the dense
                // forest tile is cut flat at its top (and showed between the rows)
                const south = trunk >= h - forest_band and x >= forest_band and x < w - forest_band;
                if (!edge) continue;
                if (!south) {
                    b.prop(x, y, art.props.forest, 2, 4);
                    continue;
                }
                // every other south row shifts a tile so the crowns don't line up in a grid;
                // the first and last tree stay put to close the band at the sides
                const odd_row = @mod(@divFloor(y, 2), 2) == 1;
                const inner = x > forest_band and x + 3 <= w - forest_band;
                const tx = if (odd_row and inner) x + 1 else x;
                b.prop(tx, y, art.props.tree, 2, 4);
                // and a few pixels of nudge per tree (fixed per spot)
                const r = hash(@intCast(tx), @intCast(y + 2));
                b.props[b.n_props - 1].x += @floatFromInt(@as(i32, @intCast(r % 7)) - 3);
                b.props[b.n_props - 1].y -= @floatFromInt((r / 7) % 6);
            }
        }
    }

    fn is(b: *const Builder, x: i32, y: i32, k: Kind) bool {
        if (x < 0 or y < 0 or x >= w or y >= h) return false;
        return b.kind[@intCast(y)][@intCast(x)] == k;
    }

    fn ground_cell(b: *const Builder, x: i32, y: i32) u32 {
        switch (b.kind[@intCast(y)][@intCast(x)]) {
            .path => {
                if (b.wide(x, y)) return b.way_cell(x, y);
                var sides: usize = 0;
                if (b.is(x, y - 1, .path)) sides |= 1;
                if (b.is(x + 1, y, .path)) sides |= 2;
                if (b.is(x, y + 1, .path)) sides |= 4;
                if (b.is(x - 1, y, .path)) sides |= 8;
                return art.path_by_sides[sides];
            },
            .sand => {
                const row = slice_index(b.is(x, y - 1, .sand), b.is(x, y + 1, .sand));
                const col = slice_index(b.is(x - 1, y, .sand), b.is(x + 1, y, .sand));
                return art.sand[row][col];
            },
            .grass => return art.ground.grass,
        }
    }

    fn pickup(b: *Builder, x: i32, y: i32, it: items.Item) void {
        if (b.n_pickups == max_pickups) @compileError("map: too many pickups");
        b.require_free(x, y);
        b.pickup_tile[b.n_pickups] = .{ x, y };
        b.pickup_item[b.n_pickups] = it;
        b.n_pickups += 1;
    }

    fn thing(b: *Builder, x: i32, y: i32, kind: Thing, arg: u8) void {
        if (b.n_things == max_things) @compileError("map: too many things");
        b.thing_pos[b.n_things] = .{ tile_pos(x), tile_pos(y) };
        b.thing_kind[b.n_things] = kind;
        b.thing_arg[b.n_things] = arg;
        b.n_things += 1;
    }

    // signs and chests stand on their tile (solid)
    fn sign(b: *Builder, x: i32, y: i32, text: u8) void {
        b.require_free(x, y);
        b.set_low(x, y);
        b.thing(x, y, .sign, text);
    }

    fn chest(b: *Builder, x: i32, y: i32, apples: u8) void {
        b.require_free(x, y);
        b.set_low(x, y);
        b.thing(x, y, .chest, apples);
    }

    // 1x2: (x, foot) is the solid tile you face
    fn vending(b: *Builder, x: i32, foot: i32) void {
        b.require_free(x, foot);
        b.set_solid(x, foot);
        b.mark_relic(x, foot);
        b.thing(x, foot - 1, .vending, 0);
    }

    // 1x3 streetlamp standing on (x, foot), lit at night from its glass
    fn lamp_at(b: *Builder, x: i32, foot: i32) void {
        if (b.n_lamps == max_lamps) @compileError("map: too many lamps");
        b.require_free(x, foot);
        b.set_low(x, foot);
        b.prop(x, foot - 2, art.things.lamp, 1, 3);
        b.mark_relic(x, foot);
        b.lamp[b.n_lamps] = .{ tile_pos(x) + 8, tile_pos(foot) + tile_px - 1 };
        b.n_lamps += 1;
    }

    // a 1x4 power pole on (x, foot); its broken cable sparks on the tile to the right
    fn pole_with_cable(b: *Builder, x: i32, foot: i32) void {
        if (b.n_buzz == max_buzz) @compileError("map: too many cables");
        b.require_free(x, foot);
        b.set_low(x, foot);
        b.prop(x, foot - 3, art.things.pole, 1, 4);
        b.mark_relic(x, foot);
        b.require_free(x + 1, foot);
        b.prop(x + 1, foot, art.things.cable, 1, 1);
        b.props[b.n_props - 1] = art.flat(b.props[b.n_props - 1]);
        b.hazard_tile(x + 1, foot);
        b.buzz[b.n_buzz] = .{ tile_pos(x + 1) + 8, tile_pos(foot) + 8 };
        b.n_buzz += 1;
    }

    // a 3x2 wreck, its lower row solid
    fn car(b: *Builder, x: i32, y: i32) void {
        for (0..3) |i| for (0..2) |j| {
            b.require_free(x + @as(i32, @intCast(i)), y + @as(i32, @intCast(j)));
        };
        b.prop(x, y, art.things.car, 3, 2);
        b.mark_relic(x + 1, y + 1);
        for (0..3) |i| b.set_solid(x + @as(i32, @intCast(i)), y + 1);
    }

    fn thorns(b: *Builder, x: i32, y: i32) void {
        b.require_free(x, y);
        b.set_low(x, y);
        b.prop(x, y, art.things.thorns, 1, 1);
        b.hazard_tile(x, y);
    }

    fn mushrooms(b: *Builder, x: i32, y: i32) void {
        b.require_free(x, y);
        b.prop(x, y, art.things.mushrooms, 1, 1);
        b.props[b.n_props - 1] = art.flat(b.props[b.n_props - 1]);
    }

    fn hazard_tile(b: *Builder, x: i32, y: i32) void {
        const p = hazard_pad;
        b.hazard_at(.{ tile_pos(x) - p, tile_pos(y) - p, tile_px + 2 * p, tile_px + 2 * p });
    }

    fn has_object(b: *const Builder, x: i32, y: i32) bool {
        for (b.obj_pos[0..b.n_objs]) |p| {
            if (p[0] == tile_pos(x) and p[1] == tile_pos(y)) return true;
        }
        return false;
    }

    fn has_thing(b: *const Builder, x: i32, y: i32) bool {
        for (b.thing_pos[0..b.n_things], b.thing_kind[0..b.n_things]) |p, k| {
            const below: f32 = if (k == .vending) tile_px else 0;
            const foot = p[1] + below;
            if (p[0] == tile_pos(x) and (foot == tile_pos(y) or p[1] == tile_pos(y))) return true;
        }
        return false;
    }

    // a rogue robot's home: the top left tile of its sprite box, every tile of the box free
    fn robot(b: *Builder, kind: robots.Kind, x: i32, y: i32) void {
        if (b.n_robots == max_robots) @compileError("map: too many robots");
        const tiles: usize = @intFromFloat(robots.creatures.get(kind).size / tile_px);
        for (0..tiles) |j| for (0..tiles) |i| {
            b.require_free(x + @as(i32, @intCast(i)), y + @as(i32, @intCast(j)));
        };
        b.robot_at[b.n_robots] = .{ tile_pos(x), tile_pos(y) };
        b.robot_kind[b.n_robots] = kind;
        b.n_robots += 1;
    }

    // the training dummy, 1x2 tiles, its foot tile blocks
    fn dummy(b: *Builder, x: i32, y: i32) void {
        b.require_free(x, y);
        b.require_free(x, y + 1);
        b.set_low(x, y + 1);
        b.dummy_at = .{ x, y };
    }

    fn object(b: *Builder, x: i32, y: i32, kind: Object) void {
        if (b.n_objs == max_objects) @compileError("map: too many objects");
        b.require_free(x, y);
        b.obj_pos[b.n_objs] = .{ tile_pos(x), tile_pos(y) };
        b.obj_kind[b.n_objs] = kind;
        b.n_objs += 1;
    }

    // a row of ledge tiles from x0 to x1 at y: solid from below and the sides, a hop from
    // the north
    fn ledge_row(b: *Builder, x0: i32, x1: i32, y: i32) void {
        var x = x0;
        while (x <= x1) : (x += 1) {
            b.require_free(x, y);
            const piece: usize = if (x == x0) 0 else if (x == x1) 2 else 1;
            b.over[@intCast(y)][@intCast(x)] = art.objects.ledge[piece];
            b.set_low(x, y);
            b.ledge[@intCast(y)][@intCast(x)] = true;
        }
    }

    // shallow water: the puddle stamp, its tiles slow you down instead of blocking
    fn puddle(b: *Builder, x: i32, y: i32) void {
        const s = art.stamps.puddle;
        for (0..s.h) |j| for (0..s.w) |i| {
            const mx = x + @as(i32, @intCast(i));
            const my = y + @as(i32, @intCast(j));
            b.require_free(mx, my);
            b.over[@intCast(my)][@intCast(mx)] = art.shimmering(art.cell(s.tx + i, s.ty + j));
            b.shallow[@intCast(my)][@intCast(mx)] = true;
        };
    }

    // planks across a pond row: x0 .. x0 + 2, walkable
    fn bridge(b: *Builder, x0: i32, y: i32) void {
        for (0..3) |i| {
            const x = x0 + @as(i32, @intCast(i));
            b.over[@intCast(y)][@intCast(x)] = art.objects.bridge[i];
            b.solid[@intCast(y)][@intCast(x)] = false;
            b.wood[@intCast(y)][@intCast(x)] = true;
        }
    }

    // 2x2 props whose lower row is solid and used with E
    fn used_2x2(b: *Builder, x: i32, y: i32, c: u32, kind: Thing, text: u8) void {
        for (0..2) |i| for (0..2) |j| {
            b.require_free(x + @as(i32, @intCast(i)), y + @as(i32, @intCast(j)));
        };
        b.prop(x, y, c, 2, 2);
        b.set_solid(x, y + 1);
        b.set_solid(x + 1, y + 1);
        if (kind == .dish) b.mark_relic(x, y + 1);
        b.thing(x, y, kind, text);
    }

    // a house (art.houses, rendered whole in blender) with its door on tile x, y: a stamp
    // on the plateau path (drawn tiles solid, blocks and light at height from its
    // elevation), the door used with E
    fn house(b: *Builder, comptime s: art.House, x: i32, y: i32, text: u8) void {
        const x0 = x - s.door;
        const y0 = y - (s.stamp.h - 1);
        b.stamp(s.stamp, x0, y0);
        b.stamps[b.n_stamps - 1].coarse = true;
        if (b.n_houses == max_houses) @compileError("map: too many houses");
        b.houses[b.n_houses] = .{ .at = .{ tile_pos(x0), tile_pos(y0) }, .windows = s.windows };
        b.n_houses += 1;
        // no cliff for sound (its wind and room); a house place is the sound's to add
        for (0..s.stamp.h) |j| for (0..s.stamp.w) |i| {
            const mx: usize = @intCast(x0 + @as(i32, @intCast(i)));
            const my: usize = @intCast(y0 + @as(i32, @intCast(j)));
            b.cliff[my][mx] = false;
        };
        b.thing(x, y, .door, text);
    }

    // a fence from x0 to x1 at y, its rails end at the outer posts
    fn fence(b: *Builder, x0: i32, x1: i32, y: i32) void {
        var x = x0;
        while (x <= x1) : (x += 1) {
            b.require_free(x, y);
            b.set_low(x, y);
            const piece: usize = if (x == x0) 0 else if (x == x1) 2 else 1;
            b.prop(x, y, art.objects.fence[piece], 1, 1);
        }
    }

    // a hurting rect in world px
    fn hazard_at(b: *Builder, rect: [4]f32) void {
        if (b.n_hazards == max_hazards) @compileError("map: too many hazards");
        b.hazard[b.n_hazards] = rect;
        b.n_hazards += 1;
    }

    fn has_pickup(b: *const Builder, x: i32, y: i32) bool {
        for (b.pickup_tile[0..b.n_pickups]) |t| if (t[0] == x and t[1] == y) return true;
        return false;
    }

    // tall grass, sprouts and flowers on free grass tiles, as swaying sprites
    fn decorate(b: *Builder) void {
        b.hatch_clusters();
        for (0..h) |y| for (0..w) |x| {
            if (b.kind[y][x] != .grass or b.solid[y][x] or b.over[y][x] != art.empty) continue;
            if (b.has_pickup(@intCast(x), @intCast(y))) continue;
            if (b.has_thing(@intCast(x), @intCast(y))) continue;
            if (b.has_object(@intCast(x), @intCast(y))) continue;
            const r = hash(@intCast(x), @intCast(y)) % 100;
            const c = if (r < hatch_lone)
                art.decor.tall_grass
            else if (r < 6)
                continue
            else if (r < 10)
                art.decor.sprout
            else if (r < 13)
                art.decor.flowers[r % art.decor.flowers.len]
            else
                continue;
            b.prop(@intCast(x), @intCast(y), c, 1, 1);
            b.props[b.n_props - 1] = art.flat(b.props[b.n_props - 1]);
        };
    }

    // ground2 (agent/art/ground2): the old road and the track as rects of path tiles, wider
    // than one tile, cut from the user's path (art.way); the user's tall grass hatch in
    // clusters

    // path tiles on x0..x1, y0..y1; in the forest band they run on under its trees
    fn way(b: *Builder, x0: i32, y0: i32, x1: i32, y1: i32) void {
        var y = y0;
        while (y <= y1) : (y += 1) {
            var x = x0;
            while (x <= x1) : (x += 1) {
                const band = x < forest_band or y < forest_band or
                    x >= w - forest_band or y >= h - forest_band;
                if (!band) b.require_free(x, y);
                b.kind[@intCast(y)][@intCast(x)] = .path;
            }
        }
    }

    // path beyond the map's edge is the path at the edge: ways run out of the map
    fn road_at(b: *const Builder, x: i32, y: i32) bool {
        const cx: usize = @intCast(std.math.clamp(x, 0, w - 1));
        const cy: usize = @intCast(std.math.clamp(y, 0, h - 1));
        return b.kind[cy][cx] == .path;
    }

    // no grass on two opposite sides: a way, not a one tile footpath
    fn wide(b: *const Builder, x: i32, y: i32) bool {
        const across_y = b.road_at(x, y - 1) or b.road_at(x, y + 1);
        const across_x = b.road_at(x - 1, y) or b.road_at(x + 1, y);
        return across_y and across_x;
    }

    fn quad(b: *const Builder, x: i32, y: i32, dx: i32, dy: i32) art.way.Quad {
        const vertical = b.road_at(x, y + dy);
        const horizontal = b.road_at(x + dx, y);
        if (!vertical and !horizontal) return .convex;
        if (!vertical) return .along_x;
        if (!horizontal) return .along_y;
        return if (b.road_at(x + dx, y + dy)) .inside else .concave;
    }

    // path tiles in a row from x, y along dx, dy
    fn run(b: *const Builder, x: i32, y: i32, dx: i32, dy: i32) i32 {
        var n: i32 = 0;
        var cx = x + dx;
        var cy = y + dy;
        while (cx >= 0 and cy >= 0 and cx < w and cy < h and b.road_at(cx, cy)) : ({
            cx += dx;
            cy += dy;
            n += 1;
        }) {}
        return n;
    }

    fn way_cell(b: *const Builder, x: i32, y: i32) u32 {
        const q = [4]art.way.Quad{
            b.quad(x, y, -1, -1), b.quad(x, y, 1, -1), b.quad(x, y, -1, 1), b.quad(x, y, 1, 1),
        };
        if (std.mem.allEqual(art.way.Quad, &q, .inside)) {
            const along_x = b.run(x, y, -1, 0) + b.run(x, y, 1, 0) >=
                b.run(x, y, 0, -1) + b.run(x, y, 0, 1);
            const middle = if (along_x) &art.way.middle_x else &art.way.middle_y;
            return middle[hash(@intCast(x), @intCast(y)) % middle.len];
        }
        for (art.way.tiles) |t| if (std.mem.eql(art.way.Quad, &t[0], &q)) return t[1];
        @compileError(std.fmt.comptimePrint("map: no way tile for {d},{d}: {any}", .{ x, y, q }));
    }

    // the hatch in clusters: one in some cells of `hatch_cell` tiles, its size and spacing
    // hashed, sprites whole px off the grid on a staggered lattice, thinning out to the rim
    fn hatch_clusters(b: *Builder) void {
        var under_patch: [h][w]bool = @splat(@splat(false));
        for (b.props[0..b.n_props]) |s| {
            const size: art.Size = @bitCast(s.size);
            if (!size.flat or (size.w == 1 and size.h == 1)) continue;
            const x0: usize = @intFromFloat(@max(0, s.x / tile_px));
            const y0: usize = @intFromFloat(@max(0, s.y / tile_px));
            for (y0..@min(h, y0 + size.h + 1)) |ty| for (x0..@min(w, x0 + size.w + 1)) |tx| {
                under_patch[ty][tx] = true;
            };
        }
        const span = hatch_cell * tile_px;
        var cy: i32 = 0;
        while (cy * hatch_cell < h) : (cy += 1) {
            var cx: i32 = 0;
            while (cx * hatch_cell < w) : (cx += 1) {
                const r = hash(@intCast(cx + 101), @intCast(cy + 211));
                if (r % 100 >= hatch_chance) continue;
                const mx = cx * span + @as(i32, @intCast(r / 100 % span));
                const my = cy * span + @as(i32, @intCast(r / 100 / span % span));
                const size = hatch_radius[r / 7919 % hatch_radius.len];
                const gap = hatch_gap[r / 104729 % hatch_gap.len];
                b.hatch_cluster(&under_patch, mx, my, size, gap);
            }
        }
    }

    fn hatch_cluster(
        b: *Builder,
        under: *const [h][w]bool,
        mx: i32,
        my: i32,
        radius: i32,
        gap: i32,
    ) void {
        var row: i32 = 0;
        var y = my - radius;
        while (y <= my + radius) : ({
            y += gap;
            row += 1;
        }) {
            var x = mx - radius + @mod(row, 2) * @divTrunc(gap, 2);
            while (x <= mx + radius) : (x += gap) {
                const r = hash(@bitCast(x), @bitCast(y +% 4441));
                const px = x + @as(i32, @intCast(r % 3)) - 1;
                const py = y + @as(i32, @intCast(r / 3 % 3)) - 1;
                const d2 = (px - mx) * (px - mx) + (py - my) * (py - my);
                if (d2 > radius * radius) continue;
                const keep = 100 - @divTrunc(d2 * hatch_rim_thin, radius * radius);
                if (@as(i32, @intCast(r / 9 % 100)) >= keep) continue;
                b.hatch_at(under, px - tile_px / 2, py - tile_px / 2);
            }
        }
    }

    // a hatch sprite with its top left at world px x, y when every tile under it is free grass
    fn hatch_at(b: *Builder, under: *const [h][w]bool, x: i32, y: i32) void {
        if (x < 0 or y < 0) return;
        const tx0 = @divFloor(x, tile_px);
        const ty0 = @divFloor(y, tile_px);
        for (0..2) |j| for (0..2) |i| {
            const tx = tx0 + @as(i32, @intCast(i));
            const ty = ty0 + @as(i32, @intCast(j));
            if (tx >= w or ty >= h) return;
            const ux: usize = @intCast(tx);
            const uy: usize = @intCast(ty);
            if (b.kind[uy][ux] != .grass or b.solid[uy][ux] or b.over[uy][ux] != art.empty or
                b.tall[uy][ux] != .none or under[uy][ux]) return;
            if (b.has_pickup(tx, ty) or b.has_thing(tx, ty) or b.has_object(tx, ty)) return;
        };
        b.prop(0, 0, art.decor.tall_grass, 1, 1);
        b.props[b.n_props - 1] = art.flat(b.props[b.n_props - 1]);
        b.props[b.n_props - 1].x = @floatFromInt(x);
        b.props[b.n_props - 1].y = @floatFromInt(y);
    }

    fn finish(b: *Builder, spawn: [2]i32, princess: [2]i32) World {
        b.decorate();
        var out: World = .{
            .cells = undefined,
            .solid = undefined,
            .cover = undefined,
            .props = undefined,
            .stamps = undefined,
            .houses = undefined,
            .spawn = .{ tile_pos(spawn[0]), tile_pos(spawn[1]) },
            .princess = .{ tile_pos(princess[0]), tile_pos(princess[1]) },
            .pickup_pos = undefined,
            .pickup_item = undefined,
            .water = undefined,
            .dummy = .{ tile_pos(b.dummy_at[0]), tile_pos(b.dummy_at[1]) },
            .robot_homes = undefined,
            .robot_kinds = undefined,
            .puddle_pos = undefined,
            .puddle_fill = undefined,
            .hazards = undefined,
            .thing_pos = undefined,
            .thing_kind = undefined,
            .thing_arg = undefined,
            .lamps = undefined,
            .buzz = undefined,
            .fireflies = &firefly_spots,
            .trees = undefined,
            .tall = undefined,
            .obj_pos = undefined,
            .obj_kind = undefined,
            .ledge = undefined,
            .shallow = undefined,
            .surface = undefined,
            .near = undefined,
        };
        for (0..h) |y| for (0..w) |x| {
            out.surface[y * w + x] = switch (b.kind[y][x]) {
                .grass => .grass,
                .path => .path,
                .sand => .sand,
            };
            if (b.wood[y][x]) out.surface[y * w + x] = .wood;
        };
        var n_puddles: usize = 0;
        var puddle_pos: [w * h][2]f32 = undefined;
        var puddle_fill: [w * h]f32 = undefined;
        for (0..h) |y| for (0..w) |x| {
            const free = b.kind[y][x] == .path and !b.solid[y][x] and !b.wood[y][x] and
                b.over[y][x] == art.empty;
            const r = hash(@intCast(x), @as(u32, @intCast(y)) +% 991);
            if (!free or r % puddle_every != 0) continue;
            puddle_pos[n_puddles] = .{ tile_pos(@intCast(x)), tile_pos(@intCast(y)) };
            puddle_fill[n_puddles] = first_fill + @as(f32, @floatFromInt(r / puddle_every % 100)) /
                100 * (1 - first_fill - 0.1);
            n_puddles += 1;
        };
        const pp = puddle_pos[0..n_puddles].*;
        const pf = puddle_fill[0..n_puddles].*;
        out.puddle_pos = &pp;
        out.puddle_fill = &pf;
        const robot_homes = b.robot_at[0..b.n_robots].*;
        const robot_kinds = b.robot_kind[0..b.n_robots].*;
        out.robot_homes = &robot_homes;
        out.robot_kinds = &robot_kinds;
        const op = b.obj_pos[0..b.n_objs].*;
        const ok = b.obj_kind[0..b.n_objs].*;
        out.obj_pos = &op;
        out.obj_kind = &ok;
        for (0..h) |y| for (0..w) |x| {
            out.ledge[y * w + x] = b.ledge[y][x];
            out.shallow[y * w + x] = b.shallow[y][x];
            out.tall[y * w + x] = b.tall[y][x];
        };
        const hazards = b.hazard[0..b.n_hazards].*;
        out.hazards = &hazards;
        const tp = b.thing_pos[0..b.n_things].*;
        const tk = b.thing_kind[0..b.n_things].*;
        const ta = b.thing_arg[0..b.n_things].*;
        out.thing_pos = &tp;
        out.thing_kind = &tk;
        out.thing_arg = &ta;
        const lamps = b.lamp[0..b.n_lamps].*;
        out.lamps = &lamps;
        const buzz = b.buzz[0..b.n_buzz].*;
        out.buzz = &buzz;
        var n_water: usize = 0;
        var water: [w * h][2]f32 = undefined;
        for (0..h) |y| for (0..w) |x| {
            if (b.over[y][x] != art.ground.water) continue;
            const half = tile_px / 2;
            water[n_water] = .{ tile_pos(@intCast(x)) + half, tile_pos(@intCast(y)) + half };
            n_water += 1;
        };
        const water_const = water[0..n_water].*;
        out.water = &water_const;
        var pos: [b.n_pickups][2]f32 = undefined;
        for (&pos, b.pickup_tile[0..b.n_pickups]) |*p, t| p.* = .{ tile_pos(t[0]), tile_pos(t[1]) };
        const pos_const = pos;
        const item_const = b.pickup_item[0..b.n_pickups].*;
        out.pickup_pos = &pos_const;
        out.pickup_item = &item_const;
        for (0..h) |y| for (0..w) |x| {
            out.cells[y * w + x] = .{ b.ground_cell(@intCast(x), @intCast(y)), b.over[y][x] };
            out.solid[y * w + x] = b.solid[y][x];
            const pond = b.over[y][x] == art.ground.water;
            out.cover[y * w + x] = b.solid[y][x] and !b.low[y][x] and !pond;
        };
        const sorted = sort_by_bottom(b.props[0..b.n_props].*);
        out.props = &sorted;
        var tree_at: [sorted.len][2]f32 = undefined;
        var n_trees: usize = 0;
        for (sorted) |s| if (s.cell == art.props.tree or is_ramp_tree(s.cell)) {
            tree_at[n_trees] = .{ s.x, s.y };
            n_trees += 1;
        };
        const trees = tree_at[0..n_trees].*;
        out.trees = &trees;
        const stamps = b.stamps[0..b.n_stamps].*;
        out.stamps = &stamps;
        const houses = b.houses[0..b.n_houses].*;
        out.houses = &houses;
        var seeds: [places][h][w]bool = undefined;
        for (0..h) |y| for (0..w) |x| {
            const edge = @min(@min(x, y), @min(w - 1 - x, h - 1 - y));
            seeds[@backingInt(Place.forest)][y][x] = edge < forest_band;
            seeds[@backingInt(Place.water)][y][x] = b.over[y][x] == art.ground.water or
                b.shallow[y][x];
        };
        seeds[@backingInt(Place.cliff)] = b.cliff;
        seeds[@backingInt(Place.relic)] = b.relic;
        for (&seeds, 0..) |*seed, p| {
            const d = distance(seed);
            for (0..w * h) |i| out.near[i][p] = d[i];
        }
        return out;
    }
};

// tiles from every tile to the nearest seed: a two pass chamfer (2 straight, 3 diagonal, in
// half tiles), exact along rows and columns, capped at `far`
fn distance(seed: *const [h][w]bool) [w * h]u8 {
    const inf = 2 * far;
    var d: [h][w]u32 = undefined;
    for (0..h) |y| for (0..w) |x| {
        d[y][x] = if (seed[y][x]) 0 else inf;
    };
    for (0..h) |y| for (0..w) |x| {
        var v = d[y][x];
        if (x > 0) v = @min(v, d[y][x - 1] + 2);
        if (y > 0) {
            v = @min(v, d[y - 1][x] + 2);
            if (x > 0) v = @min(v, d[y - 1][x - 1] + 3);
            if (x + 1 < w) v = @min(v, d[y - 1][x + 1] + 3);
        }
        d[y][x] = v;
    };
    var y: usize = h;
    while (y > 0) {
        y -= 1;
        var x: usize = w;
        while (x > 0) {
            x -= 1;
            var v = d[y][x];
            if (x + 1 < w) v = @min(v, d[y][x + 1] + 2);
            if (y + 1 < h) {
                v = @min(v, d[y + 1][x] + 2);
                if (x + 1 < w) v = @min(v, d[y + 1][x + 1] + 3);
                if (x > 0) v = @min(v, d[y + 1][x - 1] + 3);
            }
            d[y][x] = v;
        }
    }
    var out: [w * h]u8 = undefined;
    for (0..h) |yy| for (0..w) |x| {
        out[yy * w + x] = @intCast(@min(far, (d[yy][x] + 1) / 2));
    };
    return out;
}

// 9-slice index along one axis: 0 = first edge, 1 = inside, 2 = last edge
fn slice_index(has_before: bool, has_after: bool) usize {
    if (!has_before) return 0;
    return if (has_after) 1 else 2;
}

// fireflies circle these at night: over the grass by the pond and the sunflowers
const firefly_spots = [_][2]f32{
    .{ 47 * 16, 15 * 16 }, .{ 48 * 16, 19 * 16 }, .{ 55 * 16, 16 * 16 }, .{ 54 * 16, 21 * 16 },
    .{ 35 * 16, 25 * 16 }, .{ 39 * 16, 24 * 16 }, .{ 28 * 16, 20 * 16 }, .{ 44 * 16, 34 * 16 },
};

fn tile_pos(t: i32) f32 {
    return @floatFromInt(t * tile_px);
}

pub fn bottom(s: art.Sprite) f32 {
    const size: art.Size = @bitCast(s.size);
    return s.y + @as(f32, @floatFromInt(@as(u32, size.h) * tile_px));
}

fn sort_by_bottom(comptime sprites: anytype) @TypeOf(sprites) {
    var a = sprites;
    for (1..a.len) |i| {
        const v = a[i];
        var j = i;
        while (j > 0 and bottom(a[j - 1]) > bottom(v)) : (j -= 1) a[j] = a[j - 1];
        a[j] = v;
    }
    return a;
}

fn hash(x: u32, y: u32) u32 {
    var v = x *% 374761393 +% y *% 668265263;
    v = (v ^ (v >> 13)) *% 1274126177;
    return v ^ (v >> 16);
}

fn build() World {
    @setEvalBranchQuota(100_000_000);
    var b: Builder = .{};
    const st = art.stamps;

    b.forest();

    // the old road from the west forest to the bend and north into the forest, 3 and 4 tiles
    // wide by turns; the farm track 2 wide off it, south and east
    b.way(0, 30, 9, 32);
    b.way(10, 30, 24, 33);
    b.way(25, 31, 47, 33);
    b.way(48, 30, 72, 33);
    b.way(69, 20, 72, 29);
    b.way(70, 0, 72, 19);
    b.way(30, 34, 31, 53);
    b.way(32, 52, 50, 53);
    b.area(12, 8, 20, 14, .sand);

    b.stamp(st.pond, 50, 12);
    b.stamp(st.ring, 58, 42);
    b.stamp(st.gorge, 63, 42);
    b.stamp(st.plateau_ramps, 6, 40);
    b.stamp(st.plateau_1, 38, 38);
    b.stamp(st.plateau_2, 54, 50);
    b.stamp(st.plateau_3, 78, 6);
    b.stamp(st.plateau_4, 37, 4);
    b.stamp(st.plateau_5, 80, 44);

    for ([_][2]i32{
        .{ 31, 5 }, .{ 44, 22 }, .{ 36, 46 }, .{ 86, 34 }, .{ 66, 22 }, .{ 26, 36 },
    }) |t| b.tree(t[0], t[1]);

    // flora: the user's tree in other ramps and recombined (a blossom by the cottage, a
    // dark one north, gold in the east, autumn south), groves west and east; flower fields
    // south of the spawn, by the pond, the cottage and the south; a wheat field in the east,
    // reeds on the pond's shores, foxgloves at the forest's edge
    b.ramp_tree(22, 20, .blossom);
    b.ramp_tree(62, 6, .dark);
    b.ramp_tree(89, 28, .gold);
    b.ramp_tree(74, 54, .autumn);
    b.rooted(58, 23, art.flora.tall, 2, 5);
    b.rooted(14, 25, art.flora.short, 2, 3);
    b.rooted(19, 53, art.flora.broad, 3, 5);
    b.rooted(6, 16, art.flora.broad, 3, 5);
    b.tree(9, 19);
    b.ramp_tree(4, 22, .dark);
    b.rooted(10, 24, art.flora.short_gold, 2, 3);
    b.ramp_tree(88, 13, .dark);
    b.tree(80, 15);
    b.rooted(86, 30, art.flora.short_gold, 2, 3);
    b.flower_field(32, 34, 39, 37, .meadow);
    b.flower_field(54, 7, 60, 10, .meadow);
    b.flower_field(38, 54, 47, 57, .meadow);
    b.flower_field(72, 38, 79, 41, .poppy);
    b.flower_field(37, 14, 42, 19, .buttercup);
    b.flower_field(24, 20, 28, 21, .lavender);
    b.tall_field(73, 24, 80, 29, .wheat);
    for ([_][2]i32{
        .{ 49, 12 }, .{ 49, 13 }, .{ 49, 14 }, .{ 49, 16 }, .{ 49, 17 }, .{ 50, 18 },
        .{ 51, 18 }, .{ 52, 18 }, .{ 53, 13 }, .{ 53, 14 },
    }) |t| b.tall_plant(t[0], t[1], .reeds);
    for ([_][2]i32{
        .{ 44, 4 },  .{ 45, 5 },  .{ 47, 4 },  .{ 4, 28 }, .{ 5, 29 }, .{ 4, 33 },
        .{ 90, 26 }, .{ 91, 27 }, .{ 90, 29 },
    }) |t| b.tall_plant(t[0], t[1], .foxglove);

    for ([_][2]i32{
        .{ 36, 26 }, .{ 37, 27 }, .{ 38, 26 }, .{ 56, 34 }, .{ 57, 35 }, .{ 63, 20 },
        .{ 64, 20 }, .{ 68, 20 }, .{ 18, 34 }, .{ 19, 35 }, .{ 48, 56 }, .{ 49, 57 },
    }) |f| b.sunflower(f[0], f[1]);

    // big flowers in clusters at the flower fields' rims, the cottage garden and the farmhouse
    for ([_]struct { i32, i32, art.blooms.Kind }{
        .{ 40, 34, .hollyhock },  .{ 41, 35, .foxglove },   .{ 40, 36, .hollyhock },
        .{ 55, 5, .lupin },       .{ 56, 6, .lupin },       .{ 54, 6, .allium },
        .{ 54, 11, .iris },       .{ 55, 12, .iris },       .{ 36, 54, .allium },
        .{ 37, 55, .allium },     .{ 36, 56, .marguerite }, .{ 80, 38, .poppy },
        .{ 81, 39, .poppy },      .{ 80, 40, .poppy },      .{ 43, 16, .marguerite },
        .{ 44, 17, .marguerite }, .{ 43, 18, .coneflower }, .{ 23, 18, .hollyhock },
        .{ 27, 18, .hollyhock },  .{ 31, 19, .coneflower }, .{ 32, 20, .coneflower },
        .{ 79, 21, .marguerite }, .{ 80, 22, .coneflower },
    }) |f| b.bloom(f[0], f[1], f[2]);

    const princess = [2]i32{ 46, 28 };
    b.require_free(princess[0], princess[1] + 1);
    b.set_low(princess[0], princess[1] + 1);

    // the old road: streetlamps, a sign at the bend, a vending machine, a pole whose cable
    // snapped; a wreck to the west, a chest behind thorns in the north west; the lamps, the
    // sign and the machine on the road's south verge
    for ([_]i32{ 16, 29, 52, 64 }) |x| b.lamp_at(x, 34);
    b.sign(43, 34, 0);
    b.vending(58, 34);
    b.pole_with_cable(61, 27);
    b.sign(60, 29, 1);
    b.car(24, 26);
    b.chest(15, 22, 3);
    b.thorns(14, 22);
    b.thorns(16, 22);
    b.thorns(14, 23);
    b.thorns(16, 23);
    b.sign(15, 24, 2);
    b.mushrooms(37, 13);
    b.mushrooms(21, 24);
    b.mushrooms(60, 23);
    b.mushrooms(55, 19);

    // a cottage with a garden fence and pots, a well, bushes and rocks, a ledge, a ford of
    // shallow water, a bridge over the pond, a crashed dish in the east
    b.house(art.houses.b, 25, 17, 4);
    // the old world farmhouse at the east edge, by the forest and the crashed dish
    b.house(art.houses.c, 85, 24, 4);
    // the thatched cottage, b's neighbour in the village
    b.house(art.houses.a, 33, 16, 4);
    // the barn on the farm track, the wheat and the farmhouse across it
    b.house(art.houses.barn, 66, 19, 4);
    b.fence(20, 22, 18);
    b.fence(28, 30, 18);
    b.object(21, 16, .pot);
    b.object(29, 17, .pot);
    b.object(30, 17, .pot);
    b.used_2x2(19, 19, art.objects.well, .well, 5);
    const bushes = [_][2]i32{
        .{ 12, 26 }, .{ 13, 26 }, .{ 12, 27 }, .{ 20, 29 }, .{ 33, 26 }, .{ 48, 26 },
    };
    for (bushes) |p| b.object(p[0], p[1], .bush);
    const rocks = [_][2]i32{ .{ 27, 28 }, .{ 22, 28 }, .{ 56, 22 }, .{ 63, 34 } };
    for (rocks) |p| b.object(p[0], p[1], .rock);
    b.ledge_row(60, 66, 36);
    b.puddle(33, 18);
    b.bridge(50, 15);
    b.used_2x2(74, 20, art.objects.dish, .dish, 3);

    // a training dummy east of the spawn; rogue robots roam the wrecks in the west, a wreck
    // crab under the car and two in the grass east of the pond (the night walk by the pond
    // stays out of their sight); a collie herds the west grazers
    b.dummy(44, 28);
    for ([_][2]i32{ .{ 20, 24 }, .{ 26, 35 }, .{ 18, 28 }, .{ 29, 24 } }) |r| {
        b.robot(.grazer, r[0], r[1]);
    }
    for ([_][2]i32{ .{ 24, 28 }, .{ 56, 13 }, .{ 56, 17 } }) |r| b.robot(.crab, r[0], r[1]);
    b.robot(.collie, 22, 25);
    // a banger braced in the open meadow in the far east, south of the farmhouse c (out of
    // earshot of the listen spots)
    b.robot(.banger, 86, 30);
    // a survey tripod in the south meadow by the west face of plateau 2: long lines of sight
    // north to plateau 1 and the ring, out of sight of the cliff's listen spot (42,47)
    b.robot(.tripod, 51, 52);

    // the lantern waits by the spawn, apples under the tree south of it
    b.pickup(37, 30, .lantern);
    b.pickup(36, 47, .apple);
    b.pickup(39, 49, .apple);

    const spawn = [2]i32{ 40, 29 };
    b.require_free(spawn[0], spawn[1] + 1);
    return b.finish(spawn, princess);
}

test "map invariants" {
    const t = std.testing;
    const o = &overworld;
    try t.expect(o.is_solid(0, 0) and o.is_solid(-1, 5) and o.is_solid(w, 5));
    try t.expect(!o.is_solid(40, 30));
    for (o.cells) |c| {
        const g: art.Cell = @bitCast(c[0]);
        try t.expect(g.present);
    }
    for (1..o.props.len) |i| try t.expect(bottom(o.props[i - 1]) <= bottom(o.props[i]));
    // the road's tiles: its north edge, the bend's outer and inner corner, the track's west
    // edge, the worn middle
    try t.expectEqual(art.cell(64, 33), o.cells[31 * w + 40][0]);
    try t.expectEqual(art.cell(69, 33), o.cells[33 * w + 72][0]);
    try t.expectEqual(art.cell(72, 33), o.cells[30 * w + 69][0]);
    try t.expectEqual(art.cell(66, 33), o.cells[40 * w + 30][0]);
    const middle = o.cells[32 * w + 40][0];
    try t.expect(std.mem.indexOfScalar(u32, &art.way.middle_x, middle) != null);
    // pond water animates
    try t.expectEqual(art.ground.water, o.cells[13 * w + 51][1]);
}

test "cover: trunks, houses, cliffs and the forest block sight; low solid tiles do not" {
    const t = std.testing;
    const o = &overworld;
    for (o.cover, o.solid) |c, s| try t.expect(!c or s);
    // a tree's trunk row, the cottage's door, the forest band, a plateau's face
    for ([_][2]usize{ .{ 34, 11 }, .{ 25, 17 }, .{ 0, 30 } }) |p| {
        try t.expect(o.cover[p[1] * w + p[0]]);
    }
    var plateau: usize = 0;
    for (o.stamps) |p| if (std.meta.eql(p.stamp, art.stamps.plateau_1)) {
        for (0..p.stamp.h) |j| for (0..p.stamp.w) |i| {
            const k = (@as(usize, @intCast(p.y)) + j) * w + @as(usize, @intCast(p.x)) + i;
            plateau += @intFromBool(o.cover[k]);
        };
    };
    try t.expect(plateau > 0);
    // a sign, the garden fence, the ledge, pond water: solid, seen over
    for ([_][2]usize{ .{ 43, 34 }, .{ 21, 18 }, .{ 62, 36 }, .{ 51, 13 } }) |p| {
        try t.expect(o.solid[p[1] * w + p[0]] and !o.cover[p[1] * w + p[0]]);
    }
}

test "places: forest 0 in the edge band and growing inward, every place somewhere" {
    const t = std.testing;
    const o = &overworld;
    const forest = @backingInt(Place.forest);
    try t.expectEqual(@as(u8, 0), o.near[30 * w + 0][forest]);
    try t.expectEqual(@as(u8, 0), o.near[30 * w + forest_band - 1][forest]);
    try t.expectEqual(@as(u8, 1), o.near[30 * w + forest_band][forest]);
    try t.expectEqual(@as(u8, 5), o.near[(h - forest_band - 5) * w + 40][forest]);
    for (0..places) |p| {
        var on: usize = 0;
        for (o.near) |n| on += @intFromBool(n[p] == 0);
        try t.expect(on > 0 and on < w * h / 2);
    }
    // the pond's water tile, a lamp's foot
    try t.expectEqual(@as(u8, 0), o.near[13 * w + 51][@backingInt(Place.water)]);
    try t.expectEqual(@as(u8, 0), o.near[34 * w + 16][@backingInt(Place.relic)]);
    try t.expectEqual(@as(u8, 2), o.near[36 * w + 16][@backingInt(Place.relic)]);
}

const lowest_face = 11;

test "terrain blocks: the plateaus stand on the map, each face on one feet row" {
    var buf: [max_blocks]art.Sprite = undefined;
    const blocks = terrain_blocks(&overworld, &buf);
    try std.testing.expect(blocks.len > overworld.stamps.len and blocks.len < max_blocks);
    const map_w: f32 = w * tile_px;
    const map_h: f32 = h * tile_px;
    var rows: [max_blocks]f32 = undefined;
    var faces: usize = 0;
    var ramp_rows: usize = 0;
    for (blocks) |b| {
        const k: art.Block = @bitCast(b.cell);
        try std.testing.expect(k.top > 0 and k.w > 0 and k.h > 0);
        // taller cliffs would clamp in the shadow keys
        try std.testing.expect(k.top <= engine.Renderer.max_lift);
        try std.testing.expect(b.x >= 0 and b.x + @as(f32, @floatFromInt(k.w)) <= map_w);
        const row = b.y + @as(f32, @floatFromInt(k.h));
        try std.testing.expect(row <= map_h);
        // a house's roof stands on many rows (houses: their own test)
        if (in_coarse(b)) continue;
        // ramp rows stand lower than the lowest cliff face
        if (k.top < lowest_face) {
            ramp_rows += 1;
            continue;
        }
        rows[faces] = row;
        faces += 1;
    }
    try std.testing.expect(ramp_rows > 0);
    // few distinct feet rows: one per face, not one per jagged column
    std.mem.sort(f32, rows[0..faces], {}, std.sort.asc(f32));
    var distinct: usize = 1;
    for (1..faces) |i| distinct += @intFromBool(rows[i] != rows[i - 1]);
    try std.testing.expect(distinct <= 4 * overworld.stamps.len);
}

fn in_coarse(b: art.Sprite) bool {
    for (overworld.stamps) |p| {
        if (!p.coarse) continue;
        const x0 = tile_pos(p.x);
        const y0 = tile_pos(p.y);
        const inside_x = b.x >= x0 and b.x < x0 + tile_pos(p.stamp.w);
        if (inside_x and b.y >= y0 and b.y < y0 + tile_pos(p.stamp.h)) return true;
    }
    return false;
}

// the highest elevation of a stamp's pixels
fn stamp_top(s: art.Stamp) u32 {
    var top: u32 = 0;
    const x0 = @as(u32, s.tx) * tile_px;
    const y0 = @as(u32, s.ty) * tile_px;
    for (y0..y0 + @as(u32, s.h) * tile_px) |y| for (x0..x0 + @as(u32, s.w) * tile_px) |x| {
        top = @max(top, art.elevation(@intCast(x), @intCast(y)));
    };
    return top;
}

test "houses: the door is used from the tile below, no prop inside, blocks under the top" {
    const t = std.testing;
    const o = &overworld;
    var buf: [max_blocks]art.Sprite = undefined;
    const blocks = terrain_blocks(o, &buf);
    var placed: usize = 0;
    inline for (comptime std.meta.declarations(art.houses)) |name| {
        const house: art.House = @field(art.houses, name);
        const s = house.stamp;
        for (o.stamps) |p| if (std.meta.eql(p.stamp, s)) {
            placed += 1;
            const door = [2]i32{ p.x + house.door, p.y + s.h - 1 };
            try t.expect(o.is_solid(door[0], door[1]) and !o.is_solid(door[0], door[1] + 1));
            var used = false;
            for (o.thing_pos, o.thing_kind) |pos, k| {
                used = used or (k == .door and pos[0] == tile_pos(door[0]) and
                    pos[1] == tile_pos(door[1]));
            }
            try t.expect(used);
            // a standing sprite whose feet are inside would draw over the house (flat ones
            // lie on the ground seen past it)
            const x0 = tile_pos(p.x);
            const x1 = tile_pos(p.x + s.w);
            const y0 = tile_pos(p.y);
            const y1 = tile_pos(door[1] + 1);
            for (o.props) |sp| {
                const size: art.Size = @bitCast(sp.size);
                const in_x = sp.x >= x0 and sp.x < x1;
                const inside = in_x and bottom(sp) > y0 and bottom(sp) <= y1;
                try t.expect(size.flat or !inside);
            }
            const top = stamp_top(s);
            var highest: u32 = 0;
            for (blocks) |b| {
                const k: art.Block = @bitCast(b.cell);
                const inside = b.x >= x0 and b.x < x1 and b.y >= y0 and b.y < y1;
                if (inside) highest = @max(highest, k.top);
            }
            try t.expect(top > 3 * tile_px and top <= engine.Renderer.max_lift);
            try t.expect(highest > top / 2 and highest <= top);
        };
    }
    try t.expect(placed > 0);
}

test "house blocks: rise at most a px a row northward, empty rows stay empty, floored" {
    var col = [_]u8{ 0, 90, 90, 60, 40, 40, 0 };
    coarse_profile(&col);
    try std.testing.expectEqualSlices(u8, &.{ 0, 40, 40, 40, 40, 40, 0 }, &col);
    var low = [_]u8{ 0, 9, 21, 22, 0 };
    coarse_profile(&low);
    try std.testing.expectEqualSlices(u8, &.{ 0, 8, 20, 20, 0 }, &low);
}

test "puddle spots lie on free road tiles and fill at different wetness" {
    const t = std.testing;
    const ow = &overworld;
    try t.expect(ow.puddle_pos.len >= 5);
    var lo: f32 = 1;
    var hi: f32 = 0;
    for (ow.puddle_pos, ow.puddle_fill) |p, f| {
        const tx: usize = @intFromFloat(p[0] / tile_px);
        const i = @as(usize, @intFromFloat(p[1] / tile_px)) * w + tx;
        try t.expect(ow.surface[i] == .path and !ow.solid[i]);
        lo = @min(lo, f);
        hi = @max(hi, f);
    }
    try t.expect(lo >= first_fill and hi < 1 and hi - lo > 0.3);
}
