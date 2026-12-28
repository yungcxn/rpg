//! the buster's heavy as drawn: the hung sphere, the jaw, his fist, its way, its hammers, its end

const ease = @import("engine:ease.zig");
const fixed = @import("engine:fixed.zig");
const Air = @import("Air.zig");
const buster_gun = @import("gun.zig");
const loaded = @import("loaded.zig");
const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const burst_rings = @import("../../../../art/form/cyborg/buster/burst_rings.zig");
const great_blow = @import("../../../../art/form/cyborg/buster/great_blow.zig");
const hoops = @import("../../../../art/form/cyborg/buster/hoops.zig");
const hung = @import("../../../../art/form/cyborg/buster/hung.zig");
const ion = @import("../../../../art/form/cyborg/buster/ion.zig");
const flotsam = @import("../../../../art/form/cyborg/buster/flotsam.zig");
const rammed = @import("../../../../art/form/cyborg/buster/rammed.zig");
const fight_form_cyborg_buster = @import("../../../../fight/form/cyborg/buster.zig");
const Sphere = @import("../../../../system/weapon/Buster/Sphere.zig");
const flown = @import("../../../../system/weapon/Buster/flown.zig");

const Beat = fight_form_cyborg_buster.Beat;
const float = cyborg_ink.float;
const frame_ticks = Air.frame_ticks;
const sphere_most = 520;
/// an old one while the next hangs before him
const beside_most = 420;
const back_most = 180;
const small_most = 140;
const fist_most = 260;
/// from a foe's feet up to its middle
const middle = 9;
/// px it is seen farther in a foe it comes down on
const deep_down: f64 = 5;
/// foes beside it the lightning of three rings runs to
const lightning_most = 3;

pub fn add(air: Air) void {
    const buster = air.buster;
    if (buster.mine) |i| draw(air, &buster.spheres[i], true);
    for (&buster.spheres, 0..) |*sphere, i| {
        if (sphere.phase != .none and buster.mine != @as(u8, @intCast(i))) draw(air, sphere, false);
    }
    if (air.shown) fist(air);
    slipped(air);
}

fn spot(sphere: *const Sphere, ground: [2]f32) [2]f64 {
    const at = flown.seen(ground, sphere.dir, sphere.way);
    // from above it goes into the shell of its foe, not on its edge
    const in = switch (sphere.phase) {
        .sticks => @min(deep_down, float(sphere.age)),
        .bursts, .pops => deep_down,
        .none, .hangs, .held, .flies, .creeps, .spent => 0,
    };
    const deeper: f64 = if (sphere.dir == .down and sphere.on != null) in else 0;
    return .{ at[0], at[1] - @round(sphere.raised()) + deeper };
}

fn draw(air: Air, sphere: *const Sphere, mine: bool) void {
    const at = spot(sphere, sphere.at);
    const to = air.both(at, sphere.dir);
    const age: usize = sphere.age / frame_ticks;
    const t: usize = sphere.clock / frame_ticks;
    const key = Air.over_foes(sphere.at[1]);
    const most: usize = if (mine or air.buster.mine == null) sphere_most else beside_most;
    switch (sphere.phase) {
        .none => return,
        .hangs => return hangs(air, sphere, mine),
        .held => {
            const dent = great_blow.dents(kind_of(sphere));
            rammed.struck(to, at, sphere.rings, t, dent);
            return air.pay(key, most);
        },
        .flies, .creeps => {
            const how: rammed.Flown = .{
                .at = at,
                .far = sphere.way,
                .speed = frame_ticks * if (sphere.phase == .flies)
                    @as(f64, flown.struck_speed)
                else
                    flown.creep(sphere.aloft + 1) - flown.creep(sphere.aloft),
                .age = age,
                .rings = sphere.rings,
                .r = hung.full(sphere.rings, sphere.level),
                .t = t,
            };
            if (sphere.phase == .flies) rammed.flies(to, how) else rammed.creeps(to, how);
            return air.pay(key, most);
        },
        .sticks => sticks(air, sphere, most),
        .bursts => bursts(air, sphere, most),
        .pops, .spent => {
            burst_rings.bare(to, at, age, sphere.phase == .pops);
            return air.pay(key, small_most);
        },
    }
    broken(air, sphere);
}

fn hangs(air: Air, sphere: *const Sphere, mine: bool) void {
    const rest = spot(sphere, sphere.at);
    const age: usize = sphere.clock / frame_ticks;
    // out of the muzzle fast, slowing, then no press moves it
    const out = ease.out(.cubic, @min(1, float(age + 1) / 10));
    const from = buster_gun.before_mouth(air.body, air.dir, 0) orelse air.hand(.fist);
    const mixed = if (out < 1) cyborg_ink.mix(from, rest, out) else rest;
    const at = [2]f64{ @round(mixed[0]), @round(mixed[1]) };
    var to = air.both(at, sphere.dir);
    // the grass it lights and presses flat lies where it hangs, however high it climbs
    to.floor = rest[1] + @round(sphere.raised()) + 11;
    const how: hung.Look = .{
        .at = at,
        .t = age,
        .level = sphere.level,
        .rings = sphere.rings,
        .age = age,
        .fresh = sphere.since_ring / frame_ticks,
        .jaw = if (mine) jaw_now(air) else null,
    };
    hung.hanging(to, how, .back);
    air.pay(@min(Air.on_grass(sphere.at[1]), air.feet_key - Air.over), back_most);
    hung.hanging(to, how, .front);
    if (age < 3) {
        const size = 7 - float(age) * 2;
        cyborg_ink.star(to.pen, at[0], at[1], size, size - 2, &.{ .snow, .sky });
    }
    // as he turns his back it hangs beyond him, his fist over it
    air.pay(Air.over_foes(sphere.at[1]), sphere_most);
}

/// how far the jaw has closed that he waits for: it stands home, lit, as long as a press counts
fn jaw_now(air: Air) ?hung.Look.Closing {
    const player = &air.game.player;
    if (player.mode != .attack) return null;
    const k = Beat.jaw_of(player.move) orelse return null;
    const gone = cyborg_ink.since(player.mode_ticks, Beat.opens(k)) orelse return null;
    const whole = float(Beat.touches(k) - Beat.opens(k));
    return .{
        .nth = k,
        .ripe = @min(1, float(gone) / whole),
        .birth = @min(1, float(gone + frame_ticks) / 6),
        .locked = if (Beat.bitten(player.move, player.mode_ticks)) |ticks|
            ticks / frame_ticks
        else
            null,
    };
}

fn kind_of(sphere: *const Sphere) great_blow.Kind {
    return ([3]great_blow.Kind{ .straight, .back_fist, .hook })[@max(1, sphere.level) - 1];
}

// his fist

fn fist(air: Air) void {
    const player = &air.game.player;
    if (player.in_hand() != .buster or player.mode != .attack) return;
    const buster = air.buster;
    const move = player.move;
    // he shoots or loads on while the sphere is far off: that hand is dark
    if (Beat.jaw_of(move) == null and move != fight_form_cyborg_buster.blow and
        move != fight_form_cyborg_buster.calls and move != fight_form_cyborg_buster.shuts and
        move != fight_form_cyborg_buster.bursts) return;
    const ticks = player.mode_ticks;
    const t = air.game.tick / frame_ticks;
    const sphere: ?*const Sphere = if (buster.mine) |i| &buster.spheres[i] else null;
    // a press kept for the bite is seen in his fist at once
    const light = if (buster.early) 1 else power(sphere, move, ticks);
    const hand = air.hand(.fist);
    if (light > 0) {
        ion.ion_back(air.pen(), hand, t, light);
        air.pay(air.feet_key - Air.over, small_most);
        if (ion.tint(hand, light)) |tint| {
            var body: loaded.Figure = undefined;
            body.read(player, air.body);
            body.tinted(air.pen(), air.body, tint);
        }
    }
    const own = sphere orelse return air.pay(air.by_him(), fist_most);
    const at = spot(own, own.at);
    if (own.phase == .hangs and winds(own, move, ticks) != null and t % 4 < 3) {
        const near = [2]f64{ at[0] - 5 * air.dir.ahead()[0], at[1] - 5 * air.dir.ahead()[1] };
        flotsam.bolt(air.pen(), hand, near, t / 2, 3, &.{ .peach, .purple });
    }
    const struck = if (move == fight_form_cyborg_buster.blow)
        cyborg_ink.since(ticks, Beat.struck)
    else
        null;
    if (struck) |since| great(air, own, hand, since / frame_ticks);
    if (light > 0 and (struck == null or struck.? >= frame_ticks * great_blow.fist_lit)) {
        const shoulder = [2]f64{ air.feet[0], air.feet[1] - 12 };
        ion.ion_front(air.pen(), shoulder, hand, t, light);
    }
    air.pay(Air.over_foes(@max(air.feet[1], own.hung[1])) + Air.over, fist_most);
}

// the great blow by level: the band of light behind the fist, where it lands, the fist itself
fn great(air: Air, sphere: *const Sphere, hand: [2]f64, age: usize) void {
    const kind = kind_of(sphere);
    const accent = hung.accent_of(sphere.rings);
    const to = air.both(hand, air.dir);
    const ahead = air.dir.ahead();
    const reach = (hand[0] - air.feet[0]) * ahead[0] + (hand[1] - air.feet[1]) * ahead[1];
    const floor = hand[1] + 8;
    great_blow.smear(to.way, kind, hand[0] - reach, hand, age, accent, floor);
    const hung_at = flown.seen(sphere.hung, sphere.dir, 0);
    const high: f64 = if (kind == .hook) 6 else 0;
    const at = [2]f64{ hung_at[0], hung_at[1] - high };
    const on = air.both(at, air.dir);
    great_blow.lands(on.way, kind, at, age, accent, on.under);
    if (age < great_blow.fist_lit) great_blow.fist(to.way, kind, hand, age);
}

// frames since he winds up for the last blow, null: he does not
fn winds(sphere: *const Sphere, move: anytype, ticks: u32) ?usize {
    if (move == fight_form_cyborg_buster.blow) return 9;
    const k = Beat.jaw_of(move) orelse return null;
    if (k + 1 != sphere.level) return null;
    const from: u32 = if (k == 0) 24 else 14;
    return (cyborg_ink.since(ticks, from) orelse return null) / frame_ticks;
}

/// the light in his fist: drawn up for the blow, lit again with every ring it calls down
fn power(mine: ?*const Sphere, move: anytype, ticks: u32) f64 {
    const sphere = mine orelse {
        if (move != fight_form_cyborg_buster.bursts) return 0;
        return @max(0, 1 - float(ticks -| Beat.ahead_of_burst) / 20);
    };
    if (sphere.phase == .hangs) {
        if (winds(sphere, move, ticks)) |frames| return @min(1, float(frames + 1) / 4);
        const k = Beat.jaw_of(move) orelse return 0;
        if (k > 0 and ticks < 14) return 1 - float(ticks) / 16;
        if (Beat.bitten(move, ticks) != null) return 0.8;
        return if (ticks + 10 >= Beat.touches(k)) 0.5 else 0;
    }
    const since: u32 = switch (sphere.phase) {
        .held => sphere.age,
        .flies => return @max(0.35, 1 - float(sphere.age + Beat.stays) / 24),
        .sticks => since_slam(sphere),
        .none, .hangs, .creeps, .bursts, .pops, .spent => return 0,
    };
    return @max(0.4, 1 - float(since) / 16);
}

fn since_slam(sphere: *const Sphere) u32 {
    if (sphere.slammed == 0) return sphere.age;
    return sphere.clock - sphere.slams[sphere.slammed - 1].clock;
}

// in the foe

fn sticks(air: Air, sphere: *const Sphere, most: usize) void {
    const at = spot(sphere, sphere.at);
    const to = air.both(at, sphere.dir);
    const how: rammed.In = .{
        .at = at,
        .rings = sphere.rings,
        .step = sphere.slammed,
        .age = since_slam(sphere) / frame_ticks,
        .left = (sphere.next_at() -| sphere.age + 1) / frame_ticks,
        .t = sphere.clock / frame_ticks,
    };
    rut(air, sphere, 0);
    rammed.hammered_behind(to, how);
    air.pay(foe_line(air, sphere) - 2 * Air.over, back_most);
    rammed.hammered(to, how);
    air.pay(foe_line(air, sphere), most);
}

// over the foe it is in
fn foe_line(air: Air, sphere: *const Sphere) f32 {
    const own: f64 = sphere.at[1];
    const on = sphere.on orelse return Air.over_foes(own);
    return switch (on) {
        .dummy, .object => Air.over_foes(own + 14),
        .mob => |i| Air.over_foes(@max(own, fixed.px_float(air.game.mobs.feet(i))[1])),
    };
}

// the rut from where it met the foe to where it is now, closing `after` the burst
fn rut(air: Air, sphere: *const Sphere, after: usize) void {
    const ahead = sphere.dir.ahead();
    // up or down the screen it lies under the sphere, which hangs on its foe's middle
    const line = if (Air.is_side(sphere.dir)) sphere.met[0] else sphere.at[0];
    const met = [2]f64{ line, sphere.met[1] };
    const far = (sphere.at[0] - met[0]) * ahead[0] + (sphere.at[1] - met[1]) * ahead[1];
    const to = Air.pens(air.pen(), met, sphere.dir);
    rammed.furrow(to.way, met[0] + 7, met[0] + 8 + far, met[1], float(after) / 34);
    if (sphere.big) for (sphere.slams[0..sphere.slammed], 0..) |slam, k| {
        const age = (sphere.clock - slam.clock) / frame_ticks;
        const heel = [2]f64{ slam.at[0] + 18 * ahead[0], slam.at[1] + 18 * ahead[1] };
        rammed.heel(Air.pens(air.pen(), heel, sphere.dir), heel, age, k);
    };
    air.pay(Air.on_grass(sphere.at[1]), small_most);
}

fn broken(air: Air, sphere: *const Sphere) void {
    for (sphere.slams[0..sphere.slammed]) |slam| {
        const age = (sphere.clock - slam.clock) / frame_ticks;
        const at = spot(sphere, slam.at);
        const to = air.both(at, sphere.dir);
        hoops.snapped(to.pen, at, cyborg_ink.since(age, rammed.whole) orelse continue, to.floor);
    }
    air.pay(foe_line(air, sphere) + Air.over, small_most);
}

fn bursts(air: Air, sphere: *const Sphere, most: usize) void {
    const at = spot(sphere, sphere.at);
    const age: usize = sphere.age / frame_ticks;
    rut(air, sphere, age);
    const light = hung.accent_of(sphere.rings)[2];
    const ahead = sphere.dir.ahead();
    const middle_of = if (Air.is_side(sphere.dir)) at[0] else sphere.at[0];
    const under = [2]f64{ middle_of + 5 * ahead[0], sphere.at[1] + 5 * ahead[1] };
    const along = Air.pens(air.pen(), under, sphere.dir).way;
    burst_rings.dish(along, under[0], under[1], age, light);
    air.pay(Air.on_grass(sphere.at[1]), small_most);
    var foes: [lightning_most][2]f64 = undefined;
    var n: usize = 0;
    const mobs = &air.game.mobs;
    for (0..mobs.n) |i| {
        if (!sphere.struck.isSet(i) or n == lightning_most) continue;
        if (sphere.on) |on| if (on == .mob and on.mob == i) continue;
        if (!mobs.alive(i)) continue;
        const feet = fixed.px_float(mobs.feet(i));
        foes[n] = Air.own(at, sphere.dir, .{ feet[0], feet[1] - middle });
        n += 1;
    }
    burst_rings.burst(air.both(at, sphere.dir), at, age, sphere.rings, foes[0..n]);
    air.pay(foe_line(air, sphere) + 2 * Air.over, most);
}

// the jaw that broke: its claws let go where they stood
fn slipped(air: Air) void {
    const slip = &air.buster.slip;
    if (!slip.live) return;
    const age = (air.game.tick - slip.tick) / frame_ticks;
    const at = flown.seen(slip.at, slip.dir, 0);
    const to = air.both(at, slip.dir);
    hoops.slipped(to.pen, at, hung.broken_at(slip.jaw, slip.near), age, to.floor);
    air.pay(Air.over_foes(slip.at[1]) + Air.over, small_most);
}
