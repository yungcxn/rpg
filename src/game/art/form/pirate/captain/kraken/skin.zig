//! the skin of an arm of the deep: wet blue back, a violet seam, its bare side with the cups

const palette = @import("palette");
const number = @import("../../../../base/number.zig");
const cyborg_ink = @import("../../../cyborg/ink.zig");
const Color = palette.Color;

/// how many pieces its length is worked out in
pub const pieces = 54;

/// a point of its middle line, px from its hole, down the screen is plus
pub const Joint = struct {
    x: f64,
    y: f64,
    /// the way it runs there, a unit vector on the screen, and the way it bends to
    along: [2]f64,
    side: [2]f64,
    /// how far its bare side is turned to us, -1 its back to 1, and how far to its side
    bare: f64,
    seen: f64,
    /// how much of the sky falls on what we see of it, 0 as it stands: a blow along the field
    lies: f64,
    /// the ground under it, and how much nearer to us it is: 1 as the hole
    ground: f64,
    near: f64,
};

pub const Body = struct {
    joints: *const [pieces + 1]Joint,
    /// 0 to 1 of its length is out, the tip first
    out: f64,
    length: f64,
    thick: f64,
    /// 1 right, -1 the drawing is turned over: the light stays where it is
    way: f64,
};

const over_ink = 1.05;
const bare_from = 0.3;

/// on a clean canvas, the tip first: what a ring nearer to it hides of the next is never worked out
pub fn draw(canvas: anytype, skin: Body) void {
    // ink that gives way to every ring: px of the canvas
    var rims: @FieldType(@TypeOf(canvas.*), "filled") = undefined;
    for (0..rims[0].len) |word| for (&rims) |*rim| {
        rim[word] = 0;
    };
    var i: usize = pieces + 1;
    while (i > 0) {
        i -= 1;
        const joint = &skin.joints[i];
        const share = cyborg_ink.float(i) * (1.0 / @as(f64, pieces));
        // its place on the whole arm: what is still in the ground is its root
        const deep = 1 - skin.out + share * skin.out;
        const thick = skin.thick * number.power(0.78, 1 - deep) * joint.near + 0.85;
        ring(canvas, &rims, skin, joint, deep, thick, i == pieces);
    }
    for (&rims, &canvas.filled, 0..) |*rim, *filled, row| for (rim, filled, 0..) |own, over, word| {
        var bits = own & ~over;
        while (bits != 0) : (bits &= bits - 1) canvas.put(
            canvas.corner[0] + @as(i32, @intCast(word * 64 + @ctz(bits))),
            canvas.corner[1] + @as(i32, @intCast(row)),
            .ink,
        );
    };
}

fn ring(
    canvas: anytype,
    rims: anytype,
    skin: Body,
    joint: *const Joint,
    deep: f64,
    thick: f64,
    last: bool,
) void {
    const per_px = 1 / thick;
    const cell: u32 = @intFromFloat(deep * skin.length / @max(1.9, thick * 0.92));
    const marks: Marks = .{
        .thick = thick,
        .spot = number.noise(@intFromFloat(deep * 30), 3, 7) < 0.3,
        .cup = cell % 2 == 0,
        .wet = @as(u32, @intFromFloat(deep * 26)) % 4 != 0,
    };
    const inside = thick * thick;
    const outside = (thick + over_ink) * (thick + over_ink);
    const reach = @ceil(thick) + 1;
    const y0 = number.half_even(joint.y);
    const low = joint.ground + 1;
    var y = y0 - reach;
    while (y <= @min(low, y0 + reach)) : (y += 1) {
        const down = y - joint.y;
        const row: i32 = @intFromFloat(y);
        const room = outside - down * down;
        if (room < 0) continue;
        // a hair more than there is of it: each px is asked
        const far_out = @sqrt(room) + 0.001;
        const from: i32 = @intFromFloat(@ceil(joint.x - far_out));
        const to: i32 = @intFromFloat(@floor(joint.x + far_out));
        if (to < from) continue;
        const wide: u6 = @intCast(to - from);
        var bits = canvas.empty(from, row) & (@as(u64, 2) << wide) - 1;
        while (bits != 0) : (bits &= bits - 1) {
            const column = from + @as(i32, @ctz(bits));
            const across = cyborg_ink.float(column) - joint.x;
            const far = across * across + down * down;
            if (far > outside) continue;
            if (far > inside) {
                const along = across * joint.along[0] + down * joint.along[1];
                const beside = along < 0.4 and along > -1.6;
                if (beside or last) {
                    canvas.put(column, row, .ink);
                } else {
                    const place: usize = @intCast(column - canvas.corner[0]);
                    rims[@intCast(row - canvas.corner[1])][place / 64] |=
                        @as(u64, 1) << @intCast(place % 64);
                }
                continue;
            }
            const flat = (across * joint.side[0] + down * joint.side[1]) * per_px;
            if (joint.bare == 0) {
                const light = -(across * skin.way * 0.45 + down * 0.9) * per_px;
                canvas.put(column, row, marks.at(flat, light));
                continue;
            }
            // the light over its round, not from ring to ring: they lie towards us or away
            const beside = (across * joint.along[1] - down * joint.along[0]) * per_px;
            const round = @sqrt(@max(0, 1 - beside * beside));
            const lit = beside * (joint.along[0] * 0.9 - joint.along[1] * 0.45);
            const light = lit + round * joint.lies * 0.65;
            canvas.put(column, row, marks.at(flat * joint.seen + round * joint.bare, light));
        }
    }
}

const Marks = struct {
    thick: f64,
    spot: bool,
    cup: bool,
    wet: bool,

    // `bare` how far to the side it bends to, `light` how far to the light, both -1 to 1
    fn at(marks: Marks, bare: f64, light: f64) Color {
        if (bare > bare_from and marks.thick > 1.5) {
            if (marks.cup and bare > 0.34) return if (bare < 0.82) .snow else .peach;
            return if (bare > 0.8 or light < -0.5) .pink else .peach;
        }
        if (bare > bare_from - 0.18 and marks.thick > 2.2)
            return if (light < 0.2) .purple else .pink;
        if (light > 0.6 and !marks.spot and marks.thick > 1.7 and marks.wet) return .snow;
        if (light > 0.3) return .sky;
        return if (light > -0.25 and !(marks.spot and bare < -0.1)) .blue else .navy;
    }
};
