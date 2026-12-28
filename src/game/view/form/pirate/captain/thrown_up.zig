//! what of the captain stands or flies over the field, each at its own line of it

const std = @import("std");
const palette = @import("palette");
const fixed = @import("engine:fixed.zig");
const cull = @import("engine:cull.zig");
const number = @import("../../../../art/base/number.zig");
const view_mob = @import("../../../mob.zig");
const RowPen = @import("../RowPen.zig");
const Lookout = @import("Lookout.zig");
const in_his_hands = @import("in_his_hands.zig");
const Arms = @import("../../../../system/weapon/Captain/Arms.zig");
const Captain = @import("../../../../system/weapon/Captain.zig");
const Guns = @import("../../../../system/weapon/Captain/Guns.zig");
const Strikes = @import("../../../../system/weapon/Captain/Strikes.zig");
const Turf = @import("../../../../art/form/pirate/anchor/Turf.zig");
const clods = @import("../../../../art/form/pirate/anchor/clods.zig");
const fleck = @import("../../../../art/form/pirate/anchor/fleck.zig");
const hole = @import("../../../../art/form/pirate/anchor/hole.zig");
const splash = @import("../../../../art/form/pirate/anchor/splash.zig");
const broadside = @import("../../../../art/form/pirate/captain/broadside.zig");
const coals = @import("../../../../art/form/pirate/captain/coals.zig");
const fire_pole = @import("../../../../art/form/pirate/captain/fire_pole.zig");
const Patch = @import("../../../../art/form/pirate/captain/Patch.zig");
const flare = @import("../../../../art/form/pirate/captain/flare.zig");
const shackle = @import("../../../../art/form/pirate/captain/kraken/shackle.zig");
const spit = @import("../../../../art/form/pirate/captain/spit.zig");
const gun_crown = @import("../../../../art/form/pirate/gun/crown.zig");
const crumbs = @import("../../../../art/form/pirate/gun/piece/crumbs.zig");

const Mark = Strikes.Mark;

// down the field of its place each is drawn, px, as the strips sort it
const jets_nearer = 3;
const splash_nearer = 2.5;
const slab_nearer = 1.2;
const spit_nearer = 5;
const flare_nearer = 4;
const ploughs_nearer = 6;
const flames_nearer = -4;
const hole_far = -4;
const arm_nearer = 1;
const lifts_nearer = 1.8;
const ties_nearer = -6;
const bands_nearer = 2;
// up beside one it holds up: he hangs before it
const holds_farther = 1;

// so far apart on the field two of them still share a layer where nobody stands between them: what
// one hides of another is no sprite
const shares_px = 14;
const most_marks = @typeInfo(@FieldType(Strikes, "list")).array.len;
const most_arms = @typeInfo(@FieldType(Arms, "list")).array.len;
const most_shots = @typeInfo(@FieldType(Guns, "list")).array.len;
const most_parts = 2 * most_marks + 2 * most_arms + 2 * most_shots + 5;

// a mark, or the half of it up or down the field of its place
const Half = struct { mark: *const Mark, age: u32, far: bool };
const Run = struct { shot: *const Guns.Shot, age: u32 };

const Part = struct {
    line: f64,
    what: union(enum) {
        mark: Half,
        arm: *const Arms.Arm,
        bands: shackle.Hold,
        ball: Run,
        earth: Run,
        flames,
        in_hands: in_his_hands.Piece,
        stamps: Stamp,
    },

    fn is_farther(_: void, a: Part, b: Part) bool {
        return a.line < b.line;
    }
};

/// nearest first, what he holds among them; what stands farthest up the field is left out where
/// the list would be more than `most` long
pub fn add(seen: *const Lookout, most: usize) void {
    var list: [most_parts]Part = undefined;
    var parts: std.ArrayList(Part) = .initBuffer(&list);
    gather(seen, &parts);
    std.sort.insertion(Part, parts.items, {}, Part.is_farther);
    var to = parts.items.len;
    while (to > 0) {
        const nearest = &parts.items[to - 1];
        const drawn = seen.sorted.n;
        defer if (seen.sorted.n > most) {
            seen.sorted.n = drawn;
        };
        if (nearest.what == .in_hands) {
            in_his_hands.draw(seen, nearest.what.in_hands);
            to -= 1;
            continue;
        }
        var from = to - 1;
        while (from > 0) : (from -= 1) {
            const next = &parts.items[from - 1];
            const far = next.line < nearest.line - shares_px;
            if (far or next.what == .in_hands or next_body(seen, next.line) <= nearest.line) break;
        }
        const pen = seen.begin();
        for (parts.items[from..to]) |*part| draw(pen, seen, part);
        seen.put(parts.items[from].line);
        to = from;
    }
}

// the first line from `line` on somebody stands at
fn next_body(seen: *const Lookout, line: f64) f64 {
    var next = std.math.inf(f64);
    if (seen.man() >= line) next = seen.man();
    for (0..seen.game.mobs.n) |i| {
        const own: f64 = @floatCast(fixed.float_of(seen.game.mobs.feet(i)[1]) + Lookout.soles_px);
        if (own >= line) next = @min(next, own);
    }
    return next;
}

fn gather(seen: *const Lookout, parts: *std.ArrayList(Part)) void {
    const captain = seen.captain;
    for (std.enums.values(in_his_hands.Piece)) |piece| parts.appendAssumeCapacity(.{
        .line = in_his_hands.line_of(seen, piece),
        .what = .{ .in_hands = piece },
    });
    for (&captain.marks.list) |*mark| {
        const age = mark.age(seen.tick) orelse continue;
        const line = Lookout.ground(mark.at)[1];
        for (lines_of(mark, age), [2]bool{ true, false }) |nearer, far| {
            const own = line + (nearer orelse continue);
            // over him as he struck it, wherever he is on his way
            const over = if (mark.kind == .spit) @max(own, seen.man() + 1) else own;
            parts.appendAssumeCapacity(.{
                .line = over,
                .what = .{ .mark = .{ .mark = mark, .age = age, .far = far } },
            });
        }
    }
    for (&captain.arms.list) |*arm| {
        if (!arm.live) continue;
        parts.appendAssumeCapacity(.{ .line = line_of(seen, arm), .what = .{ .arm = arm } });
        const hold = arm.bands(seen.tick, Lookout.soles_px) orelse continue;
        const line = feet_of(seen, arm) orelse hold.at[1];
        const over = @max(line, hold.at[1]) + bands_nearer;
        parts.appendAssumeCapacity(.{ .line = over, .what = .{ .bands = hold } });
    }
    for (&captain.guns.list) |*shot| {
        const age = shot.age(seen.tick) orelse continue;
        // the sea has it: Hole.zig
        if (age <= broadside.flies or seen.ground_seen.is_wet(shot.ball.to)) continue;
        const run: Run = .{ .shot = shot, .age = age };
        const ground = shot.ball.at(@min(age, shot.ball.life() - 1)).ground;
        const line = ground[1];
        parts.appendAssumeCapacity(.{
            .line = line + crumbs.nearer,
            .what = .{ .earth = run },
        });
        if (age < shot.ball.life())
            parts.appendAssumeCapacity(.{
                .line = line + ploughs_nearer,
                .what = .{ .ball = run },
            });
    }
    if (captain.patch_there()) |patch| {
        const line = patch.at[1] + Lookout.soles_px;
        parts.appendAssumeCapacity(.{ .line = line + flames_nearer, .what = .flames });
    }
    if (captain.salvo) |*salvo| if (stamp_of(salvo, seen.tick)) |stamp|
        parts.appendAssumeCapacity(.{ .line = seen.feet[1] + 1, .what = .{ .stamps = stamp } });
}

// up the field of its place, before it; null: nothing of it stands
fn lines_of(mark: *const Mark, age: u32) [2]?f64 {
    return switch (mark.kind) {
        .spit => .{ null, spit_nearer },
        .flake, .water => .{ null, crumbs.nearer },
        .flare => .{ null, flare_nearer },
        .coals => .{ null, 0 },
        .crown => .{
            if (age < gun_crown.jets_life) jets_nearer else null,
            if (age < gun_crown.flies_life) crumbs.nearer else null,
        },
        .splash => .{ null, splash_nearer },
        .slab => .{ null, slab_nearer },
        .thud => .{ null, crumbs.nearer },
        .crater => .{ hole_far, crumbs.nearer },
        .hole => .{ hole_far, crumbs.nearer },
        .scorch, .scratch, .shock, .cut => .{ null, null },
    };
}

// where who it is after or holds has his feet on the screen
fn feet_of(seen: *const Lookout, arm: *const Arms.Arm) ?f64 {
    const mob = arm.mob orelse return null;
    if (mob >= seen.game.mobs.n) return null;
    return cull.feet(view_mob.sprite(seen.game, mob));
}

fn line_of(seen: *const Lookout, arm: *const Arms.Arm) f64 {
    const own = Lookout.ground(.{ @floatCast(arm.kraken.at[0]), @floatCast(arm.kraken.at[1]) })[1];
    const holds = arm.closed != null and arm.freed == null;
    return switch (arm.deed) {
        // towards us it falls before all it falls on
        .slams, .sinks => arm_nearer + if (arm.kraken.look[1] > @abs(arm.kraken.look[0]))
            @max(own, arm.kraken.tip().at[1] + Lookout.soles_px)
        else
            own,
        .lifts => own + lifts_nearer,
        .holds_up => if (holds)
            @min(own, (feet_of(seen, arm) orelse own) - holds_farther)
        else
            own + arm_nearer,
        .ties => own + ties_nearer,
    };
}

fn draw(clean: RowPen, seen: *const Lookout, part: *const Part) void {
    switch (part.what) {
        .mark => |half| stands(seen, clean, &half),
        .arm => |arm| {
            var kraken = arm.kraken;
            kraken.at[1] += Lookout.soles_px;
            kraken.draw(clean);
        },
        .bands => |hold| shackle.draw(clean, hold, seen.t()),
        .ball => |run| broadside.draw(clean, run.shot.ball, run.age),
        .earth => |run| {
            const pen = seen.ground_seen.stands(clean, run.shot.ball.to);
            broadside.earth(pen, run.shot.ball, .flying, run.age, run.shot.seed);
        },
        .flames => {
            const patch = seen.captain.patch_there() orelse return;
            var gaps: [most_marks]Patch.Gap = undefined;
            patch.flames(Lower(RowPen){ .pen = clean }, gaps_of(seen, &gaps));
        },
        .in_hands => unreachable,
        .stamps => |stamp| for ([2]f64{ -1, 1 }, 0..) |way, side| {
            const at: [2]f64 = .{ seen.feet[0] + 6 * way, seen.feet[1] };
            const seed = crumbs.part_seed(stamp.seed, @intCast(side));
            const pen = seen.ground_seen.stands(clean, at);
            clods.dust(pen, at, stamp.size, way, stamp.age, seed);
        },
    }
}

// where the sea stands open
fn gaps_of(seen: *const Lookout, list: *[most_marks]Patch.Gap) []const Patch.Gap {
    var gaps: std.ArrayList(Patch.Gap) = .initBuffer(list);
    for (&seen.captain.marks.list) |*mark| {
        const age = mark.age(seen.tick) orelse continue;
        if (mark.kind != .hole) continue;
        gaps.appendAssumeCapacity(.{
            .at = Lookout.wide(mark.at),
            .wide = mark.water_hole().radius(age),
        });
    }
    return gaps.items;
}

// what is kept in the field's own px
fn Lower(comptime Pen: type) type {
    return struct {
        pen: Pen,

        pub fn put(lower: @This(), x: f64, y: f64, color: palette.Color) void {
            lower.pen.put(x, y + Lookout.soles_px, color);
        }
    };
}

fn stands(seen: *const Lookout, clean: RowPen, half: *const Half) void {
    const mark = half.mark;
    const age = half.age;
    const at = Lookout.ground(mark.at);
    const seed = mark.seed;
    const pen = seen.ground_seen.stands(clean, at);
    switch (mark.kind) {
        .spit => {
            const own = blow(mark);
            spit.draw(pen, own, age);
            spit.embers(pen, own, at[1], age, seed);
        },
        .flake => fire_pole.flake(pen, .{
            .level = mark.level,
            .power = mark.power,
            .at = at,
            .up = mark.up,
            .drift = mark.drift,
        }, age, seed),
        .flare => flare.draw(pen, .{
            .power = mark.power,
            .at = at,
            .up = mark.up,
            .size = mark.size,
            .wide = mark.wide,
        }, age, seed),
        .coals => coals.draw(pen, mark.bed(Lookout.soles_px), age, seed),
        .crown => if (half.far)
            gun_crown.jets(pen, at, crown_of(mark), age, seed)
        else
            gun_crown.flies(pen, at, crown_of(mark), age, seed),
        .splash => {
            splash.draw(pen, at, tongues(mark), age, seed);
            splash.drops(pen, at, tongues(mark), .flying, age, seed);
        },
        .slab => clods.slab(pen, at, .{
            .way = if (mark.look[0] < 0) -1 else 1,
            .high = mark.size,
            .life = if (mark.life > 0) mark.life else 30,
        }, age, seed),
        .thud => clumps(pen, mark, .flying, age),
        .water => water(pen, mark, .flying, age),
        .crater => hole.draw(
            pen,
            at,
            crater(mark),
            if (half.far) .{ .behind = at[1] } else .{ .before = at[1] },
            age,
            seed,
        ),
        .hole => mark.water_hole().rises(clean, at, age, if (half.far) .behind else .before),
        .scorch, .scratch, .shock, .cut => unreachable,
    }
}

/// weight on the ground: clods, grass, dust to both sides; `count` of them given: clods alone, as
/// a small ball of the sky throws them up
pub fn clumps(pen: anytype, mark: *const Mark, which: crumbs.Which, age: u32) void {
    const at = Lookout.ground(mark.at);
    const size: f64 = mark.size;
    if (mark.count > 0) return crumbs.draw(pen, at, .{
        .kind = .dirt,
        .count = mark.count,
        .power = 1.8,
        .up = 2,
        .lift = 2.4,
        .life = 24,
        .rest = 20,
    }, which, age + 1, mark.seed);
    crumbs.draw(pen, at, .{
        .kind = .dirt,
        .count = @intCast(number.count_of(7 * size)),
        .power = 1.7 * size,
        .lift = 1.9 * size,
        .life = 22,
        .rest = 30,
    }, which, age + 1, crumbs.part_seed(mark.seed, 0));
    crumbs.draw(pen, at, .{
        .kind = .turf,
        .count = @intCast(number.count_of(6 * size)),
        .power = 1.9 * size,
        .lift = 1.5 * size,
        .life = 22,
        .rest = 24,
    }, which, age + 1, crumbs.part_seed(mark.seed, 1));
    if (which == .lying) return;
    const wide: f64 = @floatFromInt(number.count_of(5 + 2 * size));
    for ([2]f64{ -1, 1 }, 2..) |way, part| {
        const seed = crumbs.part_seed(mark.seed, @intCast(part));
        clods.dust(pen, .{ at[0] + 5 * way, at[1] }, wide, way, age, seed);
    }
}

/// what a slam throws along it; from a height: a drop off an arm
pub fn water(pen: anytype, mark: *const Mark, which: crumbs.Which, age: u32) void {
    const at = Lookout.ground(mark.at);
    if (mark.up > 0) {
        const drop: fleck.Bit = .off(.drop, .{ at[0], at[1], mark.up }, .{ 0, 0 }, 0);
        return fleck.draw(pen, drop, which, age + 1);
    }
    crumbs.draw(pen, at, .{
        .kind = .water,
        .count = @max(1, mark.count),
        .power = 1.8,
        .up = 2,
        .lift = 2.2,
        .life = 20,
        .long = 4,
    }, which, age + 1, mark.seed);
}

/// as his points were when he struck
pub fn blow(mark: *const Mark) spit.Blow {
    const at = Lookout.ground(mark.at);
    return .{
        .level = mark.level,
        .power = mark.power,
        .head = .{ at[0], at[1] - mark.up },
        .degrees = mark.degrees,
        .long = mark.long,
        .size = mark.size,
    };
}

pub fn crown_of(mark: *const Mark) gun_crown.Blow {
    return .{ .size = mark.size, .hot = mark.hot };
}

pub fn tongues(mark: *const Mark) splash.Tongues {
    return .{ .size = mark.size, .tongues = @max(2, mark.count), .wide = mark.wide };
}

/// the strips' own at every level: dry cracks round a dark hole
pub fn crater(mark: *const Mark) Turf.Crater {
    return .{ .level = 1, .size = mark.size, .cracks = @max(1, mark.count), .slabs = 5 };
}

const Stamp = struct { size: f64, age: u32, seed: u32 };

// as he throws the pole up for a salvo his heels push dust off to both sides
fn stamp_of(salvo: *const Captain.Salvo, tick: u32) ?Stamp {
    if (salvo.stage == 0 or tick < salvo.fires_at) return null;
    const age = (tick - salvo.fires_at) / 2;
    if (age >= clods.dust_life) return null;
    return .{
        .size = 3 + @as(f64, @floatFromInt(salvo.stage)),
        .age = age,
        .seed = salvo.fires_at,
    };
}
