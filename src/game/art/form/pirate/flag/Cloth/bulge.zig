//! the held heavy: the skull works itself out of the cloth, a swelling, its brow, then all of it

const std = @import("std");
const palette = @import("palette");
const cyborg_ink = @import("../../../cyborg/ink.zig");
const Cloth = @import("../Cloth.zig");
const Weave = @import("Weave.zig");
const skull_px = @import("skull_px.zig");
const number = @import("../../../../base/number.zig");
const Color = palette.Color;

/// how far it is out: a stage each, eased inside one (0 to 3)
pub const Out = struct {
    stage: f64,
    /// px the jaw stands open, how far its brow leans ahead
    jaw: f64 = 0,
    nod: f64 = 0,
    /// strip frames since it began to swell
    age: u32,
};

/// it stands off the cloth, held by its last threads
pub fn draw(pen: anytype, cloth: *const Cloth, out: Out) void {
    if (!cloth.hung) return;
    const view = skull_px.View.of(cloth.look);
    const push = 1.5 + 2.5 * out.stage;
    const from = cloth.at(0.27, 0);
    const way: [2]f64 = switch (view) {
        .side => .{ if (cloth.look[0] < 0) -push else push, 0 },
        // towards us it comes down the picture, away from us up
        .front => .{ 0, push * 0.5 },
        .back => .{ 0, -push * 0.5 },
    };
    const x = number.half_even(from[0] + way[0]);
    const y = number.half_even(cloth.ground - 1) -
        number.half_even(cloth.ground - from[1] - way[1] - 6);
    var weave: Weave = undefined;
    weave.begin(.{ x - 24, y - 32 }, .{ x + 24, y + 16 });
    const mirror: f64 = if (view == .side and cloth.look[0] < 0) -1 else 1;
    const half = ([3]f64{ 5, 6, 8 })[cloth.level];
    const skull: skull_px.Skull = .{
        .level = cloth.level,
        .view = view,
        .jaw = out.jaw,
        .nod = out.nod,
        .age = out.age,
    };
    const spot: Spot = .{ .weave = &weave, .at = .{ x, y }, .mirror = mirror, .stage = out.stage };
    skull.each(Rim{ .on = spot });
    skull.each(spot);
    if (out.stage > 1.6) for (1..7) |piece| for ([_]f64{ -1, 0, 1 }) |side| {
        const far = cyborg_ink.float(piece);
        const high = -4 + side * (3 + @floor(far / 2));
        // the threads run back to the cloth, seen from the front round it to both sides
        weave.put(x + (-half - far) * mirror, y + high, .navy, false);
        if (view != .side) weave.put(x + half + far, y + high, .navy, false);
    };
    weave.lay(cyborg_ink.in_light(pen, &.{}), pen, .ink, std.math.inf(f64));
}

const Spot = struct {
    weave: *Weave,
    at: [2]f64,
    mirror: f64,
    stage: f64,

    // the cloth has not slid off it here yet
    fn hidden(spot: Spot, x: f64, y: f64) bool {
        const back: f64 = if (x < 0) 0.25 else 0;
        return (y + 14) / 16 + back > (spot.stage - 0.5) * 0.8;
    }

    fn dark(color: Color) Color {
        if (color == .snow) return .blue;
        return if (color == .sky or color == .blue) .navy else .ink;
    }

    pub fn put(spot: Spot, x: f64, y: f64, color: Color, glows: bool) void {
        const veiled = spot.hidden(x, y);
        const shown = if (veiled) dark(color) else color;
        spot.weave.put(spot.at[0] + x * spot.mirror, spot.at[1] + y, shown, glows and !veiled);
    }
};

// the cloth drawn tight round it
const Rim = struct {
    on: Spot,

    pub fn put(rim: Rim, x: f64, y: f64, _: Color, _: bool) void {
        for ([_]f64{ -1, 0, 1 }) |i| for ([_]f64{ -1, 0, 1 }) |j| rim.on.weave.put(
            rim.on.at[0] + (x + i) * rim.on.mirror,
            rim.on.at[1] + y + j,
            .wine,
            false,
        );
    }
};

const Bone = struct {
    white: *usize,

    pub fn put(bone: Bone, _: f64, _: f64, color: Color) void {
        bone.white.* += @intFromBool(color == .snow);
    }
};

test "bulge: first black, then whiter by the stage, whichever way he looks" {
    for ([_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |look| {
        var cloth: Cloth = .{ .level = 2, .bare = true };
        for (0..20) |_| cloth.step(.{
            .fist = .{ 0, 90 },
            .degrees = -88,
            .look = look,
            .ground = 100,
        });
        var last: usize = 0;
        for ([_]f64{ 0, 1.2, 3 }, 0..) |stage, i| {
            var white: usize = 0;
            draw(Bone{ .white = &white }, &cloth, .{ .stage = stage, .jaw = stage, .age = 9 });
            try std.testing.expect(if (i == 0) white == 0 else white > last + 5);
            last = white;
        }
    }
}
