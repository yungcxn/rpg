//! the open cloth from the front and from behind: ten panels round its point, a rib between each

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const cloth = @import("cloth.zig");

const Color = palette.Color;

/// outside as he faces the viewer, the hollow with its steel as he faces away
pub const Side = enum { outside, inside };

const panels = 10;
// how much of the cloth hangs in between two ribs
const scallop = 0.15;
// its height for its width: seen a little from above
const flat = 0.84;

const Dome = struct {
    rx: f64,
    ry: f64,
    // the point's px below the middle: nearer to the viewer, or further
    lean: f64,

    fn of(how: cloth.Look, side: Side) Dome {
        const limp: f64 = if (how.mood == .slack) how.open else 0;
        const rx = 1.8 + 11.4 * how.open + 1.5 * how.dent - 1.6 * limp;
        const lean = (3 + how.full - 3 * how.dent) * how.open;
        return .{
            .rx = rx,
            .ry = rx * flat,
            .lean = if (side == .outside) lean else -lean,
        };
    }

    // `share` of the way from its point to its edge
    fn point(dome: Dome, at: [2]f64, angle: f64, share: f64) [2]f64 {
        const x = at[0] + trig.cos(angle) * dome.rx * share;
        return .{ x, at[1] + dome.lean * (1 - share) + trig.sin(angle) * dome.ry * share };
    }
};

/// `how.at`: the middle of the cloth, `how.aim` is not asked
pub fn draw(pen: anytype, how: cloth.Look, side: Side) void {
    const dome: Dome = .of(how, side);
    var dy = -@ceil(dome.ry);
    while (dy <= dome.ry) : (dy += 1) {
        var dx = -@ceil(dome.rx);
        while (dx <= dome.rx) : (dx += 1) {
            const y = dy / dome.ry;
            const x = dx / dome.rx;
            const near = 1 - @sqrt(x * x + y * y);
            if (near < 0) continue;
            const down = y - dome.lean / dome.ry * near;
            const out = trig.hypot(x, down);
            const round = (trig.atan2(down, x) + how.turn) / std.math.tau * panels;
            const panel = cyborg_ink.wrap(round, 1);
            const edge = 1 - scallop * trig.sin(panel * std.math.pi);
            if (out > edge) continue;
            const spot: Spot = .{
                .out = out,
                .edge = edge,
                // px off the nearest rib
                .rib = @min(panel, 1 - panel) * out * dome.rx * std.math.tau / panels,
                .odd = cyborg_ink.wrap(@floor(round), 2) == 0,
                .lit = x + y * 1.4 < 0.15,
            };
            const tone = switch (side) {
                .outside => spot.outside(how.level),
                .inside => spot.inside(how.level),
            };
            const shown = if (how.mood == .slack) cloth.dull(tone) else tone;
            pen.put(how.at[0] + dx, how.at[1] + dy, shown);
        }
    }
    const apex = dome.point(how.at, 0, 0);
    if (side == .outside) {
        cyborg_ink.disc(pen, apex[0], apex[1], 1.5, .sky, 1);
        pen.put(apex[0] - 1, apex[1] - 1, .snow);
        pen.put(apex[0], apex[1], .snow);
    }
    if (how.saw) teeth(pen, how, dome);
    beads(pen, how, dome, side);
}

const Spot = struct {
    out: f64,
    edge: f64,
    rib: f64,
    odd: bool,
    lit: bool,

    fn outside(spot: Spot, level: usize) Color {
        if (spot.out > spot.edge - 0.13) return if (level == 1) .snow else cloth.accents[level][1];
        if (spot.rib < 0.55 and spot.out > 0.2) return .navy;
        if (level > 2 and spot.odd and spot.out > 0.45) return .red;
        return cloth.rose(spot.odd, spot.lit);
    }

    // its shade falls in from above, the ribs catch the light
    fn inside(spot: Spot, level: usize) Color {
        if (spot.out > spot.edge - 0.13) return if (level == 1) .pink else cloth.accents[level][1];
        if (spot.rib < 0.55) return .sky;
        return if (spot.odd) .purple else .wine;
    }
};

// outside a bead a drop round the point, from behind they hang over the upper edge
fn beads(pen: anytype, how: cloth.Look, dome: Dome, side: Side) void {
    const front = [cloth.drops_most]f64{ -100, 30, 165, -35, 100 };
    const back = [cloth.drops_most]f64{ -90, -50, -130, -15, -165 };
    const angles, const share: f64 = switch (side) {
        .outside => .{ front, 0.66 },
        .inside => .{ back, 0.98 },
    };
    for (angles[0..@min(how.drops, angles.len)]) |deg| {
        cloth.bead(pen, dome.point(how.at, std.math.degreesToRadians(deg), share));
    }
}

// two commas of light that chase each other round the edge
fn teeth(pen: anytype, how: cloth.Look, dome: Dome) void {
    const long = 1.7;
    for ([_]f64{ 0, std.math.pi }) |half| {
        var d: f64 = 0;
        while (d <= long) : (d += 0.04) {
            const angle = half - how.turn * 2.4 + d;
            const cos = trig.cos(angle);
            const sin = trig.sin(angle);
            const fat = cloth.comma(d / long);
            var e: f64 = 0;
            while (e < fat) : (e += 0.5) pen.put(
                how.at[0] + cos * (dome.rx + e),
                how.at[1] + sin * (dome.ry + e),
                cloth.comma_tone(e, d / long, how.level),
            );
        }
    }
}
