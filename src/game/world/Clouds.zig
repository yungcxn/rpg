//! clouds the one wind carries west: smoke, dust, mist, chaff and scents, 4 bits a kind a tile

const std = @import("std");
const bits = @import("engine:data/bits.zig");
const fixed = @import("engine:fixed.zig");
const world_grid = @import("grid.zig");
const engine_particle = @import("engine:particle.zig");
const ease = @import("engine:ease.zig");
const shader_hash = @import("engine:shader/hash.zig");
const layout = @import("engine:shader/layout.zig");
const wind = @import("engine:shader/wind.zig");

const Clouds = @This();

// the tiles kept round the player, powers of two: a tile lies in the slot of its x and y masked, so
// nothing is copied as he walks. the widest view (27 x 16 tiles) and the band of mobs awake fit
pub const window = [2]i32{ 64, 64 };
const map = [2]i32{ world_grid.w, world_grid.h };
const row_slots: usize = window[0];
pub const cells_n = row_slots * window[1];

// smoke, dust and mist hide (Smoked); chaff scatters a lock (Chaffed); scent is the player's,
// the mobs downwind smell it (Tracked); musk is the mobs', only the wolf smells it
pub const Kind = enum(u3) { smoke, dust, mist, chaff, scent, musk };
pub const kinds = std.enums.values(Kind).len;
// a tile holds every kind's density in a nibble of one u32; the free lanes stay 0
pub const lanes_n = 8;
const nibble_shift: @Vector(lanes_n, u5) = .{ 0, 4, 8, 12, 16, 20, 24, 28 };
pub const most = 15;
pub const Cells = [cells_n]u32;
pub const Bodies = bits.Of(cells_n);

// the clouds move once a wind step (engine_shader_wind.wind_ticks), the wind's own beat
// what a kind loses a step, in 256ths (half lives about 6 s smoke, 3 s dust, 4 s mist, 3.5 s
// chaff, 9 s scent and musk), and the share that spreads to the rows above and below
const thin_256: @Vector(lanes_n, u16) = .{ 3, 6, 4, 5, 2, 2, 0, 0 };
const spread_256: @Vector(lanes_n, u16) = .{ 18, 12, 18, 9, 32, 32, 0, 0 };
// a cloud holds still under this much wind (px a tick, engine_particle.wind_speed_at): the calm
// day's breeze barely stirs it, a gust or a windy spell carries it
const hold_px = 0.1;
const share_most = 255;

// at or over these densities a body counts as in the cloud
pub const smoked_at = 4;
pub const chaffed_at = 3;
pub const tracked_at = 3;

cells: Cells = @splat(0),
// the window's first tile; it ends with the map
origin: [2]i32 = .{ 0, 0 },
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

pub fn unpack(cell: u32) @Vector(lanes_n, u16) {
    const all: @Vector(lanes_n, u32) = @splat(cell);
    return @intCast(all >> nibble_shift & @as(@Vector(lanes_n, u32), @splat(most)));
}

pub fn pack(lanes: @Vector(lanes_n, u16)) u32 {
    const wide: @Vector(lanes_n, u32) = lanes;
    return @reduce(.Or, wide << nibble_shift);
}

pub fn density(cell: u32, kind: Kind) u4 {
    return @intCast(cell >> @as(u5, @backingInt(kind)) * 4 & most);
}

pub fn nibble(kind: Kind) u32 {
    return @as(u32, most) << @as(u5, @backingInt(kind)) * 4;
}

/// the window moved so `at` (world px) lies in its middle, the tiles that come in empty
pub fn follow(self: *Clouds, at: [2]f32) void {
    inline for (0..2) |axis| {
        const tile: i32 = @intFromFloat(@floor(at[axis] / layout.tile_px));
        const room = @max(0, map[axis] - window[axis]);
        const first = std.math.clamp(tile - window[axis] / 2, 0, room);
        const was = self.origin[axis];
        self.origin[axis] = first;
        // what comes in on one side takes the slots of what leaves on the other
        const moved = @min(@abs(first - was), window[axis]);
        const entering = if (first > was) was else first;
        for (0..moved) |line| self.clear_line(axis, entering + @as(i32, @intCast(line)));
    }
}

fn clear_line(self: *Clouds, comptime axis: usize, line: i32) void {
    for (0..window[1 - axis]) |k| {
        const across: i32 = @intCast(k);
        self.cells[if (axis == 0) slot_of(line, across) else slot_of(across, line)] = 0;
    }
}

fn slot_of(tx: i32, ty: i32) usize {
    return @intCast((ty & (window[1] - 1)) * window[0] + (tx & (window[0] - 1)));
}

/// the tile (x, y) a slot holds
pub fn tile_in(self: *const Clouds, slot: usize) [2]i32 {
    const x: i32 = @intCast(slot % row_slots);
    const y: i32 = @intCast(slot / row_slots);
    return .{
        self.origin[0] + ((x - self.origin[0]) & (window[0] - 1)),
        self.origin[1] + ((y - self.origin[1]) & (window[1] - 1)),
    };
}

// the window's last tile on the map
fn last(self: *const Clouds) [2]i32 {
    return .{
        @min(self.origin[0] + window[0], map[0]) - 1,
        @min(self.origin[1] + window[1], map[1]) - 1,
    };
}

fn slot_in(self: *const Clouds, tx: i32, ty: i32) ?usize {
    const end = self.last();
    if (tx < self.origin[0] or ty < self.origin[1] or tx > end[0] or ty > end[1]) return null;
    return slot_of(tx, ty);
}

/// the slot of the tile under a world px, null outside the window
pub fn slot_at(self: *const Clouds, spot: [2]f32) ?usize {
    const tile = tile_at(spot) orelse return null;
    return self.slot_in(@intCast(tile % world_grid.w), @intCast(tile / world_grid.w));
}

/// the first and last tile (x, y) of `seen` (first and last tile) whose cell holds any kind of
/// `shown` (nibble masks); null when none does
pub fn holding(self: *const Clouds, shown: u32, seen: [2][2]i32) ?[2][2]i32 {
    const end = self.last();
    const first_x = @max(seen[0][0], self.origin[0]);
    const last_x = @min(seen[1][0], end[0]);
    var held: ?[2][2]i32 = null;
    var ty = @max(seen[0][1], self.origin[1]);
    while (ty <= @min(seen[1][1], end[1])) : (ty += 1) {
        // the whole row of slots at once: most hold nothing
        var any: u32 = 0;
        for (self.cells[slot_of(0, ty)..][0..window[0]]) |cell| any |= cell;
        if (any & shown == 0) continue;
        var tx = first_x;
        while (tx <= last_x) : (tx += 1) {
            if (self.cells[slot_of(tx, ty)] & shown == 0) continue;
            held = if (held) |was| .{
                .{ @min(was[0][0], tx), was[0][1] },
                .{ @max(was[1][0], tx), ty },
            } else .{ .{ tx, ty }, .{ tx, ty } };
        }
    }
    return held;
}

fn add_lanes(a: @Vector(lanes_n, u16), b: @Vector(lanes_n, u16)) @Vector(lanes_n, u16) {
    return @min(a + b, @as(@Vector(lanes_n, u16), @splat(most)));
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
    const slot = self.slot_at(spot) orelse return 0;
    return density(self.cells[slot], kind);
}

// a source: `amount` more of `kind` at the tile under `spot` (none into cover or off the window)
pub fn add(
    self: *Clouds,
    cover: *const world_grid.Tiles.Solid,
    kind: Kind,
    spot: [2]f32,
    amount: u4,
) void {
    const tile = tile_at(spot) orelse return;
    const slot = self.slot_at(spot) orelse return;
    if (cover.isSet(tile)) return;
    const more = @as(u32, amount) << @as(u5, @backingInt(kind)) * 4;
    put(&self.cells, slot, unpack(more));
}

// a kind's density at a world px, bilinear between the tile middles (none off the window): what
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
    return self.cells[self.slot_in(tx, ty) orelse return 0];
}

pub fn clear_at(self: *Clouds, spot: [2]f32) void {
    self.cells[self.slot_at(spot) orelse return] = 0;
}

pub fn air(self: *const Clouds, spot: [2]f32) Air {
    const slot = self.slot_at(spot) orelse return .{};
    const lanes = unpack(self.cells[slot]);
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
    stay: @Vector(lanes_n, u16),
    west: @Vector(lanes_n, u16),
    east: @Vector(lanes_n, u16),
    north: @Vector(lanes_n, u16),
    south: @Vector(lanes_n, u16),
};

pub fn split(lanes: @Vector(lanes_n, u16), carry_256: u16, random: u32) Split {
    const kept = lanes - share(lanes, thin_256, random);
    const carried = share(kept, @splat(carry_256), random >> 8);
    const left = kept - carried;
    const side = share(left, spread_256, random >> 16);
    const upright = half(side, random >> 24);
    const across = side - upright;
    const north = half(upright, random >> 25);
    const east = half(across, random >> 26);
    return .{
        .stay = left - side,
        .west = carried + across - east,
        .east = east,
        .north = north,
        .south = upright - north,
    };
}

// `x` times `k` / 256, rounded up when the draw's low byte says so
pub fn share(
    x: @Vector(lanes_n, u16),
    k: @Vector(lanes_n, u16),
    random: u32,
) @Vector(lanes_n, u16) {
    const draw: @Vector(lanes_n, u16) = @splat(@intCast(random & 255));
    return (x * k + draw) >> @splat(8);
}

pub fn half(x: @Vector(lanes_n, u16), random: u32) @Vector(lanes_n, u16) {
    const odd: @Vector(lanes_n, u16) = @splat(@intCast(random & 1));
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
    // the slots a body stands in: the wind parts around it, so the tile behind is in its lee
    bodies: *const Bodies,
};

pub fn step(self: *Clouds, now: Now) void {
    const blown_here = engine_particle.wind_speed_at(now.tick, now.at, now.strength);
    const west = fixed.from_float(@max(0, -(blown_here + hold_px)));
    self.slide = @mod(self.slide + west, slide_period * fixed.one);
    if (now.tick % wind.wind_ticks != 0) return;
    var next: Cells = @splat(0);
    const beat = now.tick / wind.wind_ticks;
    var wind_memo: wind.Memo = .init(now.tick);
    const end = self.last();
    for (&self.cells, 0..) |*held, slot| {
        const cell = held.*;
        if (cell == 0) continue;
        const tile = self.tile_in(slot);
        const middle = @as(@Vector(2, i32), tile) * tile_size + tile_size / two;
        const mid: [2]f32 = @as(@Vector(2, f32), @floatFromInt(middle));
        const carry = carry_of(engine_particle.wind_speed_in(&wind_memo, mid, now.strength));
        const index = index_of(@intCast(tile[0]), @intCast(tile[1]));
        const parts = split(unpack(cell), carry, hash(beat, @intCast(index)));
        const at: Place = .{ .tile = tile, .index = index, .slot = slot };
        spill(&next, now, at, parts, .{
            .north = tile[1] == self.origin[1],
            .west = tile[0] == self.origin[0],
            .south = tile[1] == end[1],
            .east = tile[0] == end[0],
        });
    }
    self.cells = next;
}

const tile_size: @Vector(2, i32) = @splat(layout.tile_px);
const two: @Vector(2, i32) = @splat(2);

// a tile of the window: its x and y, its index on the map and its slot
const Place = struct { tile: [2]i32, index: usize, slot: usize };
// the window's sides a tile lies on
const Sides = struct { north: bool, west: bool, south: bool, east: bool };

// a split into the next grid: cover and the window's north, south and east sides send a share
// back, the west side lets it go, a body sends the westward share round itself
fn spill(next: *Cells, now: Now, at: Place, parts: Split, side: Sides) void {
    const tx, const ty = at.tile;
    var stay = parts.stay;
    var north = parts.north;
    var south = parts.south;
    if (now.bodies.isSet(at.slot)) {
        const round = half(parts.west, @intCast(at.index));
        north += round;
        south += parts.west - round;
    } else if (!side.west) {
        const blocked = now.cover.isSet(at.index - 1);
        if (blocked) stay += parts.west else put(next, slot_of(tx - 1, ty), parts.west);
    }
    const east_blocked = side.east or now.cover.isSet(at.index + 1);
    if (east_blocked) stay += parts.east else put(next, slot_of(tx + 1, ty), parts.east);
    const north_blocked = side.north or now.cover.isSet(at.index - world_grid.w);
    if (north_blocked) stay += north else put(next, slot_of(tx, ty - 1), north);
    const south_blocked = side.south or now.cover.isSet(at.index + world_grid.w);
    if (south_blocked) stay += south else put(next, slot_of(tx, ty + 1), south);
    put(next, at.slot, stay);
}

fn put(cells: *Cells, slot: usize, more: @Vector(lanes_n, u16)) void {
    cells[slot] = pack(add_lanes(unpack(cells[slot]), more));
}

// lowbias32 (Wellons) of the step and the tile: the rounding draws
fn hash(beat: u32, tile: u32) u32 {
    return shader_hash.lowbias32((beat *% shader_hash.golden) ^
        (tile *% 0x85EBCA77));
}

pub fn total(cells: *const Cells) [lanes_n]u32 {
    var sum: [lanes_n]u32 = @splat(0);
    for (cells) |cell| {
        const lanes = unpack(cell);
        inline for (0..lanes_n) |k| sum[k] += lanes[k];
    }
    return sum;
}

test {
    _ = @import("test_cloud_grid.zig");
}
