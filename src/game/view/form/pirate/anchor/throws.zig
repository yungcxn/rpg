//! the anchor's marks as what stands or flies, each at its own place on the field

const std = @import("std");
const trig = @import("engine:trig.zig");
const layout = @import("engine:shader/layout.zig");
const RowPen = @import("../RowPen.zig");
const Sighting = @import("Sighting.zig");
const Breaks = @import("../../../../system/weapon/Anchor/Breaks.zig");
const crumbs = @import("../../../../art/form/pirate/gun/piece/crumbs.zig");
const Turf = @import("../../../../art/form/pirate/anchor/Turf.zig");
const chain = @import("../../../../art/form/pirate/anchor/chain.zig");
const clods = @import("../../../../art/form/pirate/anchor/clods.zig");
const hole = @import("../../../../art/form/pirate/anchor/hole.zig");
const slap = @import("../../../../art/form/pirate/anchor/slap.zig");
const splash = @import("../../../../art/form/pirate/anchor/splash.zig");
const wreck = @import("../../../../art/form/pirate/anchor/wreck.zig");

const Mark = Breaks.Mark;

// down the field of its place it is drawn, px, as the strips sort it
const column_nearer = 1;
const slab_nearer = 0.7;
const wreck_behind = -6.5;
const wreck_before = 2.5;
const strike_behind = -2.5;
// what is thrown up out of a hole: behind who stands on its far rim, before who stands in it
const hole_far = -4;

// so far apart on the field two of them still share a layer: what one hides of another is no sprite
const shares_px = 6;
// but a struck body: it stands before its strike by more than that
const strike_shares_px = 2;

// a mark, or the half of it up or down the field of its place
const Part = struct {
    mark: *const Mark,
    age: u32,
    half: enum { behind, before } = .before,
    line: f64,

    fn shares(part: *const Part) f64 {
        return if (part.mark.kind == .strike) strike_shares_px else shares_px;
    }

    fn is_farther(_: void, a: Part, b: Part) bool {
        return a.line < b.line;
    }
};

pub fn add(seen: *const Sighting) void {
    var parts: [2 * @typeInfo(@FieldType(Breaks, "list")).array.len]Part = undefined;
    var n: usize = 0;
    for (&seen.anchor.marks.list) |*mark| {
        const age = mark.age(seen.tick) orelse continue;
        const line = Sighting.ground(mark.at)[1];
        const halves: [2]?f64 = switch (mark.kind) {
            .hole => .{ hole_far, crumbs.nearer },
            .wreck => .{ wreck_behind, wreck_before },
            .column, .splash => .{ null, column_nearer },
            .slab => .{ null, if (age <= slab(mark).life) slab_nearer else null },
            .dirt, .scrap => .{ null, crumbs.nearer },
            .dust => .{ null, 0 },
            // towards us it breaks over the struck body, else out from behind it
            .strike => .{ null, if (way_of(mark) == .down) -strike_behind else strike_behind },
            .links => .{ null, @max(0, seen.man() - line) + crumbs.nearer },
            .shock => .{ null, null },
        };
        for (halves, 0..) |nearer, half| {
            parts[n] = .{
                .mark = mark,
                .age = age,
                .half = if (half == 0) .behind else .before,
                .line = line + (nearer orelse continue),
            };
            n += 1;
        }
    }
    std.mem.sort(Part, parts[0..n], {}, Part.is_farther);
    const man = seen.man();
    var from: usize = 0;
    while (from < n) {
        const first = &parts[from];
        const pen = seen.begin();
        draw(pen, seen, first);
        var end = first.line + first.shares();
        var to = from + 1;
        while (to < n) : (to += 1) {
            const line = parts[to].line;
            end = @min(end, first.line + parts[to].shares());
            if (line > end or (first.line < man) != (line < man)) break;
            draw(pen, seen, &parts[to]);
        }
        seen.put(first.line);
        from = to;
    }
}

// px of a ring round him, and how many are told apart
const ring_wide = 8;
const rings = 64;

/// of the sprites `from` to `to` on the list the farthest from him go, ring by ring, till all of it
/// is `most` long
pub fn thin(seen: *const Sighting, from: usize, to: usize, most: usize) void {
    const sorted = seen.sorted;
    if (sorted.n <= most) return;
    const thrown = sorted.items[from..to];
    var counts: [rings]usize = @splat(0);
    for (thrown) |*item| counts[ring_of(seen, item.s)] += 1;
    var kept_rings: usize = rings;
    var gone: usize = 0;
    while (kept_rings > 0 and sorted.n - gone > most) {
        kept_rings -= 1;
        gone += counts[kept_rings];
    }
    var end = from;
    for (thrown) |item| if (ring_of(seen, item.s) < kept_rings) {
        sorted.items[end] = item;
        end += 1;
    };
    const rest = sorted.items[to..sorted.n];
    std.mem.copyForwards(@TypeOf(rest[0]), sorted.items[end..], rest);
    sorted.n -= gone;
}

fn ring_of(seen: *const Sighting, sprite: layout.Sprite) usize {
    const far = trig.hypot(sprite.x - seen.feet[0], sprite.y - seen.feet[1]);
    return @min(rings - 1, @as(usize, @intFromFloat(far * (1.0 / @as(f64, ring_wide)))));
}

fn draw(clean: RowPen, seen: *const Sighting, part: *const Part) void {
    const mark = part.mark;
    const age = part.age;
    const at = Sighting.ground(mark.at);
    const seed = mark.seed;
    const ground = seen.ground_seen;
    const pen = switch (mark.kind) {
        .column, .splash => ground.wells(clean, at),
        .hole, .slab, .dirt, .dust, .strike => ground.stands(clean, at),
        .scrap, .links, .wreck, .shock => ground.stands(clean, at),
    };
    switch (mark.kind) {
        .hole => hole.draw(pen, at, crater(mark), switch (part.half) {
            .behind => .{ .behind = at[1] },
            .before => .{ .before = at[1] },
        }, age, seed),
        .column => {
            const own = column(mark);
            splash.rise(pen, at, own, age, seed);
            if (mark.stage < 2) clods.torn_out(pen, at, .sods, age, seed);
            if (own.splashes()[1]) |thrown| splash.drops(pen, at, thrown, .flying, age, seed);
        },
        .splash => {
            splash.draw(pen, at, tongues(mark), age, seed);
            splash.drops(pen, at, tongues(mark), .flying, age, seed);
        },
        .slab => clods.slab(pen, at, slab(mark), age, seed),
        .dirt => dirt(pen, mark, .flying, age),
        .dust => {
            const way: f64 = if (mark.look[0] < 0) -1 else 1;
            clods.dust(pen, at, mark.size, way, age, seed);
        },
        .strike => slap.tongues(pen, .{
            .level = mark.level,
            .at = at,
            .up = mark.up,
            .way = way_of(mark),
            .size = mark.size,
        }, age, seed),
        .scrap => slap.scrap(pen, at, scrap(mark), .flying, age, seed),
        .links => {
            const hand: [3]f64 = .{ at[0], at[1], mark.up };
            chain.sparks(pen, hand, mark.level, .flying, age, seed);
        },
        .wreck => wreck.draw(pen, hull(mark, age, seen.t()), switch (part.half) {
            .behind => .behind,
            .before => .before,
        }),
        .shock => unreachable,
    }
}

fn way_of(mark: *const Mark) slap.Way {
    const across = @abs(mark.look[0]);
    if (@abs(mark.look[1]) > across) return if (mark.look[1] > 0) .down else .up;
    return if (mark.look[0] < 0) .left else .right;
}

pub fn crater(mark: *const Mark) Turf.Crater {
    return .{
        .level = @max(1, mark.stage),
        .size = mark.size,
        .cracks = cracks_of(mark),
        .water = mark.stage == 3,
        .slabs = mark.count,
    };
}

// the strips' own: 4 + l and more round a level's blow, 5 + s round a stage's
fn cracks_of(mark: *const Mark) u8 {
    return @min(mark.count + 1, 4 + 2 * @as(u8, mark.level));
}

pub fn column(mark: *const Mark) splash.Column {
    return .{
        .stage = @max(1, mark.stage),
        .size = mark.size,
        .tall = mark.tall,
        .level = mark.level,
    };
}

/// a new stage breaks broad out of the ground, the wave of the whirl's end is a narrow sheet
pub fn tongues(mark: *const Mark) splash.Tongues {
    return .{
        .size = mark.size,
        .tongues = @max(2, mark.count),
        .wide = if (mark.stage == 0) 0.55 else 1.1,
        .tone = switch (mark.stage) {
            0, 2 => splash.water,
            1 => splash.earth,
            3 => splash.black,
        },
        .tall = mark.tall,
    };
}

fn slab(mark: *const Mark) clods.Slab {
    return .{
        .way = if (mark.look[0] < 0) -1 else 1,
        .high = 8 * mark.size,
        .life = mark.life,
    };
}

pub fn scrap(mark: *const Mark) slap.Scrap {
    return .{
        .level = mark.level,
        .up = mark.up,
        .count = mark.count,
        .power = mark.power,
        .way = Sighting.wide(mark.look),
    };
}

pub fn hull(mark: *const Mark, age: u32, t: u32) wreck.Hull {
    return .{ .at = Sighting.ground(mark.at), .age = age, .t = t, .seed = mark.seed };
}

/// what a jerk of the chain throws up at the hump, what his heels push off
pub fn dirt(pen: anytype, mark: *const Mark, which: crumbs.Which, age: u32) void {
    const at_hump = mark.up > 3;
    crumbs.draw(pen, Sighting.ground(mark.at), .{
        .kind = if (mark.stage < 2) .dirt else .water,
        .count = mark.count,
        .power = mark.power,
        .look = Sighting.wide(mark.look),
        .fan = if (at_hump) 360 else 70,
        .up = mark.up,
        .lift = if (at_hump) 2 else 1.6,
        .life = 18,
        .rest = 5,
        .long = 3,
    }, which, age + 1, mark.seed);
}
