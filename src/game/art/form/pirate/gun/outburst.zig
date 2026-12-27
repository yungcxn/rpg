//! the load goes off under him: fire over the grass, the chain on its rim, the field torn up

// a round thing of a stage and a level: it never turns with the look. `at` is where his gun stood;
// 1 a low torn wreath, 2 gold with the chain riding it, 3 the ground stands up in fire

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Scratch = @import("../../cyborg/Scratch.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const gun_crown = @import("crown.zig");
const crumbs = @import("piece/crumbs.zig");
const fire_glow = @import("piece/fire_glow.zig");
const Mark = @import("piece/Mark.zig");
const PxSum = @import("piece/PxSum.zig");
const soft = @import("piece/soft.zig");
const torn_chain = @import("outburst/torn_chain.zig");
const Sod = @import("outburst/Sod.zig");
const tongue = @import("piece/tongue.zig");
const Color = palette.Color;

pub const How = struct {
    level: u2,
    stage: u2,

    /// its size: 47 px to each side of him at 1
    pub fn reach(how: How) f64 {
        const by_level = [3]f64{ 1.08, 1.02, 1 };
        return ([3]f64{ 0.72, 1, 1.28 })[how.stage - 1] * by_level[how.level - 1];
    }

    fn blow(how: How) gun_crown.Blow {
        const size = ([3]f64{ 0.5, 0.62, 0.8 })[how.stage - 1];
        return .{ .size = size, .hot = how.level == 3 and how.stage > 1 };
    }

    fn slabs(how: How) u32 {
        return (@as(u32, how.stage) - 1) * 4;
    }
};

/// behind him or before him, by where his feet are
pub const Side = enum { behind, before };

const fire_life = 12;
// the earth comes up two frames after the fire, the slabs one to three after that
const crown_from = 2;
const slabs_from = 3;
pub const scorch_life = Mark.life;
pub const lies_life = crown_from + gun_crown.lies_life;
pub const stands_life = slabs_from + 2 + Sod.life - 1;

// its middle lies 2 px nearer to us than his feet, the crown 1 px
const nearer = 2;
// strips: the radius a frame, and how much of it is burnt out from the middle
const radii = [fire_life]f64{ 12, 24, 33, 39, 43, 45, 46, 47, 47, 47, 47, 47 };
const hollow = [fire_life]f64{ 0, 0.12, 0.3, 0.48, 0.62, 0.72, 0.8, 0.85, 0.9, 0.93, 0.96, 0.98 };
const tongue_high = [fire_life]f64{ 6, 13, 17, 17, 14, 11, 8, 5, 3, 0, 0, 0 };
const wreath_tones = [3][4]Color{
    .{ .snow, .sand, .orange, .rust },
    .{ .snow, .snow, .sand, .orange },
    .{ .snow, .sand, .orange, .red },
};
const chain_links = 7;
const chain_up = 5;

fn middle_of(at: [2]f64) [2]f64 {
    return .{ at[0], at[1] + nearer };
}

/// what lies on the ground, under all: scorch, light on the grass, the wreath of fire, the crater,
/// what fell, the shadows
pub fn lies(
    pen: anytype,
    shone: @TypeOf(pen),
    at: [2]f64,
    how: How,
    age: u32,
    seed: u32,
) void {
    if (age >= lies_life) return;
    const middle = middle_of(at);
    const size = how.reach();
    scorch(pen, middle, 17 * size, age, seed);
    fire_glow.draw(shone, .{
        .at = middle,
        .radius = 56 * size,
        .color = .sand,
        .life = 6,
    }, age);
    wreath(pen, middle, size, how.level, age);
    if (age >= crown_from) gun_crown.lies(
        pen,
        .{ at[0], at[1] + 1 },
        how.blow(),
        age - crown_from,
        crumbs.part_seed(seed, 4),
    );
    clods(pen, middle, how, .lying, age, seed);
    if (how.stage < 2) return;
    chain_leaves(pen, middle, how, .lying, age, seed);
    if (age < fire_life) for (0..2) |i| {
        const place = on_chain(middle, size, age, i);
        torn_chain.chain_shadow(pen, place, cyborg_ink.float(age + i), chain_links);
    };
    var slabs: [8]Sod = undefined;
    for (flying_slabs(&slabs, at, how, age, seed)) |*sod| sod.shadow(pen);
}

/// what stands or flies on one side of him, the far things first
pub fn stands(
    pen: anytype,
    at: [2]f64,
    how: How,
    side: Side,
    age: u32,
    seed: u32,
) void {
    if (age >= stands_life) return;
    const middle = middle_of(at);
    var slabs: [8]Sod = undefined;
    const flying: []Sod = if (cyborg_ink.has_earth(pen, at))
        flying_slabs(&slabs, at, how, age, seed)
    else
        &.{};
    var things: Things = .{ .line = at[1], .side = side };
    if (age < fire_life) things.add_fire(middle, how, age);
    if (age >= crown_from) {
        things.add(at[1] + 2 - 8, .jets, 0);
        things.add(at[1] + 1, .dust, 0);
    }
    for (flying, 0..) |*sod, i| things.add(sod.stands_at(at), .slab, i);
    const earth: [2]f64 = .{ at[0], at[1] + 1 };
    const crown_seed = crumbs.part_seed(seed, 4);
    for (things.sorted()) |thing| switch (thing.kind) {
        .tongue => rim_tongue(pen, middle, how, thing.index, age),
        .chain => {
            var place = on_chain(middle, how.reach(), age, thing.index);
            place[1] = number.half_even(place[1]) - chain_up;
            torn_chain.chain(pen, place, cyborg_ink.float(age + thing.index), chain_links);
        },
        .jets => gun_crown.jets(pen, earth, how.blow(), age - crown_from, crown_seed),
        .dust => gun_crown.dust(pen, earth, how.blow(), age - crown_from),
        .slab => flying[thing.index].draw(pen),
    };
    const which: crumbs.Which = switch (side) {
        .behind => .{ .behind = at[1] },
        .before => .{ .before = at[1] },
    };
    clods(pen, middle, how, which, age, seed);
    if (age >= crown_from)
        gun_crown.lumps(pen, earth, how.blow(), which, age - crown_from, crown_seed);
    if (how.stage > 1) chain_leaves(pen, middle, how, which, age, seed);
    if (how.stage > 2) flash_rays(pen, middle, at[1], side, age);
}

// what stands round him, by how near to us it is
const Things = struct {
    const Kind = enum { tongue, chain, jets, dust, slab };
    const Thing = struct { key: f64, kind: Kind, index: usize };

    line: f64,
    side: Side,
    list: [32]Thing = undefined,
    count: usize = 0,

    fn add(things: *Things, key: f64, kind: Kind, index: usize) void {
        const side: Side = if (key < things.line) .behind else .before;
        if (side != things.side) return;
        things.list[things.count] = .{ .key = key, .kind = kind, .index = index };
        things.count += 1;
    }

    fn add_fire(things: *Things, middle: [2]f64, how: How, age: u32) void {
        for (0..tongues_of(how.stage)) |i| {
            things.add(on_rim(middle, how, i, age)[1], .tongue, i);
        }
        if (how.stage > 1) for (0..2) |i| {
            things.add(on_chain(middle, how.reach(), age, i)[1] + 1, .chain, i);
        };
    }

    fn sorted(things: *Things) []const Thing {
        const list = things.list[0..things.count];
        std.sort.insertion(Thing, list, {}, struct {
            fn farther(_: void, a: Thing, b: Thing) bool {
                return a.key < b.key;
            }
        }.farther);
        return list;
    }
};

/// stage 3: the six fires it leaves
pub fn fires(at: [2]f64) [6]gun_crown.Fire {
    var out: [6]gun_crown.Fire = undefined;
    for (&out, 0..) |*fire, i| {
        const aim = cyborg_ink.float(i) * 1.1;
        fire.* = .{
            .at = .{ at[0] + trig.cos(aim) * 50, at[1] + nearer + trig.sin(aim) * 21 },
            .high = 7,
            .life = @intCast(26 + i * 2),
            .wait = @intCast(4 + i),
        };
    }
    return out;
}

/// burnt grass `r` px to each side; under the burst, and where the leap's shot went out
pub fn scorch(on: anytype, at: [2]f64, r: f64, age: u32, seed: u32) void {
    if (age >= scorch_life) return;
    const mark: Mark = .init(crumbs.part_seed(seed, 1), age);
    var rolls: number.Rolls = .init(crumbs.part_seed(seed, 0));
    const grain = rolls.below(99);
    const pen = scraps_shape.spot(on, at).in_light(&.{});
    const per_px = 1 / r;
    const wide = number.half_even(r) + 3;
    const high = number.half_even(r * 0.5) + 1;
    var y = -high;
    while (y <= high) : (y += 1) {
        const down = y * 2.4 * per_px;
        var noise: soft.Row = .init(y, grain);
        var row = mark.row(y);
        var x = -wide;
        while (x <= wide) : (x += 1) {
            const across = x * per_px;
            const far = @sqrt(across * across + down * down) + noise.at(x) * 0.5;
            if (far >= 1.05 or !row.keeps(x)) continue;
            const thin: Color = if (number.kept(@intFromFloat(x), @intFromFloat(y), 0.6))
                .wine
            else
                .green;
            pen.put(x, y, if (far < 0.62) .navy else thin);
        }
    }
}

const Turn = std.math.Complex(f64);

/// a ring of fire that runs out flat and burns through from its middle
fn wreath(pen: anytype, at: [2]f64, size: f64, level: u2, age: u32) void {
    if (age >= fire_life) return;
    const outer = radii[age] * size;
    const inner = outer * hollow[age];
    const colors = &wreath_tones[level - 1];
    const eaten = (cyborg_ink.float(age) - 4) * 0.12;
    // its edge waves by 1.35 at most
    const far_out = (outer * 1.35) * (outer * 1.35);
    const far_in = (inner * 0.65) * (inner * 0.65);
    var scratch: Scratch = undefined;
    const own = scraps_shape.spot(pen, at);
    const apart = own.apart(&scratch, 72);
    const wide = number.half_even(outer) + 8;
    const high = number.half_even(outer * 0.5) + 4;
    var y = -high - 1;
    while (y <= high) : (y += 1) {
        const down = y * 2.1;
        var edge: soft.Row = .init(y, 4);
        var holes: soft.Row = .init(y, 9);
        var x = -wide;
        while (x <= wide) : (x += 1) {
            const square = x * x + down * down;
            if (square > far_out or square <= far_in) continue;
            const far = @sqrt(square);
            const per_far = 1 / far;
            const waves = 1 + 0.2 * wave(x * per_far, down * per_far) + (edge.at(x) - 0.5) * 0.3;
            if (far <= inner * waves or far >= outer * waves) continue;
            if (holes.at(x * 0.8) <= eaten) continue;
            const burnt = (far - inner * waves) / @max(1, (outer - inner) * waves);
            apart.put(x, y, wreath_tone(colors, burnt, age));
        }
    }
    own.edged(&scratch, .ink);
}

fn wreath_tone(colors: *const [4]Color, burnt: f64, age: u32) Color {
    if ((burnt > 0.3 and age < 2) or (burnt > 0.7 and age < 4)) return colors[0];
    if (burnt > 0.45 and age < 7) return colors[1];
    return if (burnt > 0.2) colors[2] else colors[3];
}

// sin(11 a + 1) sin(5 a) of the angle whose cos and sin these are: powers of a turn, no angle
fn wave(cos: f64, sin: f64) f64 {
    const one: Turn = .init(cos, sin);
    const two = one.mul(one);
    const five = two.mul(two).mul(one);
    const eleven = five.mul(five).mul(one);
    const ahead = comptime .{ @cos(@as(f64, 1)), @sin(@as(f64, 1)) };
    return (eleven.im * ahead[0] + eleven.re * ahead[1]) * five.im;
}

fn tongues_of(stage: u2) usize {
    return 6 + 3 * @as(usize, stage);
}

// the turns of the tongues on the rim, by stage: cos and sin
const rim_turns = turns: {
    @setEvalBranchQuota(20_000);
    var out: [3][15][2]f64 = undefined;
    for (&out, 1..) |*turns, stage| for (turns, 0..) |*turn, i| {
        const count = 6.0 + 3.0 * @as(f64, stage);
        const aim = @as(f64, i) / count * std.math.tau + 0.2;
        turn.* = .{ @cos(aim), @sin(aim) };
    };
    break :turns out;
};

fn on_rim(middle: [2]f64, how: How, index: usize, age: u32) [2]f64 {
    const r = radii[age] * how.reach();
    const turn = rim_turns[how.stage - 1][index];
    return .{ middle[0] + turn[0] * r * 0.95, middle[1] + turn[1] * r * 0.46 };
}

// the near ones are lower than his boots; the third stage's stand as high as he
fn rim_tongue(pen: anytype, middle: [2]f64, how: How, index: usize, age: u32) void {
    const near: f64 = if (rim_turns[how.stage - 1][index][1] < 0.2) 1 else 0.55;
    const high = tongue_high[age] * ([3]f64{ 0.7, 0.9, 1.5 })[how.stage - 1] * near;
    if (high <= 2) return;
    tongue.draw(pen, on_rim(middle, how, index, age), .{
        .high = high,
        .wide = ([3]f64{ 2.6, 3, 4.4 })[how.stage - 1],
        .seed = @intCast(index * 3),
        .colors = &wreath_tones[how.level - 1],
    }, @intCast(age));
}

// where a chain rides the rim: they run round it as it opens
fn on_chain(middle: [2]f64, size: f64, age: u32, index: usize) [2]f64 {
    const r = radii[age] * size + 5;
    const aim = cyborg_ink.float(age) * 0.36 + cyborg_ink.float(index) * std.math.pi;
    return .{ middle[0] + trig.cos(aim) * r, middle[1] + trig.sin(aim) * r * 0.47 };
}

fn clods(
    pen: anytype,
    at: [2]f64,
    how: How,
    which: crumbs.Which,
    age: u32,
    seed: u32,
) void {
    const size = how.reach();
    crumbs.draw(pen, at, .{
        .kind = .dirt,
        .count = @intCast(number.count_of(16 * size)),
        .power = 3.4,
        .up = 3,
        .lift = 2.4,
        .life = 30,
        .rest = 20,
    }, which, age + 1, crumbs.part_seed(seed, 2));
    crumbs.draw(pen, at, .{
        .kind = .turf,
        .count = @intCast(number.count_of(14 * size)),
        .power = 3.8,
        .up = 3,
        .lift = 2.2,
        .life = 30,
        .rest = 20,
    }, which, age + 1, crumbs.part_seed(seed, 3));
}

// the grass each chain mows as it goes round
fn chain_leaves(
    pen: anytype,
    middle: [2]f64,
    how: How,
    which: crumbs.Which,
    age: u32,
    seed: u32,
) void {
    for (0..@min(age + 1, fire_life)) |n| {
        const then: u32 = @intCast(n);
        for (0..2) |i| crumbs.draw(pen, on_chain(middle, how.reach(), then, i), .{
            .kind = .turf,
            .count = 2,
            .power = 1.4,
            .up = 2,
            .lift = 1.6,
            .life = 18,
            .rest = 14,
        }, which, age - then, crumbs.part_seed(seed, @intCast(16 + 2 * n + i)));
    }
}

// where each slab is by now, those not up yet or gone left out
fn flying_slabs(slabs: *[8]Sod, at: [2]f64, how: How, age: u32, seed: u32) []Sod {
    var count: usize = 0;
    for (0..how.slabs()) |n| {
        const index: u32 = @intCast(n);
        const from = slabs_from + index % 3;
        if (age < from or age - from >= Sod.life) continue;
        const earth: [2]f64 = .{ at[0], at[1] + 1 };
        const sod = &slabs[count];
        sod.* = .thrown(earth, index, how.stage, crumbs.part_seed(seed, 8 + index));
        for (0..age - from + 1) |_| sod.step(at);
        if (!sod.over()) count += 1;
    }
    return slabs[0..count];
}

const rays = 19;
const rays_from = 1;
const rays_life = 20;

/// stage 3: long sparks flat out to all sides
fn flash_rays(pen: anytype, middle: [2]f64, line: f64, side: Side, age: u32) void {
    if (age < rays_from or age - rays_from >= rays_life) return;
    const time = cyborg_ink.float(age - rays_from);
    const fall = 0.12;
    const up = 6 + time * (1.4 - fall * 0.5 * (time - 1));
    const colors = [_]Color{ .snow, .sand, .orange, .red };
    const color = colors[(age - rays_from) * colors.len / rays_life];
    for (0..rays) |i| {
        const aim = cyborg_ink.float(i) * 0.33;
        const along: [2]f64 = .{ trig.cos(aim), trig.sin(aim) };
        const speed: [2]f64 = .{ along[0] * 5.5, along[1] * 2.6 };
        const y = middle[1] + along[1] * 9 + speed[1] * time;
        const own: Side = if (y + crumbs.nearer < line) .behind else .before;
        if (own != side) continue;
        const place: [2]f64 = .{
            middle[0] + along[0] * 20 + speed[0] * time,
            number.half_even(y) - number.half_even(up),
        };
        crumbs.streak(pen, place, .{ speed[0], speed[1] - 1.4 + fall * time }, 7, .{ color, .red });
    }
}

const here: [2]f64 = .{ 150.3, 120.4 };

test "burst: every stage of every level keeps the px compared with the picked strips' own" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (0..lies_life) |n| for ([3]u2{ 1, 2, 3 }) |level| for (1..@as(usize, level) + 1) |stage| {
        const how: How = .{ .level = level, .stage = @intCast(stage) };
        const age: u32 = @intCast(n);
        lies(pen, pen, here, how, age, 3);
        stands(pen, here, how, .behind, age, 3);
        stands(pen, here, how, .before, age, 3);
    };
    try t.expectEqual(@as(u64, 5658666213746801772), sum);
}

test "burst: nothing of it outlives its time, no part is cut off by it" {
    const t = std.testing;
    const how: How = .{ .level = 3, .stage = 3 };
    var last: [2]usize = .{ 0, 0 };
    for (0..200) |n| for (stands_life - 12..lies_life + 9) |age| {
        const seed: u32 = @intCast(n);
        var sum: u64 = 0;
        // under its own guard: what each piece says by itself
        gun_crown.lies(PxSum{ .sum = &sum }, here, how.blow(), @intCast(age - crown_from), seed);
        clods(PxSum{ .sum = &sum }, here, how, .lying, @intCast(age), seed);
        chain_leaves(PxSum{ .sum = &sum }, here, how, .lying, @intCast(age), seed);
        if (sum != 0) last[0] = @max(last[0], age);
        var slabs: [8]Sod = undefined;
        const flying = flying_slabs(&slabs, here, how, @intCast(age), seed);
        if (flying.len > 0) last[1] = @max(last[1], age);
    };
    try t.expect(last[0] < lies_life);
    try t.expectEqual(stands_life - 1, last[1]);
}

test {
    _ = torn_chain;
    _ = Sod;
    _ = tongue;
}
