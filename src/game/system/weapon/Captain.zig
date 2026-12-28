//! the pirate's captain of the seas in the run: his pole's fires, what he has called, the ship

// it was in his hands since the last reset: only then anything here can be live
awake: bool = false,
/// how high each power burns on the points, a strip frame a step
fires: PoleFires = .{},
/// the tick gold and pale blue go out by themselves, by `PoleFires.Power`; red burns while she is
/// there
lit_until: [3]u32 = @splat(0),
/// how he held the pole on its last strip frames, the newest last, `pasts` of them
past: [pole_smear.ways_shown]Past = undefined,
pasts: u3 = 0,
/// px along x he went in the last strip frame: flakes and the wet rope's ends hang back by it
goes: f32 = 0,
/// the way he looked last along x: her bow and the balls' slant go by it as he looks down or up
to_left: bool = false,
/// where he looks through the spyglass
spot: ?Spot = null,
arms: Arms = .{},
falls: Falls = .{},
marks: Strikes = .{},
/// small foes an arm has pressed flat
pressed: Pressed = .{},
/// she and her cloud, only while `there`: read it by `ship_there`
ship: Ship = .init(1, .{ 0, 0 }, false),
there: bool = false,
guns: Guns = .{},
/// the salvo ordered last, from the order till its last ball is in: the next waits for its end
salvo: ?Salvo = null,
/// how many salvos she was asked for since the key went down
stage: u2 = 0,
/// the fire in the grass, only while `lit`, till its last px is cold: read it by `patch_there`
patch: Patch = .init(.{ 0, 0 }, 1),
lit: bool = false,
// strip frames since it went out
cold: u8 = 0,
tosses: Tosses = .{},
din: CaptainDin = .{},
doomed: Doomed.List = @splat(.{}),
/// the bow is called for one shot: where it falls, the tick it goes off
tapped: ?Tapped = null,
/// he stands with the pole up and she is his
steering: bool = false,
lean: fight_form_pirate_captain.Lean = .{},

// the move and tick acted on last: tells a tick his slowed body stood still
seen: ?Seen = null,
struck: Gun.Struck = .{},
// where the spyglass looked as it was let go
struck_spot: [2]f32 = .{ 0, 0 },
/// where each foe was a few ticks before the stab calls: the ball leads who walks
watched_at: [entity_mob.max]@Vector(2, i32) = @splat(.{ 0, 0 }),
// his feet along x a strip frame ago
stood: ?f32 = null,

const Captain = @This();

const std = @import("std");
const combat = @import("../../fight/combat.zig");
const fight_form_pirate_captain = @import("../../fight/form/pirate/captain.zig");
const player_form_pirate = @import("../../player/form/pirate.zig");
const Player = @import("../../Player.zig");
const entity_mob = @import("../../entity/mob.zig");
const Mobs = @import("../../entity/Mobs.zig");
const fixed = @import("engine:fixed.zig");
const input_control = @import("../../input/control.zig");
const Scene = @import("../Scene.zig");
const Context = @import("Context.zig");
const Tosses = @import("Tosses.zig");
const Doomed = @import("Doomed.zig");
const Gun = @import("Gun.zig");
const InHands = @import("Gun/InHands.zig");
const Zone = @import("Gun/Zone.zig");
const Arms = @import("Captain/Arms.zig");
const CaptainDin = @import("Captain/Din.zig");
const Falls = @import("Captain/Falls.zig");
const Guns = @import("Captain/Guns.zig");
const PoleInHands = @import("Captain/PoleInHands.zig");
const Strikes = @import("Captain/Strikes.zig");
const Pressed = @import("Captain/Pressed.zig");
const arm_calls = @import("Captain/arm_calls.zig");
const sky_calls = @import("Captain/sky_calls.zig");
const ship_calls = @import("Captain/ship_calls.zig");
const foe_strikes = @import("Captain/foe_strikes.zig");
const coals = @import("../../art/form/pirate/captain/coals.zig");
const fire_pole = @import("../../art/form/pirate/captain/fire_pole.zig");
const PoleFires = @import("../../art/form/pirate/captain/PoleFires.zig");
const Patch = @import("../../art/form/pirate/captain/Patch.zig");
const Ship = @import("../../art/form/pirate/captain/Ship.zig");
const eyeglass = @import("../../art/form/pirate/captain/eyeglass.zig");
const pole_smear = @import("../../art/form/pirate/captain/pole_smear.zig");

const Deed = fight_form_pirate_captain.Deed;
const harm = fight_form_pirate_captain.harm;
const Held = fight_form_pirate_captain.Held;

const Seen = struct { move: combat.Move, ticks: u32 };
/// `ordered` once his pole points: from there on the shot falls whatever comes
const Tapped = struct { at: [2]f32, fires_at: u32, ordered: bool = false };

/// ticks a power stays lit after its last strike, the last of them it flickers (the user
/// 2026-12-25)
const lit_ticks = 300;
const flickers = 60;

/// one strip frame of the pole: the hand in field px, px over the field, and how it was held
pub const Past = struct { at: [2]f32, up: f32, degrees: f32, long: f32, tears: bool };

/// field px as `feet_middle` is; `let_go`: the tick the key came up, it lingers from there
pub const Spot = struct {
    at: [2]f32,
    speed: [2]f32 = .{ 0, 0 },
    since: u32,
    let_go: ?u32 = null,

    /// strip frames it is old, null: gone
    pub fn age(spot: *const Spot, tick: u32) ?u32 {
        if (spot.let_go) |then| if ((tick -| then) / 2 >= eyeglass.lingers) return null;
        return (tick -| spot.since) / 2;
    }
};

/// where the patch lay as it was read, `radius` px across to each side, `half` of it her guns share
pub const Salvo = struct {
    /// 1 to 3, 0: the one shot of the tap
    stage: u2,
    at: [2]f32,
    radius: f32,
    half: f32,
    /// gold was lit: it burns
    hot: bool = false,
    /// her first port that fires, how many do, how many have
    first: u8 = 0,
    count: u8 = 1,
    fired: u8 = 0,
    /// the tick of the first gun, and that by which all it hits are hit
    fires_at: u32,
    lands_at: u32,
    /// each foe is struck once a salvo
    met: Mobs.Set = .empty,
};

/// a respawn or a change of worlds: nothing of it left over
pub fn reset(self: *Captain, context: Context) void {
    if (!self.awake) return;
    self.puts_away(context.scene);
    for (&self.arms.list) |*arm| arm.live = false;
    for (&self.falls.list) |*one| one.live = false;
    for (&self.guns.list) |*shot| shot.live = false;
    for (&self.marks.list) |*mark| mark.live = false;
    for (&self.pressed.list) |*one| one.until = 0;
    self.salvo = null;
    self.tapped = null;
    self.there = false;
    self.lit = false;
    self.fires = .{};
    self.tosses.clear();
    Doomed.clear(&self.doomed);
    self.awake = false;
}

/// her and her cloud, null once both are gone
pub fn ship_there(self: *const Captain) ?*const Ship {
    return if (self.there) &self.ship else null;
}

/// the fire in the grass, null once its last px is cold
pub fn patch_there(self: *const Captain) ?*const Patch {
    return if (self.lit) &self.patch else null;
}

pub fn step(self: *Captain, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const carries = player.form == .pirate and context.held == .captain and player.mode != .morph;
    if (!self.awake and !carries) return;
    self.awake = true;
    _ = self.tosses.step(scene);
    Doomed.step(&self.doomed, scene);
    if (carries) {
        if (player.dir == .left or player.dir == .right) self.to_left = player.dir == .left;
        self.acts(context);
    } else self.puts_away(scene);
    arm_calls.step(self, context);
    sky_calls.step(self, context);
    CaptainDin.bow_shoots(self, scene);
    ship_calls.step(self, context);
    CaptainDin.holes(self, scene);
    self.burns_down(scene.tick);
    if (scene.tick % 2 == 0) self.frames(scene, carries);
    if (self.spot) |spot| if (spot.age(scene.tick) == null) {
        self.spot = null;
    };
    self.awake = carries or self.lives_on(scene.tick);
}

pub fn after_mobs(self: *Captain, context: Context) void {
    if (self.awake) arm_calls.holds_still(self, context.scene);
}

// another hat, another form: arms let go and sink, she goes; what is in the air lands
fn puts_away(self: *Captain, scene: Scene) void {
    if (self.steering or self.tapped != null or self.spot != null or self.arms.any()) {
        ship_calls.leaves(self, scene);
        arm_calls.all_let_go(self, scene.tick, null);
    }
    self.steering = false;
    self.spot = null;
    self.seen = null;
    self.stood = null;
    self.pasts = 0;
    for ([_]PoleFires.Power{ .ball, .ship, .arm }) |power| self.goes_out(power);
    scene.player.niche.captain = .{};
}

/// something of it is still there, whatever he holds by now
pub fn lives_on(self: *const Captain, tick: u32) bool {
    if (self.there or self.lit or self.tapped != null) return true;
    if (self.salvo != null or self.arms.any()) return true;
    for (&self.falls.list) |*one| if (one.live) return true;
    for (&self.tosses.list) |*toss| if (toss.live) return true;
    return Doomed.any(&self.doomed) or self.guns.any(tick) or self.marks.any(tick);
}

fn deed_of(player: *const Player) Deed {
    const his_own = player.mode == .attack and player.grip == null and player.ledge_hop == null;
    if (!his_own) return .none;
    return fight_form_pirate_captain.deeds.get(player.move);
}

fn acts(self: *Captain, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    var deed = deed_of(player);
    // in a grip, off a ledge or never called: he does not stand there with the pole up
    const lost = if (self.seen) |last| last.move != player.move and !self.steering else true;
    const held_off = deed == .none and player.mode == .attack and
        player.move == fight_form_pirate_captain.steers;
    if (held_off or (deed == .steers and lost and player.mode_ticks > 1)) {
        player.set_mode(.idle);
        deed = .none;
    }
    self.breaks_off(scene, deed);
    if (deed == .none) {
        self.seen = null;
        return;
    }
    const ticks = player.mode_ticks;
    if (self.seen) |last| if (last.move == player.move and last.ticks == ticks) return;
    self.strides(scene, deed);
    switch (deed) {
        .none => {},
        .stab => self.stabs(context, ticks),
        .swing => self.swings(context, ticks),
        .butt => self.butts(context, ticks),
        .looks => self.looks(scene, ticks),
        .strikes => self.strikes_spot(context, ticks),
        .tap => self.taps(scene, ticks),
        .steers => self.steers(scene, ticks),
        .lets_go => {},
    }
    self.seen = .{ .move = player.move, .ticks = ticks };
}

// what a move of his that is over takes with it: her, the spot, the bow not yet pointed
fn breaks_off(self: *Captain, scene: Scene, deed: Deed) void {
    if (self.steering and deed != .steers) {
        self.steering = false;
        ship_calls.leaves(self, scene);
    }
    const points = fight_form_pirate_captain.Tap.points;
    const pointed = deed == .tap and scene.player.mode_ticks <= points;
    if (self.seen) |last| {
        const broken = last.move == .heavy and last.ticks < points and !pointed;
        if (broken and self.tapped != null) ship_calls.leaves(self, scene);
        if (last.move != fight_form_pirate_captain.looks or deed == .looks) return;
        // hurt or into a dash it goes, no strike
        if (deed != .strikes) self.spot = null;
    }
}

fn strides(_: *Captain, scene: Scene, deed: Deed) void {
    const player = scene.player;
    const px = fight_form_pirate_captain.stride(deed, player.mode_ticks);
    if (px == 0) return;
    const ahead = player.dir.ahead();
    player.move_by(fixed.from_floats(.{ ahead[0] * px, ahead[1] * px }), scene.solid);
}

fn stabs(self: *Captain, context: Context, ticks: u32) void {
    const Stab = fight_form_pirate_captain.Stab;
    const scene = context.scene;
    if (ticks == Stab.calls - sky_calls.watched) for (0..scene.mobs.n) |i| {
        self.watched_at[i] = scene.mobs.pos[i];
    };
    if (ticks == Stab.calls) sky_calls.stabs(self, scene);
    if (ticks != Stab.lands) return;
    self.fires.leap(.ball, 1.4);
    self.spits(scene, .ball, 1);
    CaptainDin.his(scene, "stab");
    self.points_meet(context, .{
        .harm = harm.stab[scene.player.gain],
        .way = scene.player.dir.ahead(),
        .px = 14,
        .big_px = 4,
        .lies = 28,
    });
}

fn swings(self: *Captain, context: Context, ticks: u32) void {
    const Swing = fight_form_pirate_captain.Swing;
    if (ticks == Swing.calls) arm_calls.lashes(self, context.scene);
    if (ticks != Swing.lands) return;
    CaptainDin.his(context.scene, "swing");
    self.sweeps(context, harm.swing[context.scene.player.gain]);
}

// the pole over his head and down on the grass before him
fn sweeps(self: *Captain, context: Context, takes: u16) void {
    const scene = context.scene;
    self.fires.leap(.arm, 1.4);
    self.points_meet(context, .{
        .harm = takes,
        .way = scene.player.dir.ahead(),
        .px = 22,
        .big_px = 4.5,
        .up = 3,
        .ticks = 15,
        .lies = 25,
    });
    const long = [3]f32{ 24, 28, 32 };
    const look = scene.player.dir.ahead();
    const feet = fixed.px_float(scene.player.feet_middle());
    const head = if (self.hands_of(scene)) |hands| hands.head().at[0] else feet[0];
    // on the grass under his points; from the side the marks say where, along the field his pole
    const at: [2]f32 = switch (scene.player.dir) {
        .left, .right => .{ head, feet[1] + 3 },
        .up, .down => .{ feet[0], feet[1] + look[1] * long[scene.player.gain] },
    };
    self.leaves(scene, 0, .{ .kind = .scratch, .power = .arm, .at = at });
}

// px ahead his points reach, by level
const pole_reach = [3]f32{ 38, 42, 46 };
const pole_side = 11;

fn points_meet(self: *Captain, context: Context, blow: foe_strikes.Blow) void {
    const scene = context.scene;
    const reach = arm_calls.far(scene, pole_reach[scene.player.gain]);
    const zone: Zone = .lane(scene.player.dir.ahead(), 0, reach, pole_side);
    const feet = fixed.px_float(scene.player.feet_middle());
    var met: Mobs.Set = .empty;
    self.struck = .{};
    if (foe_strikes.strikes(self, context, feet, zone, &met, &self.struck, blow) > 0) {
        foe_strikes.stops(scene, 4);
    }
}

fn butts(self: *Captain, context: Context, ticks: u32) void {
    if (ticks != fight_form_pirate_captain.Butt.lands) return;
    const scene = context.scene;
    const level: f32 = @floatFromInt(scene.player.gain + 1);
    self.fires.leap(.arm, 1.5);
    const at = arm_calls.ahead(scene, 9, 1);
    self.leaves(scene, 0, .{ .kind = .thud, .at = at, .size = 0.8 + 0.2 * level });
    self.leaves(scene, 0, .{ .kind = .shock, .power = .arm, .at = at, .size = 16 + 8 * level });
    self.leaves(scene, 0, .{ .kind = .cut, .at = .{ at[0], at[1] + 1 }, .size = 2 + level });
    self.leaves(scene, 0, .{
        .kind = .splash,
        .at = .{ at[0], at[1] + 1 },
        .size = 0.3 + 0.16 * level,
        .count = 5,
    });
    foe_strikes.stops(scene, 4);
    foe_strikes.shakes(scene, 6);
    CaptainDin.his(scene, "butt");
    if (arm_calls.grabs(self, scene)) sky_calls.comet(self, scene);
}

// px ahead where the spot begins, how near and how far it goes
const spot_from = 40;
const spot_least = 24;
const spot_most = 140;

fn looks(self: *Captain, scene: Scene, ticks: u32) void {
    if (ticks == 0) CaptainDin.his(scene, "raise");
    if (ticks == 0 or self.spot == null) {
        self.spot = .{ .at = arm_calls.ahead(scene, spot_from, 0), .since = scene.tick };
    }
    if (ticks % 2 != 0) return;
    const spot = &self.spot.?;
    // it glides as the patch does (Patch.steer), on his own line alone as in the strip
    const stick = stick_of(scene);
    for (&spot.speed, stick, [2]f32{ 3.6, 2.1 }) |*speed, pushed, most|
        speed.* += (pushed * most - speed.*) * 0.34;
    const look = scene.player.dir.ahead();
    const him = fixed.px_float(scene.player.feet_middle());
    const off = Zone.along(look, .{ spot.at[0] - him[0], spot.at[1] - him[1] })[0];
    const speed = spot.speed[0] * look[0] + spot.speed[1] * look[1];
    const low = arm_calls.far(scene, spot_least);
    const high = arm_calls.far(scene, spot_most);
    const px = @max(low, @min(high, off + speed));
    spot.at = .{ him[0] + look[0] * px, him[1] + look[1] * px };
}

fn strikes_spot(self: *Captain, context: Context, ticks: u32) void {
    const Glass = fight_form_pirate_captain.Glass;
    const scene = context.scene;
    if (ticks == Glass.lands) self.sweeps(context, harm.glass_swing[scene.player.gain]);
    const spot = if (self.spot) |*one| one else return;
    if (ticks == 0) {
        spot.let_go = scene.tick;
        CaptainDin.his(scene, "loose");
        self.struck_spot = spot.at;
        arm_calls.claps(self, scene, spot.at);
    }
    if (ticks == Glass.lowers) sky_calls.on_spot(self, scene, self.struck_spot);
}

fn taps(self: *Captain, scene: Scene, ticks: u32) void {
    const Tap = fight_form_pirate_captain.Tap;
    if (ticks == Tap.calls) {
        ship_calls.noses(self, scene);
        CaptainDin.puffs(self, scene);
    }
    if (ticks != Tap.points) return;
    if (self.tapped) |*tapped| tapped.ordered = true;
    self.spits(scene, .ship, 0.9);
}

fn steers(self: *Captain, scene: Scene, ticks: u32) void {
    const shows = &scene.player.niche.captain;
    if (!self.steering) {
        self.steering = true;
        self.lean = .{};
        ship_calls.calls(self, scene);
    }
    if (ticks == Held.spits) self.spits(scene, .ship, 0.9);
    ship_calls.steers(self, scene, ticks);
    if (ticks < Held.spits) return;
    for (Held.orders[0 .. scene.player.gain + 1], 1..) |order, stage| {
        if (ticks < order or ticks >= order + Held.order_ticks) continue;
        shows.* = .{ .body = .order, .tick = @intCast(ticks - order) };
        self.lean = .{};
        if (ticks == order + Held.thrown_up) {
            self.spits(scene, .ship, 0.7 + 0.2 * @as(f32, @floatFromInt(stage)));
        }
        return;
    }
    const burns = self.lit and self.patch.lit;
    const stick = if (burns) stick_of(scene) else [2]f32{ 0, 0 };
    self.lean.step(fight_form_pirate_captain.Lean.wants(stick, scene.player.dir));
    shows.* = self.lean.shows;
}

fn stick_of(scene: Scene) [2]f32 {
    return .{
        @floatFromInt(input_control.axis(scene.held, .empty, .left, .right)),
        @floatFromInt(input_control.axis(scene.held, .empty, .up, .down)),
    };
}

/// a ball or an arm of his has struck: its fire leaps up and stays lit
pub fn strikes_power(self: *Captain, scene: Scene, power: PoleFires.Power) void {
    self.fires.strike(power);
    self.lit_until[@backingInt(power)] = scene.tick + lit_ticks;
}

pub fn goes_out(self: *Captain, power: PoleFires.Power) void {
    self.fires.goals[@backingInt(power)] = 0;
    self.lit_until[@backingInt(power)] = 0;
}

// what is lit flickers at its end, then it is out
fn burns_down(self: *Captain, tick: u32) void {
    for ([_]PoleFires.Power{ .ball, .arm }) |power| {
        const own = @backingInt(power);
        const left = self.lit_until[own] -| tick;
        const low = left <= flickers and left / 8 % 2 == 1;
        const burns: f64 = if (low) 0.35 else 1;
        self.fires.goals[own] = if (left == 0) 0 else burns;
    }
}

// a strip frame: fires, ship and patch go on, the pole's way is kept, a flake comes off it
fn frames(self: *Captain, scene: Scene, carries: bool) void {
    self.fires.step();
    if (self.there) {
        self.ship.step();
        if (self.ship.gone()) self.there = false;
    }
    ship_calls.glides(self, scene, stick_of(scene));
    if (!carries) return;
    const x = fixed.to_float(scene.player.pos)[0];
    self.goes = x - (self.stood orelse x);
    self.stood = x;
    const hands = self.hands_of(scene) orelse {
        self.pasts = 0;
        return;
    };
    self.remembers(scene, &hands);
    self.flakes(scene, &hands);
}

fn hands_of(_: *const Captain, scene: Scene) ?PoleInHands {
    return .of(scene.player, player_form_pirate.shown(scene.player), scene.tick);
}

// the way of his swing, frame by frame: it tears the air from its call till it runs out
fn remembers(self: *Captain, scene: Scene, hands: *const PoleInHands) void {
    const Swing = fight_form_pirate_captain.Swing;
    const deed = deed_of(scene.player);
    const ticks = scene.player.mode_ticks;
    const runs_out = Swing.calls + 12;
    if ((deed != .swing and deed != .strikes) or ticks >= runs_out + 2 * pole_smear.ways_shown) {
        self.pasts = 0;
        return;
    }
    if (self.pasts == pole_smear.ways_shown) {
        for (self.past[0 .. self.past.len - 1], self.past[1..]) |*to, from| to.* = from;
        self.pasts -= 1;
    }
    var degrees: f32 = @floatCast(hands.grip.degrees);
    if (self.pasts > 0) {
        const last = self.past[self.pasts - 1].degrees;
        while (degrees - last > 180) degrees -= 360;
        while (degrees - last < -180) degrees += 360;
    }
    self.past[self.pasts] = .{
        .at = .{ @floatCast(hands.grip.hand[0]), @floatCast(hands.soles - InHands.soles_px) },
        .up = @floatCast(hands.soles - hands.grip.hand[1]),
        .degrees = degrees,
        .long = @floatCast(hands.grip.long),
        .tears = ticks >= Swing.calls and ticks < runs_out,
    };
    self.pasts += 1;
}

fn flakes(self: *Captain, scene: Scene, hands: *const PoleInHands) void {
    const every = fire_pole.flake_every;
    const t = scene.tick / 2;
    const level = scene.player.gain + 1;
    const due = switch (level) {
        1 => t % every[0] == 0,
        2 => t % every[1] == 0,
        else => t % every[2] == 0,
    };
    if (!due) return;
    const head = fire_pole.point(hands.grip, -2, 0);
    const flake = fire_pole.flake_at(level, t, head, hands.soles, self.goes);
    self.leaves(scene, 0, .{
        .kind = .flake,
        .power = flake.power,
        .at = .{ @floatCast(flake.at[0]), @floatCast(flake.at[1] - InHands.soles_px) },
        .up = @floatCast(flake.up),
        .drift = @floatCast(flake.drift),
    });
}

fn spits(self: *Captain, scene: Scene, power: PoleFires.Power, size: f32) void {
    const hands = self.hands_of(scene) orelse return;
    const head = hands.head();
    self.leaves(scene, 0, .{
        .kind = .spit,
        .power = power,
        .at = head.at,
        .up = head.up,
        .degrees = @floatCast(hands.grip.degrees),
        .long = @floatCast(hands.grip.long),
        .size = size,
    });
}

pub fn is_over_water(scene: Scene, at: [2]f32) bool {
    return scene.wetness.is_over_water(.{
        @intFromFloat(@floor(at[0])),
        @intFromFloat(@floor(at[1])),
    });
}

/// what a ball punches into water `wait` ticks from now. `size`: 1 a gun's, half of that a light
/// blow's; `heard`: 0 a small one's sounds, 1 to 3 a gun's, each darker
pub const Punch = struct { wait: u32 = 0, size: f32 = 1, heard: u8 };

/// a ball is down at `at`; false: that is no water
pub fn sinks(self: *Captain, scene: Scene, at: [2]f32, punch: Punch) bool {
    if (!is_over_water(scene, at)) return false;
    self.leaves(scene, punch.wait, .{
        .kind = .hole,
        .at = at,
        .size = punch.size,
        .count = punch.heard,
    });
    return true;
}

/// a mark of his in the world, `wait` ticks from now, at his level and along his look unless said;
/// water has no earth to throw up
pub fn leaves(self: *Captain, scene: Scene, wait: u32, one: Strikes.Mark) void {
    if (one.kind.is_of_earth() and is_over_water(scene, one.at)) return;
    var mark = one;
    mark.level = scene.player.gain + 1;
    if (one.kind != .slab) mark.look = scene.player.dir.ahead();
    self.marks.leave(scene.tick, wait, mark);
}

pub fn leaves_bed(self: *Captain, scene: Scene, bed: coals.Bed) void {
    self.leaves(scene, 0, .{
        .kind = .coals,
        .at = .{ @floatCast(bed.at[0]), @floatCast(bed.at[1]) },
        .life = @intCast(bed.burns),
        .high = @floatCast(bed.high),
    });
}

test "captain: a spot lingers after the key, then it is gone" {
    const t = std.testing;
    var spot: Spot = .{ .at = .{ 0, 0 }, .since = 10 };
    try t.expectEqual(20, spot.age(50));
    spot.let_go = 50;
    try t.expectEqual(20 + eyeglass.lingers - 1, spot.age(50 + eyeglass.lingers * 2 - 1));
    try t.expectEqual(null, spot.age(50 + eyeglass.lingers * 2));
}

// it lies in the game's own memory, a dump writes it: the fire's grid is most of it
test "captain: all he has called is under 24 KB" {
    try std.testing.expect(@sizeOf(Captain) < 24 * 1024);
}

test {
    _ = PoleInHands;
    _ = @import("test_captain.zig");
    _ = @import("test_ship_heard.zig");
    _ = @import("test_captain_heard.zig");
}
