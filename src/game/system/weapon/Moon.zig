//! the Moon Sword in play: the mist that draws foes in and takes them out, the wave that breaks

const std = @import("std");
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const quick = @import("engine:quick.zig");
const trig = @import("engine:trig.zig");
const Scene = @import("../Scene.zig");
const Beat = @import("Beat.zig");
const Bite = @import("Bite.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");
const foe = @import("foe.zig");
const fresh = @import("fresh.zig");
const Mobs = @import("../../entity/Mobs.zig");
const particle_kind = @import("../../fx/particle/kind.zig");
const Status = @import("../../entity/Status.zig");
const Dummy = @import("../../entity/Dummy.zig");
const Player = @import("../../Player.zig");
const class = @import("../../fight/class.zig");
const combat = @import("../../fight/combat.zig");
const wield = @import("../../player/wield.zig");
const player_look = @import("../../player/look.zig");
const fight_hit = @import("../fight/hit.zig");
const system_fx_particle = @import("../fx/particle.zig");
const game_overworld = @import("../../overworld.zig");
const fight_weapon_moon = @import("../../fight/weapon/moon.zig");
const BladeBeat = @import("../../art/weapon/BladeBeat.zig");
const moonstone = @import("../../art/weapon/moonstone.zig");
const moon_beats = @import("../../art/weapon/moon/beats.zig");
const moon_smear = @import("../../art/weapon/moon/smear.zig");
const comb = @import("../../art/weapon/moon/comb.zig");
const Tide = @import("../../art/weapon/moon/Tide.zig");
const moon_din = @import("Moon/din.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");

const Moon = @This();

const Pool = @import("engine:data/pool.zig").Of;
const flows_most = 6;
const swept_most = 3;
const film_ticks = BladeBeat.film_ticks;

flows: Pool(Flow, flows_most) = .{},
swept: Pool(Swept, swept_most) = .{},
beat: Beat = .{},

/// a tide under way or what is left of it
pub const Flow = struct {
    kind: Tide.Kind = .ebb,
    /// washes that ran before it in the same hold
    nth: u8 = 0,
    level: u2 = 0,
    dir: SheetStrip.Dir = .right,
    /// px on the world between his feet as it began
    at: [2]f32 = .{ 0, 0 },
    /// ticks before it begins, ticks since
    waits: u8 = 0,
    age: u16 = std.math.maxInt(u16),
    /// what its crest does to whom it falls on, whom it passes gets half
    harm: u16 = 0,
    poise: u8 = 0,
    /// it met them, it takes them along; the stone or its foot struck them, its crest falls due
    met: Mobs.Set = .empty,
    owed: Mobs.Set = .empty,
    dummy: bool = false,
    /// a newer tide takes over whom it carried
    spent: bool = false,

    pub fn live(flow: Flow) bool {
        return flow.waits > 0 or flow.age < lasts;
    }

    pub fn tide(flow: *const Flow) Tide {
        return .of(flow.kind, flow.level, flow.dir, flow.nth);
    }

    fn heard(flow: *const Flow) moon_din.Heard {
        return .{ .kind = flow.kind, .nth = flow.nth, .age = flow.age };
    }

    pub fn begun(flow: *const Flow) bool {
        return flow.waits == 0;
    }
};
/// the longest a tide or its strokes in the grass are seen
const lasts = 72 * film_ticks;

/// the stone's smear: it goes with his hand as it grows, then it stays where it was drawn
pub const Swept = struct {
    id: moon_beats.Id = .ebb,
    level: u2 = 0,
    dir: SheetStrip.Dir = .right,
    age: u16 = std.math.maxInt(u16),
    /// px on the world: between his feet, his hand from there as he faces right
    at: [2]f32 = .{ 0, 0 },
    hand: [2]i8 = .{ 0, 0 },
    seed: u8 = 0,

    pub fn live(swept: Swept) bool {
        return swept.age < 11 * film_ticks;
    }

    pub fn stroke(swept: *const Swept) ?moon_smear.Stroke {
        return moon_beats.stroke(swept.id, swept.level, .of(swept.dir));
    }
};

/// where a wave stands up the stone gives half, the wave the rest; what stands there gets it whole
pub fn bite(_: *const Moon, context: Context, base: u16, mob: ?usize, _: @Vector(2, i32)) Bite {
    const halved = mob != null and fight_weapon_moon.breaks(context.scene.player.move);
    const sound = moon_din.struck_id(context.scene, context.scene.player.gain);
    return .{ .damage = if (halved) (base + 1) / 2 else base, .sound = sound };
}

/// whom the stone strikes the wave takes over
pub fn cut(self: *Moon, context: Context, blow: Blow) void {
    if (!fight_weapon_moon.breaks(context.scene.player.move)) return;
    for (&self.flows.items) |*flow| {
        if (flow.begun() and flow.age < film_ticks * 2 and flow.harm > 0) flow.owed.set(blow.mob);
    }
}

pub fn step(self: *Moon, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    for (&self.swept.items) |*swept| swept.age +|= 1;
    for (&self.flows.items) |*flow| if (flow.live()) self.runs(scene, flow);
    const his = context.held == .moon;
    const news = self.beat.step(scene.player, his);
    if (!his) return;
    sheds(scene);
    self.goes_with_his_hand(scene);
    const ticks = news.runs orelse return;
    for (ticks.from..ticks.until) |tick| self.follow(scene, ticks.move, @intCast(tick));
}

fn follow(self: *Moon, scene: Scene, move: combat.Move, tick: u32) void {
    const player = scene.player;
    if (move == .charge or move == .channel) return self.held(scene, move, tick);
    const id = fight_weapon_moon.stroke(move) orelse return;
    const spec = player.spec();
    if (spec.active == 0) return;
    if (tick == spec.windup) self.swings(scene, id);
    const starts = spec.windup + moon_beats.starts(id);
    moon_din.swings(scene, id, tick, starts);
    if (tick != starts) return;
    if (id == .cleave or id == .charged or id == .tops) slams(scene, move);
    const kind = moon_beats.tide(id) orelse return;
    const harm = combat.leveled(spec.damage, scene.skilltree.blade_gain(.moon));
    const breaks = fight_weapon_moon.breaks(move);
    const flow = self.launch(scene, kind, 0);
    if (!breaks) return;
    flow.harm = harm;
    flow.poise = spec.poise;
    flow.owed = scene.swing.mobs;
    flow.dummy = scene.swing.landed;
}

// each wash draws them nearer; full, nothing more comes: it holds its breath
fn held(self: *Moon, scene: Scene, move: combat.Move, tick: u32) void {
    const about = class.by_weapon.getPtrConst(.moon).charge;
    const since = tick -| class.spec(.moon, scene.player.charge_from).windup;
    if (tick == about.full) scene.juice.shake = @max(scene.juice.shake, 2);
    if (tick >= about.full or since % wash_every != wash_every / 2) return;
    const kind: Tide.Kind = if (move == .charge) .long_ebb else .draws;
    _ = self.launch(scene, kind, @intCast(since / wash_every));
}
const wash_every = 18;

fn launch(self: *Moon, scene: Scene, kind: Tide.Kind, nth: u8) *Flow {
    const player = scene.player;
    for (&self.flows.items) |*flow| if (flow.begun()) {
        flow.spent = true;
    };
    const flow = self.flows.take();
    flow.* = .{
        .kind = kind,
        .nth = nth,
        .level = player.gain,
        .dir = player.dir,
        .at = fixed.px_float(player.feet_middle()),
        .age = 0,
    };
    begins(scene, flow);
    return flow;
}

fn begins(scene: Scene, flow: *const Flow) void {
    const tide = flow.tide();
    moon_din.opens(scene, flow.heard(), &tide, fixed.px_float(place(flow, tide.from, 0)));
}

fn swings(self: *Moon, scene: Scene, id: moon_beats.Id) void {
    const player = scene.player;
    if (moon_beats.stroke(id, player.gain, .of(player.dir)) == null) return;
    const swept = self.swept.take();
    swept.* = .{
        .id = id,
        .level = player.gain,
        .dir = player.dir,
        .age = 0,
        .seed = @truncate(scene.tick),
    };
    self.goes_with_his_hand(scene);
}

fn goes_with_his_hand(self: *Moon, scene: Scene) void {
    const player = scene.player;
    const shown = wield.shown(player) orelse return;
    const coat = player_look.reach(player).hand;
    for (&self.swept.items) |*swept| {
        const stroke = swept.stroke() orelse continue;
        const age: f64 = @floatFromInt(swept.age);
        if (!swept.live() or age >= stroke.grows * film_ticks) continue;
        swept.at = fixed.px_float(player.feet_middle());
        swept.hand = .{
            @intCast(@as(i32, @round(shown.hand[0])) + coat[0]),
            @intCast(@as(i32, @round(shown.hand[1] - wield.lift(player))) + coat[1]),
        };
    }
}

// it hits the ground hard: the turf jumps, the screen with it
fn slams(scene: Scene, move: combat.Move) void {
    const player = scene.player;
    const at = ahead(player, 24);
    const shake = 4 + 2 * @as(u8, player.gain) + @as(u8, if (move == .charged) 3 else 0);
    scene.juice.shake = @max(scene.juice.shake, shake);
    const way = player.dir.angle();
    system_fx_particle.kick_up_ground(scene.parts, scene.wetness, at, way, std.math.pi, 6);
    scene.parts.burst(.clod, at, 1, 4 + 2 * @as(usize, player.gain), 1.4, 1.4);
    moon_din.digs(scene, move == .charged);
}

fn ahead(player: *const Player, px: i32) @Vector(2, i32) {
    const far: @Vector(2, i32) = @splat(px);
    return player.feet_middle() + fixed.from_px(player.dir.way() * far);
}

fn runs(self: *Moon, scene: Scene, flow: *Flow) void {
    if (flow.waits > 0) {
        flow.waits -= 1;
        if (flow.waits > 0) return;
        flow.age = 0;
        begins(scene, flow);
    } else flow.age += 1;
    const tide = flow.tide();
    const ends: u16 = @intFromFloat(tide.frames * film_ticks);
    if (flow.age > ends) return;
    const head = tide.reaches(@as(f64, @floatFromInt(flow.age)) / film_ticks);
    moon_din.runs(scene, flow.heard(), &tide, fixed.px_float(place(flow, head, 0)));
    carries(scene, flow, &tide);
    if (tide.breaks()) |frame| {
        if (flow.age == @as(u16, @intFromFloat(frame * film_ticks))) falls_over(scene, flow, &tide);
    }
    if (flow.age != ends) return;
    if (moon_beats.comes_home(.breaker, flow.level) and
        (flow.kind == .breaker or flow.kind == .held_breaker) and !flow.spent)
    {
        const home = self.flows.take();
        home.* = .{
            .kind = .home,
            .level = flow.level,
            .dir = flow.dir,
            .at = flow.at,
            .waits = home_after,
        };
    }
}
const home_after = 12;

/// px ahead of where the tide began and px aside of it
fn off(flow: *const Flow, at: @Vector(2, i32)) [2]f64 {
    const px = fixed.px_float(at);
    const x = px[0] - flow.at[0];
    const y = px[1] - flow.at[1];
    return switch (flow.dir) {
        .right => .{ x, y },
        .left => .{ -x, y },
        .down => .{ y / share_seen, x },
        .up => .{ -y / share_seen, x },
    };
}
const share_seen = 0.8;

// ticks a body the tide lets go of still reels
const loose_ticks = 10;

fn carries(scene: Scene, flow: *Flow, tide: *const Tide) void {
    const now = @as(f64, @floatFromInt(flow.age)) / film_ticks;
    const head = tide.reaches(now);
    const step_px = head - tide.reaches(now - 1.0 / @as(f64, film_ticks));
    const way: f64 = if (tide.way == .out) 1 else -1;
    // a high one takes who is on its back slope too
    const behind: f64 = if (tide.falls > 0) 20 else 12;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
        const along, const aside = off(flow, scene.mobs.feet(i));
        if (@abs(aside) > tide.half * 0.95 + 2) continue;
        if (!flow.met.isSet(i)) {
            const before = (along - (head - way * tide.bows(aside))) * way;
            if (before > 5 + @abs(step_px) or before < -behind) continue;
            flow.met.set(i);
            meets(scene, flow, tide, i);
            if (!scene.mobs.alive(i)) continue;
        }
        if (flow.spent or !foe.light(scene.mobs, i)) continue;
        takes_along(scene, flow, tide, i, .{ .along = along, .step = step_px });
    }
    if (flow.harm > 0) breaks_things(scene, flow, tide, head);
}

const Ride = struct { along: f64, step: f64 };

// drawn in it stops a blow's length before him, one behind the other; sent out it goes all the way
fn takes_along(scene: Scene, flow: *Flow, tide: *const Tide, i: usize, ride: Ride) void {
    const share = if (tide.side_way()) @as(f64, 1) else share_seen;
    var px = ride.step;
    if (tide.way == .in) {
        const stop = near_most + 14 * @as(f64, @floatFromInt(nearer(scene, flow, i, ride.along)));
        if (ride.along + px < stop) px = @min(0, stop - ride.along);
        // a wash of a hold takes it a stretch, the next one goes on
        if (tide.carries < 99) px = @max(px, -tide.carries / tide.frames / film_ticks * 1.6);
    } else if (tide.falls == 0 and ride.along + px > tide.to + 1) px = 0;
    const speed = fixed.from_float(@floatCast(px * share));
    const push = flow.dir.way() * @as(@Vector(2, i32), @splat(speed));
    if (!scene.mobs.hurl(i, push)) return;
    scene.mobs.timer[i] = @min(scene.mobs.timer[i], loose_ticks);
}
const near_most = 21;

// how many it has taken stand nearer to him
fn nearer(scene: Scene, flow: *const Flow, i: usize, along: f64) usize {
    var count: usize = 0;
    var met = flow.met.iterator(.{});
    while (met.next()) |j| {
        if (j == i or !scene.mobs.alive(j)) continue;
        const other = off(flow, scene.mobs.feet(j))[0];
        const before = other < along or (other == along and j < i);
        count += @intFromBool(other > 0 and before);
    }
    return count;
}

// the foot of the tide on a body: the flood is cold, a wave strikes
fn meets(scene: Scene, flow: *Flow, tide: *const Tide, i: usize) void {
    if (tide.way == .out) slows(scene, flow, i);
    const middle = scene.mobs.middle(i);
    const foot = scene.mobs.foot_y(i);
    scene.parts.burst(.slow_mist, .{ middle[0], foot }, 3, 1 + @as(usize, flow.level), 0.7, 0.3);
    if (flow.harm == 0) return;
    const half = (flow.harm + 1) / 2;
    const struck = moon_din.struck_id(scene, flow.level);
    // a big one stands, the wave goes over it at once
    const stands = !foe.light(scene.mobs, i);
    if (flow.owed.isSet(i)) {
        if (stands) {
            flow.owed.unset(i);
            strikes(scene, flow, i, flow.harm - half, 0, struck);
        }
        return;
    }
    if (stands) return strikes(scene, flow, i, flow.harm, flow.poise, struck);
    flow.owed.set(i);
    strikes(scene, flow, i, half, flow.poise, moon_din.bump_id(flow.level));
}

fn slows(scene: Scene, flow: *const Flow, i: usize) void {
    if (flow.level == 0) return;
    const most = Status.max_of(scene.mobs.kind[i], .slow, flow.level);
    if (!scene.statuses.inflict(i, .slow, most, flow.level)) return;
    scene.play_at(.mist_hiss, scene.mobs.middle(i)[0]);
}

fn strikes(
    scene: Scene,
    flow: *const Flow,
    i: usize,
    harm: u16,
    poise: u8,
    sound: recipe.Id,
) void {
    if (harm == 0) return;
    const from = fixed.from_floats(flow.at);
    _ = fight_hit.hit_mob(scene, i, .flown, harm, poise, from, sound);
    system_fx_particle.blade_hit(scene, scene.mobs.middle(i), scene.mobs.foot_y(i), from);
}

// its crest comes down: whom it carried gets the rest of the blow
fn falls_over(scene: Scene, flow: *Flow, tide: *const Tide) void {
    const level = flow.level;
    const shake = 2 + 2 * @as(u8, level) + @as(u8, if (flow.kind == .charged) 3 else 0);
    scene.juice.shake = @max(scene.juice.shake, shake);
    const head = tide.reaches(@as(f64, @floatFromInt(flow.age)) / film_ticks) + 6;
    var aside = 4 - tide.half;
    const apart = ([3]f64{ 9, 7, 6 })[level];
    while (aside < tide.half - 3) : (aside += apart) {
        const at = place(flow, head + scene.parts.range(0, 6), aside);
        scene.parts.spray(.slow_mist, at, 3, 1, flow.dir.angle(), 0.9, 1.1, 0.5);
        scene.parts.spray(.glint, at, 5, 1 + @as(usize, level) / 2, flow.dir.angle(), 1, 1.7, 1.5);
    }
    const half = (flow.harm + 1) / 2;
    var owed = flow.owed.iterator(.{});
    while (owed.next()) |i| if (scene.mobs.alive(i)) {
        const along = off(flow, scene.mobs.feet(i))[0];
        // it got away from under it
        if (@abs(along - head) > falls_wide) continue;
        strikes(scene, flow, i, flow.harm - half, flow.poise, moon_din.bump_id(level));
    };
    flow.owed = .empty;
}
const falls_wide = 34;

fn place(flow: *const Flow, along: f64, aside: f64) @Vector(2, i32) {
    const x: f64, const y: f64 = switch (flow.dir) {
        .right => .{ along, aside },
        .left => .{ -along, aside },
        .down => .{ aside, along * share_seen },
        .up => .{ aside, -along * share_seen },
    };
    return fixed.from_floats(.{
        flow.at[0] + @as(f32, @floatCast(x)), flow.at[1] + @as(f32, @floatCast(y)),
    });
}

// a wave goes over what stands about: pots break, the straw man takes it
fn breaks_things(scene: Scene, flow: *Flow, tide: *const Tide, head: f64) void {
    const near = place(flow, head - 4, -tide.half + 2);
    const far = place(flow, head + 6, tide.half - 2);
    const corner = @min(near, far);
    const size = @max(near, far) - corner;
    const box = [4]i32{ corner[0], corner[1], size[0], size[1] };
    const dummy = game_overworld.built.dummy;
    if (!flow.dummy and fixed.overlaps(box, Dummy.body(dummy))) {
        flow.dummy = true;
        fight_hit.hit_dummy(scene, if (flow.dir == .left) -1 else 1, flow.harm, .heavy);
    }
    for (game_overworld.built.obj_pos, 0..) |spot, i| {
        if (scene.progress.gone.isSet(i) or game_overworld.built.obj_kind[i] == .rock) continue;
        if (fixed.overlaps(box, fight_hit.object_box(spot))) _ = fight_hit.hit_object(scene, i);
    }
}

// it lives in his hand: dust off the broken end, cold off the edge, stars off the night
fn sheds(scene: Scene) void {
    const player = scene.player;
    if (!wield.is_drawn(player) or player.mode == .roll) return;
    const every = ([3]u32{ 16, 20, 22 })[player.gain];
    const turns = quick.split(scene.tick, every);
    if (turns.rest != 0) return;
    const shown = wield.shown(player);
    if (shown == null and player.mode == .attack) return;
    const rest = wield.at_rest(player);
    const degrees = if (shown) |now| now.degrees else rest.degrees;
    const hand = if (shown) |now| now.hand else rest.hand;
    const angle = std.math.degreesToRadians(degrees);
    const long = moonstone.reach[player.gain] * scene.parts.range(0.45, 1);
    const across = hand[0] + trig.cos(angle) * long;
    const up = -(hand[1] + trig.sin(angle) * long);
    const x: f32 = @floatCast(if (player.dir == .left) -across else across);
    const foot = player.feet_middle() + fixed.from_floats(.{ x, 1 });
    const cold: particle_kind.Id = if (turns.times % 2 == 0) .light_star else .slow_mist;
    const falls_off = ([3]particle_kind.Id{ .grain, .slow_mist, cold })[player.gain];
    scene.parts.emit(falls_off, foot, @floatCast(@max(0, up)), .{ 0, 0, 0 });
}

pub fn reset(self: *Moon, _: Context) void {
    fresh.put(self);
}

test "moon: no tide is gone before its strokes in the grass are" {
    for (std.enums.values(Tide.Kind)) |kind| for (0..3) |level| {
        const tide: Tide = .of(kind, @intCast(level), .right, 0);
        try std.testing.expect((tide.frames + comb.stays) * film_ticks <= lasts);
        try std.testing.expect(tide.lasts() * film_ticks <= lasts);
    };
}
