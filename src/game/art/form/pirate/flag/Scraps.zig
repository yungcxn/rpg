//! all the flag, the skull and the crew have in the air: one pool, the oldest goes when it is full

const std = @import("std");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Scratch = @import("../../cyborg/Scratch.zig");
const number = @import("../../../base/number.zig");
const Scrap = @import("Scraps/Scrap.zig");
const scraps_shape = @import("Scraps/shape.zig");
const Scraps = @This();

pub const most = 96;

// how much of the field's depth the picture shows
const field_depth = 0.42;
// what a flag of each level sheds: often, seldom
const sheds = [3][2]Scrap.Kind{ .{ .thread, .rag }, .{ .cinder, .hem }, .{ .tongue, .rag } };
// what a hit tears loose
const torn = [3][3]Scrap.Kind{
    .{ .thread, .rag, .thread },
    .{ .cinder, .cinder, .hem },
    .{ .tongue, .tongue, .rag },
};
// what flies as rags off a man or the skull
const thrown_rags = [3][3]Scrap.Kind{
    .{ .thread, .rag, .rag },
    .{ .cinder, .hem, .cinder },
    .{ .tongue, .tongue, .rag },
};
// what a strong wind carries
const loads = [3][5]Scrap.Kind{
    .{ .blade, .blade, .leaf, .blade, .thread },
    .{ .blade, .leaf, .cinder, .blade, .hem },
    .{ .blade, .tongue, .blade, .rag, .tongue },
};

items: [most]Scrap = @splat(.{
    .kind = .thread,
    .layer = .behind,
    .life = 0,
    .at = .{ 0, 0 },
    .up = 0,
}),
len: u8 = 0,
rolls: number.Rolls = .init(1),

/// what the flag is doing as it sheds
pub const Shed = struct {
    // the world's line his feet stand on
    ground: f64,
    look: [2]f64,
    level: u2,
    // strip frames he has carried it
    time: u32,
    // px its middle went this frame
    speed: f64,
    // the air that lifts it beyond the common wind
    air: [2]f64 = .{ 0, 0 },
};

const Rags = struct { count: u8 = 8, power: f64 = 2, spread: f64 = 6, life: i32 = 24 };

const Grass = struct {
    count: u8 = 3,
    // px the wind carries it
    far: f64,
    spread: f64 = 5,
    life: i32 = 15,
    layer: Scrap.Layer = .behind,
};

/// one strip frame on; what flies home goes to where `home` is now, `wind` px a frame carry the
/// cloth and the fire that are in the air
pub fn step(scraps: *Scraps, home: Scrap.Home, wind: [2]f64) void {
    var kept: u8 = 0;
    for (scraps.items[0..scraps.len]) |*scrap| {
        scrap.step(home, wind);
        if (scrap.over()) continue;
        if (&scraps.items[kept] != scrap) scraps.items[kept] = scrap.*;
        kept += 1;
    }
    scraps.len = kept;
}

pub fn draw(scraps: *const Scraps, pen: anytype, layer: Scrap.Layer) void {
    var scratch: Scratch = undefined;
    for (scraps.items[0..scraps.len]) |*scrap| {
        if (scrap.now() == layer) scraps_shape.draw(pen, &scratch, scrap);
    }
}

fn add(scraps: *Scraps, scrap: Scrap) void {
    if (scraps.len == most) {
        // full: the one nearest its end goes
        var last = &scraps.items[0];
        for (scraps.items[1..]) |*one| {
            if (one.life - one.age < last.life - last.age) last = one;
        }
        last.* = scrap;
        return;
    }
    scraps.items[scraps.len] = scrap;
    scraps.len += 1;
}

// a piece of the flag: its own turn and size are the last two rolls
fn add_cloth(scraps: *Scraps, scrap: Scrap) void {
    var own = scrap;
    own.phase = @floatCast(scraps.rolls.unit() * 6.28);
    own.variant = scraps.rolls.below(97);
    scraps.add(own);
}

/// what comes off the cloth in a frame: a little at rest, a cloud of it in a sweep. `cloth` has
/// at(k, j), a place on it (k 0 at the pole, 1 at the tip; j -0.5 its upper hem, 0.5 its lower),
/// and hem_speed(k), px a frame there
pub fn shed(scraps: *Scraps, cloth: anytype, how: Shed) void {
    if (cloth.at(1, 0)[1] > how.ground - 2) return;
    const rolls = &scraps.rolls;
    const fast = std.math.clamp((how.speed - 5) / 26, 0, 1);
    const kind = sheds[how.level - 1];
    const end = 0.96;
    const time = how.time;
    switch (how.level) {
        0 => unreachable,
        1 => {
            if (time % 11 == 0) scraps.off(cloth, how, kind[0], end, rolls.between(-0.4, 0.4), 46);
            if (time % 37 == 9) scraps.off(cloth, how, kind[1], end, 0.2, 50);
            if (rolls.unit() < fast * 1.3) {
                const k = rolls.between(0.6, 1) * end;
                scraps.off(cloth, how, kind[0], k, if (rolls.below(2) == 0) -0.4 else 0.4, 40);
            }
            if (rolls.unit() < fast * 0.5) {
                scraps.off(cloth, how, kind[1], end, rolls.between(-0.3, 0.3), 44);
            }
        },
        2 => {
            if (time % 5 == 0) {
                const k = rolls.between(0.72, 1) * end;
                const j = rolls.between(-0.5, 0.5);
                scraps.off(cloth, how, kind[0], k, j, rolls.whole(24, 36));
            }
            if (time % 19 == 3) scraps.off(cloth, how, kind[1], end, rolls.between(-0.4, 0.4), 38);
            for (0..number.count_of(fast * 1.8)) |_| {
                const k = rolls.between(0.5, 1) * end;
                const hems = [_]f64{ -0.5, 0.5, rolls.between(-0.5, 0.5) };
                const j = hems[rolls.below(3)];
                scraps.off(cloth, how, kind[0], k, j, rolls.whole(18, 30));
            }
            if (rolls.unit() < fast * 0.6) {
                scraps.off(cloth, how, kind[1], end, rolls.between(-0.5, 0.5), 32);
            }
        },
        3 => {
            if (time % 7 == 0) {
                const k = rolls.between(0.45, 0.95) * end;
                scraps.off(cloth, how, kind[0], k, -0.5, rolls.whole(20, 28));
            }
            if (time % 31 == 5) scraps.off(cloth, how, kind[1], end, rolls.between(-0.4, 0.4), 54);
            for (0..number.count_of(fast * 2.4)) |_| {
                const k = rolls.between(0.35, 1) * end;
                const j: f64 = if (rolls.below(3) < 2) -0.5 else 0.5;
                scraps.off(cloth, how, kind[0], k, j, rolls.whole(14, 24));
            }
            if (rolls.unit() < fast * 0.5) {
                scraps.off(cloth, how, kind[1], end, rolls.between(-0.5, 0.5), 44);
            }
        },
    }
}

fn off(
    scraps: *Scraps,
    cloth: anytype,
    how: Shed,
    kind: Scrap.Kind,
    k: f64,
    j: f64,
    life: i32,
) void {
    const place = cloth.at(k, j);
    const speed = cloth.hem_speed(k);
    scraps.add_cloth(.{
        .kind = kind,
        .layer = .behind,
        .life = @intCast(life),
        .at = Scrap.narrow(.{ place[0], how.ground }),
        .up = @floatCast(@max(0, how.ground - place[1])),
        .speed = Scrap.narrow(.{
            speed[0] * 0.32 - how.look[0] * 0.35 + how.air[0] * 0.06,
            -how.look[1] * 0.35 * field_depth,
        }),
        .rise = @floatCast(scraps.rolls.between(0.1, 0.5) - speed[1] * 0.12),
    });
}

/// what a hit tears loose off the foe: `foe` its feet, `high` its middle over them, `blow` the
/// way of the blow
pub fn tear(
    scraps: *Scraps,
    foe: [2]f64,
    high: f64,
    blow: [2]f64,
    level: u2,
    size: f64,
) void {
    const side: f64 = if (blow[0] < 0) -1 else 1;
    // size to the power 0.4, for a size up to 4
    const strength = number.power(0.4, size / 4) * comptime std.math.pow(f64, 4, 0.4);
    const fan = cyborg_ink.float(4 + @as(usize, level) * 2);
    for (0..([3]usize{ 6, 6, 8 })[level - 1]) |i| {
        const aim = std.math.degreesToRadians(-20 - 130 * (cyborg_ink.float(i) + 0.5) / fan);
        const out = trig.cos(aim) * side;
        const up = -trig.sin(aim);
        const speed = scraps.rolls.between(1.2, 2.8) * strength;
        const kind = torn[level - 1][i % 3];
        const lift: f64 = switch (kind) {
            .cinder, .tongue => 0.5,
            .thread, .rag, .hem, .blade, .leaf, .ash, .clod, .turf, .ember => 0.9,
        };
        scraps.add_cloth(.{
            .kind = kind,
            .layer = .before,
            .at = Scrap.narrow(.{ foe[0] + out * 5, foe[1] + 1 }),
            .up = @floatCast(high + up * 5),
            .speed = Scrap.narrow(.{
                out * speed + blow[0] * 1.4,
                blow[1] * 1.4 * field_depth,
            }),
            .rise = @floatCast(up * speed * lift),
            .life = @intCast(scraps.rolls.whole(18, 28)),
        });
    }
}

/// rags thrown up from one place, `up` px over it
pub fn rags(scraps: *Scraps, at: [2]f64, up: f64, level: u2, how: Rags) void {
    const rolls = &scraps.rolls;
    for (0..how.count) |i| {
        const share = (cyborg_ink.float(i) + rolls.unit()) / cyborg_ink.float(how.count);
        const aim = std.math.degreesToRadians(-15 - 150 * share);
        const speed = how.power * rolls.between(0.5, 1.2);
        const x = at[0] + rolls.between(-1, 1) * how.spread;
        const y = at[1] + rolls.between(-2, 2);
        scraps.add_cloth(.{
            .kind = thrown_rags[level - 1][i % 3],
            .layer = .before,
            .at = Scrap.narrow(.{ x, y }),
            .up = @floatCast(@max(1, up + rolls.between(-4, 4))),
            .speed = Scrap.narrow(.{ trig.cos(aim) * speed, 0 }),
            .rise = @floatCast(-trig.sin(aim) * speed * 0.7),
            .life = @intCast(rolls.whole(@divFloor(how.life * 2, 3), how.life)),
        });
    }
}

/// a handful a strong wind has picked up and carries along `way`: grass, what the flag sheds
pub fn grass(
    scraps: *Scraps,
    at: [2]f64,
    up: f64,
    way: [2]f64,
    level: u2,
    how: Grass,
) void {
    const rolls = &scraps.rolls;
    const wave = rolls.unit() * 6;
    const first: usize = @intFromFloat(wave);
    for (0..how.count) |i| {
        const x = at[0] + rolls.between(-6, 6);
        const aside = rolls.between(-1, 1) * how.spread;
        const from_up = up + rolls.between(-4, 4);
        const life = how.life + rolls.whole(-2, 4);
        const far = rolls.between(0.75, 1.1) * how.far;
        scraps.add_cloth(.{
            .kind = loads[level - 1][(i + first) % 5],
            .path = .blown,
            .layer = how.layer,
            .age = -@as(i16, @intCast(i / 2)),
            .life = @intCast(life),
            .at = Scrap.narrow(.{ x, at[1] }),
            .up = @floatCast(@max(0, from_up)),
            .speed = Scrap.narrow(.{ way[0] * 3, 0 }),
            .from = .{ @floatCast(x), @floatCast(at[1]), @floatCast(from_up) },
            .drift = Scrap.narrow(.{ way[0] * far, way[1] * far * field_depth }),
            .aside = Scrap.narrow(.{
                -way[1] * aside / field_depth,
                @abs(way[0]) * aside,
            }),
            .wave = @floatCast(wave),
        });
    }
}

/// the burnt skull's flakes, home in one high arc over all heads; `look` his
pub fn ash(scraps: *Scraps, at: [2]f64, look: [2]f64) void {
    const rolls = &scraps.rolls;
    for (0..12) |i| {
        const x = at[0] + rolls.between(-6, 6);
        const wave = rolls.between(-3, 3);
        scraps.add_cloth(.{
            .kind = .ash,
            .path = .ash,
            .layer = .before,
            .age = -@as(i16, @intCast(i / 3)),
            .life = @intCast(11 + i % 3),
            .at = Scrap.narrow(.{ x, at[1] }),
            .up = 2,
            .speed = Scrap.narrow(.{ -look[0], 0 }),
            .rise = 0.5,
            .from = .{ @floatCast(x), @floatCast(at[1]), 2 },
            .wave = @floatCast(wave),
        });
    }
}

pub const leaving_frames = 10;

/// the two rags a dead man loses in the frame `frame` of his `leaving_frames`, from his head down;
/// they fly home
pub fn leave(scraps: *Scraps, man: [2]f64, level: u2, frame: u8) void {
    const rolls = &scraps.rolls;
    const left = 1 - cyborg_ink.float(frame + 1) / leaving_frames;
    const up: f32 = @floatCast(32 * left + 2);
    for (0..2) |i| {
        const x = man[0] + rolls.between(-7, 7);
        const wave = rolls.between(-5, 5);
        const often = (frame + i) % 3 != 2;
        scraps.add_cloth(.{
            .kind = if (often) .rag else thrown_rags[level - 1][0],
            .path = .home,
            .layer = .before,
            .life = 15 + frame / 2,
            .at = Scrap.narrow(.{ x, man[1] }),
            .up = up,
            .rise = 0.5,
            .from = .{ @floatCast(x), @floatCast(man[1]), up },
            .wave = @floatCast(wave),
        });
    }
}

/// a throw of earth, turf or embers
pub fn throw(scraps: *Scraps, kind: Scrap.Kind, at: [2]f64, how: Scrap.Throw) void {
    for (0..how.count) |i| scraps.add(.thrown(&scraps.rolls, kind, at, how, i));
}

/// earth and turf out of a place struck hard
pub fn clods(scraps: *Scraps, at: [2]f64) void {
    scraps.throw(.clod, at, .{ .count = 14, .power = 2.2, .lift = 3, .rest = 30 });
    scraps.throw(.turf, at, .{ .count = 9, .power = 2.4, .lift = 2.4, .rest = 24 });
}

/// sods thrown off a ring `radius` wide as the turf breaks open
pub fn sods(scraps: *Scraps, at: [2]f64, radius: f64, count: u8) void {
    const rolls = &scraps.rolls;
    for (0..count) |i| {
        const aim = cyborg_ink.float(i) * std.math.tau / cyborg_ink.float(count) +
            rolls.between(-0.2, 0.2);
        const cos = trig.cos(aim) * radius;
        const sin = trig.sin(aim) * radius;
        const rise = rolls.between(1.6, 3.4);
        scraps.add(.{
            .kind = if (i % 2 == 1) .clod else .turf,
            .layer = .before,
            .at = Scrap.narrow(.{ at[0] + cos * 0.5, at[1] + sin * 0.2 }),
            .up = 1,
            .speed = Scrap.narrow(.{ cos * 0.07, sin * 0.03 }),
            .rise = @floatCast(rise),
            .life = 26,
            .phase = @floatCast(rolls.unit() * 6),
        });
    }
}

test "scraps: a full pool drops the one nearest its end" {
    const t = std.testing;
    var scraps: Scraps = .{};
    for (0..most + 5) |i| {
        const life: i16 = @intCast(100 + i);
        scraps.add(.{ .kind = .rag, .layer = .behind, .life = life, .at = .{ 0, 0 }, .up = 0 });
    }
    try t.expectEqual(most, scraps.len);
    for (scraps.items) |scrap| try t.expect(scrap.life >= 105);
}

test "scraps: nothing sinks under the ground, all of it ends, what flies home gets there" {
    const t = std.testing;
    const Cloth = struct {
        fn at(_: @This(), k: f64, j: f64) [2]f64 {
            return .{ 40 - 30 * k, 30 + 20 * j };
        }

        fn hem_speed(_: @This(), k: f64) [2]f64 {
            return .{ -7 * k, 7 * k };
        }
    };
    const home: Scrap.Home = .{ .place = .{ 40, 38 }, .ground = 68 };
    for (1..4) |l| for ([_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |look| {
        const level: u2 = @intCast(l);
        var scraps: Scraps = .{ .rolls = .init(@intCast(l)) };
        for (0..150) |frame| {
            if (frame < 40) scraps.shed(Cloth{}, .{
                .ground = 68,
                .look = look,
                .level = level,
                .time = @intCast(frame),
                .speed = 31,
            });
            switch (frame) {
                4 => scraps.tear(.{ 90, 68 }, 9, look, level, 1.8),
                8 => scraps.rags(.{ 60, 68 }, 20, level, .{}),
                12 => scraps.grass(.{ 60, 68 }, 5, look, level, .{ .far = 90 }),
                16 => scraps.clods(.{ 60, 68 }),
                30 => scraps.sods(.{ 60, 68 }, 18, 7),
                42 => scraps.ash(.{ 110, 68 }, look),
                50...59 => scraps.leave(.{ 100, 60 }, level, @intCast(frame - 50)),
                else => {},
            }
            scraps.step(home, Scrap.no_wind);
            for (scraps.items[0..scraps.len]) |*scrap| {
                try t.expect(scrap.up >= 0);
                const homeward = scrap.path == .ash or scrap.path == .home;
                if (!homeward or scrap.age + 1 < scrap.life) continue;
                const missed = @abs(scrap.at[0] - 40) + @abs(scrap.at[1] - scrap.up - 38);
                try t.expect(missed < 24);
            }
        }
        try t.expectEqual(0, scraps.len);
    };
}
