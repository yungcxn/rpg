//! clouds the one wind carries west: smoke, dust, mist, chaff and scents, 4 bits a kind a tile

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const world_grid = @import("grid.zig");
const engine_particle = @import("engine:particle.zig");
const ease = @import("engine:ease.zig");
const shader_hash = @import("engine:shader/hash.zig");
const layout = @import("engine:shader/layout.zig");
const wind = @import("engine:shader/wind.zig");

const Clouds = @This();

pub const cells_n = world_grid.w * world_grid.h;

// smoke, dust and mist hide (Smoked); chaff scatters a lock (Chaffed); scent is the player's,
// the mobs downwind smell it (Tracked); musk is the mobs', only the wolf smells it
pub const Kind = enum(u3) { smoke, dust, mist, chaff, scent, musk };
pub const kinds = std.enums.values(Kind).len;
// a tile holds every kind's density in a nibble of one u32; the free slots stay 0
pub const slots = 8;
const nibble_shift: @Vector(slots, u5) = .{ 0, 4, 8, 12, 16, 20, 24, 28 };
pub const most = 15;
pub const Cells = [cells_n]u32;
pub const Bodies = std.StaticBitSet(cells_n);

// the clouds move once a wind step (engine_shader_wind.wind_ticks), the wind's own beat
// what a kind loses a step, in 256ths (half lives about 6 s smoke, 3 s dust, 4 s mist, 3.5 s
// chaff, 9 s scent and musk), and the share that spreads to the rows above and below
const thin_256: @Vector(slots, u16) = .{ 3, 6, 4, 5, 2, 2, 0, 0 };
const spread_256: @Vector(slots, u16) = .{ 18, 12, 18, 9, 32, 32, 0, 0 };
// a cloud holds still under this much wind (px a tick, engine_particle.wind_speed_at): the calm
// day's breeze barely stirs it, a gust or a windy spell carries it
const hold_px = 0.1;
const share_most = 255;

// at or over these densities a body counts as in the cloud
pub const smoked_at = 4;
pub const chaffed_at = 3;
pub const tracked_at = 3;

cells: Cells = @splat(0),
// a cell may hold cloud: false (the common case) skips the beat's spread and the draw
live: bool = false,
// subpixels the wind slid the clouds' dither west at the listener, kept under a dither period
slide: i32 = 0,
pub const slide_period = 8;

// what the air does to a body standing in it
pub const Air = packed struct(u8) {
    smoked: bool = false,
    tracked: bool = false,
    chaff: u4 = 0,
    _: u2 = 0,

    pub fn chaffed(self: Air) bool {
        return self.chaff >= chaffed_at;
    }
};

pub fn unpack(cell: u32) @Vector(slots, u16) {
    const all: @Vector(slots, u32) = @splat(cell);
    return @intCast(all >> nibble_shift & @as(@Vector(slots, u32), @splat(most)));
}

pub fn pack(lanes: @Vector(slots, u16)) u32 {
    const wide: @Vector(slots, u32) = lanes;
    return @reduce(.Or, wide << nibble_shift);
}

pub fn density(cell: u32, kind: Kind) u4 {
    return @intCast(cell >> @as(u5, @backingInt(kind)) * 4 & most);
}

pub fn nibble(kind: Kind) u32 {
    return @as(u32, most) << @as(u5, @backingInt(kind)) * 4;
}

/// the first and last tile (x, y) of `window` (first and last tile, clamped to the map) whose
/// cell holds any kind of `shown` (nibble masks); null when none does
pub fn holding(self: *const Clouds, shown: u32, window: [2][2]i32) ?[2][2]i32 {
    const first_x = @max(window[0][0], 0);
    const first_y = @max(window[0][1], 0);
    const last_x = @min(window[1][0], world_grid.w - 1);
    const last_y = @min(window[1][1], world_grid.h - 1);
    if (first_x > last_x or first_y > last_y) return null;
    var held: ?[2][2]i32 = null;
    var ty = first_y;
    while (ty <= last_y) : (ty += 1) {
        const row_start = index_of(0, @intCast(ty));
        const row = self.cells[row_start + @as(usize, @intCast(first_x)) ..][0..@intCast(
            last_x - first_x + 1,
        )];
        var any: u32 = 0;
        for (row) |cell| any |= cell & shown;
        if (any == 0) continue;
        var row_first: i32 = 0;
        while (row[@intCast(row_first)] & shown == 0) row_first += 1;
        var row_last: i32 = @intCast(row.len - 1);
        while (row[@intCast(row_last)] & shown == 0) row_last -= 1;
        const found = [2][2]i32{ .{ first_x + row_first, ty }, .{ first_x + row_last, ty } };
        held = if (held) |was| .{
            .{ @min(was[0][0], found[0][0]), was[0][1] },
            .{ @max(was[1][0], found[1][0]), ty },
        } else found;
    }
    return held;
}

fn add_lanes(a: @Vector(slots, u16), b: @Vector(slots, u16)) @Vector(slots, u16) {
    return @min(a + b, @as(@Vector(slots, u16), @splat(most)));
}

pub fn index_of(tx: usize, ty: usize) usize {
    return ty * world_grid.w + tx;
}

/// the tile the whole px `at` lies in, null off the map
pub fn tile_of(at: @Vector(2, i32)) ?usize {
    if (at[0] < 0 or at[1] < 0) return null;
    const tile = @divFloor(at, @as(@Vector(2, i32), @splat(layout.tile_px)));
    if (tile[0] >= world_grid.w or tile[1] >= world_grid.h) return null;
    return index_of(@intCast(tile[0]), @intCast(tile[1]));
}

pub fn tile_at(at: [2]f32) ?usize {
    if (!(at[0] >= 0 and at[1] >= 0)) return null;
    return tile_of(.{ @intFromFloat(at[0]), @intFromFloat(at[1]) });
}

pub fn density_at(self: *const Clouds, kind: Kind, spot: [2]f32) u4 {
    const tile = tile_at(spot) orelse return 0;
    return density(self.cells[tile], kind);
}

// a source: `amount` more of `kind` at the tile under `spot` (none into cover or off the map)
pub fn add(
    self: *Clouds,
    cover: *const world_grid.Tiles.Solid,
    kind: Kind,
    spot: [2]f32,
    amount: u4,
) void {
    const tile = tile_at(spot) orelse return;
    if (cover[tile]) return;
    const more = @as(u32, amount) << @as(u5, @backingInt(kind)) * 4;
    self.cells[tile] = pack(add_lanes(unpack(self.cells[tile]), unpack(more)));
    self.live = self.live or amount > 0;
}

// a kind's density at a world px, bilinear between the tile middles (none off the map): what
// the clouds' patches are drawn by
pub fn sample(self: *const Clouds, kind: Kind, spot: [2]f32) f32 {
    return self.patch(spot).sample(kind);
}

/// the four tiles round a world px, read once for every kind's sample there
pub fn patch(self: *const Clouds, spot: [2]f32) Patch {
    const u = spot[0] / layout.tile_px - 0.5;
    const v = spot[1] / layout.tile_px - 0.5;
    const tx = first_tile(spot[0]);
    const ty = first_tile(spot[1]);
    return .{
        .corners = .{
            self.cell_at(tx, ty),
            self.cell_at(tx + 1, ty),
            self.cell_at(tx, ty + 1),
            self.cell_at(tx + 1, ty + 1),
        },
        .fx = u - @floor(u),
        .fy = v - @floor(v),
    };
}

/// the top or left tile of the patch round a world px, on either axis
pub fn first_tile(at: f32) i32 {
    return @intFromFloat(@floor(at / layout.tile_px - 0.5));
}

const Patch = struct {
    // top left, top right, bottom left, bottom right
    corners: [4]u32,
    fx: f32,
    fy: f32,

    pub fn empty(self: Patch) bool {
        return self.corners[0] | self.corners[1] | self.corners[2] | self.corners[3] == 0;
    }

    pub fn sample(self: Patch, kind: Kind) f32 {
        const top = ease.lerp(self.corner(0, kind), self.corner(1, kind), self.fx);
        const bottom = ease.lerp(self.corner(2, kind), self.corner(3, kind), self.fx);
        return ease.lerp(top, bottom, self.fy);
    }

    fn corner(self: Patch, at: usize, kind: Kind) f32 {
        return @floatFromInt(density(self.corners[at], kind));
    }
};

fn cell_at(self: *const Clouds, tx: i32, ty: i32) u32 {
    const off_map = tx < 0 or ty < 0 or tx >= world_grid.w or ty >= world_grid.h;
    if (off_map) return 0;
    return self.cells[index_of(@intCast(tx), @intCast(ty))];
}

pub fn clear_tile(self: *Clouds, tile: usize) void {
    self.cells[tile] = 0;
}

pub fn air(self: *const Clouds, spot: [2]f32) Air {
    const tile = tile_at(spot) orelse return .{};
    const lanes = unpack(self.cells[tile]);
    const haze = @max(
        lanes[@backingInt(Kind.smoke)],
        lanes[@backingInt(Kind.dust)],
        lanes[@backingInt(Kind.mist)],
    );
    return .{
        .smoked = haze >= smoked_at,
        .tracked = lanes[@backingInt(Kind.scent)] >= tracked_at,
        .chaff = @intCast(lanes[@backingInt(Kind.chaff)]),
    };
}

// one tile's split in a step: what thins away, what the wind carries west, what spreads to
// the four sides, what stays. every share rounds by a draw from `r`, so on average a share is
// exact and small densities still move
pub const Split = struct {
    stay: @Vector(slots, u16),
    west: @Vector(slots, u16),
    east: @Vector(slots, u16),
    north: @Vector(slots, u16),
    south: @Vector(slots, u16),
};

pub fn split(lanes: @Vector(slots, u16), carry_256: u16, bits: u32) Split {
    const kept = lanes - share(lanes, thin_256, bits);
    const carried = share(kept, @splat(carry_256), bits >> 8);
    const left = kept - carried;
    const side = share(left, spread_256, bits >> 16);
    const upright = half(side, bits >> 24);
    const across = side - upright;
    const north = half(upright, bits >> 25);
    const east = half(across, bits >> 26);
    return .{
        .stay = left - side,
        .west = carried + across - east,
        .east = east,
        .north = north,
        .south = upright - north,
    };
}

// `x` times `k` / 256, rounded up when the draw's low byte says so
pub fn share(x: @Vector(slots, u16), k: @Vector(slots, u16), bits: u32) @Vector(slots, u16) {
    const draw: @Vector(slots, u16) = @splat(@intCast(bits & 255));
    return (x * k + draw) >> @splat(8);
}

pub fn half(x: @Vector(slots, u16), bits: u32) @Vector(slots, u16) {
    const odd: @Vector(slots, u16) = @splat(@intCast(bits & 1));
    return (x + odd) >> @splat(1);
}

// the wind's carry at a tile as a share of the tile a step, in 256ths: none under `hold_px`
fn carry_of(blown: f32) u16 {
    const speed = @max(0, -blown - hold_px);
    const part = speed * wind.wind_ticks / layout.tile_px * 256;
    return @intFromFloat(@min(part, share_most));
}

pub const Now = struct {
    tick: u32,
    // the weather's wind strength (`weather.gusts`)
    strength: f32,
    // the listener, where the dither's slide is read
    at: [2]f32,
    cover: *const world_grid.Tiles.Solid,
    // tiles a body stands on: the wind parts around them, so the tile behind is in their lee
    bodies: *const Bodies,
};

pub fn step(self: *Clouds, now: Now) void {
    const blown_here = engine_particle.wind_speed_at(now.tick, now.at, now.strength);
    const west = fixed.from_float(@max(0, -(blown_here + hold_px)));
    self.slide = @mod(self.slide + west, slide_period * fixed.one);
    if (now.tick % wind.wind_ticks != 0 or !self.live) return;
    var next: Cells = @splat(0);
    self.live = false;
    const beat = now.tick / wind.wind_ticks;
    var wind_memo: wind.Memo = .init(now.tick);
    for (&self.cells, 0..) |*held, tile| {
        const cell = held.*;
        if (cell == 0) continue;
        self.live = true;
        const tx = tile % world_grid.w;
        const ty = tile / world_grid.w;
        const mid = [2]f32{
            @as(
                f32,
                @floatFromInt(tx),
            ) * layout.tile_px + layout.tile_px / 2,
            @as(
                f32,
                @floatFromInt(ty),
            ) * layout.tile_px + layout.tile_px / 2,
        };
        const carry = carry_of(engine_particle.wind_speed_in(&wind_memo, mid, now.strength));
        const parts = split(unpack(cell), carry, hash(beat, @intCast(tile)));
        spill(&next, now, tile, parts);
    }
    self.cells = next;
}

// a split into the next grid: cover and the map's north, south and east edges send a share
// back, the west edge lets it go, a body sends the westward share round itself
fn spill(next: *Cells, now: Now, tile: usize, parts: Split) void {
    const tx = tile % world_grid.w;
    const ty = tile / world_grid.w;
    var stay = parts.stay;
    var north = parts.north;
    var south = parts.south;
    // the mask word, not isSet: that takes the 768 B set by value, a copy a cell
    const lee = now.bodies.masks[tile / @bitSizeOf(usize)] >> @as(u6, @truncate(tile)) & 1 != 0;
    if (lee) {
        const round = half(parts.west, @intCast(tile));
        north += round;
        south += parts.west - round;
    } else if (tx > 0) {
        if (now.cover[tile - 1]) stay += parts.west else put(next, tile - 1, parts.west);
    }
    const east_blocked = tx == world_grid.w - 1 or now.cover[tile + 1];
    if (east_blocked) stay += parts.east else put(next, tile + 1, parts.east);
    const north_blocked = ty == 0 or now.cover[tile - world_grid.w];
    if (north_blocked) stay += north else put(next, tile - world_grid.w, north);
    const south_blocked = ty == world_grid.h - 1 or now.cover[tile + world_grid.w];
    if (south_blocked) stay += south else put(next, tile + world_grid.w, south);
    put(next, tile, stay);
}

fn put(next: *Cells, tile: usize, more: @Vector(slots, u16)) void {
    next[tile] = pack(add_lanes(unpack(next[tile]), more));
}

// lowbias32 (Wellons) of the step and the tile: the rounding draws
fn hash(beat: u32, tile: u32) u32 {
    return shader_hash.lowbias32((beat *% shader_hash.golden) ^
        (tile *% 0x85EBCA77));
}

pub fn total(cells: *const Cells) [slots]u32 {
    var sum: [slots]u32 = @splat(0);
    for (cells) |cell| {
        const lanes = unpack(cell);
        inline for (0..slots) |k| sum[k] += lanes[k];
    }
    return sum;
}

test {
    _ = @import("test_cloud_grid.zig");
}
