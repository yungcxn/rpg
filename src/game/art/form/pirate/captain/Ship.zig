//! his ship: she comes bow first out of a bank of cloud, lies in it, fires, and it takes her back

const std = @import("std");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const eight = @import("../anchor/eight.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const canvas = @import("canvas.zig");
const pens = @import("pens.zig");
const ship_cloud = @import("ship/ship_cloud.zig");
const deck = @import("ship/deck.zig");
const ship_glow = @import("ship/ship_glow.zig");
const ship_hull = @import("ship/ship_hull.zig");
const rig = @import("ship/rig.zig");
const Sky = @import("ship/Sky.zig");
const torn_edge = @import("ship/torn_edge.zig");

/// px her stern stands ahead of him, by level - 1, and her waterline over his feet on the screen
pub const stern_ahead = [3]f64{ 52, 24, 8 };
pub const waterline = 46;
pub const lengths = ship_hull.lengths;
/// salvo `n` fires 1 + 2 * n guns
pub const ports = ship_hull.ports;

/// what she does; a strip frame is a step
const Way = union(enum) {
    gone,
    /// the cloud gathers: the bow alone or all of her follows
    gathers: struct { nose: bool },
    comes,
    lies,
    noses,
    /// the shot of the tap goes on its first frame
    fires,
    dips,
    leaves,
    /// her cloud is torn up, over so many frames
    scatters: struct { frames: u32 },
};

const gathering = 9;
const coming = 14;
const filling = 20;
const nosing = 6;
const firing = 5;
const dipping = 8;
const leaving = 12;
const sliding = 14;

const most_puffs = Sky.most_puffs;
const puff_life = 22;

level: u2,
/// her stern on her waterline, world px, as she lies still
at: [2]f64,
/// her bow is on the left
left: bool = false,
t: u32 = 0,
way: Way = .gone,
// frames of this way so far, and how she was as it began
since: u32 = 0,
from: Sky.Look = .{},
look: Sky.Look = .{},
// px her cloud lags behind a jump of hers
hold: f64 = 0,
// px a frame she drifts as she lies
drift: f64 = 0,
heel: f64 = 0,
heeling: f64 = 0,
luff: f64 = 0,
guns: [ship_hull.most_ports]deck.Port = @splat(.{}),
due: [ship_hull.most_ports]?u32 = @splat(null),
// the oldest first from `puff_first` on, round and round
puffs: [most_puffs]Sky.Puff = undefined,
puff_first: usize = 0,
puff_count: usize = 0,
lights: ship_glow.Lights = .{},

const Ship = @This();

/// nothing of her yet: come() or nose() brings her
pub fn init(level: u2, at: [2]f64, left: bool) Ship {
    return .{ .level = level, .at = at, .left = left };
}

fn long(ship: *const Ship) f64 {
    return cyborg_ink.float(ship_hull.lengths[ship.level - 1]);
}

pub fn gone(ship: *const Ship) bool {
    return ship.way == .gone;
}

/// all of her is out: she can fire
pub fn whole(ship: *const Ship) bool {
    return ship.way == .lies or (ship.way == .comes and ship.since >= coming);
}

fn begin(ship: *Ship, way: Way) void {
    ship.way = way;
    ship.since = 0;
    ship.from = ship.look;
}

// into the cloud from `x`: a new one, or the one that has only just closed over her
fn enter(ship: *Ship, x: f64, veil: f64, span: [2]f64, bank: f64) void {
    ship.drift = 0;
    if (ship.way == .gone) {
        ship.look = .{ .x = x, .veil = veil, .bank = bank, .pile = 1, .birth = 0, .span = span };
        ship.hold = 0;
        ship.puff_count = 0;
    } else {
        ship.hold += ship.look.x - x;
        ship.look.x = x;
        ship.look.veil = veil;
    }
}

/// the heavy held: all of her, bow first
pub fn come(ship: *Ship) void {
    const n = ship.long();
    const veil = if (ship.way == .gone) n + 34 else ship.look.veil;
    ship.enter(-30, veil, .{ -14, n + 8 }, 0.6);
    ship.begin(.{ .gathers = .{ .nose = false } });
}

/// the heavy tapped: her bow comes out, fires once, goes back
pub fn nose(ship: *Ship) void {
    const n = ship.long();
    ship.enter(-26, n + 30, .{ n - 50, n + 4 }, 0.7);
    ship.begin(.{ .gathers = .{ .nose = true } });
}

/// the key is up: the cloud closes over her from the bow
pub fn leave(ship: *Ship) void {
    if (ship.way == .gone or ship.way == .leaves or ship.way == .scatters) return;
    ship.due = @splat(null);
    ship.drift = 0;
    ship.look.pile = 1;
    ship.look.veil = -44;
    ship.look.span = .{ -22, ship.long() + 20 };
    ship.begin(.leaves);
}

/// `count` ports about her middle open from the stern on, `gap` frames apart, those that are shut;
/// the first of them
pub fn run_out(ship: *Ship, count: usize, gap: u32) usize {
    const first = (ship_hull.ports[ship.level - 1] - count) / 2;
    var waits: u32 = 0;
    for (ship.due[first..][0..count]) |*due| if (due.* == null) {
        due.* = ship.t + waits;
        waits += gap;
    };
    return first;
}

/// the mouth of gun `index`, null the one at her bow, world px
pub fn mouth(ship: *const Ship, index: ?usize) [2]f64 {
    const own = ship.muzzle(index);
    const x = ship.look.x + own[0];
    return .{ ship.at[0] + if (ship.left) -x else x, ship.line() + own[1] };
}

fn muzzle(ship: *const Ship, index: ?usize) [2]f64 {
    const own = index orelse return .{ ship.long() - 9, -12 };
    const at = ship_hull.port(ship.level, own);
    return .{ cyborg_ink.float(at[0] + 2), cyborg_ink.float(at[1] + 5) };
}

/// her waterline now, world px
pub fn line(ship: *const Ship) f64 {
    return ship.at[1] + trig.sin(cyborg_ink.float(ship.t) * 0.07) * 1.1 - ship.heel;
}

/// a gun jumps back in, she heels away from it, cloud and cloth light up, its smoke joins the bank;
/// `size` .8 + .2 * the salvo's number, 1.3 the bow's
pub fn fire(ship: *Ship, index: ?usize, size: f64) void {
    const at = ship.muzzle(index);
    if (index) |own| {
        ship.guns[own].shot = 0;
        ship.guns[own].out = 0;
    }
    ship.lights.add(at, 11 + 5 * size);
    ship.heeling += 0.5 * size;
    ship.luff = @min(1, ship.luff + 0.25 * size);
    if (ship.puff_count == most_puffs) ship.drop_puff();
    ship.puff(ship.puff_count).* = .{
        .at = .{ at[0] - 2, at[1] + 3 },
        .radius = 6 + 1.5 * size,
        .born = ship.t,
        .seed = crumbs.part_seed(ship.t, @intCast(ship.puff_count)) % 40,
    };
    ship.puff_count += 1;
}

fn puff(ship: *Ship, index: usize) *Sky.Puff {
    return &ship.puffs[(ship.puff_first + index) % most_puffs];
}

// the oldest
fn drop_puff(ship: *Ship) void {
    ship.puff_first = (ship.puff_first + 1) % most_puffs;
    ship.puff_count -= 1;
}

/// a strip frame
pub fn step(ship: *Ship) void {
    ship.follow();
    if (ship.way == .gone) return;
    ship.t += 1;
    ship.look.x += ship.drift;
    ship.hold *= 0.92;
    ship.heeling = (ship.heeling - ship.heel * 0.16) * 0.78;
    ship.heel = @max(-1.5, ship.heel + ship.heeling);
    ship.luff *= 0.93;
    ship.lights.step();
    for (&ship.guns, &ship.due) |*gun, due| {
        gun.shot +|= 1;
        const opens = due != null;
        if (due orelse 0 <= ship.t) {
            const goal: f64 = if (opens) 1 else 0;
            gun.open += std.math.clamp(goal - gun.open, -0.2, 0.25);
        }
        const out = opens and gun.open > 0.9 and gun.shot > 7;
        const wanted: f64 = if (out) 1 else 0;
        gun.out += (wanted - gun.out) * @as(f64, if (out) 0.3 else 0.5);
    }
    for (0..ship.puff_count) |i| {
        const at = &ship.puff(i).at;
        at[0] -= 0.5;
        at[1] += (2 - at[1]) * 0.05;
    }
    while (ship.puff_count > 0 and ship.t - ship.puff(0).born > puff_life) ship.drop_puff();
}

fn follow(ship: *Ship) void {
    ship.since += 1;
    const n = ship.long();
    const i = ship.since;
    const look = &ship.look;
    const from = &ship.from;
    switch (ship.way) {
        .gone => {},
        .gathers => |how| {
            const share = part(i, gathering);
            look.birth = number.mix(from.birth, 1, share);
            look.tear = number.mix(from.tear, 0, share);
            look.pile = number.mix(from.pile, 1, share);
            look.bank = number.mix(from.bank, if (how.nose) 0.7 else 0.6, share);
            const span: [2]f64 = if (how.nose) .{ n - 50, n + 4 } else .{ -14, n + 8 };
            const wider = ease.out(.cubic, share);
            for (&look.span, from.span, span) |*own, was, goal|
                own.* = number.mix(was, goal, wider);
            if (i == gathering) ship.begin(if (how.nose) .noses else .comes);
        },
        .comes => {
            const out = smooth(part(i, coming));
            look.veil = number.mix(from.veil, -44, out);
            look.bank = number.mix(from.bank, 1, out);
            const sails = ease.out(.cubic, part(i, filling));
            look.x = number.mix(from.x, 0, sails);
            look.fill = number.mix(from.fill, 1, sails);
            if (i == filling) ship.begin(.lies);
        },
        .lies => {
            look.pile = 0;
            ship.drift = 0.06;
        },
        .noses => {
            const share = ease.out(.cubic, part(i, nosing));
            look.x = number.mix(from.x, 0, share);
            look.veil = number.mix(from.veil, n - 40, share);
            look.fill = number.mix(from.fill, 1, share);
            if (i == nosing) ship.begin(.fires);
        },
        .fires => {
            if (i == 1) ship.fire(null, 1.3);
            if (i < firing) return;
            look.span = .{ n - 50, n + 26 };
            ship.begin(.dips);
            ship.follow();
        },
        .dips => {
            const share = smooth(part(i, dipping));
            look.veil = number.mix(from.veil, n + 34, share);
            look.x = number.mix(from.x, 6, share);
            if (i == dipping) ship.begin(.{ .scatters = .{ .frames = 13 } });
        },
        .leaves => {
            look.veil = number.mix(from.veil, n + 34, smooth(part(i, leaving)));
            const slides = smooth(part(i, sliding));
            look.x = number.mix(from.x, from.x + 20, slides);
            look.fill = number.mix(from.fill, 0.4, slides);
            if (i == sliding) ship.begin(.{ .scatters = .{ .frames = 12 } });
        },
        .scatters => |how| {
            look.tear = number.mix(from.tear, 1, part(i, how.frames));
            if (i > how.frames) ship.vanish();
        },
    }
}

// as init() has her, in place: her clock runs on
fn vanish(ship: *Ship) void {
    ship.way = .gone;
    ship.since = 0;
    ship.from = .{};
    ship.look = .{};
    ship.hold = 0;
    ship.drift = 0;
    ship.heel = 0;
    ship.heeling = 0;
    ship.luff = 0;
    for (&ship.guns) |*gun| gun.* = .{};
    for (&ship.due) |*due| due.* = null;
    ship.puff_count = 0;
    ship.lights.count = 0;
}

fn part(i: u32, of: u32) f64 {
    return @min(1, cyborg_ink.float(i) / cyborg_ink.float(of));
}

fn smooth(share: f64) f64 {
    return share * share * (3 - 2 * share);
}

/// in the light of the hour all but what is lit: behind everything on the field. `sky` keeps what
/// of her cloud was worked out, any ship's
pub fn draw(ship: *const Ship, on: anytype, sky: *Sky) void {
    const look = &ship.look;
    if (look.bank < 0.03 and look.pile < 0.03) return;
    if (!ship.is_as(&sky.pose)) {
        ship.take(&sky.pose);
        ship.draw_apart(sky);
    }
    const about = number.half_even(ship.at[0]);
    const pen = pens.mirrored(on, about, ship.left).in_light(&.{.sand});
    sky.drawn.lay(pen, .{
        .at = .{ about + number.half_even(look.x), number.half_even(ship.line()) },
    });
}

fn is_as(ship: *const Ship, pose: *const Sky.Pose) bool {
    if (pose.level != ship.level or pose.t != ship.t or pose.hold != ship.hold) return false;
    if (pose.heel != ship.heel or pose.luff != ship.luff) return false;
    if (!std.meta.eql(pose.look, ship.look) or !std.meta.eql(pose.guns, ship.guns)) return false;
    if (pose.puff_count != ship.puff_count or pose.lights.count != ship.lights.count) return false;
    for (pose.puffs[0..ship.puff_count], 0..) |*was, i| {
        if (!std.meta.eql(was.*, ship.puffs[(ship.puff_first + i) % most_puffs])) return false;
    }
    const lights = ship.lights.own[0..ship.lights.count];
    for (pose.lights.own[0..lights.len], lights) |*was, *light| {
        if (!std.meta.eql(was.*, light.*)) return false;
    }
    return true;
}

fn take(ship: *const Ship, pose: *Sky.Pose) void {
    pose.level = ship.level;
    pose.t = ship.t;
    pose.look = ship.look;
    pose.hold = ship.hold;
    pose.heel = ship.heel;
    pose.luff = ship.luff;
    pose.guns = ship.guns;
    pose.puff_count = ship.puff_count;
    for (pose.puffs[0..ship.puff_count], 0..) |*own, i|
        own.* = ship.puffs[(ship.puff_first + i) % most_puffs];
    pose.lights.count = ship.lights.count;
    const lights = ship.lights.own[0..ship.lights.count];
    // where, then the rest: whole they would become a call
    for (pose.lights.own[0..lights.len], lights) |*own, *light| own.at = light.at;
    for (pose.lights.own[0..lights.len], lights) |*own, *light| {
        own.radius = light.radius;
        own.age = light.age;
    }
}

fn draw_apart(ship: *const Ship, sky: *Sky) void {
    const look = &ship.look;
    const view: Sky.View = .{
        .level = ship.level,
        .long = ship.long(),
        .t = cyborg_ink.float(ship.t),
        .hold = ship.hold,
        .look = look,
    };
    // from the front to the back: what is covered is never worked out
    sky.drawn.begin(.{ -100, -100 });
    if (look.pile > 0.03) sky.pile(view);
    ship.draw_smoke(sky);
    var bank: [ship_cloud.most_low]Sky.Roll = undefined;
    const rolls = view.lay_bank(&bank);
    sky.before_her(rolls);
    if (look.veil < view.long + 34) ship.draw_her(&sky.drawn);
    sky.behind_her(rolls, view.long);
    ship.lights.draw(&sky.drawn, ship.level, look.pile > 0.3);
}

fn draw_smoke(ship: *const Ship, sky: *Sky) void {
    var i = ship.puff_count;
    while (i > 0) {
        i -= 1;
        const own = &ship.puffs[(ship.puff_first + i) % most_puffs];
        const age = cyborg_ink.float(ship.t - own.born);
        sky.smoke.draw(&sky.drawn, .{
            .at = own.at,
            .radius = own.radius * @min(1, (age + 2) * 0.2) * (1 + age * 0.01),
            .seed = own.seed,
            .dark = 0.3,
            .torn = @max(0, (age - 7) * 0.75),
        });
    }
}

// hull, masts and cloth, bow first out of the torn edge of the cloud
fn draw_her(ship: *const Ship, over: *Sky.Canvas) void {
    const look = &ship.look;
    const t = cyborg_ink.float(ship.t);
    var own: canvas.Of(192, 96) = undefined;
    own.begin(.{ -30, -84 });
    rig.draw(&own, ship.level, .{ .t = t, .fill = look.fill, .luff = ship.luff });
    ship_hull.draw(&own, ship.level);
    deck.lanterns(&own, ship.level, ship.t, ship.luff);
    deck.ropes(&own, ship.level, t);
    rig.flag(&own, ship.level, .{
        .at = .{ 1, -37 },
        .long = 13 + 2 * @as(i32, ship.level),
        .high = 7,
        .seed = 4,
        .way = -1,
    }, t);
    var y: i32 = -39;
    while (y < -22) : (y += 1) own.put(2, y, .rust);
    for (ship.guns[0..ship_hull.ports[ship.level - 1]], 0..) |gun, i|
        deck.port(&own, ship.level, i, gun);
    const tilt = trig.sin(t * 0.045) * 0.011 + ship.heel * 0.004;
    torn_edge.lay_under(&own, over, .{
        .t = t,
        .veil = look.veil,
        .tilt = tilt,
        .about = ship.long() * 0.4,
    });
}

/// what of the field she darkens, 21 px over it; the strip has it, torn, drifting with the cloud
pub fn draw_shadow(ship: *const Ship, on: anytype) void {
    const look = &ship.look;
    const n = ship.long();
    const about = look.clouded(n);
    const from = @max(-24, about[0], if (look.veil < 0) @as(f64, -24) else -6);
    const to = @min(about[1], n + 8);
    const thick = @max(look.bank, look.pile * 0.8) * look.birth * (1 - look.tear);
    if (to <= from or thick <= 0.15) return;
    const middle = (from + to) * 0.5;
    const half = (to - from) * 0.5 * @min(1, 0.5 + thick * 0.5);
    const per_half = 1 / half;
    const per_high = 1 / (5 * thick + 0.1);
    const origin = number.half_even(ship.at[0]);
    const pen = pens.mirrored(on, origin, ship.left).in_light(&.{});
    const left = origin + number.half_even(look.x);
    const top = number.half_even(ship.at[1]) + 21;
    const drifts = cyborg_ink.float(ship.t) * 0.06;
    const first = number.half_even(middle - half) - 4;
    var b: f64 = -6;
    while (b <= 6) : (b += 1) {
        const down = b * per_high;
        const square_down = down * down;
        // its rim is torn .55 to both sides at most
        if (square_down >= 0.9 + 0.55) continue;
        const noise: eight.Row = .init(b * 1.1, 8);
        var x = first;
        while (x <= middle + half + 5) : (x += eight.lanes) {
            const a = each(x) + std.simd.iota(f64, eight.lanes);
            const across = (a - each(middle)) * each(per_half);
            const square = across * across;
            const spots = a * each(0.5) + each(drifts);
            const ragged = noise.close_at(spots) - each(0.5);
            const torn = ragged * each(1.1);
            const far = square * square + each(square_down) + torn;
            const inside = far < each(0.9);
            const last = a <= each(middle + half + 5);
            var bits = @as(u8, @bitCast(inside)) & @as(u8, @bitCast(last));
            while (bits != 0) : (bits &= bits - 1)
                pen.put(left + x + cyborg_ink.float(@ctz(bits)), top + b, .green);
        }
    }
}

fn each(value: f64) @Vector(eight.lanes, f64) {
    return @splat(value);
}

test "ship: she comes, fires, leaves, noses out with the px of the picked strips' own drawing" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    var sky: Sky = undefined;
    sky.init();
    for (1..4) |l| {
        const level: u2 = @intCast(l);
        var ship: Ship = .init(level, .{ 100, 120 }, l == 2);
        ship.come();
        for (0..110) |i| {
            if (i == 32) try t.expect(ship.whole());
            if (i == 32) try t.expectEqual(l - 1, ship.run_out(3, 1));
            if (i > 44 and i < 48) ship.fire(l + i - 46, 1);
            if (i == 60) ship.leave();
            ship.step();
            if (i % 6 != 0) continue;
            ship.draw_shadow(pen);
            ship.draw(pen, &sky);
        }
        try t.expect(ship.gone());
        ship.nose();
        for (0..60) |i| {
            ship.step();
            if (i % 5 == 0) ship.draw(pen, &sky);
        }
        try t.expect(ship.gone());
    }
    try t.expectEqual(@as(u64, 4161373543595997607), sum);
}

test "ship: called again as the cloud closes she comes out of it, left is right mirrored" {
    const t = std.testing;
    var ship: Ship = .init(3, .{ 100, 120 }, false);
    ship.come();
    for (0..40) |_| ship.step();
    const right = ship.mouth(0);
    ship.left = true;
    try t.expectApproxEqAbs(200 - right[0], ship.mouth(0)[0], 1e-9);
    ship.leave();
    for (0..18) |_| ship.step();
    ship.come();
    for (0..40) |_| ship.step();
    try t.expect(ship.whole());
    try t.expect(!ship.gone());
}

test "ship: kept from tick to tick she is what she is drawn anew, whatever befell her between" {
    const t = std.testing;
    var kept: Sky = undefined;
    kept.init();
    var ship: Ship = .init(3, .{ 100, 120 }, false);
    ship.come();
    for (0..40) |_| ship.step();
    for (0..13) |i| {
        switch (i) {
            1, 9 => ship.fire(2, 1),
            2, 7 => ship.step(),
            3 => ship.heel += 1.5,
            4 => ship.luff += 0.4,
            5 => ship.guns[1].open = 1,
            6 => ship.look.veil = 60,
            8 => ship.hold += 12,
            10 => ship.puffs[ship.puff_first].radius += 3,
            11 => ship.level = 2,
            12 => ship.lights.count = 0,
            else => {},
        }
        var sums: [2]u64 = @splat(0);
        var fresh: Sky = undefined;
        fresh.init();
        for (&sums, [2]*Sky{ &kept, &fresh }) |*sum, sky|
            ship.draw(PxSum{ .sum = sum }, sky);
        errdefer std.debug.print("P change {d}\n", .{i});
        try t.expectEqual(sums[1], sums[0]);
    }
}
