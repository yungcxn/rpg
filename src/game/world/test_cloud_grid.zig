//! tests: the cloud grid's split, advection, thinning, lee and the statuses it gives

const std = @import("std");
const t = std.testing;
const Clouds = @import("Clouds.zig");
const grid = @import("overworld/grid.zig");
const engine = @import("engine");

const no_cover: grid.Tiles.Solid = @splat(false);
const no_bodies: Clouds.Bodies = .empty;

test "a share never takes more than there is: every density, share and draw (walked whole)" {
    for (0..Clouds.most + 1) |x| for (0..257) |k| for (0..256) |r| {
        const lanes: Clouds.Lanes = @splat(@intCast(x));
        const got = Clouds.share(lanes, @splat(@intCast(k)), @intCast(r));
        try t.expect(@reduce(.And, got <= lanes));
    };
    for (0..Clouds.most + 1) |x| for (0..2) |odd| {
        const lanes: Clouds.Lanes = @splat(@intCast(x));
        try t.expect(@reduce(.And, Clouds.half(lanes, @intCast(odd)) <= lanes));
    };
}

test "a split keeps every kind's mass: its five parts add up to at most what came in" {
    for (0..Clouds.most + 1) |d| for (0..256) |carry| for (0..64) |draw| {
        const r: u32 = @truncate(draw *% 0x4F1BBCDD);
        var lanes: Clouds.Lanes = @splat(0);
        inline for (0..Clouds.kinds) |k| lanes[k] = @intCast(d);
        const s = Clouds.split(lanes, @intCast(carry), r);
        const out = s.stay + s.west + s.east + s.north + s.south;
        inline for (0..8) |k| {
            try t.expect(out[k] <= lanes[k]);
            if (k >= Clouds.kinds) try t.expectEqual(@as(u16, 0), out[k]);
        }
        if (carry == 0) try t.expect(
            @reduce(.And, s.west <= s.east + @as(Clouds.Lanes, @splat(1))),
        );
    };
}

test "pack and unpack are inverse on every nibble" {
    var prng = std.Random.DefaultPrng.init(7);
    for (0..10_000) |_| {
        const c = prng.random().int(u32);
        try t.expectEqual(c, Clouds.pack(Clouds.unpack(c)));
    }
}

fn mid_of(tx: usize, ty: usize) [2]f32 {
    return .{ @as(f32, @floatFromInt(tx)) * 16 + 8, @as(f32, @floatFromInt(ty)) * 16 + 8 };
}

const Fill = struct { cover: grid.Tiles.Solid, bodies: Clouds.Bodies, clouds: Clouds };

fn random_fill(seed: u64, cover_share: u8, body_share: u8, busy_share: u8) Fill {
    var prng = std.Random.DefaultPrng.init(seed);
    const rand = prng.random();
    var f: Fill = .{ .cover = no_cover, .bodies = .empty, .clouds = .{} };
    for (0..Clouds.cells_n) |i| {
        f.cover[i] = rand.int(u8) < cover_share;
        if (rand.int(u8) < body_share) f.bodies.set(i);
        if (f.cover[i] or rand.int(u8) >= busy_share) continue;
        var lanes: Clouds.Lanes = @splat(0);
        inline for (0..Clouds.kinds) |k| lanes[k] = rand.uintAtMost(u16, Clouds.most);
        f.clouds.cells[i] = Clouds.pack(lanes);
    }
    return f;
}

fn expect_step_holds(f: *Fill, tick: u32, strength: f32) !void {
    const before = Clouds.total(&f.clouds.cells);
    f.clouds.step(.{
        .tick = tick,
        .strength = strength,
        .at = mid_of(grid.w / 2, grid.h / 2),
        .cover = &f.cover,
        .bodies = &f.bodies,
    });
    const after = Clouds.total(&f.clouds.cells);
    for (before, after, 0..) |b, a, k| {
        try t.expect(a <= b);
        if (k >= Clouds.kinds) try t.expectEqual(@as(u32, 0), a);
    }
    for (f.clouds.cells, f.cover) |c, covered| if (covered) try t.expectEqual(@as(u32, 0), c);
    try t.expect(f.clouds.slide >= 0 and f.clouds.slide < Clouds.slide_period);
}

// FIXME: this and the property test below run the same expect_step_holds over random fills,
// the second over a minute of steps calm and windy, which covers these single steps: one test
test "fuzz: a step never makes mass, never fills cover, never touches the free slots" {
    try t.fuzz({}, struct {
        fn one(_: void, smith: *t.Smith) !void {
            var f = random_fill(
                smith.value(u64),
                smith.value(u8) / 4,
                smith.value(u8) / 8,
                smith.value(u8),
            );
            const strength = 1 + @as(f32, @floatFromInt(smith.valueRangeAtMost(u8, 0, 10))) / 10;
            var tick = smith.value(u32) / engine.wind.wind_ticks * engine.wind.wind_ticks;
            while (!smith.eosWeightedSimple(3, 1)) {
                try expect_step_holds(&f, tick, strength);
                tick +%= engine.wind.wind_ticks;
            }
        }
    }.one, .{});
}

test "property: random grids over a minute of steps, calm and windy, never gain mass" {
    for (0..6) |seed| {
        var f = random_fill(seed, 30, 10, 80);
        const strength: f32 = if (seed % 2 == 0) 1 else 2;
        var tick: u32 = @intCast(seed * 977 * engine.wind.wind_ticks);
        for (0..600) |_| {
            try expect_step_holds(&f, tick, strength);
            tick += 1;
        }
    }
}

const Spot = struct { mass: u32, x: f32 };

// the mass of a kind and its middle column, in tiles
fn weigh(d: *const Clouds, kind: Clouds.Kind) Spot {
    var mass: u32 = 0;
    var x_sum: f32 = 0;
    for (d.cells, 0..) |c, i| {
        const v = Clouds.density(c, kind);
        mass += v;
        x_sum += @as(f32, @floatFromInt(v)) * @as(f32, @floatFromInt(i % grid.w));
    }
    return .{ .mass = mass, .x = if (mass > 0) x_sum / @as(f32, @floatFromInt(mass)) else 0 };
}

fn puff(d: *Clouds, cover: *const grid.Tiles.Solid, kind: Clouds.Kind, tx: usize, ty: usize) void {
    for (0..3) |dy| for (0..3) |dx| d.add(cover, kind, mid_of(tx + dx, ty + dy - 1), Clouds.most);
}

// where a smoke puff's middle is after `secs` seconds from `start`, how much is left
fn carried(start: u32, strength: f32, secs: u32) [2]Spot {
    var d: Clouds = .{};
    puff(&d, &no_cover, .smoke, 60, 30);
    const was = weigh(&d, .smoke);
    for (0..secs * 60) |i| d.step(.{
        .tick = start + @as(u32, @intCast(i)),
        .strength = strength,
        .at = mid_of(60, 30),
        .cover = &no_cover,
        .bodies = &no_bodies,
    });
    return .{ was, weigh(&d, .smoke) };
}

test "the wind carries a puff west, a windy spell far, a calm day holds it near; never east" {
    var calm_far: f32 = 0;
    var windy_far: f32 = 0;
    for (0..8) |k| {
        const start: u32 = @intCast(k * 7919 * engine.wind.wind_ticks);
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
        var d: Clouds = .{};
        puff(&d, &no_cover, kind, 40, 30);
        for (0..120 * 60) |i| d.step(.{
            .tick = @intCast(i),
            .strength = 1,
            .at = mid_of(40, 30),
            .cover = &no_cover,
            .bodies = &no_bodies,
        });
        try t.expectEqual(@as(u32, 0), weigh(&d, kind).mass);
    }
}

// a source feeding smoke at a tile for `secs` in a windy spell, then what reached `probe`
fn fed(
    cover: *const grid.Tiles.Solid,
    bodies: *const Clouds.Bodies,
    source: [2]usize,
    probe: [2]usize,
) u32 {
    var d: Clouds = .{};
    var reached: u32 = 0;
    for (0..20 * 60) |i| {
        const tick: u32 = @intCast(i);
        if (tick % engine.wind.wind_ticks == 0) d.add(
            cover,
            .smoke,
            mid_of(source[0], source[1]),
            6,
        );
        d.step(.{
            .tick = tick,
            .strength = 2,
            .at = mid_of(source[0], source[1]),
            .cover = cover,
            .bodies = bodies,
        });
        reached += Clouds.density(d.cells[Clouds.index_of(probe[0], probe[1])], .smoke);
    }
    return reached;
}

test "lee: a wall or a body upwind shelters the tile behind it" {
    const open = fed(&no_cover, &no_bodies, .{ 52, 30 }, .{ 48, 30 });
    var wall = no_cover;
    for (24..37) |y| wall[Clouds.index_of(50, y)] = true;
    const walled = fed(&wall, &no_bodies, .{ 52, 30 }, .{ 48, 30 });
    try t.expect(open > 100);
    try t.expect(walled * 10 < open);
    const beside = fed(&no_cover, &no_bodies, .{ 52, 30 }, .{ 51, 30 });
    var body: Clouds.Bodies = .empty;
    body.set(Clouds.index_of(52, 30));
    const behind_body = fed(&no_cover, &body, .{ 52, 30 }, .{ 51, 30 });
    try t.expect(behind_body * 2 < beside);
}

test "statuses: smoke, dust or mist smoke a body, scent tracks it, chaff counts" {
    var d: Clouds = .{};
    const spot = mid_of(10, 10);
    try t.expectEqual(Clouds.Air{}, d.air(spot));
    d.add(&no_cover, .mist, spot, Clouds.smoked_at - 1);
    try t.expect(!d.air(spot).smoked);
    d.add(&no_cover, .mist, spot, 1);
    try t.expect(d.air(spot).smoked);
    d.add(&no_cover, .scent, spot, Clouds.tracked_at);
    d.add(&no_cover, .chaff, spot, Clouds.chaffed_at);
    const a = d.air(spot);
    try t.expect(a.tracked and a.chaffed());
    try t.expect(!d.air(mid_of(11, 10)).smoked);
    d.add(&no_cover, .musk, mid_of(12, 10), Clouds.most);
    try t.expectEqual(Clouds.Air{}, d.air(mid_of(12, 10)));
    var wall = no_cover;
    wall[Clouds.index_of(3, 3)] = true;
    d.add(&wall, .smoke, mid_of(3, 3), Clouds.most);
    try t.expectEqual(@as(u4, 0), d.density_at(.smoke, mid_of(3, 3)));
    try t.expectEqual(@as(u4, 0), d.density_at(.smoke, .{ -5, 3 }));
}
