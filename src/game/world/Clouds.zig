//! clouds the one wind carries west: smoke, dust, mist, chaff and scents, 4 bits a kind a tile

const std = @import("std");
const grid = @import("grid.zig");
const engine_particle = @import("engine:particle.zig");
const engine_ease = @import("engine:ease.zig");
const engine_shader_hash = @import("engine:shader/hash.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_shader_wind = @import("engine:shader/wind.zig");

const Clouds = @This();

pub const cells_n = grid.w * grid.h;

// smoke, dust and mist hide (Smoked); chaff scatters a lock (Chaffed); scent is the player's,
// the mobs downwind smell it (Tracked); musk is the mobs', only the wolf smells it
pub const Kind = enum(u3) { smoke, dust, mist, chaff, scent, musk };
pub const kinds = std.enums.values(Kind).len;
// a tile holds every kind's density in a nibble of one u32; the free slots stay 0
const slots = 8;
pub const Lanes = @Vector(slots, u16);
const nibble_shift: @Vector(slots, u5) = .{ 0, 4, 8, 12, 16, 20, 24, 28 };
pub const most = 15;
pub const Cells = [cells_n]u32;
pub const Bodies = std.StaticBitSet(cells_n);

// the clouds move once a wind step (engine_shader_wind.wind_ticks), the wind's own beat
// what a kind loses a step, in 256ths (half lives about 6 s smoke, 3 s dust, 4 s mist, 3.5 s
// chaff, 9 s scent and musk), and the share that spreads to the rows above and below
const thin_256: Lanes = .{ 3, 6, 4, 5, 2, 2, 0, 0 };
const spread_256: Lanes = .{ 18, 12, 18, 9, 32, 32, 0, 0 };
// a cloud holds still under this much wind (px a tick, engine_particle.wind_speed_at): the calm
// day's breeze barely stirs it, a gust or a windy spell carries it
const hold_px = 0.1;
const share_most = 255;

// at or over these densities a body counts as in the cloud
pub const smoked_at = 4;
pub const chaffed_at = 3;
pub const tracked_at = 3;

cells: Cells = @splat(0),
// px the wind slid the clouds' dither west at the listener, kept under a dither period
slide: f32 = 0,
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

pub fn unpack(cell: u32) Lanes {
    const all: @Vector(slots, u32) = @splat(cell);
    return @intCast(all >> nibble_shift & @as(@Vector(slots, u32), @splat(most)));
}

pub fn pack(lanes: Lanes) u32 {
    const wide: @Vector(slots, u32) = lanes;
    return @reduce(.Or, wide << nibble_shift);
}

pub fn density(cell: u32, kind: Kind) u4 {
    return @intCast(cell >> @as(u5, @backingInt(kind)) * 4 & most);
}

fn add_lanes(a: Lanes, b: Lanes) Lanes {
    return @min(a + b, @as(Lanes, @splat(most)));
}

pub fn index_of(tx: usize, ty: usize) usize {
    return ty * grid.w + tx;
}

pub fn tile_at(at: [2]f32) ?usize {
    if (!(at[0] >= 0 and at[1] >= 0)) return null;
    const tx: usize = @intFromFloat(at[0] / engine_shader_layout.tile_px);
    const ty: usize = @intFromFloat(at[1] / engine_shader_layout.tile_px);
    if (tx >= grid.w or ty >= grid.h) return null;
    return index_of(tx, ty);
}

pub fn density_at(self: *const Clouds, kind: Kind, spot: [2]f32) u4 {
    const tile = tile_at(spot) orelse return 0;
    return density(self.cells[tile], kind);
}

// a source: `amount` more of `kind` at the tile under `spot` (none into cover or off the map)
pub fn add(
    self: *Clouds,
    cover: *const grid.Tiles.Solid,
    kind: Kind,
    spot: [2]f32,
    amount: u4,
) void {
    const tile = tile_at(spot) orelse return;
    if (cover[tile]) return;
    const more = @as(u32, amount) << @as(u5, @backingInt(kind)) * 4;
    self.cells[tile] = pack(add_lanes(unpack(self.cells[tile]), unpack(more)));
}

// a kind's density at a world px, bilinear between the tile middles (none off the map): what
// the clouds' patches are drawn by
pub fn sample(self: *const Clouds, kind: Kind, spot: [2]f32) f32 {
    const u = spot[0] / engine_shader_layout.tile_px - 0.5;
    const v = spot[1] / engine_shader_layout.tile_px - 0.5;
    const tx: i32 = @intFromFloat(@floor(u));
    const ty: i32 = @intFromFloat(@floor(v));
    const fx = u - @floor(u);
    const fy = v - @floor(v);
    const top = engine_ease.lerp(self.corner(kind, tx, ty), self.corner(kind, tx + 1, ty), fx);
    const bottom = engine_ease.lerp(
        self.corner(kind, tx, ty + 1),
        self.corner(kind, tx + 1, ty + 1),
        fx,
    );
    return engine_ease.lerp(top, bottom, fy);
}

// any cloud in the four tiles round a world px
pub fn any_near(self: *const Clouds, spot: [2]f32) bool {
    const tx: i32 = @intFromFloat(@floor(spot[0] / engine_shader_layout.tile_px - 0.5));
    const ty: i32 = @intFromFloat(@floor(spot[1] / engine_shader_layout.tile_px - 0.5));
    return self.cell_at(tx, ty) | self.cell_at(tx + 1, ty) | self.cell_at(tx, ty + 1) |
        self.cell_at(tx + 1, ty + 1) != 0;
}

fn cell_at(self: *const Clouds, tx: i32, ty: i32) u32 {
    const off_map = tx < 0 or ty < 0 or tx >= grid.w or ty >= grid.h;
    if (off_map) return 0;
    return self.cells[index_of(@intCast(tx), @intCast(ty))];
}

fn corner(self: *const Clouds, kind: Kind, tx: i32, ty: i32) f32 {
    return @floatFromInt(density(self.cell_at(tx, ty), kind));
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
pub const Split = struct { stay: Lanes, west: Lanes, east: Lanes, north: Lanes, south: Lanes };

pub fn split(lanes: Lanes, carry_256: u16, bits: u32) Split {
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
pub fn share(x: Lanes, k: Lanes, bits: u32) Lanes {
    const draw: Lanes = @splat(@intCast(bits & 255));
    return (x * k + draw) >> @splat(8);
}

pub fn half(x: Lanes, bits: u32) Lanes {
    const odd: Lanes = @splat(@intCast(bits & 1));
    return (x + odd) >> @splat(1);
}

// the wind's carry at a tile as a share of the tile a step, in 256ths: none under `hold_px`
fn carry_of(blown: f32) u16 {
    const speed = @max(0, -blown - hold_px);
    const part = speed * engine_shader_wind.wind_ticks / engine_shader_layout.tile_px * 256;
    return @intFromFloat(@min(part, share_most));
}

pub const Now = struct {
    tick: u32,
    // the weather's wind strength (`weather.gusts`)
    strength: f32,
    // the listener, where the dither's slide is read
    at: [2]f32,
    cover: *const grid.Tiles.Solid,
    // tiles a body stands on: the wind parts around them, so the tile behind is in their lee
    bodies: *const Bodies,
};

pub fn step(self: *Clouds, now: Now) void {
    const blown_here = engine_particle.wind_speed_at(now.tick, now.at, now.strength);
    self.slide = @mod(self.slide - @min(0, blown_here + hold_px), slide_period);
    if (now.tick % engine_shader_wind.wind_ticks != 0) return;
    var next: Cells = @splat(0);
    const beat = now.tick / engine_shader_wind.wind_ticks;
    // FIXME perf: on every wind beat a 24 KB memset (next), a 24 KB copy of this by value loop
    //   operand (asm checked) and `self.cells = next` another 24 KB, in a 48 KB stack frame;
    //   measured 1.54 us a beat release, 4.8 debug with an empty grid
    //   fix: `for (&self.cells, 0..) |*cell, tile|` drops one copy; skipping all zero chunks with a
    //   @Vector(16, u32) @reduce(.Or) gives 0.87 -> 0.51 us release but is slower in debug: only
    //   with an A/B
    //   gain: ~0.5-1 us every 6th tick
    for (self.cells, 0..) |cell, tile| {
        if (cell == 0) continue;
        const tx = tile % grid.w;
        const ty = tile / grid.w;
        const mid = [2]f32{
            @as(
                f32,
                @floatFromInt(tx),
            ) * engine_shader_layout.tile_px + engine_shader_layout.tile_px / 2,
            @as(
                f32,
                @floatFromInt(ty),
            ) * engine_shader_layout.tile_px + engine_shader_layout.tile_px / 2,
        };
        const carry = carry_of(engine_particle.wind_speed_at(now.tick, mid, now.strength));
        const parts = split(unpack(cell), carry, hash(beat, @intCast(tile)));
        spill(&next, now, tile, parts);
    }
    self.cells = next;
}

// a split into the next grid: cover and the map's north, south and east edges send a share
// back, the west edge lets it go, a body sends the westward share round itself
fn spill(next: *Cells, now: Now, tile: usize, parts: Split) void {
    const tx = tile % grid.w;
    const ty = tile / grid.w;
    var stay = parts.stay;
    var north = parts.north;
    var south = parts.south;
    // FIXME perf: std ArrayBitSet.isSet takes self by value: the 768 B Bodies set is copied for
    //   every occupied cell on every wind beat (release step_tick: mov edx,0x300; call memcpy
    //   inside the loop; debug spill copies 2 x 768 B a cell, the only caller of the debug isSet
    //   copy); the Clouds.zig loop FIXME above covers only the 24 KB copies
    //   fix: `now.bodies.masks[tile >> 6] >> @as(u6, @truncate(tile)) & 1 != 0` (std's maskIndex is
    //   private), or Bodies as a list of up to 17 tiles
    //   gain: 5.4 -> 0.75 ns a test (probe/micro-core): ~1 us a beat at 200 cells, ~3 us at 600
    if (now.bodies.isSet(tile)) {
        const round = half(parts.west, @intCast(tile));
        north += round;
        south += parts.west - round;
    } else if (tx > 0) {
        if (now.cover[tile - 1]) stay += parts.west else put(next, tile - 1, parts.west);
    }
    const east_blocked = tx == grid.w - 1 or now.cover[tile + 1];
    if (east_blocked) stay += parts.east else put(next, tile + 1, parts.east);
    const north_blocked = ty == 0 or now.cover[tile - grid.w];
    if (north_blocked) stay += north else put(next, tile - grid.w, north);
    const south_blocked = ty == grid.h - 1 or now.cover[tile + grid.w];
    if (south_blocked) stay += south else put(next, tile + grid.w, south);
    put(next, tile, stay);
}

fn put(next: *Cells, tile: usize, more: Lanes) void {
    next[tile] = pack(add_lanes(unpack(next[tile]), more));
}

// lowbias32 (Wellons) of the step and the tile: the rounding draws
fn hash(beat: u32, tile: u32) u32 {
    return engine_shader_hash.lowbias32((beat *% engine_shader_hash.golden) ^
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
