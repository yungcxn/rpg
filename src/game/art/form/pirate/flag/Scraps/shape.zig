//! how each thing off the flag looks at its age: cloth, embers, cold fire, grass, ash, earth

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../../../cyborg/ink.zig");
const Scratch = @import("../../../cyborg/Scratch.zig");
const number = @import("../../../../base/number.zig");
const Scrap = @import("Scrap.zig");
const Color = palette.Color;

const glow = [_]Color{ .snow, .sand, .orange, .red };
/// cold fire: its heart, its body, its end
pub const fire = [_]Color{ .snow, .sand, .red };
pub const fire_edge: Color = .wine;

const rags = [_][]const []const u8{
    &.{ ".kkkk", "kkkkk", "kkkk.", ".k.kk" },
    &.{ "kkkkk.", "kkkkkk", ".kkkkk", "kk.kk.", "k...k." },
};

pub fn draw(on: anytype, scratch: *Scratch, scrap: *const Scrap) void {
    if (scrap.age < 0) return;
    const pen: Spot(@TypeOf(on)) = .{ .pen = on, .at = .{
        number.half_even(scrap.at[0]),
        number.half_even(scrap.at[1]) - number.half_even(scrap.up),
    } };
    switch (scrap.kind) {
        .thread => thread(pen.in_light(&.{}), scrap),
        .rag => rag(pen.in_light(&.{}), scrap),
        .cinder => cinder(pen.in_light(&glow), scrap),
        .hem => hem(pen.in_light(glow[1..]), scratch, scrap),
        .tongue => tongue(pen, scratch, scrap),
        .blade => blade(pen.in_light(&.{}), scrap),
        .leaf => leaf(pen.in_light(&.{}), scrap),
        .ash => ash(pen.in_light(&.{}), scrap),
        .clod => lump(pen.in_light(&.{}), scrap, &square, &.{ .rust, .rust, .rust, .wine }),
        .turf => lump(pen.in_light(&.{}), scrap, &bent, &.{ .lime, .green, .green, .green }),
        .ember => lump(pen.in_light(&glow), scrap, &corner, &.{
            .snow, .sand, .sand, .orange, .orange, .orange, .red,
        }),
    }
}

/// a pen round a whole px: each point goes to its nearest px by itself, then to its place
pub fn Spot(comptime Pen: type) type {
    return struct {
        pen: Pen,
        at: [2]f64,

        const Self = @This();

        pub fn put(self: Self, x: f64, y: f64, color: Color) void {
            self.pen.put(
                self.at[0] + number.half_even(x),
                self.at[1] + number.half_even(y),
                color,
            );
        }

        pub fn in_light(self: Self, burning: []const Color) Self {
            return .{ .pen = cyborg_ink.in_light(self.pen, burning), .at = self.at };
        }

        /// an empty scratch `reach` px to all sides of the place, its px as this pen's
        pub fn apart(self: Self, scratch: *Scratch, reach: usize) Spot(*Scratch) {
            const r = cyborg_ink.float(reach);
            const side = reach * 2 + 1;
            scratch.begin(.{ self.at[0] - r, self.at[1] - r }, .{ side, side });
            return .{ .pen = scratch, .at = self.at };
        }

        /// what lies in the scratch, an edge round it
        pub fn edged(self: Self, scratch: *Scratch, edge: Color) void {
            scratch.lay(self.pen, edge, std.math.inf(f64));
        }
    };
}

/// a pen round the px `at` is in
pub fn spot(pen: anytype, at: [2]f64) Spot(@TypeOf(pen)) {
    return .{ .pen = pen, .at = .{ number.half_even(at[0]), number.half_even(at[1]) } };
}

// it curls as it sinks, lies, is gone from its end
fn thread(pen: anytype, scrap: *const Scrap) void {
    const gone = scrap.share();
    const length = if (gone < 0.75) 9 else number.count_of(9 * (1 - gone) * 4);
    const curl = (0.12 + 0.55 * gone) * @as(f64, if (scrap.variant % 2 == 1) 1 else -1);
    const flat: f64 = if (scrap.lain > 0) 0.3 else 1;
    var turn = scrap.phase + cyborg_ink.float(scrap.age) * 0.05;
    var x: f64 = 0;
    var y: f64 = 0;
    for (0..@max(2, length)) |i| {
        const color: Color = switch (i) {
            0...3 => .red,
            4...6 => .ink,
            else => .sand,
        };
        pen.put(x, y * flat, color);
        turn += curl;
        x += trig.cos(turn);
        y += trig.sin(turn);
    }
}

// it turns over as it falls: broad, edge on, its other side
fn rag(pen: anytype, scrap: *const Scrap) void {
    const cut = rags[scrap.variant % 2];
    const lies = scrap.lain > 0;
    const turn = trig.cos(cyborg_ink.float(scrap.age) * 0.3 + scrap.phase);
    const width = cyborg_ink.float(cut[0].len);
    const height = cyborg_ink.float(cut.len);
    const across = @max(1, number.half_even(width * if (lies) 1 else @max(0.3, @abs(turn))));
    const down = @max(2, number.half_even(height * @as(f64, if (lies) 0.35 else 1)));
    const slope = if (lies) 0 else turn * 0.35;
    const fray = (scrap.share() - 0.8) * 60;
    var u: f64 = 0;
    while (u < across) : (u += 1) {
        const x: usize = @intFromFloat(@min(width - 1, (u + 0.5) * width / across));
        const sunk = number.half_even((u - across / 2) * slope) - @floor(down / 2);
        var v: f64 = 0;
        while (v < down) : (v += 1) {
            const y: usize = @intFromFloat(@min(height - 1, (v + 0.5) * height / down));
            if (cut[y][x] != 'k') continue;
            if (cyborg_ink.float((x * 7 + y * 5 + scrap.variant) % 10) < fray) continue;
            const front: Color = if ((x + y) % 4 == 1) .wine else .red;
            const back: Color = if (x % 3 == 1) .red else .wine;
            pen.put(u - @floor(across / 2), v + sunk, if (turn > 0 or lies) front else back);
        }
    }
}

// a glowing flake, its tail behind its flight; it shrinks, dies to a bit of ash
fn cinder(pen: anytype, scrap: *const Scrap) void {
    const gone = scrap.share();
    const size = scrap.variant % 3;
    if (gone > 0.72) {
        pen.put(0, 0, if (gone < 0.82) .wine else .ink);
        pen.put(1, 0, .ink);
        pen.put(@floatFromInt(size % 2), 1, .navy);
        return;
    }
    const speed = trig.hypot(scrap.speed[0], scrap.rise);
    const flies = speed > 0.25;
    const along: f64 = if (flies) scrap.speed[0] / speed else 0;
    const down: f64 = if (flies) -scrap.rise / speed else -1;
    const long = (3 + cyborg_ink.float(size) + @min(3, number.half_even(speed))) * (1 - gone * 0.5);
    var tail: [10][2]f64 = undefined;
    const count = number.count_of(long) + 1;
    for (tail[0..count], 0..) |*place, i| {
        const back = cyborg_ink.float(i);
        const sway = trig.sin(cyborg_ink.float(scrap.age) * 0.8 + scrap.phase + back) *
            back / @max(1, long) * 1.2;
        place.* = .{
            number.half_even(-along * back - down * sway),
            number.half_even(-down * back + along * sway),
        };
    }
    const cheeks = [_][2]f64{
        .{ number.half_even(down), number.half_even(-along) },
        .{ number.half_even(down - along), number.half_even(-down - along) },
    };
    const broad = gone < 0.5;
    for (tail[0..count]) |place| pen.put(place[0], place[1] + 1, .wine);
    if (broad) for (cheeks) |place| pen.put(place[0], place[1] + 1, .wine);
    if (broad) for (cheeks) |place| pen.put(place[0], place[1], .orange);
    for (tail[0..count], 0..) |place, i| {
        const far = cyborg_ink.float(i) / @max(1, long);
        const hot: Color = if (gone < 0.2) .snow else .sand;
        const warm = far < 0.75 and gone < 0.55;
        const cold: Color = if (warm) .orange else .red;
        const cooling: Color = if (far < 0.4 and gone < 0.45) .sand else cold;
        pen.put(place[0], place[1], if (i == 0) hot else cooling);
    }
}

// a burning piece of the hem, eaten from its edge
fn hem(pen: anytype, scratch: *Scratch, scrap: *const Scrap) void {
    const gone = scrap.share();
    const turn = trig.cos(cyborg_ink.float(scrap.age) * 0.25 + scrap.phase);
    const thin = @max(0.45, @abs(turn));
    const radius = 3.2 * (1 - 0.75 * gone);
    const charred: Color = if (gone < 0.5) .wine else .ink;
    const heart: Color = if (gone < 0.3) .red else charred;
    const rim: Color = if (gone < 0.5) .sand else .orange;
    const apart = pen.apart(scratch, 5);
    var x: i32 = -3;
    while (x <= 3) : (x += 1) {
        var y: i32 = -3;
        while (y <= 3) : (y += 1) {
            const eaten = (number.noise(x, y, scrap.variant) - 0.5) * 1.6;
            const far = trig.hypot(cyborg_ink.float(x) / thin, cyborg_ink.float(y) * 1.3) + eaten;
            if (far > radius) continue;
            const burns = far > radius - 1 and gone < 0.75;
            apart.put(@floatFromInt(x), @floatFromInt(y), if (burns) rim else heart);
        }
    }
    const last: Color = if (gone < 0.85) .navy else .clear;
    pen.edged(scratch, if (gone < 0.75) .wine else last);
}

// a lick of cold fire that let go of the hem: a drop with a bent tail, it thins, tears in two
fn tongue(pen: anytype, scratch: *Scratch, scrap: *const Scrap) void {
    const gone = scrap.share();
    const grown = if (gone < 0.5) @min(1, 0.5 + gone * 4) else 1.5 - gone;
    const high = cyborg_ink.float(4 + scrap.variant % 4) * grown;
    const apart = pen.apart(scratch, 10);
    for (0..number.count_of(high) + 1) |row| {
        const r = cyborg_ink.float(row);
        const up = r / @max(1, high);
        if (gone > 0.55 and @abs(up - 0.5) < (gone - 0.5) * 0.5) continue;
        const round = trig.sin(@min(1, 0.25 + up * 1.1) * std.math.pi);
        const wide = if (up < 0.68) 1.7 * number.power(0.8, round) * (1 - gone * 0.6) else 0.3;
        const bend = trig.sin(cyborg_ink.float(scrap.age) * 0.5 + scrap.phase - r * 0.6) *
            up * 1.6;
        var i: f64 = -2;
        while (i <= 2) : (i += 1) {
            if (@abs(i) > wide) continue;
            const body: Color = if (up < 0.62 and gone < 0.7) fire[1] else fire[2];
            const heart = up < 0.35 and i == 0 and gone < 0.5;
            apart.put(number.half_even(bend) + i, -r, if (heart) fire[0] else body);
        }
    }
    pen.edged(scratch, if (gone < 0.8) fire_edge else .clear);
}

// where it flies, or as it lies
fn heading(scrap: *const Scrap) f64 {
    if (@abs(scrap.speed[0]) + @abs(scrap.rise) <= 0.2) return scrap.phase;
    return trig.atan2(-scrap.rise, scrap.speed[0]);
}

// a tuft of torn grass, bent along its flight, dark under its lit edge
fn blade(pen: anytype, scrap: *const Scrap) void {
    const whole = cyborg_ink.float(7 + scrap.variant % 3);
    const length = number.half_even(whole * @min(1, (1 - scrap.share()) * 5 + 0.3));
    const count: usize = @intFromFloat(@max(2, length));
    var turn = heading(scrap) +
        trig.sin(cyborg_ink.float(scrap.age) * 0.7 + scrap.phase) * 0.2 - 0.07 * length;
    var places: [9][2]f64 = undefined;
    var x: f64 = 0;
    var y: f64 = 0;
    for (places[0..count]) |*place| {
        place.* = .{ number.half_even(x), number.half_even(y) };
        turn += 0.14;
        x += trig.cos(turn);
        y += trig.sin(turn);
    }
    for (places[0..count], 0..) |place, i| {
        const thick: f64 = if (i > 1 and cyborg_ink.float(i) < length - 2) 2 else 1;
        pen.put(place[0], place[1] + thick, .navy);
    }
    for (places[0..count], 0..) |place, i| {
        if (i > 1 and cyborg_ink.float(i) < length - 2) pen.put(place[0], place[1] + 1, .green);
        pen.put(place[0], place[1], .green);
    }
}

fn leaf(pen: anytype, scrap: *const Scrap) void {
    const turn = trig.cos(cyborg_ink.float(scrap.age) * 0.45 + scrap.phase);
    if (@abs(turn) < 0.4) {
        pen.put(-1, 0, .orange);
        pen.put(0, 0, .orange);
        pen.put(1, 0, .rust);
        pen.put(2, -1, .wine);
        return;
    }
    pen.put(0, 0, if (turn > 0) .sand else .rust);
    for ([_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, -1 } }) |at| pen.put(at[0], at[1], .orange);
    for ([_][2]f64{ .{ 1, -1 }, .{ -1, 1 } }) |at| pen.put(at[0], at[1], .rust);
    for ([_][2]f64{ .{ 0, 1 }, .{ 2, -2 } }) |at| pen.put(at[0], at[1], .wine);
}

// a flake of burnt bone, long along its flight
fn ash(pen: anytype, scrap: *const Scrap) void {
    const turn = heading(scrap);
    const along = trig.cos(turn);
    const down = trig.sin(turn);
    const length: usize = 5 - scrap.variant % 3;
    for (0..length) |i| {
        const back = cyborg_ink.float(i);
        pen.put(-along * back + down, -down * back - along, .ink);
    }
    for (0..length) |i| {
        const back = cyborg_ink.float(i);
        pen.put(-along * back, -down * back, if (i < 2) .blue else .navy);
    }
}

const square = [_][2]i8{ .{ 0, 0 }, .{ 1, 0 }, .{ 0, 1 }, .{ 1, 1 } };
const bent = [_][2]i8{ .{ 0, 0 }, .{ 1, 0 }, .{ 1, 1 }, .{ 2, 1 } };
const corner = [_][2]i8{ .{ 0, 0 }, .{ 1, 0 }, .{ 0, 1 } };

// it turns by quarters as it flies and cools through `colors`; down it keeps the last
fn lump(
    pen: anytype,
    scrap: *const Scrap,
    cells: []const [2]i8,
    colors: []const Color,
) void {
    const lies = scrap.lain > 0;
    const cooled: usize = @intFromFloat(scrap.share() * cyborg_ink.float(colors.len));
    const color = colors[if (lies) colors.len - 1 else @min(colors.len - 1, cooled)];
    const first: usize = @intFromFloat(@as(f64, scrap.phase) * @as(f64, if (lies) 1 else 2));
    const age: usize = @intCast(scrap.age);
    const quarter = if (lies) first % 2 else (age / 3 + first) % 4;
    for (cells) |place| {
        const x: f64 = @floatFromInt(place[0]);
        const y: f64 = @floatFromInt(place[1]);
        switch (quarter) {
            0 => pen.put(x, y, color),
            1 => pen.put(-y, x, color),
            2 => pen.put(-x, -y, color),
            else => pen.put(y, -x, color),
        }
    }
}

test "shape: every kind keeps the px compared with the picked strips' own drawing" {
    const t = std.testing;
    const Print = struct {
        sum: *u64,

        pub fn put(print: @This(), x: f64, y: f64, color: Color) void {
            const place = [3]i32{ @intFromFloat(x), @intFromFloat(y), @backingInt(color) };
            print.sum.* = std.hash.Wyhash.hash(print.sum.*, std.mem.asBytes(&place));
        }
    };
    var sum: u64 = 0;
    var scratch: Scratch = undefined;
    const home: Scrap.Home = .{ .place = .{ 40, 38 }, .ground = 68 };
    for (std.enums.values(Scrap.Kind)) |kind| for (0..6) |variant| {
        var scrap: Scrap = .{
            .kind = kind,
            .path = switch (kind) {
                .blade, .leaf => .blown,
                .ash => .ash,
                .thread, .rag, .cinder, .hem, .tongue, .clod, .turf, .ember => .free,
            },
            .layer = .before,
            .life = 30,
            .variant = @intCast(variant),
            .phase = @floatFromInt(variant),
            .at = .{ 60, 68 },
            .up = 9,
            .speed = .{ 1.5, 0 },
            .rise = 1,
            .from = .{ 60, 68, 9 },
            .drift = .{ 60, 0 },
        };
        while (!scrap.over()) {
            scrap.step(home, Scrap.no_wind);
            draw(Print{ .sum = &sum }, &scratch, &scrap);
        }
    };
    try t.expectEqual(@as(u64, 10994940727793819797), sum);
}
