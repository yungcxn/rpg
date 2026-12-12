//! clouds the one wind carries west: smoke, dust, mist, chaff and scents, 4 bits a kind a tile

const std = @import("std");
const grid = @import("overworld/grid.zig");
const particles = @import("../fx/particles.zig");
const engine = @import("engine");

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

// the clouds move once a wind step (`wind.wind_ticks`), the wind's own beat
// what a kind loses a step, in 256ths (half lives about 6 s smoke, 3 s dust, 4 s mist, 3.5 s
// chaff, 9 s scent and musk), and the share that spreads to the rows above and below
const thin_256: Lanes = .{ 3, 6, 4, 5, 2, 2, 0, 0 };
const spread_256: Lanes = .{ 18, 12, 18, 9, 32, 32, 0, 0 };
// a cloud holds still under this much wind (px a tick, `particles.blown`): the calm day's
// breeze barely stirs it, a gust or a windy spell carries it
pub const hold_px = 0.1;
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

    pub fn chaffed(a: Air) bool {
        return a.chaff >= chaffed_at;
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

// the tile under a world px, null off the map
pub fn tile_at(at: [2]f32) ?usize {
    if (!(at[0] >= 0 and at[1] >= 0)) return null;
    const tx: usize = @intFromFloat(at[0] / engine.layout.tile_px);
    const ty: usize = @intFromFloat(at[1] / engine.layout.tile_px);
    if (tx >= grid.w or ty >= grid.h) return null;
    return index_of(tx, ty);
}

pub fn density_at(self: *const Clouds, kind: Kind, spot: [2]f32) u4 {
    const t = tile_at(spot) orelse return 0;
    return density(self.cells[t], kind);
}

// a source: `amount` more of `kind` at the tile under `spot` (none into cover or off the map)
pub fn add(
    self: *Clouds,
    cover: *const grid.Tiles.Solid,
    kind: Kind,
    spot: [2]f32,
    amount: u4,
) void {
    const t = tile_at(spot) orelse return;
    if (cover[t]) return;
    const more = @as(u32, amount) << @as(u5, @backingInt(kind)) * 4;
    self.cells[t] = pack(add_lanes(unpack(self.cells[t]), unpack(more)));
}

// a kind's density at a world px, bilinear between the tile middles (none off the map): what
// the clouds' patches are drawn by
pub fn sample(self: *const Clouds, kind: Kind, spot: [2]f32) f32 {
    const u = spot[0] / engine.layout.tile_px - 0.5;
    const v = spot[1] / engine.layout.tile_px - 0.5;
    const tx: i32 = @intFromFloat(@floor(u));
    const ty: i32 = @intFromFloat(@floor(v));
    const fx = u - @floor(u);
    const fy = v - @floor(v);
    const top = lerp(self.corner(kind, tx, ty), self.corner(kind, tx + 1, ty), fx);
    const bottom = lerp(self.corner(kind, tx, ty + 1), self.corner(kind, tx + 1, ty + 1), fx);
    return lerp(top, bottom, fy);
}

// any cloud in the four tiles round a world px
pub fn any_near(self: *const Clouds, spot: [2]f32) bool {
    const tx: i32 = @intFromFloat(@floor(spot[0] / engine.layout.tile_px - 0.5));
    const ty: i32 = @intFromFloat(@floor(spot[1] / engine.layout.tile_px - 0.5));
    return self.cell_at(tx, ty) | self.cell_at(tx + 1, ty) | self.cell_at(tx, ty + 1) |
        self.cell_at(tx + 1, ty + 1) != 0;
}

fn cell_at(self: *const Clouds, tx: i32, ty: i32) u32 {
    if (tx < 0 or ty < 0 or tx >= grid.w or ty >= grid.h) return 0;
    return self.cells[index_of(@intCast(tx), @intCast(ty))];
}

fn corner(self: *const Clouds, kind: Kind, tx: i32, ty: i32) f32 {
    return @floatFromInt(density(self.cell_at(tx, ty), kind));
}

fn lerp(a: f32, b: f32, t: f32) f32 {
    return a + (b - a) * t;
}

pub fn clear_tile(self: *Clouds, t: usize) void {
    self.cells[t] = 0;
}

pub fn air(self: *const Clouds, spot: [2]f32) Air {
    const t = tile_at(spot) orelse return .{};
    const d = unpack(self.cells[t]);
    const haze = @max(
        d[@backingInt(Kind.smoke)],
        d[@backingInt(Kind.dust)],
        d[@backingInt(Kind.mist)],
    );
    return .{
        .smoked = haze >= smoked_at,
        .tracked = d[@backingInt(Kind.scent)] >= tracked_at,
        .chaff = @intCast(d[@backingInt(Kind.chaff)]),
    };
}

// one tile's split in a step: what thins away, what the wind carries west, what spreads to
// the four sides, what stays. every share rounds by a draw from `r`, so on average a share is
// exact and small densities still move
pub const Split = struct { stay: Lanes, west: Lanes, east: Lanes, north: Lanes, south: Lanes };

pub fn split(d: Lanes, carry_256: u16, r: u32) Split {
    const kept = d - share(d, thin_256, r);
    const carried = share(kept, @splat(carry_256), r >> 8);
    const left = kept - carried;
    const side = share(left, spread_256, r >> 16);
    const upright = half(side, r >> 24);
    const across = side - upright;
    const north = half(upright, r >> 25);
    const east = half(across, r >> 26);
    return .{
        .stay = left - side,
        .west = carried + across - east,
        .east = east,
        .north = north,
        .south = upright - north,
    };
}

// `x` times `k` / 256, rounded up when the draw's low byte says so
pub fn share(x: Lanes, k: Lanes, r: u32) Lanes {
    const draw: Lanes = @splat(@intCast(r & 255));
    return (x * k + draw) >> @splat(8);
}

pub fn half(x: Lanes, r: u32) Lanes {
    const odd: Lanes = @splat(@intCast(r & 1));
    return (x + odd) >> @splat(1);
}

// the wind's carry at a tile as a share of the tile a step, in 256ths: none under `hold_px`
pub fn carry_of(blown: f32) u16 {
    const speed = @max(0, -blown - hold_px);
    const part = speed * engine.wind.wind_ticks / engine.layout.tile_px * 256;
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
    const blown_here = particles.blown(now.tick, now.at, now.strength);
    self.slide = @mod(self.slide - @min(0, blown_here + hold_px), slide_period);
    if (now.tick % engine.wind.wind_ticks != 0) return;
    var next: Cells = @splat(0);
    const beat = now.tick / engine.wind.wind_ticks;
    for (self.cells, 0..) |cell, t| {
        if (cell == 0) continue;
        const tx = t % grid.w;
        const ty = t / grid.w;
        const mid = [2]f32{
            @as(f32, @floatFromInt(tx)) * engine.layout.tile_px + engine.layout.tile_px / 2,
            @as(f32, @floatFromInt(ty)) * engine.layout.tile_px + engine.layout.tile_px / 2,
        };
        const carry = carry_of(particles.blown(now.tick, mid, now.strength));
        const s = split(unpack(cell), carry, hash(beat, @intCast(t)));
        spill(&next, now, t, s);
    }
    self.cells = next;
}

// a split into the next grid: cover and the map's north, south and east edges send a share
// back, the west edge lets it go, a body sends the westward share round itself
fn spill(next: *Cells, now: Now, t: usize, s: Split) void {
    const tx = t % grid.w;
    const ty = t / grid.w;
    var stay = s.stay;
    var north = s.north;
    var south = s.south;
    if (now.bodies.isSet(t)) {
        const round = half(s.west, @intCast(t));
        north += round;
        south += s.west - round;
    } else if (tx > 0) {
        if (now.cover[t - 1]) stay += s.west else put(next, t - 1, s.west);
    }
    if (tx == grid.w - 1 or now.cover[t + 1]) stay += s.east else put(next, t + 1, s.east);
    if (ty == 0 or now.cover[t - grid.w]) stay += north else put(next, t - grid.w, north);
    if (ty == grid.h - 1 or now.cover[t + grid.w]) stay += south else put(next, t + grid.w, south);
    put(next, t, stay);
}

fn put(next: *Cells, t: usize, more: Lanes) void {
    next[t] = pack(add_lanes(unpack(next[t]), more));
}

// lowbias32 (Wellons) of the step and the tile: the rounding draws
fn hash(beat: u32, t: u32) u32 {
    var v = (beat *% 0x9E3779B1) ^ (t *% 0x85EBCA77);
    v = (v ^ v >> 16) *% 0x7FEB352D;
    v = (v ^ v >> 15) *% 0x846CA68B;
    return v ^ v >> 16;
}

pub fn total(cells: *const Cells) [slots]u32 {
    var sum: [slots]u32 = @splat(0);
    for (cells) |cell| {
        const d = unpack(cell);
        inline for (0..slots) |k| sum[k] += d[k];
    }
    return sum;
}

test {
    _ = @import("test_cloud_grid.zig");
}
