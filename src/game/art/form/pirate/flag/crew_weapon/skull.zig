//! the skull off the flag's cloth: it flies, bites, falls to ash

const std = @import("std");
const palette = @import("palette");
const cyborg_ink = @import("../../../cyborg/ink.zig");
const Scratch = @import("../../../cyborg/Scratch.zig");
const body_ink = @import("../../body_ink.zig");
const stored = @import("../../../../base/stored.zig");
const pirate_crew_pack = @import("../../crew_pack.zig");
const number = @import("../../../../base/number.zig");

const Color = palette.Color;
const float = cyborg_ink.float;

pub const Head = struct {
    level: u2,
    flight: pirate_crew_pack.Flight,
    facing: pirate_crew_pack.Facing,
    /// right turned over
    left: bool = false,
    /// of the flight's `pirate_crew_pack.table.skull`
    frame: u8,
    /// the point of the ground under it
    feet: [2]f64,
    /// px its jaw is over that ground
    up: f64,
    /// strip frames since it began to fall to ash, 0 to `ash_frames` - 1; `frame` is the last it
    /// showed before
    ash: ?u8 = null,
};

pub const ash_frames = 6;

pub fn draw(pen: anytype, scratch: *Scratch, skull: Head) void {
    const dark = skull.flight == .dark;
    if (skull.ash) |age| return ash(cyborg_ink.in_light(pen, &.{}), scratch, skull, age);
    const strip = pirate_crew_pack.table.skull(skull.level, skull.flight, skull.facing);
    const frame = @as(usize, strip.first) + skull.frame;
    if (dark) body(cyborg_ink.in_light(pen, &.{}), skull, frame) else body(pen, skull, frame);
}

/// what it shades, flat on the ground under it
pub fn shade(pen: anytype, skull: Head) void {
    const wide = ([3]f64{ 5, 6, 7 })[skull.level - 1];
    const light = cyborg_ink.in_light(pen, &.{});
    for ([3]f64{ -1, 0, 1 }) |down| {
        // of an oval 1.8 px high to each side
        const share = down / 1.8;
        const reach = @floor(wide * @sqrt(1 - share * share));
        var x = -reach;
        while (x <= reach) : (x += 1) light.put(
            number.half_even(skull.feet[0]) + x,
            number.half_even(skull.feet[1]) + down,
            .green,
        );
    }
}

fn body(pen: anytype, skull: Head, frame: usize) void {
    var px: stored.Px = undefined;
    px.read(pirate_crew_pack.table.body[frame], pirate_crew_pack.table.foot[frame]);
    px.draw(stood(pen, skull), &body_ink.as_is, -64, 64);
}

fn stood(pen: anytype, skull: Head) body_ink.Stood(@TypeOf(pen), body_ink.Whole) {
    return .{
        .pen = pen,
        .feet = .{ number.half_even(skull.feet[0]), number.half_even(skull.feet[1] - skull.up) },
        .mirrored = skull.left,
        .mask = .{},
    };
}

// it caves in from the crown: no fire, no blades, its bone in the dark, then gone along a noise
fn ash(on: anytype, scratch: *Scratch, skull: Head, age: u8) void {
    const dark = skull.flight == .dark;
    const bare: pirate_crew_pack.Bare = switch (skull.flight) {
        .out, .fly, .bare => .flown,
        .bite => if (skull.frame % 4 < 2) .shut else .open,
        .dark => .dark,
    };
    const level: u2 = if (dark) 1 else skull.level;
    const first = pirate_crew_pack.table.skull(level, .bare, skull.facing).first;
    const frame = first + @backingInt(bare);
    var px: stored.Px = undefined;
    px.read(pirate_crew_pack.table.body[frame], pirate_crew_pack.table.foot[frame]);

    const dead = float(age + 1) / ash_frames;
    const colors = &burnt[@intFromBool(dead >= 0.6)];
    const high = ([pirate_crew_pack.levels]f64{ 12, 13, 15 })[level - 1];
    const wide = 32;
    const ground = wide - 6;
    const jaw = ground - 2;
    // a row's px are stale until something falls in it
    var fallen: [wide][wide]Color = undefined;
    var fell: [wide]bool = @splat(false);
    // the jaw's rows first: where the caving rows meet, the skull lies over it
    for ([2][2]usize{ .{ jaw, wide }, .{ 0, jaw } }) |rows| for (rows[0]..rows[1]) |row| {
        const y = @as(i32, @intCast(row)) - ground;
        const over = -float(y) / high;
        const down: i32 = @intFromFloat(number.half_even(dead * 4 * over));
        for (0..wide) |column| {
            const x = @as(i32, @intCast(column)) - wide / 2;
            const own = px.at(x, y);
            if (own == .clear) continue;
            const torn = (number.soft_noise(x, y, 11) - 0.5) * 0.7;
            if (over + torn >= 1.15 - dead) continue;
            const to: usize = @intCast(@as(i32, @intCast(row)) + down);
            if (!fell[to]) fallen[to] = @splat(.clear);
            fell[to] = true;
            fallen[to][column] = colors[@backingInt(own)];
        }
    };

    const pen = stood(on, skull);
    scratch.begin(.{ -wide / 2 - 1, -wide }, .{ wide + 2, wide + 6 });
    for (&fallen, &fell, 0..) |*row, any, i| if (any) for (row, 0..) |color, j| {
        const x = float(j) - wide / 2;
        const y = float(i) - ground;
        if (color == .ink) pen.put(x, y, .ink) else scratch.put(x, y, color);
    };
    scratch.lay(pen, .ink, std.math.inf(f64));
}

/// its bone burnt out, first to blue, then to navy and nothing but dark
const burnt = blk: {
    var maps: [2][16]Color = .{ body_ink.as_is, @splat(.ink) };
    maps[0][@backingInt(Color.snow)] = .blue;
    for ([_]Color{ .sky, .blue, .sand, .orange }) |lit| maps[0][@backingInt(lit)] = .navy;
    maps[1][@backingInt(Color.snow)] = .navy;
    break :blk maps;
};
