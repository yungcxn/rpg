//! a dead man of the flag's crew as the strips show him: his body, what burns on him, his weapon

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Scratch = @import("../../cyborg/Scratch.zig");
const body_ink = @import("../body_ink.zig");
const stored = @import("../../../base/stored.zig");
const pirate_crew_pack = @import("../crew_pack.zig");
const number = @import("../../../base/number.zig");
const steel = @import("crew_weapon/steel.zig");
const kindled = @import("crew_weapon/kindled.zig");
const crew_weapon_smear = @import("crew_weapon/smear.zig");

const Color = palette.Color;

pub const Man = struct {
    who: pirate_crew_pack.Man,
    level: u2,
    move: pirate_crew_pack.Move,
    /// of the move's `pirate_crew_pack.table.strip`
    frame: u8 = 0,
    /// the point of the ground his feet stand on
    feet: [2]f64,
    left: bool = false,
    /// px over that ground: a hop
    up: f64 = 0,
    /// the strips' clock, a frame of 2 ticks: fire, lantern and pennant go by it
    t: usize = 0,
    /// his own: how his lantern swings, how he comes apart
    seed: u8 = 0,
    /// how far he is out of the turf, 0 to 1
    climbed: f64 = 1,
    /// how far the light in his skull has sunk, 1 not to 4 out; from 2 on nothing on him burns but
    /// the pike's lantern
    tone: u3 = 1,
    /// how much of him is gone, 0 to 1, from the head down
    gone: f64 = 0,
    /// strip frames since his blow left its wind up (cut, low, thrust, chop): its smear
    blow: ?usize = null,
    /// px a strip frame he goes ahead in that blow: the smear stays where the blade was
    stride: f64 = 0,

    /// him `tick` ticks into his move: its frame, the last one stays, and its smear
    pub fn at_tick(man: Man, tick: u32) Man {
        const strip = pirate_crew_pack.table.strip(man.who, man.level, man.move);
        const ticks = pirate_crew_pack.table.ticks[strip.first..][0..strip.count];
        var out = man;
        var end: u32 = 0;
        out.frame = for (ticks, 0..) |long, i| {
            end += long;
            if (tick < end) break @intCast(i);
        } else strip.count - 1;
        out.blow = switch (man.move) {
            .cut, .low, .thrust, .chop => if (tick < ticks[0]) null else (tick - ticks[0]) / 2,
            .stand, .walk, .rise, .aside, .look, .hands, .upright, .back => null,
            .guardwalk, .guard, .hail => null,
        };
        return out;
    }
};

/// how deep he stands in the turf before he climbs
const deep = 26;

/// what he comes apart by: rags torn off along a noise of his own
const Going = struct {
    gone: f64,
    seed: u32,

    const tall = 34;

    pub fn keeps(going: Going, x: f64, y: f64) bool {
        if (going.gone <= 0) return true;
        const over = (y + tall) / tall - (going.gone * 1.3 - 0.2);
        // the noise moves the line a quarter of him at most
        if (@abs(over) > 0.25) return over > 0;
        const torn = number.soft_noise(@intFromFloat(x), @intFromFloat(y), going.seed);
        return over + (torn - 0.5) * 0.5 > 0;
    }
};

pub fn draw(pen: anytype, scratch: *Scratch, man: Man) void {
    const table = &pirate_crew_pack.table;
    const strip = table.strip(man.who, man.level, man.move);
    // he is there from his own level on, and only with his own moves
    std.debug.assert(man.frame < strip.count);
    const frame = @as(usize, strip.first) + man.frame;
    const hand = table.hand[frame];
    const head = table.head[frame];
    const lights = man.tone < 2;

    const burning = stood(pen, man);
    const lit = stood(cyborg_ink.in_light(pen, &.{}), man);
    if (man.blow) |age| if (man.move != .thrust) crew_weapon_smear.swept(burning, scratch, .{
        .who = man.who,
        .level = man.level,
        .strip = strip,
        .move = man.move,
        .stride = man.stride,
    }, age);

    var px: stored.Px = undefined;
    px.read(table.body[frame], table.foot[frame]);
    // the light sinks in the bone, never in the skull sewn on his hat nor in his fists
    const brow: i32 = if (man.who == .axe) -hidden else head[1];
    px.draw(lit, &body_ink.as_is, -hidden, brow);
    px.draw(lit, &sinks[man.tone], brow, hidden);
    const off = table.off[frame];
    if (man.tone > 1 and off[0] != pirate_crew_pack.gone[0]) fist(&px, lit, off);
    const way: i32 = if (man.move == .aside or man.move == .look) -1 else 1;
    eyes(&px, if (lights) burning else lit, head, way, lights);

    // he hails with empty hands
    if (man.move == .hail) return;

    if (man.who == .axe and lights) kindled.crown(burning, scratch, &px, head, man.t);
    const held: steel.Held = .{
        .at = .{ cyborg_ink.float(hand[0]), cyborg_ink.float(hand[1]) },
        .degrees = cyborg_ink.float(table.angle[frame]),
        .level = man.level,
    };
    if (man.level == 3 and lights) switch (man.who) {
        .sabre, .axe => kindled.edge(burning, scratch, man.who, held, man.t),
        .pike => {},
    };
    if (man.who == .pike) switch (man.level) {
        3 => kindled.lantern(
            stood(cyborg_ink.in_light(pen, &.{ .snow, .sand }), man),
            scratch,
            held,
            man.t,
            man.seed,
        ),
        else => kindled.pennant(lit, scratch, held, man.t),
    };
    steel.draw(lit, scratch, man.who, held);
    fist(&px, lit, hand);
    if (man.blow) |age| if (man.move == .thrust) crew_weapon_smear.thorn(burning, hand, age);
}

// rows of his shade from the ground's line down, px each is shorter to both sides
const shade_rows = [_]struct { down: f64, less: i32 }{
    .{ .down = -1, .less = 1 }, .{ .down = 0, .less = 0 },
    .{ .down = 1, .less = 1 },  .{ .down = 2, .less = 3 },
};
// px of him over the ground that say how wide it is
const shades_px = 5;

/// what he shades, flat on the ground: it stays there as he hops
pub fn shade(pen: anytype, man: Man) void {
    if (man.gone >= 1) return;
    const table = &pirate_crew_pack.table;
    const frame = @as(usize, table.strip(man.who, man.level, man.move).first) + man.frame;
    var px: stored.Px = undefined;
    px.read(table.body[frame], table.foot[frame]);
    const sunk: i32 = @intFromFloat(number.half_even((1 - man.climbed) * deep));
    const wide: i32 = @intCast(px.tiles_wide * layout.tile_px);
    var from: i32 = std.math.maxInt(i32);
    var to: i32 = std.math.minInt(i32);
    for (0..shades_px) |row| for (0..@intCast(wide)) |column| {
        const x = px.left + @as(i32, @intCast(column));
        if (px.at(x, -1 - sunk - @as(i32, @intCast(row))) == .clear) continue;
        from = @min(from, x);
        to = @max(to, x);
    };
    const light = cyborg_ink.in_light(pen, &.{});
    for (shade_rows) |line| {
        var x = from +| line.less;
        while (x <= to -| line.less) : (x += 1) {
            const across = if (man.left) -1 - x else x;
            light.put(
                number.half_even(man.feet[0]) + cyborg_ink.float(across),
                number.half_even(man.feet[1]) + line.down,
                .green,
            );
        }
    }
}

// more px than a man is high or hangs below his feet
const hidden = 128;

fn stood(pen: anytype, man: Man) body_ink.Stood(@TypeOf(pen), Going) {
    return .{
        .pen = pen,
        .feet = .{ number.half_even(man.feet[0]), number.half_even(man.feet[1] - man.up) },
        .mirrored = man.left,
        .sunk = number.half_even((1 - man.climbed) * deep),
        .mask = .{ .gone = man.gone, .seed = man.seed },
    };
}

/// the bone by tone, 0 none: snow, sky and blue go down the ramp
const sinks = blk: {
    var maps: [5][16]Color = @splat(body_ink.as_is);
    const bone = [3]Color{ .snow, .sky, .blue };
    for (bone, [3]Color{ .sky, .blue, .blue }) |from, to| maps[2][@backingInt(from)] = to;
    for (bone, [3]Color{ .blue, .navy, .blue }) |from, to| maps[3][@backingInt(from)] = to;
    for (bone, [3]Color{ .navy, .navy, .navy }) |from, to| maps[4][@backingInt(from)] = to;
    break :blk maps;
};

// what glows in the two holes of his face, `way` -1: it is turned back over his shoulder
fn eyes(px: *const stored.Px, pen: anytype, head: [2]i8, way: i32, lights: bool) void {
    // his face is 7 px wide, the first hole 2 px behind its edge, or 1 before it turned
    const first = @as(i32, head[0]) + 1 + way;
    for ([_][2]i32{ .{ 0, 2 }, .{ 3, 2 }, .{ 0, 3 }, .{ 3, 3 }, .{ 1, 2 }, .{ 4, 2 } }) |hole| {
        const x = first + way * hole[0];
        const y = @as(i32, head[1]) + hole[1];
        const own = px.at(x, y);
        if (own != .sand and own != .orange) continue;
        pen.put(cyborg_ink.float(x), cyborg_ink.float(y), if (lights) own else .ink);
    }
}

// a fist over what it holds: 4 x 5 px of his body without the corners
fn fist(px: *const stored.Px, pen: anytype, hand: [2]i8) void {
    for (0..5) |row| for (0..4) |column| {
        if ((row == 0 or row == 4) and (column == 0 or column == 3)) continue;
        const x = @as(i32, hand[0]) - 2 + @as(i32, @intCast(column));
        const y = @as(i32, hand[1]) - 2 + @as(i32, @intCast(row));
        const own = px.at(x, y);
        if (own != .clear) pen.put(cyborg_ink.float(x), cyborg_ink.float(y), own);
    };
}

test {
    _ = @import("crew_weapon/test_crew.zig");
}
