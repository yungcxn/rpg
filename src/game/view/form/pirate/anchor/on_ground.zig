//! what of the anchor lies flat under all that stands: its track, holes, water, shades, puddle

const std = @import("std");
const palette = @import("palette");
const number = @import("../../../../art/base/number.zig");
const layout = @import("engine:shader/layout.zig");
const RowPen = @import("../RowPen.zig");
const bare_ground = @import("../bare_ground.zig");
const Sighting = @import("Sighting.zig");
const throws = @import("throws.zig");
const chained = @import("chained.zig");
const Rope = @import("../../../../art/form/pirate/anchor/Rope.zig");
const Breaks = @import("../../../../system/weapon/Anchor/Breaks.zig").Mark;
const Furrows = @import("../../../../system/weapon/Anchor/Furrows.zig").Piece;
const forged = @import("../../../../art/form/pirate/anchor/forged.zig");
const Weave = @import("../../../../art/form/pirate/flag/Cloth/Weave.zig");
const Turf = @import("../../../../art/form/pirate/anchor/Turf.zig");
const Sea = @import("../../../../art/form/pirate/anchor/Sea.zig");
const hole = @import("../../../../art/form/pirate/anchor/hole.zig");
const clods = @import("../../../../art/form/pirate/anchor/clods.zig");
const splash = @import("../../../../art/form/pirate/anchor/splash.zig");
const slap = @import("../../../../art/form/pirate/anchor/slap.zig");
const wet = @import("../../../../art/form/pirate/anchor/wet.zig");
const wreck = @import("../../../../art/form/pirate/anchor/wreck.zig");
const Color = palette.Color;

const under_all = 10_000;
// standing in this much of its own water the anchor throws no shade
const shade_drowns = 0.3;
// px round a rip its thrown sods lie in, round a blow its cracks run
const rip_room = 12;
const hole_room = 36;

pub fn add(seen: *const Sighting) void {
    const pen = seen.begin();
    const torn: Torn = .{ .pen = pen };
    furrows(seen, torn);
    for (&seen.anchor.marks.list) |*mark| if (mark.age(seen.tick)) |age| lying(pen, mark, age);
    water(seen, torn);
    for (&seen.anchor.marks.list) |*mark| if (mark.age(seen.tick)) |age| {
        if (mark.kind == .wreck) wreck.draw(pen, throws.hull(mark, age, seen.t()), .foam);
    };
    shades(seen, torn);
    seen.put(seen.cam[1] - under_all);

    const shed = seen.shed orelse return;
    shed.draw(bare_ground.on(seen.begin_on_field(), seen.iron().at), .lying);
    seen.put(seen.cam[1] - under_all);
}

// a track runs over grass and sand alike: each px of turf in the color of the ground it is on
const Torn = struct {
    pen: RowPen,

    pub fn put(torn: Torn, x: f64, y: f64, color: Color) void {
        const turf = color == .lime or color == .green;
        const pen = if (turf) bare_ground.on(torn.pen, .{ x, y }) else torn.pen;
        pen.put(x, y, color);
    }

    /// as Weave.put_row asks: tile by tile where some of it is turf
    pub fn put_row(torn: Torn, at: [2]i32, mask: u64, row: *const [Weave.word]u8) void {
        const colors: @Vector(Weave.word, u8) = row.*;
        const lime = colors == @as(@TypeOf(colors), @splat(@backingInt(Color.lime)));
        const green = colors == @as(@TypeOf(colors), @splat(@backingInt(Color.green)));
        if (@as(u64, @bitCast(lime | green)) & mask == 0) return torn.pen.put_row(at, mask, row);
        var left = mask;
        while (left != 0) {
            const x = at[0] + @as(i32, @ctz(left));
            const past = @divFloor(x, layout.tile_px) * layout.tile_px + layout.tile_px - at[0];
            const tile = if (past < Weave.word)
                (@as(u64, 1) << @intCast(past)) - 1
            else
                ~@as(u64, 0);
            const place = [2]f64{ @floatFromInt(x), @floatFromInt(at[1]) };
            bare_ground.on(torn.pen, place).put_row(at, left & tile, row);
            left &= ~tile;
        }
    }

    pub fn in_light(torn: Torn, burning: []const Color) Torn {
        return .{ .pen = torn.pen.in_light(burning) };
    }
};

// the room a sheet has to have: what is dropped first is what lies far from the newest
const Room = struct {
    low: [2]f64 = @splat(std.math.inf(f64)),
    high: [2]f64 = @splat(-std.math.inf(f64)),

    fn hold(room: *Room, at: [2]f64, px: f64) void {
        for (&room.low, &room.high, at) |*low, *high, own| {
            low.* = @min(low.*, own - px);
            high.* = @max(high.*, own + px);
        }
    }

    fn none(room: *const Room) bool {
        return room.low[0] > room.high[0];
    }

    // the field's own middle of what is seen, where all of it does not fit
    fn within(room: *const Room, seen: *const Sighting) [2]f64 {
        var corner = room.low;
        const sheet = [2]f64{ Turf.columns, Turf.rows };
        for (&corner, room.high, seen.feet, sheet) |*low, high, middle, size| {
            if (high - low.* > size) low.* = middle - size / 2;
        }
        return corner;
    }
};

// 40 KB of it on the stack: gone before the water's sheet is laid out
noinline fn furrows(seen: *const Sighting, pen: Torn) void {
    var room: Room = .{};
    const track = &seen.anchor.track;
    for (&track.list) |*piece| {
        if (piece.kind != .rip or piece.age(seen.tick) == null) continue;
        for ([_][2]f32{ piece.from, piece.to }) |end| room.hold(Sighting.ground(end), rip_room);
    }
    for (&seen.anchor.marks.list) |*mark| {
        if (mark.kind == .hole and mark.age(seen.tick) != null)
            room.hold(Sighting.ground(mark.at), hole_room);
    }
    if (room.none()) return;
    const corner = room.within(seen);
    var turf: Turf = undefined;
    turf.begin(corner, .{ corner[0] + Turf.columns - 1, corner[1] + Turf.rows - 1 });
    for (0..track.list.len) |i| {
        const piece = track.at(i);
        const age = piece.age(seen.tick) orelse continue;
        if (piece.kind != .rip) continue;
        const how: Turf.Time = .{ .age = age, .life = number_of(piece.life) / Turf.outlives };
        turf.rip(rip_of(piece, seen.level), how, piece.seed);
    }
    for (&seen.anchor.marks.list) |*mark| {
        if (mark.kind != .hole) continue;
        const age = mark.age(seen.tick) orelse continue;
        turf.crater(Sighting.ground(mark.at), throws.crater(mark), .{ .age = age }, mark.seed);
    }
    turf.lay(pen, seen.level - 1, seen.t());
}

fn rip_of(piece: *const Furrows, level: u2) Turf.Rip {
    // towed along by the first level it only scratches: no hole in the ground, earth
    const scratches = level == 1 and piece.wide < 2;
    return .{
        .from = Sighting.ground(piece.from),
        .to = Sighting.ground(piece.to),
        .wide = piece.wide,
        .run = piece.gone,
        .tones = if (scratches) .{ .deep = .rust } else .{},
    };
}

noinline fn water(seen: *const Sighting, pen: Torn) void {
    var room: Room = .{};
    const track = &seen.anchor.track;
    for (&track.list) |*piece| {
        if (piece.kind == .pool and piece.age(seen.tick) != null)
            room.hold(Sighting.ground(piece.to), piece.wide);
    }
    if (room.none()) return;
    var sea: Sea = undefined;
    sea.begin(room.within(seen));
    for (0..track.list.len) |i| {
        const piece = track.at(i);
        const age = piece.age(seen.tick) orelse continue;
        if (piece.kind != .pool) continue;
        sea.pool(.{
            .at = Sighting.ground(piece.to),
            .wide = piece.wide,
            .stage = piece.stage,
            .age = age,
            .life = piece.life,
        });
    }
    sea.lay(pen, seen.t());
}

fn number_of(n: anytype) f64 {
    return @floatFromInt(n);
}

fn lying(clean: RowPen, mark: *const Breaks, age: u32) void {
    const at = Sighting.ground(mark.at);
    const pen = bare_ground.on(clean, at);
    const seed = mark.seed;
    switch (mark.kind) {
        .hole => hole.draw(pen, at, throws.crater(mark), .lying, age, seed),
        .column => {
            const column = throws.column(mark);
            if (mark.stage < 2) clods.torn_out(pen, at, .shades, age, seed);
            if (column.splashes()[1]) |thrown| splash.drops(pen, at, thrown, .lying, age, seed);
        },
        .splash => splash.drops(pen, at, throws.tongues(mark), .lying, age, seed),
        .dirt => throws.dirt(pen, mark, .lying, age),
        .shock => {
            const tone: Color = if (mark.level == 1) .sand else .snow;
            clods.shock(pen, at, mark.size, tone, age, seed);
        },
        .scrap => slap.scrap(pen, at, throws.scrap(mark), .lying, age, seed),
        .slab, .dust, .strike, .links, .wreck => {},
    }
}

fn shades(seen: *const Sighting, pen: Torn) void {
    const own = &seen.anchor.iron;
    var rope: Rope = undefined;
    const roped = chained.rope_of(seen, &rope);
    if (own.where == .under or (Sighting.carried(own.where) and !seen.bodied)) {
        if (roped) rope.shade(pen);
        return;
    }
    const iron = seen.iron();
    const off: [2]f64 = if (Sighting.carried(own.where)) Sighting.wide(seen.off) else .{ 0, 0 };
    if (roped) {
        for ([_]*[3]f64{ &rope.from, &rope.to }) |end| end[1] += off[1];
        for (&rope.points) |*point| point[0] += off[0];
        rope.shade(pen);
    }
    const full = if (seen.shed) |shed| shed.full else 0;
    const crown = forged.crown(iron);
    wet.puddle(pen, .{ crown[0] + off[0], crown[1] + off[1] }, iron.level, full, seen.t());
    if (full > shade_drowns) return;
    const middle = forged.point(iron, iron.length() * 0.6, 0, 0);
    // laid by the marks it is a place on the screen: over his feet it is up in the air
    const line = if (own.marked) seen.feet[1] else middle[1];
    const up = if (own.marked) line - (middle[1] - middle[2]) else @min(middle[2], iron.up);
    if (own.marked and up < 0) return;
    const half = 12 + 3 * number_of(iron.level - 1) - @min(8, @max(0, up) * 0.2);
    oval(pen, .{ middle[0] + off[0], line + 1 + off[1] }, half);
}

fn oval(torn: Torn, at: [2]f64, half: f64) void {
    const pen = torn.in_light(&.{});
    const high = 2.8;
    const x = number.half_even(at[0]);
    const y = number.half_even(at[1]);
    var row: f64 = -2;
    while (row <= 2) : (row += 1) {
        const reach = @floor(half * @sqrt(1 - row * row / (high * high)));
        var column = -reach;
        while (column <= reach) : (column += 1) pen.put(x + column, y + row, .green);
    }
}
