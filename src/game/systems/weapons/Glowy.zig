//! Glowy in play: the boomerang throw, the recall, the way home, the catch and its cut
// kb/design/weapons.txt Glowy; the flight is Shots' glowy kind

const std = @import("std");
const fight_shots = @import("../fight/shots.zig");
const input_controls = @import("../../input/controls.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_classes = @import("../../fight/classes.zig");
const Scene = @import("../Scene.zig");
const EntitiesShots = @import("../../entities/Shots.zig");
const Player = @import("../../Player.zig");
const fx_particles = @import("../fx/particles.zig");
const fx_particles_kinds = @import("../../fx/particles/kinds.zig");
const recipes = @import("recipes");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const engine_vecmath = @import("engine:vecmath.zig");

const Bite = @import("Bite.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");

const Glowy = @This();

// a light pressed at most this many ticks before the blade reaches the hand arms the catch's
// cut; one pressed earlier on its way home misses the cut this time (the skill, the user
// 2026-12-13)
pub const cut_window = 8;
// px ahead of the hand the blade leaves it
pub const throw_lead = 8;
// level 2: radians a tick the stick turns it going out, and how far it bows the way home
const steer_turn = 0.12;
const home_bow = 0.6;
// px the thrown blade flies for one whole turn (the view draws the turns between); each half
// turn at speed, an edge whooshes past
pub const turn_px = 42;
const whoosh_px = turn_px / 2;
// px a tick it seems to fly at rest, so it still turns slowly
const idle_px = 0.6;
// px a tick below which a turn makes no whoosh, and at which its pitch and gain are highest
const whoosh_from = 2;
const whoosh_top = 10;
// glints the hand throws off as it catches the blade
const catch_glints = 5;

pub const Cut = enum { open, armed, missed };

/// the fire burning under Glowy's swing or spin sound `swing` at its blade level
/// (kb/design/weapons.txt weapon sounds), null at level 1 and for every other sound
pub fn fire(scene: Scene, swing: recipes.Id) ?recipes.Id {
    const gain = scene.skilltree.blade_gain(.glowy);
    if (gain == 0) return null;
    const row: [2]recipes.Id = switch (swing) {
        .swing_glowy => .{ .glowy_fire_swing_2, .glowy_fire_swing_3 },
        .glowy_flick => .{ .glowy_fire_flick_2, .glowy_fire_flick_3 },
        .glowy_whirl => .{ .glowy_fire_whirl_2, .glowy_fire_whirl_3 },
        .glowy_late => .{ .glowy_fire_late_2, .glowy_fire_late_3 },
        .glowy_throw => .{ .glowy_fire_throw_2, .glowy_fire_throw_3 },
        .glowy_spin => .{ .glowy_fire_spin_2, .glowy_fire_spin_3 },
        else => return null,
    };
    return row[gain - 1];
}

catch_cut: Cut = .open,
// px flown so far plus the slow turn at rest; it stands while the blade is stuck in a body
flown: f32 = 0,

pub fn bite(_: *Glowy, _: Context, base: u16, _: ?usize, _: @Vector(2, f32)) Bite {
    return .{ .damage = base };
}
pub fn cut(_: *Glowy, _: Context, _: Blow) void {}
pub fn landed(_: *Glowy, _: Context, _: [4]f32) void {}
pub fn after_mobs(_: *Glowy, _: Context) void {}

/// the blade in flight, null while it is in the hand
pub fn thrown(shots: *const EntitiesShots) ?usize {
    return for (shots.kind[0..shots.n], 0..) |kind, i| {
        if (kind == .glowy) break i;
    } else null;
}

/// the hand the blade flies home to, in the air as the shot's middle
pub fn hand(player: *const Player) @Vector(2, f32) {
    const feet = player.feet_middle();
    return .{ feet[0], feet[1] - EntitiesShots.specs.get(.glowy).up };
}

/// the charged heavy throws the blade as its blade would come out; it strikes nothing itself
pub fn blade(self: *Glowy, context: Context, box: ?[4]f32) ?[4]f32 {
    const scene = context.scene;
    const player = scene.player;
    const throwing = player.fighter() == .glowy and player.mode == .attack and
        player.move == .charged;
    if (!throwing) return box;

    const lets_go = box != null and player.mode_ticks == player.spec().windup and
        thrown(scene.shots) == null;
    if (lets_go) {
        const ahead = player.dir.ahead();
        const lead: @Vector(2, f32) = @splat(throw_lead);
        const damage = fight_combat.leveled(
            player.spec().damage,
            scene.skilltree.blade_gain(.glowy),
        );
        fight_shots.shoot(scene, .glowy, .player, hand(scene.player) + ahead * lead, ahead, damage);
        self.* = .{};
    }
    return null;
}

/// while the blade flies the hands are bare: a light calls it home, or close to the hand arms
/// the catch's cut; the heavy, the parry and the spell do nothing, the roll goes on
pub fn bare(self: *Glowy, scene: Scene, press: fight_combat.Press) fight_combat.Press {
    const i = thrown(scene.shots) orelse return press;
    switch (press) {
        .none, .roll => return press,
        .light => {},
        .heavy, .parry, .spell => return .none,
    }
    const shots = scene.shots;
    if (!shots.homing(i)) {
        shots.recall(i);
        scene.play_at(.glowy_recall, shots.pos[i][0]);
        return .none;
    }
    if (self.catch_cut == .open) self.catch_cut = if (near_hand(scene, i)) .armed else .missed;
    return .none;
}

/// the homing blade turns to the hand, caught once it would reach it this tick; from level 2
/// the stick steers it: going out it turns toward the stick, homing it bows that way
pub fn step(self: *Glowy, context: Context, blade_box: ?[4]f32) void {
    const scene = context.scene;
    if (blade_box) |box| shed(scene, box);
    const i = thrown(scene.shots) orelse return;
    self.spin(scene, i);
    const shots = scene.shots;
    const steer = if (scene.skilltree.has_class_rule(.glowy)) stick(scene) else null;
    if (!shots.homing(i)) {
        if (steer) |way| shots.dir[i] = turned(shots.dir[i], way, steer_turn);
        return;
    }
    const to = hand(scene.player) - shots.pos[i];
    const left = std.math.hypot(to[0], to[1]);
    const next_speed = EntitiesShots.speed_at(EntitiesShots.specs.get(.glowy), shots.age[i] +| 1);
    if (left <= next_speed) return self.catch_it(scene, i);

    const home = to / @as(@Vector(2, f32), @splat(left));
    const bend: f32 = if (steer != null) home_bow else 0;
    const bow = (steer orelse home) * @as(@Vector(2, f32), @splat(bend));
    shots.dir[i] = engine_vecmath.unit_or(home + bow, home);
}

// what the swinging blade sheds each tick it is out, by blade level (the user 2026-12-14: "the
// sword seems boring without such", "especially when leveled"): the lamp's light glints, the
// drawn lamp licks of flame and an ember now and then, the fire swift far more of both; fire
// rises up the screen; embers live long in a small pool: one every `ember_every` ticks
const Shed = struct { glints: u8 = 0, flames: u8 = 0, ember_every: u8 = 0 };
const sheds = [3]Shed{
    .{ .glints = 2 },
    .{ .glints = 1, .flames = 4, .ember_every = 2 },
    .{ .glints = 1, .flames = 8, .ember_every = 1 },
};
// px above the ground the blade passes, the share of the box's far reach the edge sweeps
// (the fire rides the edge, not the haft), px a tick fire rises and drifts with the swing
const blade_z = [2]f32{ 6, 16 };
const edge_share = [2]f32{ 0.65, 1 };
const flame_rise = [2]f32{ 0.3, 0.8 };
const flame_drift = 0.35;
// the thrown blade trails a lick of flame every this many ticks from level 2
const trail_every = 2;

fn shed(scene: Scene, box: [4]f32) void {
    if (scene.player.fighter() != .glowy) return;
    const parts = scene.parts;
    const each = sheds[scene.skilltree.blade_gain(.glowy)];
    const facing = scene.player.dir.ahead();
    const drift = facing * @as(@Vector(2, f32), @splat(flame_drift));
    const ember = each.ember_every > 0 and scene.player.mode_ticks % each.ember_every == 0;
    const total = each.glints + each.flames + @intFromBool(ember);
    const feet = scene.player.feet_middle();
    const reach_x = @max(@abs(box[0] - feet[0]), @abs(box[0] + box[2] - feet[0]));
    const reach_y = @max(@abs(box[1] - feet[1]), @abs(box[1] + box[3] - feet[1]));
    const far = std.math.hypot(reach_x, reach_y);
    for (0..total) |k| {
        const in_box = @Vector(2, f32){
            box[0] + parts.range(0, box[2]),
            box[1] + parts.range(0, box[3]),
        };
        // a point behind the body is mirrored in front of it: the blade sweeps the facing's side
        const any = engine_vecmath.unit_or(in_box - feet, facing);
        const behind = @min(any[0] * facing[0] + any[1] * facing[1], 0);
        const out = any - facing * @as(@Vector(2, f32), @splat(2 * behind));
        const along = far * parts.range(edge_share[0], edge_share[1]);
        const edge = out * @as(@Vector(2, f32), @splat(along));
        const at = [2]f32{ feet[0] + edge[0], feet[1] + edge[1] };
        const height = parts.range(blade_z[0], blade_z[1]);
        const kind: fx_particles_kinds.Id = kind: {
            if (k < each.glints) break :kind .glint;
            if (k < each.glints + each.flames) break :kind .flame;
            break :kind .ember;
        };
        const rise = if (kind == .glint) 0 else parts.range(flame_rise[0], flame_rise[1]);
        parts.emit(kind, at, height, .{ drift[0], drift[1], rise });
    }
}

// the blade turns as it flies; each half turn at speed whooshes past, higher and louder the faster
fn spin(self: *Glowy, scene: Scene, i: usize) void {
    const shots = scene.shots;
    const spec = EntitiesShots.specs.get(.glowy);
    const resting = shots.age[i] >= spec.speeds.len and !shots.homing(i);
    if (resting and shots.struck[i].count() > 0) return;
    if (scene.skilltree.blade_gain(.glowy) > 0 and shots.age[i] % trail_every == 0) {
        const ground = [2]f32{ shots.pos[i][0], shots.pos[i][1] + spec.up };
        const rise = scene.parts.range(flame_rise[0], flame_rise[1]);
        scene.parts.emit(.flame, ground, spec.up, .{ 0, 0, rise });
    }

    const speed = EntitiesShots.speed_at(spec, shots.age[i]);
    const before = @floor(self.flown / whoosh_px);
    self.flown += speed + idle_px;
    if (speed < whoosh_from or @floor(self.flown / whoosh_px) == before) return;

    const share = std.math.clamp((speed - whoosh_from) / (whoosh_top - whoosh_from), 0, 1);
    const gain: u8 = @intFromFloat(@round(EngineAudioMixer.full * (0.45 + 0.55 * share)));
    const pitch: i8 = @intFromFloat(@round(-40 + 90 * share));
    scene.play_pitched(.glowy_spin, shots.pos[i][0], gain, pitch);
    if (fire(scene, .glowy_spin)) |burning| {
        scene.play_pitched(burning, shots.pos[i][0], gain, pitch);
    }
}

// the stick held this tick as a unit vector, null when let go
fn stick(scene: Scene) ?@Vector(2, f32) {
    const x: f32 = @floatFromInt(input_controls.axis(scene.held, .empty, .left, .right));
    const y: f32 = @floatFromInt(input_controls.axis(scene.held, .empty, .up, .down));
    if (x == 0 and y == 0) return null;
    return engine_vecmath.unit_or(.{ x, y }, .{ x, y });
}

// `dir` turned toward `way` by at most `most` radians
fn turned(dir: @Vector(2, f32), way: @Vector(2, f32), most: f32) @Vector(2, f32) {
    const cross = dir[0] * way[1] - dir[1] * way[0];
    const dot = dir[0] * way[0] + dir[1] * way[1];
    const angle = std.math.clamp(std.math.atan2(cross, dot), -most, most);
    const c = @cos(angle);
    const s = @sin(angle);
    return .{ dir[0] * c - dir[1] * s, dir[0] * s + dir[1] * c };
}

/// a respawn puts the blade back in the hand
pub fn reset(self: *Glowy, context: Context) void {
    const scene = context.scene;
    if (thrown(scene.shots)) |i| scene.shots.kill(i);
    self.* = .{};
}

// whether it reaches the hand within the cut window, flying on at its speeds
fn near_hand(scene: Scene, i: usize) bool {
    const shots = scene.shots;
    const to = hand(scene.player) - shots.pos[i];
    var left = std.math.hypot(to[0], to[1]);
    var age = shots.age[i];
    for (0..cut_window) |_| {
        age +|= 1;
        left -= EntitiesShots.speed_at(EntitiesShots.specs.get(.glowy), age);
        if (left <= 0) return true;
    }
    return false;
}

// caught armed it goes straight into the cut and the throw's stamina comes back; caught plain
// it costs a short recovery (a roll runs on); in another class, a morph or a hop it only lands
fn catch_it(self: *Glowy, scene: Scene, i: usize) void {
    const at = scene.shots.pos[i][0];
    scene.shots.kill(i);
    const cut_armed = self.catch_cut == .armed;
    self.catch_cut = .open;
    const player = scene.player;
    const busy = player.mode == .morph or player.ledge_hop != null or scene.grip.* != null;
    const cuts = cut_armed and player.fighter() == .glowy and !busy;
    scene.play_at(if (cuts) .glowy_catch_cut else .glowy_catch, at);
    fx_particles.burst_off(
        scene.parts,
        .glint,
        hand(scene.player),
        player.feet_middle()[1],
        catch_glints,
        0.7,
    );
    if (player.fighter() != .glowy or busy) return;
    if (cuts) {
        start(scene, .catch_cut);
        const full: f32 = @floatFromInt(scene.skilltree.vessel);
        const back = fight_classes.spec(.glowy, .charged).stamina;
        scene.vitals.stamina = @min(full, scene.vitals.stamina + back);
    } else if (player.mode != .roll) start(scene, .caught);
}

// the player's move begins here, out of the hand's catch: the cut's blade comes out at once
fn start(scene: Scene, move: fight_combat.Move) void {
    const player = scene.player;
    player.set_mode(.attack);
    player.move = move;
    player.mode_ticks = player.spec().windup;
    player.hold = false;
    player.landed = false;
    player.buffered = .none;
    scene.swing.* = .{};
    scene.edge.started(.glowy, move);
}
