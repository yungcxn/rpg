//! look b, the rings: shot off the rod they stay where they stand, called back they lay coils on

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const bit = @import("bit.zig");
const digger = @import("digger.zig");
const earth = @import("earth.zig");
const flung_ring = @import("flung_ring.zig");
const lance_chain = @import("lance_chain.zig");
const twist = @import("twist.zig");
const whirl = @import("whirl.zig");

const float = kit.float;
const since = kit.since;
const ground = kit.ground;
const frames = cyborg_ideas.frames;
const brace = "dr_brace";
const thrust = "dr_thrust";
const mid = ground - 9;

const keys = [_]kit.Key{
    .{ .move = "idle", .hold = 5 },
    .{ .move = thrust, .frame = 0, .hold = 8, .go = -3 },
    .{ .move = brace, .frame = 1, .hold = 4, .go = 6, .out = .quart },
    .{ .move = brace, .frame = 2, .hold = 7, .go = -4, .out = .cubic },
    .{ .move = thrust, .frame = 0, .hold = 5, .go = -1 },
    .{ .move = thrust, .frame = 3, .hold = 5, .go = 7, .out = .quart },
    .{ .move = brace, .frame = 2, .hold = 7, .go = -4, .out = .cubic },
    .{ .move = thrust, .frame = 0, .hold = 5, .go = -2 },
    .{ .move = brace, .frame = 3, .hold = 6, .go = 6, .out = .quart },
    // held: the rings stand without him, he walks off backwards
    .{ .move = thrust, .frame = 8, .hold = 5, .go = -3 },
    .{ .move = thrust, .frame = 7, .hold = 5, .go = -3 },
    .{ .move = thrust, .frame = 8, .hold = 5, .go = -2 },
    .{ .move = thrust, .frame = 7, .hold = 5, .go = -2 },
    // let go: the rod calls, every ring that comes home knocks him back on his heels
    .{ .move = brace, .frame = 3, .hold = 8, .go = 5, .out = .quart },
    .{ .move = brace, .frame = 2, .hold = 3, .go = -3 },
    .{ .move = brace, .frame = 0, .hold = 3, .go = -2 },
    .{ .move = brace, .frame = 2, .hold = 10, .go = -3, .out = .cubic },
    .{ .move = "idle", .hold = 50 },
};
const starts = blk: {
    var out: [keys.len]usize = undefined;
    for (&out, 0..) |*at, k| at.* = cyborg_ideas.start_of(&keys, k);
    break :blk out;
};
const shots = [3]usize{ starts[2], starts[5], starts[8] };
const held = starts[9];
const last = starts[13];
const homeward = starts[17] + 4;

/// where each ring stands once it is shot
const places = [3]f64{ 91, 129, 164 };
const flight = 6;

/// one way out and home: `call` the frame it is called, `long` the frames until it is on the rod
const Trip = struct { ring: usize, out: usize, call: usize, long: usize };

fn trips_of(comptime level: usize) []const Trip {
    const again: Trip = .{ .ring = 0, .out = shots[2], .call = last, .long = 8 };
    return switch (level) {
        0 => &.{ .{ .ring = 0, .out = shots[0], .call = shots[1], .long = 8 }, again },
        1 => &.{
            .{ .ring = 0, .out = shots[0], .call = shots[1] + 1, .long = 8 },
            .{ .ring = 1, .out = shots[1], .call = last, .long = 11 },
            again,
        },
        else => &.{
            .{ .ring = 0, .out = shots[0], .call = shots[1] + 1, .long = 8 },
            .{ .ring = 1, .out = shots[1], .call = last, .long = 11 },
            .{ .ring = 2, .out = shots[2] + 2, .call = last, .long = 14 },
            again,
        },
    };
}

const Way = struct { x: f64, r: f64, stands: bool };

// it shoots past its place and swings in; called, it leans away first, then falls home ever faster
fn way_of(trip: Trip, seats: *const [frames]f64, t: usize) ?Way {
    if (t < trip.out or t >= trip.call + trip.long) return null;
    const place = places[trip.ring];
    if (since(t, trip.call)) |age| {
        const u = float(age + 1) / float(trip.long);
        const lean = 3 * @sin(@min(1, u * 3) * std.math.pi);
        const x = place + (seats[t] - place) * u * u + lean;
        return .{ .x = x, .r = 10 - 4 * u * u * u, .stands = false };
    }
    const u = float(t - trip.out + 1) / flight;
    const from = seats[trip.out];
    const over = if (u < 1) 0 else 3 * @exp(-(u - 1) * 2.4) * @cos((u - 1) * 5) - 3 * @exp(-u * 4);
    const grown = ease.out(.cubic, @min(1, u));
    return .{
        .x = from + (place - from) * grown + over,
        .r = 6 + (if (u < 1.2) 5 * grown else @max(3, 5 - (u - 1.2) * 6)),
        .stands = u > 1.3,
    };
}

const rows = [3][3][2]f64{
    .{ .{ 70, 0 }, .{ 114, -3 }, .{ whirl.away, 0 } },
    .{ .{ 70, 0 }, .{ 110, -1 }, .{ 140, -11 } },
    .{ .{ 70, 0 }, .{ 110, -1 }, .{ 147, 0 } },
};

pub fn light(comptime level: usize) fn (kit.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: kit.Cast, out: []Canvas) !void {
            const trips = comptime trips_of(level);
            const poses = cyborg_ideas.plan(27, &keys);
            const layer = try kit.fresh(cast);
            var hows: [frames]digger.How = undefined;
            for (&hows, 0..) |*how, t| how.* = how_at(trips, t, level);
            var seats: [3][frames]f64 = undefined;
            for (&seats, 0..) |*seat, ring| for (seat, 0..) |*x, t| {
                const hand = digger.arm_at(cast, &poses, &hows, t).hand;
                x.* = hand[0] + bit.seat_at(level, @min(ring, level));
            };
            var tale: Tale = .{ .trips = trips, .poses = &poses, .hows = &hows, .level = level };
            for (trips, 0..) |trip, k| for (&tale.ways[k], 0..) |*way, t| {
                way.* = way_of(trip, &seats[trip.ring], t);
            };
            tale.reel = story(&tale);
            for (out, 0..) |c, t| try frame(c, layer, cast, &tale, t);
        }
    }.draw;
}

const Tale = struct {
    trips: []const Trip,
    poses: []const kit.Pose,
    hows: []const digger.How,
    level: usize,
    ways: [4][frames]?Way = undefined,
    reel: whirl.Reel(3) = .{},
};

fn how_at(trips: []const Trip, t: usize, level: usize) digger.How {
    const work = t >= shots[0] and t < homeward;
    var on: [3]bool = @splat(true);
    var kick: f64 = 1;
    for (trips) |trip| {
        if (t >= trip.out and t < trip.call + trip.long) on[trip.ring] = false;
        // the rod is thrown out with the ring and struck short by the one that comes home
        if (since(t, trip.out)) |age| if (age < 4) {
            kick = ([4]f64{ 1.3, 1.16, 0.86, 0.94 })[age];
        };
        if (since(t, trip.call + trip.long)) |age| if (age < 4) {
            kick = ([4]f64{ 0.72, 0.8, 1.05, 1 })[age];
        };
    }
    // between hip and shot the rod is drawn into the sleeve: it goes in and out, it never sweeps
    for (shots) |at| if (t + 2 == at or t + 1 == at) {
        kick = if (t + 1 == at) 0.4 else 0.7;
    };
    for ([_]usize{ starts[4], starts[7] }) |at| if (t + 1 == at or t == at) {
        kick = 0.4;
    };
    const born = if (since(t, starts[1])) |age| bit.grown(age) else 0;
    return .{ .snap = true, .drill = .{
        .look = .steps,
        .level = level,
        .turn = float(t) * (if (work) @as(f64, 0.5) else 0.25),
        .out = kick * if (since(t, homeward)) |age| @max(0, 1 - float(age) / 6) else born,
        .heat = if (work) 1 else 0,
        .on = on,
    } };
}

// how each whirls off, by level: searched over the same physics so that every bump is seen alone
const wild = [3][3][2]f64{
    .{ .{ 1.17, 0.36 }, .{ 0, 0 }, .{ 0, 0 } },
    .{ .{ 0.41, -1.2 }, .{ 0.14, -1.03 }, .{ 0, 0 } },
    .{ .{ 0.17, 0.25 }, .{ 1.35, -0.08 }, .{ 0.95, -1.04 } },
};

fn story(tale: *const Tale) whirl.Reel(3) {
    const level = tale.level;
    var blows: [32]whirl.Blow = undefined;
    var n: usize = 0;
    // the first follows him, the others walk up to a ring that stands
    var walks: [3]whirl.Walk = undefined;
    walks[2] = .{ .who = 0, .from = held + 3, .till = last, .goal = 71, .v = 0.8 };
    for (walks[0..2], 0..) |*walk, k| walk.* = .{
        .who = k + 1,
        .from = if (k == 0) held - 8 else held + 1,
        .till = if (k < level + 1) last else 0,
        .goal = places[k] + 12,
    };
    if (level < 2) walks[1].till = 0;
    var plan: whirl.Scene = .{ .foes = &rows[level], .blows = &.{}, .walks = &walks };
    var met: [4][2][3]bool = @splat(@splat(@splat(false)));
    // frame after frame: who is where when a ring comes by depends on the blows before
    for (0..frames) |t| {
        const foes = whirl.run(3, plan).at[t];
        for (tale.trips, 0..) |trip, k| for (foes, 0..) |foe, who| {
            const way = tale.ways[k][t] orelse continue;
            if (foe.x >= whirl.away) continue;
            const place = places[trip.ring];
            const home = t >= trip.call;
            const by = if (home) way.x <= foe.x + 2 else way.x >= foe.x - 2;
            const came = by and foe.x < place and !met[k][@intFromBool(home)][who];
            if (came) met[k][@intFromBool(home)][who] = true;
            const blow: whirl.Blow = blk: {
                if (came and !home) break :blk .{ .at = t, .who = who, .v = .{ 0.9, 0 } };
                if (!came) {
                    // held: who walks into a ring that stands is bitten and thrown back a step
                    const on = t > held and t < last and way.stands and foe.struck >= 8;
                    if (!on or @abs(foe.x - place - 12) > 1.2) continue;
                    break :blk .{ .at = t, .who = who, .v = .{ 1.1, 0 } };
                }
                if (trip.call != last) break :blk .{ .at = t, .who = who, .v = .{ -0.8, 0 } };
                break :blk .{
                    .at = t,
                    .who = who,
                    .v = if (foe.stacks == 0) wild[level][who] else .{ 0, 0 },
                    .stacks = foe.stacks + 1,
                };
            };
            if (n == blows.len) break;
            blows[n] = blow;
            n += 1;
            plan.blows = blows[0..n];
        };
    }
    var him: [frames]?f64 = @splat(null);
    for (last + 14..frames) |t| him[t] = tale.poses[t].x;
    plan.him = &him;
    return whirl.run(3, plan);
}

fn frame(c: Canvas, layer: Canvas, cast: kit.Cast, tale: *const Tale, t: usize) !void {
    const level = tale.level;
    const foes = tale.reel.at[t];
    for (tale.trips, 0..) |trip, k| scored(c, trip, &tale.ways[k], t);
    hoops(c, layer, tale, t, .behind);
    try lance_chain.some(c, layer, cast, t, foes, .behind);
    digger.him(c, layer, cast, tale.poses, tale.hows, t);
    try lance_chain.some(c, layer, cast, t, foes, .front);
    hoops(c, layer, tale, t, .front);
    // every blow throws its chips the way the ring went
    for (0..3) |who| for (t -| 16..t + 1) |at| {
        const foe = tale.reel.at[at][who];
        if (foe.struck != 0) continue;
        const spot = [2]f64{ foe.x, mid - 4 + foe.y };
        const home = at >= last;
        // forks only where a foe takes its last coil, they would hide the rings
        const full = home and foe.stacks == level + 1 - who;
        const matter = if (full) level else @min(level, 1);
        twist.chips(c, spot, t - at, matter, if (home) -130 else -50, at * 7 + who);
    };
    for (tale.trips, 0..) |trip, k| {
        if (since(t, trip.out)) |age| {
            // the shot kicks: earth behind his heels, a puff out of the sleeve
            const x = tale.poses[trip.out].x;
            kit.clods(c, .{ x - 7, ground }, age, k * 9, .{ .n = 5, .up = 2, .lean = -1.6 });
            if (age < 12) kit.puff(c, x + 9 - float(age), mid - 5, 2.6, age, 12, k);
        }
        if (since(t, trip.call + trip.long)) |age| {
            // home on the rod: it rings, he is driven back
            const at = trip.call + trip.long;
            const x = tale.poses[@min(t, at + 1)].x;
            kit.click(c, .{ x + 16, mid - 1 }, age, twist.threads[trip.ring][1]);
            kit.sparks(c, .{ x + 18, mid }, age, k * 5, .{
                .n = 4,
                .aim = -60,
                .fan = 50,
                .speed = 4,
                .colors = &twist.threads[trip.ring],
            });
            if (at > last) earth.dust(c, x - 5, age, 2.2);
        }
    }
    lance_chain.bumps(c, layer, tale.reel.bumps[0..tale.reel.count], t, level);
}

fn hoops(c: Canvas, layer: Canvas, tale: *const Tale, t: usize, side: twist.Side) void {
    for (tale.trips, 0..) |trip, k| {
        const way = tale.ways[k][t] orelse continue;
        const before = if (t > trip.out) tale.ways[k][t - 1] else null;
        flung_ring.draw(c, layer, .{
            .x = way.x,
            .ran = if (before) |b| way.x - b.x else 14,
            .r = way.r,
            .turn = float(t) * (if (way.stands) @as(f64, 0.32) else 0.42),
            .way = if (trip.ring % 2 == 0) 1 else -1,
            .ramp = twist.threads[trip.ring],
        }, side);
    }
}

// a ring that stands grinds the grass under it: a lit cut, blades that fly
fn scored(c: Canvas, trip: Trip, ways: *const [frames]?Way, t: usize) void {
    const from = trip.out + flight + 2;
    if (t < from) return;
    const place = places[trip.ring];
    const age = t - @min(t, trip.call);
    if (age > 30) return;
    const stands = if (ways[t]) |way| way.stands else false;
    if (stands) kit.glow(c, place, 14, .lime);
    const ramp = twist.threads[trip.ring];
    for (0..9) |k| {
        const x = place - 4 + float(k);
        if (kit.noise(k, 8) * 30 < float(age)) continue;
        c.put(x, ground + 1, if (stands) ramp[1 + (k + t / 2) % 2] else .wine);
        c.put(x, ground + 2, .wine);
    }
    if (!stands) return;
    const beat = (t - from) % 7;
    kit.clods(c, .{ place - 3, ground }, beat, (t - from) / 7 * 5, .{
        .n = 3,
        .up = 1.6,
        .out = 1.4,
        .grass = true,
        .rest = 2,
    });
}
