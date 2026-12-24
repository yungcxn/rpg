//! tests: the cloud grid's split, advection, thinning, lee and the statuses it gives

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const t = std.testing;
const Clouds = @import("Clouds.zig");
const world_grid = @import("grid.zig");
const wind = @import("engine:shader/wind.zig");

const no_cover: world_grid.Tiles.Solid = .empty;
const no_bodies: Clouds.Bodies = .empty;

test "a share never takes more than there is: every density, share and draw (walked whole)" {
    for (0..Clouds.most + 1) |x| for (0..257) |k| for (0..256) |r| {
        const lanes: @Vector(Clouds.lanes_n, u16) = @splat(@intCast(x));
        const got = Clouds.share(lanes, @splat(@intCast(k)), @intCast(r));
        try t.expect(@reduce(.And, got <= lanes));
    };
    for (0..Clouds.most + 1) |x| for (0..2) |odd| {
        const lanes: @Vector(Clouds.lanes_n, u16) = @splat(@intCast(x));
        try t.expect(@reduce(.And, Clouds.half(lanes, @intCast(odd)) <= lanes));
    };
}

test "a split keeps every kind's mass: its five parts add up to at most what came in" {
    for (0..Clouds.most + 1) |density| for (0..256) |carry| for (0..64) |draw| {
        const r: u32 = @truncate(draw *% 0x4F1BBCDD);
        var lanes: @Vector(Clouds.lanes_n, u16) = @splat(0);
        inline for (0..Clouds.kinds) |k| lanes[k] = @intCast(density);
        const parts = Clouds.split(lanes, @intCast(carry), r);
        const out = parts.stay + parts.west + parts.east + parts.north + parts.south;
        inline for (0..8) |k| {
            try t.expect(out[k] <= lanes[k]);
            if (k >= Clouds.kinds) try t.expectEqual(@as(u16, 0), out[k]);
        }
        if (carry == 0) try t.expect(
            @reduce(.And, parts.west <= parts.east + @as(@Vector(Clouds.lanes_n, u16), @splat(1))),
        );
    };
}

test "pack and unpack are inverse on every nibble" {
    var prng = std.Random.DefaultPrng.init(7);
    for (0..10_000) |_| {
        const cell = prng.random().int(u32);
        try t.expectEqual(cell, Clouds.pack(Clouds.unpack(cell)));
    }
}

fn mid_of(tx: usize, ty: usize) [2]f32 {
    return .{ @as(f32, @floatFromInt(tx)) * 16 + 8, @as(f32, @floatFromInt(ty)) * 16 + 8 };
}

// the map index of the tile a slot holds, null past the map's end
fn map_index(clouds: *const Clouds, slot: usize) ?usize {
    const tile = clouds.tile_in(slot);
    if (tile[0] >= world_grid.w or tile[1] >= world_grid.h) return null;
    return Clouds.index_of(@intCast(tile[0]), @intCast(tile[1]));
}

const Fill = struct { cover: world_grid.Tiles.Solid, bodies: Clouds.Bodies, clouds: Clouds };

fn random_fill(seed: u64, cover_share: u8, body_share: u8, busy_share: u8) Fill {
    var prng = std.Random.DefaultPrng.init(seed);
    const rand = prng.random();
    var f: Fill = .{ .cover = no_cover, .bodies = .empty, .clouds = .{} };
    f.clouds.follow(mid_of(world_grid.w / 2, world_grid.h / 2));
    for (0..Clouds.cells_n) |slot| {
        if (rand.int(u8) < body_share) f.bodies.set(slot);
        const i = map_index(&f.clouds, slot) orelse continue;
        f.cover.setValue(i, rand.int(u8) < cover_share);
        if (f.cover.isSet(i) or rand.int(u8) >= busy_share) continue;
        var lanes: @Vector(Clouds.lanes_n, u16) = @splat(0);
        inline for (0..Clouds.kinds) |k| lanes[k] = rand.uintAtMost(u16, Clouds.most);
        f.clouds.cells[slot] = Clouds.pack(lanes);
    }
    return f;
}

fn expect_step_holds(fill: *Fill, tick: u32, strength: f32) !void {
    const before = Clouds.total(&fill.clouds.cells);
    fill.clouds.step(.{
        .tick = tick,
        .strength = strength,
        .at = mid_of(world_grid.w / 2, world_grid.h / 2),
        .cover = &fill.cover,
        .bodies = &fill.bodies,
    });
    const after = Clouds.total(&fill.clouds.cells);
    for (before, after, 0..) |b, a, k| {
        try t.expect(a <= b);
        if (k >= Clouds.kinds) try t.expectEqual(@as(u32, 0), a);
    }
    for (fill.clouds.cells, 0..) |cell, slot| {
        const covered = if (map_index(&fill.clouds, slot)) |i| fill.cover.isSet(i) else true;
        if (covered) try t.expectEqual(@as(u32, 0), cell);
    }
    try t.expect(fill.clouds.slide >= 0 and fill.clouds.slide < Clouds.slide_period * fixed.one);
}

test "random grids a minute of steps, calm to windy: no mass made, cover and free slots empty" {
    for (0..8) |seed| {
        var prng = std.Random.DefaultPrng.init(seed);
        const rand = prng.random();
        var fill = random_fill(seed, rand.int(u8) / 4, rand.int(u8) / 8, rand.int(u8));
        const strength = 1 + @as(f32, @floatFromInt(rand.uintAtMost(u8, 10))) / 10;
        var tick = rand.int(u32) / wind.wind_ticks * wind.wind_ticks;
        for (0..600) |_| {
            try expect_step_holds(&fill, tick, strength);
            tick +%= 1;
        }
    }
}

const Spot = struct { mass: u32, x: f32 };

// the mass of a kind and its middle column, in tiles
fn weigh(clouds: *const Clouds, kind: Clouds.Kind) Spot {
    var mass: u32 = 0;
    var x_sum: f32 = 0;
    for (clouds.cells, 0..) |cell, slot| {
        const density = Clouds.density(cell, kind);
        mass += density;
        const column: f32 = @floatFromInt(clouds.tile_in(slot)[0]);
        x_sum += @as(f32, @floatFromInt(density)) * column;
    }
    return .{ .mass = mass, .x = if (mass > 0) x_sum / @as(f32, @floatFromInt(mass)) else 0 };
}

fn puff(
    clouds: *Clouds,
    cover: *const world_grid.Tiles.Solid,
    kind: Clouds.Kind,
    tx: usize,
    ty: usize,
) void {
    for (0..3) |dy| for (0..3) |dx| {
        clouds.add(cover, kind, mid_of(tx + dx, ty + dy - 1), Clouds.most);
    };
}

// where a smoke puff's middle is after `secs` seconds from `start`, how much is left
fn carried(start: u32, strength: f32, secs: u32) [2]Spot {
    var clouds: Clouds = .{};
    puff(&clouds, &no_cover, .smoke, 60, 30);
    const was = weigh(&clouds, .smoke);
    for (0..secs * 60) |i| clouds.step(.{
        .tick = start + @as(u32, @intCast(i)),
        .strength = strength,
        .at = mid_of(60, 30),
        .cover = &no_cover,
        .bodies = &no_bodies,
    });
    return .{ was, weigh(&clouds, .smoke) };
}

test "the wind carries a puff west, a windy spell far, a calm day holds it near; never east" {
    var calm_far: f32 = 0;
    var windy_far: f32 = 0;
    for (0..8) |k| {
        const start: u32 = @intCast(k * 7919 * wind.wind_ticks);
        const calm = carried(start, 1, 5);
        const windy = carried(start, 2, 5);
        try t.expect(calm[1].x <= calm[0].x + 0.5 and windy[1].x <= windy[0].x + 0.5);
        try t.expect(calm[1].mass < calm[0].mass and calm[1].mass > 0);
        calm_far += calm[0].x - calm[1].x;
        windy_far += windy[0].x - windy[1].x;
    }
    try t.expect(calm_far / 8 < 2);
    try t.expect(windy_far > calm_far * 2);
}

test "every kind thins away to nothing when nothing feeds it" {
    for (std.enums.values(Clouds.Kind)) |kind| {
        var clouds: Clouds = .{};
        puff(&clouds, &no_cover, kind, 40, 30);
        for (0..120 * 60) |i| clouds.step(.{
            .tick = @intCast(i),
            .strength = 1,
            .at = mid_of(40, 30),
            .cover = &no_cover,
            .bodies = &no_bodies,
        });
        try t.expectEqual(@as(u32, 0), weigh(&clouds, kind).mass);
    }
}

// a source feeding smoke at a tile for `secs` in a windy spell, then what reached `probe`
fn fed(
    cover: *const world_grid.Tiles.Solid,
    bodies: *const Clouds.Bodies,
    source: [2]usize,
    probe: [2]usize,
) u32 {
    var clouds: Clouds = .{};
    var reached: u32 = 0;
    for (0..20 * 60) |i| {
        const tick: u32 = @intCast(i);
        if (tick % wind.wind_ticks == 0) clouds.add(
            cover,
            .smoke,
            mid_of(source[0], source[1]),
            6,
        );
        clouds.step(.{
            .tick = tick,
            .strength = 2,
            .at = mid_of(source[0], source[1]),
            .cover = cover,
            .bodies = bodies,
        });
        reached += clouds.density_at(.smoke, mid_of(probe[0], probe[1]));
    }
    return reached;
}

test "lee: a wall or a body upwind shelters the tile behind it" {
    const open = fed(&no_cover, &no_bodies, .{ 52, 30 }, .{ 48, 30 });
    var wall = no_cover;
    for (24..37) |y| wall.set(Clouds.index_of(50, y));
    const walled = fed(&wall, &no_bodies, .{ 52, 30 }, .{ 48, 30 });
    try t.expect(open > 100);
    try t.expect(walled * 10 < open);
    const beside = fed(&no_cover, &no_bodies, .{ 52, 30 }, .{ 51, 30 });
    var body: Clouds.Bodies = .empty;
    body.set((Clouds{}).slot_at(mid_of(52, 30)).?);
    const behind_body = fed(&no_cover, &body, .{ 52, 30 }, .{ 51, 30 });
    try t.expect(behind_body * 2 < beside);
}

test "statuses: smoke, dust or mist smoke a body, scent tracks it, chaff counts" {
    var clouds: Clouds = .{};
    const spot = mid_of(10, 10);
    try t.expectEqual(Clouds.Air{}, clouds.air(spot));
    clouds.add(&no_cover, .mist, spot, Clouds.smoked_at - 1);
    try t.expect(!clouds.air(spot).smoked);
    clouds.add(&no_cover, .mist, spot, 1);
    try t.expect(clouds.air(spot).smoked);
    clouds.add(&no_cover, .scent, spot, Clouds.tracked_at);
    clouds.add(&no_cover, .chaff, spot, Clouds.chaffed_at);
    const air_here = clouds.air(spot);
    try t.expect(air_here.tracked and air_here.chaffed());
    try t.expect(!clouds.air(mid_of(11, 10)).smoked);
    clouds.add(&no_cover, .musk, mid_of(12, 10), Clouds.most);
    try t.expectEqual(Clouds.Air{}, clouds.air(mid_of(12, 10)));
    var wall = no_cover;
    wall.set(Clouds.index_of(3, 3));
    clouds.add(&wall, .smoke, mid_of(3, 3), Clouds.most);
    try t.expectEqual(@as(u4, 0), clouds.density_at(.smoke, mid_of(3, 3)));
    try t.expectEqual(@as(u4, 0), clouds.density_at(.smoke, .{ -5, 3 }));
}

test "the window follows: a cloud stays on its tile, what leaves is gone when he is back" {
    var clouds: Clouds = .{};
    const far = mid_of(world_grid.w - 1, world_grid.h - 1);
    const here = mid_of(world_grid.w / 2, world_grid.h / 2);
    clouds.follow(here);
    clouds.add(&no_cover, .smoke, here, 9);
    clouds.follow(.{ here[0] + 5 * 16, here[1] + 3 * 16 });
    try t.expectEqual(@as(u4, 9), clouds.density_at(.smoke, here));
    try t.expectEqual(@as(u32, 9), Clouds.total(&clouds.cells)[0]);

    clouds.follow(.{ 0, 0 });
    const first = mid_of(0, 0);
    clouds.add(&no_cover, .dust, first, 7);
    clouds.follow(far);
    clouds.add(&no_cover, .chaff, far, 5);
    try t.expectEqual(@as(u4, 5), clouds.density_at(.chaff, far));
    clouds.follow(first);
    const left = world_grid.w > Clouds.window[0] or world_grid.h > Clouds.window[1];
    try t.expectEqual(@as(u4, if (left) 0 else 7), clouds.density_at(.dust, first));
    for (clouds.cells, 0..) |cell, slot| {
        if (map_index(&clouds, slot) == null) try t.expectEqual(@as(u32, 0), cell);
    }
}
