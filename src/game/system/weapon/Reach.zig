//! Shepherd's Reach in play: the point's hold off, run, bell, rake (kb/design/weapons.txt)

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../fight/combat.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Scene = @import("../Scene.zig");
const system_fx_particle = @import("../fx/particle.zig");
const Knocks = @import("Knocks.zig");
const Status = @import("../../entity/Status.zig");
const sound = @import("../player/sound.zig");
const Wellchain = @import("Wellchain.zig");
const fight_weapon_reach = @import("../../fight/weapon/reach.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const recipe = @import("recipe");
const quick = @import("engine:quick.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Player = @import("../../Player.zig");
const wield = @import("../../player/wield.zig");
const BladeBeat = @import("../../art/weapon/BladeBeat.zig");
const herdpole = @import("../../art/weapon/reach/herdpole.zig");
const Hang = @import("../../art/weapon/reach/Hang.zig");
const reach_streak = @import("../../art/weapon/reach/streak.zig");
const reach_beats = @import("../../art/weapon/reach/beats.zig");
const Rounds = reach_beats.Rounds;
const Flock = @import("Reach/Flock.zig");
const reach_din = @import("Reach/din.zig");

const Bite = @import("Bite.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");

const Reach = @This();

/// what hangs on the pole
hang: Hang = .{},
flock: Flock = .{},
/// the last thrust or fall, to be drawn
streak: Streak = .{},
// the flock this blow calls, and whether the run has called its own
called: bool = false,

pub const Streak = struct {
    /// where his feet were, px on the land
    at: [2]f32 = @splat(0),
    dir: SheetStrip.Dir = .right,
    id: reach_beats.Id = .low,
    level: u2 = 0,
    ticks: u16 = reach_streak.lasts * BladeBeat.film_ticks,

    pub fn live(self: Streak) bool {
        return self.ticks < reach_streak.lasts * BladeBeat.film_ticks;
    }
};

/// the held heavy strikes where its pole is drawn in this tick; every other blow keeps its box
pub fn blade(self: *Reach, context: Context, box: ?[4]i32) ?[4]i32 {
    const player = context.scene.player;
    const rounds = context.held == .reach and player.mode == .attack and player.move == .charged;
    if (!rounds) return box;
    const passed = player.mode_ticks -% Rounds.windup;
    if (passed >= Rounds.active) return null;
    if (Rounds.starts(passed)) {
        context.scene.swing.mobs = .empty;
        context.scene.swing.landed = false;
        self.called = false;
    }
    if (!Rounds.at(passed).strikes) return null;
    return swept(player.dir, passed, fixed.px(player.feet_middle()), player.gain);
}

// px from the middle the pole strikes from: nearer in is his own arm
const near_in = 10;

/// the px the pole passes in tick `passed` of its rounds, round his feet
pub fn swept(
    dir: SheetStrip.Dir,
    passed: u32,
    feet: @Vector(2, i32),
    level: u2,
) [4]i32 {
    const reach: f32 = @floatFromInt(fight_weapon_reach.round_reach[level]);
    const view: reach_beats.View = .of(dir);
    const flat: f32 = @floatCast(Rounds.flat(view));
    const now = Rounds.at(passed);
    var low = [2]f32{ 1000, 1000 };
    var high = [2]f32{ -1000, -1000 };
    for ([_]f64{ now.degrees - now.fast, now.degrees }) |degrees| {
        const turn = std.math.degreesToRadians(@as(f32, @floatCast(degrees + view.base())));
        const mirror: f32 = if (dir == .left) -1 else 1;
        const way = [2]f32{ quick.cos(turn) * mirror, quick.sin(turn) * flat };
        for ([_]f32{ near_in, reach }) |out| for (&low, &high, way) |*l, *h, w| {
            l.* = @min(l.*, w * out);
            h.* = @max(h.*, w * out);
        };
    }
    const thick = 3;
    const from = @Vector(2, i32){ @intFromFloat(low[0]), @intFromFloat(low[1]) };
    const to = @Vector(2, i32){ @intFromFloat(high[0]), @intFromFloat(high[1]) };
    const corner = feet + from - @Vector(2, i32){ thick, thick };
    const size = to - from + @Vector(2, i32){ 2 * thick, 2 * thick };
    return .{ corner[0], corner[1], size[0], size[1] };
}

/// a Reach blow landed on mob i: a thrust holds a light one off at the point, the run throws
/// it aside, the bell makes it annoying, the rake catches it; a heavy one is only struck, and
/// a heavy or the rake landed on it hops back out after
pub fn cut(self: *Reach, context: Context, blow: Blow) void {
    if (!blow.went_in) return;
    const scene = context.scene;
    const knocks = context.knocks;
    const i = blow.mob;
    if (bell_under(scene)) |bell| scene.play_at(bell, scene.mobs.middle(i)[0]);
    const light = scene.mobs.row(i).heft == .small;
    const hopping = scene.player.move == .heavy or scene.player.move == .heavy2 or
        scene.player.move == .charged;
    if (hopping and !light) scene.player.niche.hops_back = true;
    switch (scene.player.move) {
        .light1, .light2, .light3, .roll_attack, .sprint_attack => if (light) hold_off(
            scene,
            knocks,
            i,
        ),
        .reach_run => if (light) aside(scene, knocks, i),
        .heavy, .heavy2 => draw_onto(scene, i, stacks(scene)),
        .charged => self.struck_round(context, i, light),
        else => {},
    }
    self.calls(scene);
}

// each round knocks a light one a step out on its own side; the blow makes it annoying
fn struck_round(_: *Reach, context: Context, i: usize, light: bool) void {
    const scene = context.scene;
    if (last_blow(scene.player)) return draw_onto(scene, i, stacks(scene));
    // one stop a round is enough, and none that breaks the turn
    scene.juice.hit_stop = @min(scene.juice.hit_stop, later_stop);
    scene.juice.impact = @min(scene.juice.impact, later_stop);
    if (!light or !scene.mobs.alive(i)) return;
    const off = scene.mobs.middle(i) - scene.player.feet_middle();
    // to the rim and no farther: the last blow has to find it there
    const gap = @max(0, rim(scene.player) - fixed.len(off));
    const push = @min(round_knock, Mobs.push_for(gap));
    context.knocks.hurl(scene, i, fixed.unit(off), push, harm_of(scene));
}

const round_knock = fixed.sub(1.6);

// subpixels from his feet to a small one's middle where the blow that ends the rounds still has it
fn rim(player: *const Player) i32 {
    const long: f32 = @floatFromInt(fight_weapon_reach.round_reach[player.gain]);
    const flat: f32 = @floatCast(Rounds.flat(.of(player.dir)));
    const ahead = if (player.dir == .left or player.dir == .right) long else long * flat;
    return fixed.from_float(ahead) - fight_weapon_reach.bay_short * fixed.one;
}

// the tick a blow that calls them is over
fn is_spent(player: *const Player) bool {
    if (player.move == .charged) return player.mode_ticks == Rounds.windup + Rounds.active;
    const id = fight_weapon_reach.beats_of(player.move) orelse return false;
    switch (id) {
        .low, .rising => return false,
        .long, .run_out, .heavy, .spring => {},
    }
    const strikes = reach_beats.of(id, .side).strikes();
    return player.mode_ticks == strikes.from + strikes.ticks;
}

fn last_blow(player: *const Player) bool {
    return player.move == .charged and player.mode_ticks >= Rounds.windup + Rounds.blow_at;
}

// the bell rang on somebody: once a blow they come; nobody hit, nobody comes
fn calls(self: *Reach, scene: Scene) void {
    const player = scene.player;
    const beats = fight_weapon_reach.beats_of(player.move);
    const held_blow = player.move == .reach_run or last_blow(player);
    if (beats == null and !held_blow) return;
    if (self.called) return;
    self.called = true;
    const unbeaten: Flock.Call = if (player.move == .reach_run) .light else .held;
    const kind: Flock.Call = if (beats) |id| switch (id) {
        .low, .rising => return self.flock.gathers(scene, player.gain, id == .rising),
        .long, .run_out => .light,
        .heavy, .spring => .heavy,
    } else unbeaten;
    self.flock.call(scene, kind, player.gain, @max(1, player.spec().damage / 3));
}

const later_stop = 1;

/// what a Reach blow sounds on a mob: the thrust drives the point in, the run shoulders with
/// the haft, the heavies ring the crook's bell by blade level, the rake's crook catches; null
/// for the jabs (the class's own hit)
pub fn bite(_: *Reach, context: Context, base: u16, _: ?usize, _: @Vector(2, i32)) Bite {
    const player = context.scene.player;
    // the rounds only drive them out: what they fell hears no bell
    const rounds = player.move == .charged and !last_blow(player);
    const damage = if (rounds) @max(1, base / 10) else base;
    return .{ .damage = damage, .sound = hit_sound(context.scene) };
}

fn hit_sound(scene: Scene) ?recipe.Id {
    return switch (scene.player.move) {
        .light3, .sprint_attack, .riposte => .reach_pierce,
        .reach_run => .reach_shove,
        .heavy, .heavy2 => bells[scene.skilltree.blade_gain(.reach)],
        .charged => if (last_blow(scene.player))
            bells[scene.skilltree.blade_gain(.reach)]
        else
            .reach_catch,
        else => null,
    };
}

const bells = [3]recipe.Id{ .reach_bell_1, .reach_bell_2, .reach_bell_3 };

// the bell struck smaller under every other Reach blow on a mob, by blade level: a tap under
// the jabs, the run and the rake's catch, a ring under the thrusts; null under the heavies
// (their own bell)
fn bell_under(scene: Scene) ?recipe.Id {
    const level = scene.skilltree.blade_gain(.reach);
    return switch (scene.player.move) {
        .light1, .light2, .roll_attack, .reach_run, .charged => taps[level],
        .light3, .sprint_attack, .riposte => rings[level],
        else => null,
    };
}

pub const taps = [3]recipe.Id{ .reach_tap_1, .reach_tap_2, .reach_tap_3 };
pub const rings = [3]recipe.Id{ .reach_ring_1, .reach_ring_2, .reach_ring_3 };

fn stacks(scene: Scene) u3 {
    return @as(u3, scene.skilltree.blade_gain(.reach)) + 1;
}

/// mob i draws the others onto it: `count` stacks, dropping one every stack's time
fn draw_onto(scene: Scene, i: usize, count: u3) void {
    if (!scene.mobs.alive(i)) return;
    const each = Status.rules.get(.annoying).ticks;
    for (1..@as(usize, count) + 1) |k| {
        scene.statuses.add(.mob(i), .annoying, each * @as(u16, @intCast(k)), count);
    }
}

// thrown straight back until its near side stands at the point's end
fn hold_off(scene: Scene, knocks: *Knocks, i: usize) void {
    const way = fixed.from_px(scene.player.dir.way());
    const want = scene.player.spec().reach - fight_weapon_reach.bay_short;
    const out = Wellchain.out_to(scene, scene.mobs.body_of(i));
    const gap = (want - out) * fixed.one;
    if (gap <= 0) return;
    knocks.hurl(scene, i, way, Mobs.push_for(gap), harm_of(scene));
}

// out of the run's way to the side it stands on, leaning ahead; with Black sheep (the level 3
// node) the herd turns on it behind the player
fn aside(scene: Scene, knocks: *Knocks, i: usize) void {
    const ahead = fixed.from_px(scene.player.dir.way());
    const off = scene.mobs.middle(i) - scene.player.feet_middle();
    const side: i32 = if (fixed.dot(.{ -ahead[1], ahead[0] }, off) >= 0) 1 else -1;
    const out = @Vector(2, i32){ -ahead[1] * side, ahead[0] * side };
    const lean = fixed.hundredths(ahead, fight_weapon_reach.aside_ahead);
    const way = fixed.unit(out + lean);
    knocks.hurl(scene, i, way, fight_weapon_reach.aside_knock, harm_of(scene));
    if (scene.skilltree.has_class_art(.reach)) draw_onto(scene, i, 1);
}

fn harm_of(scene: Scene) u16 {
    return Knocks.slam_harm(scene.player.spec().damage);
}

/// after the blade's hits: the flock runs on, the bell swings, the run stops short of a heavy
/// body, a heavy that met a heavy body hops back out of reach
pub fn step(self: *Reach, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    self.flock.step(scene, context.knocks);
    if (self.streak.live()) self.streak.ticks += 1;
    if (context.held != .reach) return;
    self.swings(scene);
    if (player.mode != .attack) {
        self.called = false;
        return;
    }
    if (player.mode_ticks <= 1 and player.move != .reach_run) self.called = false;
    if (player.move == .reach_run and heavy_ahead(scene)) {
        player.move = .run_hop;
        player.mode_ticks = 0;
        player.hold = false;
        player.niche.run_ticks = 0;
        player.niche.hops_back = true;
    }

    if (is_spent(player) and !self.called) reach_din.rattle(scene, player.gain);
    const spec = player.spec();
    if (player.move == .charged) self.whooshes(scene, player.mode_ticks -% Rounds.windup);

    const hop = player.hop_back(spec, scene.solid) orelse return;
    if (hop == 0) scene.sounds.insert(.reach_hop);
    if (hop + 1 == combat.back_hop_ticks) land(scene);
}

// a body the run cannot throw aside within `bump_px` ahead of the feet, before it touches
fn heavy_ahead(scene: Scene) bool {
    const gap: @Vector(2, i32) = @splat(fight_weapon_reach.bump_px);
    const box = fixed.stretched(scene.player.feet(), scene.player.dir.way() * gap);
    const mobs = scene.mobs;
    for (0..mobs.n) |i| {
        if (!mobs.alive(i) or mobs.row(i).heft == .small) continue;
        if (fixed.overlaps(box, mobs.body_of(i))) return true;
    }
    return false;
}

// both feet come down together out of the hop
fn land(scene: Scene) void {
    sound.step_sound(scene, 0, Mixer.full);
    scene.sounds.insert(.reach_land);
    system_fx_particle.kick_up_ground(
        scene.parts,
        scene.wetness,
        scene.player.feet_middle(),
        0,
        std.math.pi,
        landing_dust,
    );
}

const landing_dust = 3;

// pitch each round whooshes higher than the one before
const round_pitch = 4;

fn whooshes(_: *Reach, scene: Scene, passed: u32) void {
    if (passed >= Rounds.active) return;
    const now = Rounds.at(passed);
    if (passed > 0 and Rounds.starts(passed)) {
        scene.sounds.put(.reach_rake, Mixer.full, 0, @as(i8, @intCast(now.round)) * round_pitch);
    }
    // low it tears the ground, high it only goes through the air
    if (now.round > 1 or passed % 3 != 0) return;
    const box = swept(scene.player.dir, passed, fixed.px(scene.player.feet_middle()), 0);
    const at = fixed.from_px(.{ box[0] + @divTrunc(box[2], 2), box[1] + @divTrunc(box[3], 2) });
    system_fx_particle.kick_up_ground(scene.parts, scene.wetness, at, 0, std.math.pi, 1);
}

// the bell and the ribbon follow the fist, a thrust or a fall leaves its light
fn swings(self: *Reach, scene: Scene) void {
    const player = scene.player;
    if (!wield.is_drawn(player)) return;
    const feet = fixed.px_float(player.feet_middle());
    const side: f32 = if (player.dir == .left) -1 else 1;
    const view: reach_beats.View = .of(player.dir);
    if (player.mode == .attack) if (fight_weapon_reach.drawn(player.move, view)) |beats| {
        if (player.mode_ticks == beats.strikes().from) self.streak = .{
            .at = feet,
            .dir = player.dir,
            .id = fight_weapon_reach.beats_of(player.move).?,
            .level = player.gain,
            .ticks = 0,
        };
    };
    if (scene.tick % BladeBeat.film_ticks != 0) return;
    const hold = held(player);
    const pole: herdpole.Seen = .{
        .level = player.gain,
        .degrees = hold.degrees,
        .front = hold.pole.front,
        .share = hold.pole.share,
        .turned = hold.pole.turned,
        .hang = &self.hang,
    };
    const fist = [2]f32{
        feet[0] * side + @as(f32, @floatCast(hold.hand[0])),
        feet[1] + @as(f32, @floatCast(hold.hand[1])),
    };
    self.hang.step(player.gain, fist, narrow(herdpole.eye(pole)), narrow(herdpole.knot(pole)), 1);
}

const Held = struct { degrees: f64, hand: [2]f64, pole: wield.Pole };

fn held(player: *const Player) Held {
    if (wield.shown(player)) |blow| if (blow.pole) |pole| {
        return .{ .degrees = blow.degrees, .hand = blow.hand, .pole = pole };
    };
    const rest = wield.at_rest(player);
    return .{ .degrees = rest.degrees, .hand = rest.hand, .pole = rest.pole.? };
}

fn narrow(at: [2]f64) [2]f32 {
    return .{ @floatCast(at[0]), @floatCast(at[1]) };
}
