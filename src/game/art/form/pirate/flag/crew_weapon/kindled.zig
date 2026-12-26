//! what lives on the crew: fire along the steel and off a bare skull, a lantern, a pennant

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../../../cyborg/ink.zig");
const Scratch = @import("../../../cyborg/Scratch.zig");
const stored = @import("../../../../base/stored.zig");
const pirate_crew_pack = @import("../../crew_pack.zig");
const number = @import("../../../../base/number.zig");
const steel = @import("steel.zig");

const Color = palette.Color;
const float = cyborg_ink.float;

/// hot, middle, its end, its rim: level 3's, the only one that burns
const fire = [4]Color{ .snow, .sand, .red, .wine };
const everywhere = std.math.inf(f64);

/// five tongues off the axe man's skull, behind all of him but the ink of his crown
pub fn crown(
    pen: anytype,
    scratch: *Scratch,
    body: *const stored.Px,
    head: [2]i8,
    t: usize,
) void {
    const left = float(head[0]);
    const root = float(head[1]) - 4;
    const now = float(t);
    scratch.begin(.{ left - 24, root - 24 }, .{ 56, 28 });
    const tongues = [_][2]f64{ .{ -3, 7 }, .{ -1, 9 }, .{ 2, 10 }, .{ 4, 7 }, .{ 6, 5 } };
    for (tongues, 0..) |tongue, i| {
        const own = float(i);
        const high = tongue[1] + number.half_even(2 * trig.sin(now * 0.8 + own * 2));
        var x = left + tongue[0];
        var y = root;
        var k: f64 = 0;
        while (k < high) : (k += 1) {
            x += trig.sin(k * 0.8 - now * 0.6 + own) * 0.45 - 0.25;
            y -= 0.95;
            const burnt = k >= high * 0.65;
            const part = @as(usize, @intFromBool(k >= high * 0.25)) + @intFromBool(burnt);
            const middle = number.half_even(x);
            scratch.put(middle, y, fire[part]);
            if (k >= high * 0.5) continue;
            scratch.put(middle - 1, y, fire[part]);
            scratch.put(middle + 1, y, fire[part]);
        }
    }
    const behind: Behind(@TypeOf(pen)) = .{ .pen = pen, .body = body, .head = head };
    scratch.lay(behind, fire[3], everywhere);
}

fn Behind(Pen: type) type {
    return struct {
        pen: Pen,
        body: *const stored.Px,
        head: [2]i8,

        pub fn put(self: @This(), x: f64, y: f64, color: Color) void {
            const own = self.body.at(@intFromFloat(x), @intFromFloat(y));
            const over_brow = own == .ink and y < float(self.head[1]) and x > -8;
            if (own == .clear or over_brow) self.pen.put(x, y, color);
        }
    };
}

/// fire along the sabre's back or off the axe's head
pub fn edge(
    pen: anytype,
    scratch: *Scratch,
    who: pirate_crew_pack.Man,
    held: steel.Held,
    t: usize,
) void {
    const way = held.way();
    const now = float(t);
    const roots: usize, const first: f64, const apart: f64, const over: f64 = switch (who) {
        .sabre => .{ 7, 6, 2.2, 3.5 },
        .pike, .axe => .{ 5, 14, 2, 7 },
    };
    scratch.begin(.{ held.at[0] - 32, held.at[1] - 40 }, .{ 65, 70 });
    for (0..roots) |i| {
        const own = float(i);
        const out = first + own * apart;
        const x = held.at[0] + way[0] * out;
        const y = held.at[1] + way[1] * out - over;
        const high = 4 + number.half_even(3 * @abs(trig.sin(now * 0.45 + own * 1.9)));
        var k: f64 = -2;
        while (k < high) : (k += 1) {
            const sway = if (k > 0) trig.sin(k - now * 0.5 + own) * 0.5 else 0;
            // a low flame has no middle
            const color = if (k < 1) fire[0] else fire[if (k < high - 2) 1 else 2];
            scratch.put(x + sway, y - k, color);
            if (k < 2) scratch.put(x + 1 + sway, y - k, color);
        }
    }
    scratch.lay(pen, fire[3], everywhere);
}

/// a rag of the flag's red under the pike's head
pub fn pennant(pen: anytype, scratch: *Scratch, held: steel.Held, t: usize) void {
    const way = held.way();
    const x = held.at[0] + way[0] * 18;
    const y = held.at[1] + way[1] * 18;
    scratch.begin(.{ x - 14, y - 6 }, .{ 20, 16 });
    for (0..9) |i| {
        const out = float(i);
        const wave = trig.sin(out * 0.8 - float(t) * 0.5) * @min(1.5, out * 0.4);
        for (0..3 - i / 4) |j| {
            const color: Color = if (j < 2) .red else .wine;
            scratch.put(x - 1 - out, y + wave + float(j) + out * 0.15, color);
        }
    }
    scratch.lay(pen, .ink, everywhere);
}

/// a lantern on two links under the halberd's head, its light going up and down
pub fn lantern(pen: anytype, scratch: *Scratch, held: steel.Held, t: usize, seed: u8) void {
    const way = held.way();
    const x = held.at[0] + way[0] * 13 + 4;
    const y = held.at[1] + way[1] * 13;
    const swing = 1.2 * trig.sin(float(t) * 0.2 + float(seed));
    scratch.begin(.{ x - 8, y - 4 }, .{ 18, 18 });
    for (0..3) |i| scratch.put(x + swing * float(i) / 6, y + float(i), .sand);
    const flares = t / 4 % 3 == 0;
    const left = number.half_even(x + swing) - 2;
    const top = number.half_even(y + 3);
    for (0..6) |row| for (0..5) |column| {
        const lid = row == 0 or row == 5;
        const side = column == 0 or column == 4;
        if (lid and side) continue;
        const wick = column == 2 and (row == 2 or row == 3);
        const glass: Color = if (wick or flares) fire[0] else fire[1];
        const color: Color = if (lid or side) .sand else glass;
        scratch.put(left + float(column), top + float(row), color);
    };
    scratch.lay(pen, .ink, everywhere);
}
