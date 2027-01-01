//! what lives round a lamp of the Lure: one drips, small lights fly in to it, black fry swim out

const std = @import("std");
const Sorted = @import("engine:Sorted.zig");
const cell = @import("engine:sheet/cell.zig");
const trig = @import("engine:trig.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const Layer = @import("../../../fight/Layer.zig");
const stored = @import("../../../../art/base/stored.zig");
const number = @import("../../../../art/base/number.zig");
const alien_pack = @import("../../../../art/form/alien/pack.zig");
const great_lamp = @import("../../../../art/form/alien/lure/great_lamp.zig");

const Tables = alien_pack.Tables;
const Fx = Tables.Of(.lurefx);

/// strips of two ticks: a new one every so many, how long it lives, the first of lamp 0, 1, 2
const Brood = struct { every: u32, lives: u32, first: [alien_pack.levels]u32 };
const drips: Brood = .{ .every = 30, .lives = 30, .first = .{ 24, 24, 24 } };
const moths: Brood = .{ .every = 17, .lives = 44, .first = .{ 5, 11, 17 } };
const fries: Brood = .{ .every = 46, .lives = 40, .first = .{ 6, 20, 34 } };

/// moths at once round a lamp, and the runs of a fry
const most_moths = (moths.lives + moths.every - 1) / moths.every;
const max_fry = 40;
pub const max_sprites: usize = alien_pack.levels * @as(usize, @max(most_moths, max_fry));

/// where a lamp is: px on the ground, its middle over it
pub const Lamp = struct { j: usize, at: [2]f32, up: f32, key: f32 };

pub fn add(
    sorted: *Sorted,
    layer: *Layer,
    lamp: Lamp,
    level: u2,
    clock: u32,
    cam: [2]f32,
) void {
    switch (level) {
        0 => {},
        1 => if (age_of(drips, lamp.j, clock, 0)) |age| add_drip(sorted, lamp, age),
        2 => for (0..most_moths) |before| {
            const age = age_of(moths, lamp.j, clock, @intCast(before)) orelse continue;
            add_moth(sorted, lamp, age, clock - age);
        },
        3 => if (age_of(fries, lamp.j, clock, 0)) |age| {
            add_fry(sorted, layer, lamp, age, clock - age, cam);
        },
    }
}

// strips the one that came `before` others is old by now, null: it is gone
fn age_of(brood: Brood, j: usize, clock: u32, before: u32) ?u32 {
    const since = clock +% brood.every * 2 - brood.first[j];
    const age = @mod(since, brood.every) + before * brood.every;
    return if (age < brood.lives and age <= clock) age else null;
}

const falls = 0.16;
/// strips a splash's three pictures stay
const splash_for = 13;

fn add_drip(sorted: *Sorted, lamp: Lamp, age: u32) void {
    const from = @max(3, lamp.up - 5);
    const n: f32 = @floatFromInt(age);
    const up = from - falls / 2.0 * n * (n + 1);
    if (up > 0) return add_piece(sorted, .drip, 0, 1, lamp, .{ 0, 0 }, up);
    const lands = @ceil(@sqrt(from * 2 / falls + 0.25) - 0.5);
    const since = n - lands;
    if (since >= splash_for) return;
    const at: usize = @intFromFloat(@max(0, since) * 3 / splash_for);
    add_piece(sorted, .drip, 1 + at, 1, lamp, .{ 0, 0 }, 0);
}

fn add_moth(sorted: *Sorted, lamp: Lamp, age: u32, born: u32) void {
    const round = angle(born, 2.4) + 0.2 * @as(f64, @floatFromInt(age));
    const gone = @as(f64, @floatFromInt(age)) / moths.lives;
    const radius = 15 * number.power(0.7, 1 - gone);
    const dies = age + 4 >= moths.lives;
    const frame: usize = if (dies) 3 else age / 2 % 2;
    const off = [2]f32{ @floatCast(trig.cos(round) * radius), @floatCast(trig.sin(round) * 2) };
    const up = lamp.up - 6 + @as(f32, @floatCast(trig.sin(round) * radius * 0.7));
    add_piece(sorted, .moth, frame, 2, lamp, off, @max(2, up));
}

fn add_fry(
    sorted: *Sorted,
    layer: *Layer,
    lamp: Lamp,
    age: u32,
    born: u32,
    cam: [2]f32,
) void {
    const now = swims(born, age);
    var swum: [8][2]f64 = undefined;
    for (&swum, 0..) |*place, ago| {
        const then = swims(born, age -| @as(u32, @intCast(ago)));
        place.* = .{ then[0] - now[0], then[1] - now[1] };
    }
    layer.begin(cam);
    const middle = [2]f64{ @round(lamp.at[0]), @round(lamp.at[1] - lamp.up) };
    const gone = @as(f64, @floatFromInt(age)) / fries.lives;
    great_lamp.fry(&swum, gone, Round{
        .pen = layer.pen(),
        .at = .{ middle[0] + @round(now[0]), middle[1] + @round(now[1]) },
    });
    layer.put(sorted, lamp.key + 0.05);
}

// px off the lamp's middle, down the picture
fn swims(born: u32, age: u32) [2]f64 {
    const ticks: f64 = @floatFromInt(age);
    const round = angle(born, 1.7) + 0.16 * ticks;
    const radius = 4 + 13 * ticks / fries.lives;
    return .{ trig.cos(round) * radius, 6 - trig.sin(round * 1.3) * radius * 0.7 };
}

// each begins somewhere else round the lamp
fn angle(born: u32, turn: f64) f64 {
    const all = @as(f64, @floatFromInt(born)) * turn / std.math.tau;
    return (all - @floor(all)) * std.math.tau;
}

const Round = struct {
    pen: Layer.Pen,
    at: [2]f64,

    pub fn put(self: Round, x: f64, y: f64, color: palette.Color) void {
        self.pen.put(self.at[0] + x, self.at[1] + y, color);
    }
};

fn add_piece(
    sorted: *Sorted,
    move: Fx.Move,
    nth: usize,
    level: u2,
    lamp: Lamp,
    off: [2]f32,
    up: f32,
) void {
    const strip = Fx.strip(move, level, .right);
    const at = [2]f32{ @round(lamp.at[0] + off[0]), @round(lamp.at[1] + off[1] - up) };
    for (Tables.pieces(&Tables.frames[strip.first + nth])) |piece| {
        const drawn = stored.standing(at, @intCast(piece.body), piece.foot, false);
        sorted.add_keyed(cell.unlit(drawn), lamp.key + 0.05);
    }
}

test "lure: a drip falls and splashes, moths and fry come and go, none outlives its time" {
    const t = std.testing;
    const view_probe = struct {
        fn most(level: u2) usize {
            var highest: usize = 0;
            var items: [max_sprites]Sorted.Keyed = undefined;
            var layer: Layer = undefined;
            for (0..400) |clock| {
                var ground: [0]layout.Sprite = .{};
                var sorted: Sorted = .{ .items = &items, .ground = &ground };
                const lamp: Lamp = .{ .j = clock % 3, .at = .{ 100, 100 }, .up = 14, .key = 0 };
                add(&sorted, &layer, lamp, level, @intCast(clock), .{ 0, 0 });
                highest = @max(highest, sorted.n);
            }
            return highest;
        }
    };
    try t.expectEqual(1, view_probe.most(1));
    try t.expectEqual(most_moths, view_probe.most(2));
    const fry = view_probe.most(3);
    try t.expect(fry > 8 and fry <= max_fry);
}
