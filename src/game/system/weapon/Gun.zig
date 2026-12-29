//! the pirate's swivel gun in the run: its loads, its blows, the leap, the ride and what goes off

// a move of the gun was made since the last reset: only then anything here can be live
awake: bool = false,
// in the gun, the ball first in; they stay till they are shot, go off below him or he swaps hats
loads: u2 = 0,
// those the stamp had left as he got on: off it without a shot he keeps no more
stamped: u2 = 0,
// the tick the newest one slid home
loaded_at: u32 = 0,
// loads under him while he stands on it, what it then goes off by
stage: u2 = 0,
// the leap's way, `one` long, and where it began
way: [2]f32 = .{ 1, 0 },
leapt_from: [2]f32 = .{ 0, 0 },
// where his heels began to tear the turf as a shot slides him back
slid_from: [2]f32 = .{ 0, 0 },
// foes the running blow has met
met: Mobs.Set = .empty,
on_dummy: bool = false,
shots: Salvo = .{},
marks: Marks = .{},
breaths: Breaths = .{},
din: GunDin = .{},
stand: ?Stand = null,
tosses: Tosses = .{},
doomed: Doomed.List = @splat(.{}),
// px his boots are over the ground: thrown out of a move he comes down by himself
high: f32 = 0,
// the move and tick acted on last: tells one begun anew and one a blow, a ledge or a grip broke off
seen: ?Seen = null,

const Gun = @This();

const std = @import("std");
const math = std.math;
const fixed = @import("engine:fixed.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_pirate_gun = @import("../../fight/form/pirate/gun.zig");
const barrel = @import("../../art/form/pirate/gun/barrel.zig");
const muzzle = @import("../../art/form/pirate/gun/muzzle.zig");
const outburst = @import("../../art/form/pirate/gun/outburst.zig");
const gun_crown = @import("../../art/form/pirate/gun/crown.zig");
const furrow = @import("../../art/form/pirate/gun/furrow.zig");
const input_control = @import("../../input/control.zig");
const Player = @import("../../Player.zig");
const health = @import("../../player/health.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Status = @import("../../entity/Status.zig");
const Dummy = @import("../../entity/Dummy.zig");
const game_overworld = @import("../../overworld.zig");
const fight_hit = @import("../fight/hit.zig");
const foe = @import("foe.zig");
const Tosses = @import("Tosses.zig");
const Doomed = @import("Doomed.zig");
const Scene = @import("../Scene.zig");
const Context = @import("Context.zig");
const Zone = @import("Gun/Zone.zig");
const Salvo = @import("Gun/Salvo.zig");
const Marks = @import("Gun/Marks.zig");
const InHands = @import("Gun/InHands.zig");
const Breaths = @import("Gun/Breaths.zig");
const GunDin = @import("Gun/Din.zig");
const ride = @import("../../art/form/pirate/gun/ride.zig");

const Leap = fight_form_pirate_gun.Leap;
const Ride = fight_form_pirate_gun.Ride;
const Burst = fight_form_pirate_gun.Burst;
const Stamp = fight_form_pirate_gun.Stamp;
const Turn = fight_form_pirate_gun.Turn;
const Load = fight_form_pirate_gun.Load;
const harm = fight_form_pirate_gun.harm;
const long = fight_form_pirate_gun.long;

/// where he stood on it, or still does: its cracks cool on after it went off
pub const Stand = struct {
    at: [2]f32,
    level: u2,
    stage: u2 = 0,
    bit: u32,
    // frames the ground is further than its time: he came up with loads in the gun
    ahead: u32 = 0,
    burst: ?u32 = null,

    /// as its drawing asks for it
    pub fn shown(stand: *const Stand, tick: u32) ride.Held {
        return .{
            .level = stand.level,
            .stage = stand.stage,
            .age = (tick - stand.bit) / 2 + stand.ahead,
            .burst = if (stand.burst) |since| (tick - since) / 2 else null,
        };
    }
};

const Seen = struct { move: combat.Move, ticks: u32 };

/// what the running blow has struck that no list of foes knows: each is struck once
/// px a tick he comes down when he is torn off the gun
const falls_px = 3;
/// px before his feet the stamp hits, the leap's furrow begins
const breech_px = 14;
/// the longest the world stands still as the butt goes in, no longer than two strip frames
const butt_stop = 4;
// across the field a ring is seen flat
const field_depth = 0.42;
const big_stop_px = 30;
const big_stop_px_along = 24;

/// a respawn or a change back: nothing of it left over, the loads go with him
pub fn reset(self: *Gun, _: Context) void {
    if (!self.awake) return;
    self.awake = false;
    self.puts_away();
    self.shots.clear();
    self.marks.clear();
    self.breaths.clear();
    self.din = .{};
    self.stand = null;
    self.tosses.clear();
    Doomed.clear(&self.doomed);
}

fn puts_away(self: *Gun) void {
    self.loads = 0;
    self.stage = 0;
    self.high = 0;
    self.seen = null;
}

pub fn step(self: *Gun, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const carries = player.form == .pirate and context.held == .gun and player.mode != .morph;
    if (!self.awake and !carries) return;
    self.awake = carries or self.lives(scene.tick);
    self.shots.step(self, context);
    self.falls_down(scene);
    Doomed.step(&self.doomed, scene);
    if (carries) {
        // a level lost takes the loads it has no room for
        self.loads = @min(self.loads, level_of(scene));
        self.comes_off(scene);
        if (player.mode == .attack) self.acts(context) else self.seen = null;
        if (player.mode == .attack and player.move == fight_form_pirate_gun.mounts) {
            GunDin.growls(scene, self.stage, scene.tick -% self.loaded_at);
        }
        self.lifts(player);
    } else self.puts_away();
    self.cools(scene);
    const calm = carries and switch (player.mode) {
        .idle, .walk, .run => player.grip == null and !player.flinching(),
        .attack, .roll, .swap, .morph => false,
    };
    // they go by the strip's frames, two ticks each
    const breathes = calm and scene.tick % 2 == 0;
    self.breaths.step(if (breathes) InHands.of(player, self, scene.tick) else null, scene.tick);
}

// something of it is still seen or flies, whatever he holds by now
fn lives(self: *const Gun, tick: u32) bool {
    if (self.stand != null or Doomed.any(&self.doomed)) return true;
    for (&self.shots.list) |*shot| if (shot.live) return true;
    for (&self.tosses.list) |*toss| if (toss.live) return true;
    for (&self.breaths.list) |*breath| if (breath.live) return true;
    for (&self.marks.list) |*mark| {
        if (mark.live and (tick < mark.tick or mark.age(tick) != null)) return true;
    }
    return false;
}

// who was thrown on its back comes down, two in one tick with one thud
fn falls_down(self: *Gun, scene: Scene) void {
    const landed = self.tosses.step(scene);
    for (&self.tosses.list) |*toss| {
        if (!toss.live or toss.lies == null or !landed.isSet(toss.mob)) continue;
        const at = fixed.px_float(scene.mobs.feet(toss.mob));
        return self.din.met(scene, "fall", scene.player.gain, at);
    }
}

// null: as many as it holds are in the air
pub fn doom_for(self: *Gun, mob: u8) ?*Doomed {
    return Doomed.room(&self.doomed, mob);
}

// off the gun the ground under it closes, whether it went off or not
fn cools(self: *Gun, scene: Scene) void {
    const player = scene.player;
    const stand = if (self.stand) |*one| one else return;
    const rides_it = player.mode == .attack and player.move == fight_form_pirate_gun.mounts;
    if (stand.burst == null and !rides_it) stand.burst = scene.tick;
    const since = stand.burst orelse return;
    if (scene.tick - since > ride.cools * 2) self.stand = null;
}

// the mouth as his hands hold it now: whatever leaves it, they do hold it (test_gun.zig)
fn mouth_of(self: *const Gun, scene: Scene) InHands.Mouth {
    return InHands.of(scene.player, self, scene.tick).?.mouth();
}

// a blow that takes him off the gun he stands on sets it off under him; off it any other way what
// the ride loaded is gone
fn comes_off(self: *Gun, scene: Scene) void {
    const player = scene.player;
    const last = self.seen orelse return;
    if (last.move != fight_form_pirate_gun.mounts or on_it(player)) return;
    const stands = switch (player.mode) {
        .idle, .walk, .run => player.grip == null and player.ledge_hop == null,
        .attack, .roll, .swap, .morph => false,
    };
    // a tick of it may have passed since the blow; the flood's is longer
    const cool = scene.vitals.hurt_cool;
    const thrown = cool == health.hurt_ticks or cool == health.hurt_ticks - 1;
    if (!stands or !thrown or self.stage == 0 or scene.vitals.health == 0) {
        self.loads = self.stamped;
        return;
    }
    player.set_mode(.attack);
    player.follow(fight_form_pirate_gun.bursts);
}

fn on_it(player: *const Player) bool {
    return player.mode == .attack and (player.move == fight_form_pirate_gun.mounts or
        player.move == fight_form_pirate_gun.bursts);
}

// from the top of the kick a heavy takes over, the skid is for the lights
fn cuts_kick(scene: Scene) void {
    const player = scene.player;
    if (player.move != .light4 or player.buffered != .heavy) return;
    if (player.mode_ticks < player.spec().cancel_from or scene.vitals.stamina == 0) return;
    player.buffered = .none;
    player.follow(.heavy);
    player.hold = true;
    player.hold_heavy = true;
    scene.vitals.spend(player.spec().stamina);
}

fn acts(self: *Gun, context: Context) void {
    const player = context.scene.player;
    cuts_kick(context.scene);
    const fresh = if (self.seen) |last| fresh: {
        if (last.move == player.move and last.ticks == player.mode_ticks) return;
        break :fresh last.move != player.move or player.mode_ticks < last.ticks;
    } else true;
    if (fresh) self.begins(context.scene);
    self.strides(context.scene);
    self.ploughs(context.scene, player.mode_ticks);
    GunDin.moves(context.scene);
    self.act(context);
    self.seen = .{ .move = player.move, .ticks = player.mode_ticks };
}

// what a move starts as: loaded, a light shoots; what is not in the gun is over already
fn begins(self: *Gun, scene: Scene) void {
    const player = scene.player;
    self.met = .empty;
    self.on_dummy = false;
    if (player.move == .light1 and self.loads > 0) player.move = .light4;
    switch (fight_form_pirate_gun.deeds.get(player.move)) {
        .volley, .braced => {
            const from = fight_form_pirate_gun.volley_from(player.gain, self.loads);
            player.mode_ticks = from;
        },
        .ride => {
            self.stage = 0;
            self.stamped = self.loads;
        },
        .burst => player.mode_ticks = Burst.from(@max(1, self.stage)),
        .leap => player.niche.turned_from = null,
        .none, .shove, .turn, .stamp, .digs => {},
    }
}

fn act(self: *Gun, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const ticks = player.mode_ticks;
    switch (fight_form_pirate_gun.deeds.get(player.move)) {
        .shove => if (ticks == fight_form_pirate_gun.shoves_at) self.shoves(context),
        .turn => if (ticks >= Turn.from and ticks < Turn.to) self.turns(context, ticks),
        .stamp => self.stamps(context, ticks),
        .volley => self.volleys(scene, ticks, false),
        .braced => self.volleys(scene, ticks, true),
        .leap => self.leaps(context, ticks),
        .ride => self.rides(scene, ticks),
        .burst => if (ticks == Burst.from(@max(1, self.stage))) self.goes_off(context),
        .none, .digs => {},
    }
}

// his height over the ground, and what his body reads of the gun
fn lifts(self: *Gun, player: *Player) void {
    player.niche.loads = if (on_it(player)) self.stage else 0;
    const falls_to = @max(0, self.high - falls_px);
    if (player.mode == .attack) {
        const along = fight_form_pirate_gun.upright(player.dir);
        const ticks = player.mode_ticks;
        const gain = player.gain;
        self.high = fight_form_pirate_gun.height(player.move, gain, self.stage, ticks, along);
        // out of the kick he is in the air as he drops to his knees
        if (player.move == .heavy) self.high = @max(self.high, falls_to);
    } else {
        player.niche.turned_from = null;
        // his lift goes before the arc of a hop off a ledge: it has to hold that too
        const hops = if (player.ledge_hop == null) 0 else player.hop_lift();
        self.high = @max(falls_to, hops);
    }
    player.arms.lift = fixed.from_float(self.high);
}

// px along its way the move has taken him by tick `ticks`
fn gone_px(self: *const Gun, player: *const Player, ticks: u32) f32 {
    return switch (fight_form_pirate_gun.deeds.get(player.move)) {
        .leap => Leap.way(player.gain, ticks),
        .burst => Burst.way(@max(1, self.stage), ticks),
        .none, .shove, .turn, .stamp, .volley, .digs, .braced, .ride => fight_form_pirate_gun.way(
            player.move,
            player.gain,
            ticks,
        ),
    };
}

// the px this tick of the move takes him; a wall ends the leap
fn strides(self: *Gun, scene: Scene) void {
    const player = scene.player;
    const ticks = player.mode_ticks;
    if (ticks == 0) return;
    const leaping = player.move == .heavy;
    const gone = self.gone_px(player, ticks) - self.gone_px(player, ticks - 1);
    if (gone == 0) return;
    const way = if (leaping) self.way else look_of(player);
    const before = player.pos;
    player.move_by(.{
        fixed.from_float(way[0] * gone),
        fixed.from_float(way[1] * gone),
    }, scene.solid);
    if (!leaping or gone < 1) return;
    const made = fixed.float_of(fixed.len(player.pos - before));
    // act lands him, once
    if (made < gone / 2) player.mode_ticks = Leap.lands(player.gain);
}

fn comes_down(self: *Gun, scene: Scene) void {
    const player = scene.player;
    player.mode_ticks = Leap.lands(player.gain);
    self.lands(scene);
}

pub fn look_of(player: *const Player) [2]f32 {
    return player.dir.ahead();
}

fn feet_of(player: *const Player) [2]f32 {
    return fixed.px_float(player.feet_middle());
}

fn off(from: [2]f32, way: [2]f32, px: f32) [2]f32 {
    return .{ from[0] + way[0] * px, from[1] + way[1] * px };
}

const Blow = struct {
    harm: u16,
    poise: u8,
    weight: combat.Weight,
    /// null: away from where it goes out
    way: ?[2]f32 = null,
    px: f32,
    up: f32,
    ticks: u16,
    /// ticks a small one lies where it came down, null: pushed, it stays on its feet
    lies: ?u16 = 12,
    /// how large it shows on him
    size: f32 = 1,
    /// the level it shows as, null: the gun's
    looks: ?u2 = null,
    burns: bool = false,
    /// a small one it fells flies first and breaks where it lands
    breaks: bool = false,
};

/// foe i struck out of `from`: the hit, the flight, the fire, its mark; false: not hurt by it
pub fn hits(self: *Gun, context: Context, i: usize, blow: Blow, from: [2]f32) bool {
    const scene = context.scene;
    const feet = fixed.px_float(scene.mobs.feet(i));
    const source = fixed.from_floats(from);
    const ahead = fixed.from_floats(look_of(scene.player));
    const away = fixed.unit_or(scene.mobs.feet(i) - source, ahead);
    const way = if (blow.way) |given| fixed.unit(fixed.from_floats(given)) else away;
    self.leaves(scene, .{
        .kind = .strike,
        .at = feet,
        .up = 9,
        .look = fixed.to_float(way),
        .level = blow.looks orelse level_of(scene),
        .size = blow.size,
    });
    const thrown = Doomed.throws(&self.doomed, &self.tosses, context, i, .{
        .weight = blow.weight,
        .harm = blow.harm,
        .poise = blow.poise,
        .from = source,
        .sound = null,
        .breaks = if (blow.breaks) blow.ticks else null,
    }, .{
        .way = way,
        .px = blow.px,
        .up = blow.up,
        .ticks = blow.ticks,
        .lies = blow.lies,
    });
    if (thrown and blow.burns) sets_alight(scene, i);
    return thrown or !scene.mobs.alive(i);
}

fn sets_alight(scene: Scene, i: usize) void {
    const kind = scene.mobs.kind[i];
    const ticks = Status.lasts(kind, .burn, Status.rules.get(.burn).ticks);
    scene.statuses.add(.mob(i), .burn, ticks, Status.max_for(kind, .burn));
}

pub fn level_of(scene: Scene) u2 {
    return scene.player.gain + 1;
}

// every foe in `zone` the blow has not met yet, only its first one holds the world; true: it went
// in somewhere
fn strikes(self: *Gun, context: Context, zone: Zone, blow: Blow) bool {
    const scene = context.scene;
    const feet = feet_of(scene.player);
    var struck = false;
    for (0..scene.mobs.n) |i| {
        if (!self.finds(scene, i, feet, zone)) continue;
        struck = self.takes(context, i, blow, feet) or struck;
    }
    cuts(scene, zone.box(feet), blow.harm, .light, &self.on_dummy);
    return struck;
}

fn finds(self: *const Gun, scene: Scene, i: usize, feet: [2]f32, zone: Zone) bool {
    if (self.met.isSet(i) or !scene.mobs.alive(i) or scene.mobs.aloft(i)) return false;
    const at = fixed.px_float(scene.mobs.feet(i));
    return zone.meets(.{ at[0] - feet[0], at[1] - feet[1] }, Zone.stout(scene.mobs, i));
}

fn takes(self: *Gun, context: Context, i: usize, blow: Blow, from: [2]f32) bool {
    var felt = blow;
    if (self.met.count() > 0) felt.weight = .flown;
    self.met.set(i);
    return self.hits(context, i, felt, from);
}

/// the things in `box`, met at `weight`, and the dummy once
pub fn cuts(
    scene: Scene,
    box: [4]i32,
    damage: u16,
    weight: combat.Weight,
    on_dummy: *bool,
) void {
    fight_hit.hit_objects(scene, box, weight);
    const dummy = game_overworld.built.dummy;
    if (on_dummy.* or !fixed.overlaps(box, Dummy.body(dummy))) return;
    on_dummy.* = true;
    const side: i8 = if (Dummy.feet(dummy)[0] < scene.player.feet_middle()[0]) -1 else 1;
    fight_hit.hit_dummy(scene, side, damage, .flown);
}

fn shoves(self: *Gun, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const look = look_of(player);
    const reach = @as(f32, @floatFromInt(long[player.gain])) + 12;
    const mouth = self.mouth_of(scene);
    self.leaves(scene, .{
        .kind = .rush,
        .at = mouth.at,
        .up = mouth.up,
        .look = look,
        .level = level_of(scene),
    });
    const struck = self.strikes(context, .lane(look, 0, reach, 10), .{
        .harm = harm.shove[player.gain],
        .poise = 2,
        .weight = .light,
        .way = look,
        .px = 30,
        .up = 4,
        .ticks = 24,
        .lies = null,
    });
    if (struck) self.din.met(scene, "hit", player.gain, mouth.at);
    self.dust(scene, off(feet_of(player), look, -9), 6);
}

// the barrel has come round as far as `ticks` says: who stands in what it swept is thrown out
fn turns(self: *Gun, context: Context, ticks: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const feet = feet_of(player);
    const look = look_of(player);
    const wide = @as(f32, @floatFromInt(long[player.gain])) + 20;
    const ring: Zone = .round(.{ 0, 0 }, wide, wide * field_depth);
    // looking left it goes the other way round
    const hand: f32 = if (player.dir == .left) -1 else 1;
    const swept = Turn.degrees(ticks);
    var struck: ?[2]f32 = null;
    for (0..scene.mobs.n) |i| {
        if (!self.finds(scene, i, feet, ring)) continue;
        const at = fixed.px_float(scene.mobs.feet(i));
        const lies = [2]f32{ at[0] - feet[0], (at[1] - feet[1]) * (1.0 / field_depth) };
        const place = Zone.along(look, lies);
        const bearing = degrees_of(place[0], place[1] * hand);
        if (swept < bearing) continue;
        const went_in = self.takes(context, i, .{
            .harm = harm.turn[player.gain],
            .poise = 2,
            .weight = .light,
            .px = 34,
            .up = 13,
            .ticks = 28,
        }, feet);
        if (went_in) struck = at;
    }
    if (struck) |at| self.din.met(scene, "turnhit", player.gain, at);
    cuts(scene, ring.box(feet), harm.turn[player.gain], .light, &self.on_dummy);
}

// how far round from his look, from the side the turn begins on
fn degrees_of(ahead: f32, across: f32) f32 {
    const begins_at = Turn.degrees(Turn.from);
    const way = fixed.from_floats(.{ ahead, across });
    const around = fixed.angle_of(way) * (180.0 / math.pi);
    return if (around < begins_at) around + 360 else around;
}

fn stamps(self: *Gun, context: Context, ticks: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = player.gain;
    const look = look_of(player);
    const breech = InHands.breech(player);
    if (ticks == Stamp.lands) {
        const wide: f32 = 26 + 6 * @as(f32, @floatFromInt(gain + 1));
        self.tears_up(scene, breech, gun_crown.stamp[gain]);
        const before_him = [2]f32{ look[0] * breech_px, look[1] * breech_px };
        _ = self.strikes(context, .round(before_him, wide, 14), .{
            .harm = harm.stamp[gain],
            .poise = 3,
            .weight = .light,
            .px = 16,
            .up = 16,
            .ticks = 30,
            .size = 0.7,
        });
        shakes(scene, 3 + @as(u8, gain));
    }
    const load = fight_form_pirate_gun.load_at(gain, ticks) orelse return;
    self.loads = @max(self.loads, count_of(load));
    self.loaded_at = scene.tick;
    GunDin.loads(scene, load);
    // the band it lights, on the barrel that stands with its breech in the turf
    const band: f32 = @floatCast(barrel.spots[gain][@backingInt(load)]);
    self.leaves(scene, .{
        .kind = .seat,
        .at = breech,
        .up = band + 10,
        .look = look,
        .level = level_of(scene),
    });
    shakes(scene, 2);
}

fn count_of(load: Load) u2 {
    return @as(u2, @backingInt(load)) + 1;
}

fn volleys(self: *Gun, scene: Scene, ticks: u32, braced: bool) void {
    const player = scene.player;
    const gain = player.gain;
    const load = fight_form_pirate_gun.shot_at(gain, ticks) orelse return;
    if (count_of(load) != self.loads) return;
    self.loads -= 1;
    const look = look_of(player);
    const end = self.mouth_of(scene);
    const mouth = end.at;
    const firm: f32 = if (braced) muzzle.size.braced else 1;
    const size: f32 = switch (load) {
        .grape => muzzle.size.grape,
        .chain => muzzle.size.chain,
        .ball => @floatCast(muzzle.size.ball[gain]),
    };
    self.blasts(scene, end, look, size * firm, load == .ball);
    self.din.fires(scene, load);
    const begins_at = Salvo.open_to(scene.solid, feet_of(player), mouth);
    const seed = if (load != .chain) scene.tick else self.marks.leave(scene.tick, 0, .{
        .kind = .turf,
        .at = begins_at,
        .look = look,
        .life = Salvo.chain_frames(braced),
    });
    self.shots.fire(load, .{
        .at = begins_at,
        .up = if (load == .ball) @max(5, end.up - 2) else end.up,
        .way = look,
        .gain = gain,
        .braced = braced,
        .seed = seed,
    });
    self.met = .empty;
    if (load != .ball) return shakes(scene, 3);
    shakes(scene, 4 + 2 * @as(u8, gain));
    const level: f32 = @floatFromInt(gain + 1);
    self.leaves(scene, .{
        .kind = .scar,
        .at = off(mouth, look, 10),
        .look = look,
        .level = level_of(scene),
        .far = 26 + 10 * level,
    });
}

// his heels tear the turf as far as he really slid, a wall may have stopped him
fn ploughs(self: *Gun, scene: Scene, ticks: u32) void {
    const player = scene.player;
    const span = fight_form_pirate_gun.skids(player.move, player.gain) orelse return;
    const feet = feet_of(player);
    if (ticks == span[0]) self.slid_from = feet;
    if (ticks != span[1]) return;
    const look = look_of(player);
    const slid = Zone.along(look, .{ self.slid_from[0] - feet[0], self.slid_from[1] - feet[1] })[0];
    if (slid < 2) return;
    self.leaves(scene, .{
        .kind = .plough,
        .at = feet,
        .look = look,
        .level = level_of(scene),
        .far = slid,
        .braced = player.move == fight_form_pirate_gun.braced,
    });
}

fn blasts(
    self: *Gun,
    scene: Scene,
    mouth: InHands.Mouth,
    look: [2]f32,
    size: f32,
    smokes: bool,
) void {
    self.leaves(scene, .{
        .kind = .blast,
        .at = mouth.at,
        .up = mouth.up,
        .look = look,
        .level = level_of(scene),
        .size = size,
        .smokes = smokes,
    });
}

/// a shot at a wall: the ball breaks out a little earth, the rest just ends
pub fn breaks(self: *Gun, scene: Scene, shot: *Salvo.Shot) void {
    shot.live = false;
    self.din.ends(scene, shot.load, shot.gain, shot.at);
    switch (shot.load) {
        .ball => self.leaves(scene, .{ .kind = .crown, .at = shot.at, .size = 0.45 }),
        .chain => self.marks.mown(shot.seed, scene.tick),
        .grape => {},
    }
}

/// a shot at the end of its way: a shard throws up earth, at the third level it may burn there
pub fn falls(self: *Gun, scene: Scene, shot: *const Salvo.Shot) void {
    self.din.ends(scene, shot.load, shot.gain, shot.at);
    if (shot.load != .grape) return;
    self.leaves(scene, .{ .kind = .dirt, .at = shot.at });
    if (shot.gain != 2 or shot.seed & 8 == 0) return;
    self.leaves(scene, .{ .kind = .burning, .at = shot.at, .high = 4, .life = 16 });
}

fn leaps(self: *Gun, context: Context, ticks: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = player.gain;
    if (ticks == Leap.swings) self.aims(scene);
    if (ticks == Leap.shot) self.shoots_back(context);
    if (ticks < Leap.flies or ticks >= Leap.lands(gain)) {
        if (ticks == Leap.lands(gain)) self.lands(scene);
        return;
    }
    const upright = fight_form_pirate_gun.upright(player.dir);
    if (!upright and (ticks - Leap.flies) % 4 == 2) {
        const feet = feet_of(player);
        const out = Zone.along(self.way, .{
            feet[0] - self.leapt_from[0],
            feet[1] - self.leapt_from[1],
        })[0];
        self.leaves(scene, .{
            .kind = .wake,
            .at = feet,
            .up = self.high,
            .look = self.way,
            .level = level_of(scene),
            .size = std.math.clamp(out * (1.0 / 40.0), 0, 1),
        });
    }
    self.butts(context, upright);
}

// eight ways by the stick, ahead with none; what he then faces is a side for the slant ones
fn aims(self: *Gun, scene: Scene) void {
    const player = scene.player;
    const x = input_control.axis(scene.held, .empty, .left, .right);
    const y = input_control.axis(scene.held, .empty, .up, .down);
    const slant: f32 = if (x != 0 and y != 0) math.sqrt1_2 else 1;
    const held = [2]f32{ @as(f32, @floatFromInt(x)) * slant, @as(f32, @floatFromInt(y)) * slant };
    self.way = if (x == 0 and y == 0) look_of(player) else held;
    self.leapt_from = feet_of(player);
    const was = player.dir;
    if (x != 0) player.dir = if (x < 0) .left else .right;
    if (x == 0 and y != 0) player.dir = if (y < 0) .up else .down;
    player.niche.turned_from = was;
}

fn shoots_back(self: *Gun, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = player.gain;
    const back = [2]f32{ -self.way[0], -self.way[1] };
    const whole: f32 = @floatFromInt(long[gain]);
    const feet = feet_of(player);
    const level = level_of(scene);
    self.leaves(scene, .{
        .kind = .scorch,
        .at = .{ feet[0] + 22 * back[0], feet[1] + 16 * back[1] },
        .size = 6 + 2 * @as(f32, @floatFromInt(level)),
    });
    if (fight_form_pirate_gun.upright(player.dir)) {
        // his height as the shot leaves: he lies on the gun already
        self.leaves(scene, .{
            .kind = .leap_fire,
            .at = feet,
            .up = 3,
            .look = self.way,
            .level = level,
        });
    } else self.blasts(
        scene,
        self.mouth_of(scene),
        back,
        muzzle.size.leap,
        level == 1,
    );
    GunDin.shoots_back(scene);
    _ = self.strikes(context, .lane(back, 14, whole + 26, 12), .{
        .harm = harm.leap_shot[gain],
        .poise = 5,
        .weight = .light,
        .way = back,
        .px = 38,
        .up = 16,
        .ticks = 32,
        .size = 0.8,
    });
    self.furrows(scene);
    // the butt goes for each foe anew
    self.met = .empty;
    shakes(scene, 4 + @as(u8, gain));
}

// what the butt meets in flight: a small one goes over him or far on by turns, a big one stops him
fn butts(self: *Gun, context: Context, upright: bool) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = player.gain;
    const feet = feet_of(player);
    const ahead: f32 = switch (player.dir) {
        .left, .right => ([3]f32{ 28, 26, 31 })[gain],
        .up => 29,
        .down => 15,
    };
    const zone: Zone = .lane(self.way, -6, ahead, 12);
    const stop: f32 = if (upright) big_stop_px_along else big_stop_px;
    const before_big: Zone = .lane(self.way, -6, @max(ahead, stop), 12);
    const met = self.met.count();
    var stopped = false;
    var struck: ?[2]f32 = null;
    for (0..scene.mobs.n) |i| {
        const small = foe.light(scene.mobs, i);
        if (!self.finds(scene, i, feet, if (small) zone else before_big)) continue;
        const over = small and self.met.count() % 2 == 0;
        const goes: f32 = if (over) -1 else 1;
        const went_in = self.takes(context, i, .{
            .harm = harm.leap[gain],
            .poise = 8,
            .weight = .light,
            .way = .{ self.way[0] * goes, self.way[1] * goes },
            .px = if (over) 40 else 52,
            .up = if (over) 30 else 20,
            .ticks = 34,
            .burns = gain == 2,
            .breaks = true,
        }, feet);
        if (went_in) struck = fixed.px_float(scene.mobs.feet(i));
        stopped = stopped or !small;
    }
    if (self.met.count() > met) {
        scene.juice.hit_stop = @min(scene.juice.hit_stop, butt_stop);
        shakes(scene, 2 * butt_stop);
    }
    if (struck) |at| {
        if (stopped or !self.more_ahead(scene, feet, ahead)) {
            self.din.met(scene, "ram_great", gain, at);
        } else self.din.met(scene, "ram", gain, at);
    }
    cuts(scene, zone.box(feet), harm.leap[gain], .light, &self.on_dummy);
    if (stopped) self.comes_down(scene);
}

// somebody it has not met stands in what is left of the leap
fn more_ahead(self: *const Gun, scene: Scene, feet: [2]f32, reach: f32) bool {
    const player = scene.player;
    const left = Leap.far[player.gain] - Leap.way(player.gain, player.mode_ticks);
    const zone: Zone = .lane(self.way, 0, reach + left, 12);
    return for (0..scene.mobs.n) |i| {
        if (self.finds(scene, i, feet, zone)) break true;
    } else false;
}

fn lands(self: *Gun, scene: Scene) void {
    const player = scene.player;
    const feet = feet_of(player);
    self.dust(scene, feet, 6);
    shakes(scene, 3);
    self.marks.halts(scene.tick);
    GunDin.lands(scene);
}

// torn all along the way he sets out on, it opens as he flies over it
fn furrows(self: *Gun, scene: Scene) void {
    // down the field the gun is seen end on: its butt is hardly ahead of him
    const ahead: f32 = if (self.way[1] > 0) 0 else breech_px;
    const at = off(self.leapt_from, self.way, ahead);
    const level = level_of(scene);
    const far = Leap.far[scene.player.gain] - breech_px;
    const seed = self.marks.leave(scene.tick, 0, .{
        .kind = .furrow,
        .at = at,
        .look = self.way,
        .level = level,
        .far = far,
        .life = furrow.opened,
    });
    if (level == 3) self.lights(scene, &furrow.fires(.{
        .at = .{ at[0], at[1] },
        .look = .{ self.way[0], self.way[1] },
        .long = far,
        .level = level,
    }, seed));
}

// a load a stage; what the stamp has left in the gun is there with the first of them
fn rides(self: *Gun, scene: Scene, ticks: u32) void {
    // a light pressed up there is none: it would shoot in place of the burst
    scene.player.buffered = .none;
    const gain = scene.player.gain;
    const feet = feet_of(scene.player);
    if (ticks == Ride.bites) {
        self.tears_up(scene, feet, gun_crown.mount[gain]);
        self.stand = .{ .at = feet, .level = level_of(scene), .bit = scene.tick };
    }
    const opened = Ride.stage_at(ticks, gain);
    if (opened == 0) return;
    const stage = @max(opened, self.loads);
    if (stage == self.stage) return;
    if (self.stand) |*stand| {
        stand.stage = stage;
        if (self.stage == 0) stand.ahead = ride.opens[stage - 1] - ride.opens[opened - 1];
    }
    self.stage = stage;
    self.loads = stage;
    self.loaded_at = scene.tick;
    GunDin.opens(scene, stage);
    shakes(scene, 2 + @as(u8, stage));
}

fn goes_off(self: *Gun, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = player.gain;
    const stage = @max(1, self.stage);
    const how: outburst.How = .{ .level = level_of(scene), .stage = stage };
    const reach = 47 * @as(f32, @floatCast(how.reach())) + 6;
    const nth: f32 = @floatFromInt(stage);
    const feet = feet_of(player);
    self.stage = stage;
    self.loads = 0;
    self.leaves(scene, .{ .kind = .burst, .at = feet, .level = how.level, .stage = stage });
    _ = self.strikes(context, .round(.{ 0, 0 }, reach, reach / 1.8), .{
        .harm = harm.burst[stage - 1],
        // down on his knees, the heavier the longer
        .poise = 4 * @as(u8, stage),
        .weight = if (stage == 3) .big else .light,
        .px = 20 + 8 * nth,
        .up = 16 + 5 * nth,
        .ticks = 34,
        .size = 0.7 + 0.15 * nth,
        .burns = gain == 2 and stage > 1,
        .breaks = true,
    });
    // it stands still a strip frame a stage, whatever weight its blows have
    if (scene.juice.hit_stop > 0) scene.juice.hit_stop = 2 * @as(u8, stage) + 1;
    if (stage == 3) {
        self.lights(scene, &outburst.fires(.{ feet[0], feet[1] }));
        scene.juice.impact = @max(scene.juice.impact, fight_hit.impact_ticks);
    }
    GunDin.goes_off(scene, stage);
    shakes(scene, 5 + 3 * @as(u8, stage));
}

// earth thrown up and the hole it leaves; at the third level it burns round it
fn tears_up(self: *Gun, scene: Scene, at: [2]f32, blow: gun_crown.Blow) void {
    self.leaves(scene, .{
        .kind = .crown,
        .at = at,
        .level = level_of(scene),
        .size = @floatCast(blow.size),
    });
    if (blow.hot) self.lights(scene, &gun_crown.stamp_fires(.{ at[0], at[1] }, blow));
}

fn lights(self: *Gun, scene: Scene, fires: []const gun_crown.Fire) void {
    for (fires) |fire| _ = self.marks.leave(scene.tick, fire.wait * 2, .{
        .kind = .burning,
        .at = .{ @floatCast(fire.at[0]), @floatCast(fire.at[1]) },
        .high = @floatCast(fire.high),
        .life = @intCast(fire.life),
    });
}

fn leaves(self: *Gun, scene: Scene, mark: Marks.Mark) void {
    _ = self.marks.leave(scene.tick, 0, mark);
}

fn dust(_: *Gun, scene: Scene, at: [2]f32, count: usize) void {
    scene.parts.burst(.dust, fixed.from_floats(at), 1, count, 1.0, 0.2);
}

fn shakes(scene: Scene, ticks: u8) void {
    scene.juice.shake = @max(scene.juice.shake, ticks);
}

test {
    _ = @import("test_gun.zig");
    _ = @import("test_gun_heard.zig");
    _ = Zone;
    _ = Marks;
    _ = InHands;
    _ = Breaths;
}
