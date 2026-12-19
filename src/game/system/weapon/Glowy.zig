//! Glowy in play: throw, recall, the way home, the catch and its cut (flight: Shots' glowy kind)

const fixed = @import("engine:fixed.zig");
const engine_particle = @import("engine:particle.zig");
const health = @import("../../player/health.zig");
const fight_shot = @import("../fight/shot.zig");
const input_control = @import("../../input/control.zig");
const combat = @import("../../fight/combat.zig");
const class = @import("../../fight/class.zig");
const Scene = @import("../Scene.zig");
const Shots = @import("../../entity/Shots.zig");
const Player = @import("../../Player.zig");
const system_fx_particle = @import("../fx/particle.zig");
const particle_kind = @import("../../fx/particle/kind.zig");
const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const vecmath = @import("engine:vecmath.zig");

const Context = @import("Context.zig");

const Glowy = @This();

// a light pressed at most this many ticks before the blade reaches the hand arms the catch's
// cut; one earlier misses it (the skill, the user 2026-12-13)
pub const cut_window = 8;
// px ahead of the hand the blade leaves it
pub const throw_lead = 8;
// level 2: the turn a tick the stick gives it going out (0.12 radians), and how far it bows the
// way home
const steer_turn = fixed.turn_of(0.12);
const home_bow = fixed.sub(0.6);
// px the thrown blade flies for one whole turn (the view draws the turns between); each half
// turn at speed, an edge whooshes past
pub const turn_px = 42;
const whoosh = fixed.sub(turn_px / 2);
// subpixels a tick it seems to fly at rest, so it still turns slowly
const idle = fixed.sub(0.6);
// subpixels a tick below which a turn makes no whoosh, and at which its pitch and gain are
// highest
const whoosh_from = fixed.sub(2);
const whoosh_top = fixed.sub(10);
const catch_glints = 5;

pub const Cut = enum { open, armed, missed };

/// the fire under the swing or spin sound `swing` by blade level (kb/design/weapons.txt weapon
/// sounds); null at level 1 and for every other sound
pub fn fire(scene: Scene, swing: recipe.Id) ?recipe.Id {
    const gain = scene.skilltree.blade_gain(.glowy);
    if (gain == 0) return null;
    const row: [2]recipe.Id = switch (swing) {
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
// subpixels flown so far plus the slow turn at rest; it stands while the blade is stuck in a body
flown: i32 = 0,

pub fn thrown(shots: *const Shots) ?usize {
    return for (shots.kind[0..shots.n], 0..) |kind, i| {
        if (kind == .glowy) break i;
    } else null;
}

/// in the air, as the shot's middle
pub fn hand(player: *const Player) @Vector(2, i32) {
    const up = Shots.specs.getPtrConst(.glowy).up;
    return player.feet_middle() - fixed.from_px(.{ 0, up });
}

/// the charged heavy throws the blade; it strikes nothing itself
pub fn blade(self: *Glowy, context: Context, box: ?[4]i32) ?[4]i32 {
    const scene = context.scene;
    const player = scene.player;
    const throwing = context.held == .glowy and player.mode == .attack and
        player.move == .charged;
    if (!throwing) return box;

    const spec = player.spec();
    const lets_go = box != null and player.mode_ticks == spec.windup and
        thrown(scene.shots) == null;
    if (lets_go) {
        const ahead = fixed.from_px(player.dir.way());
        const lead = fixed.scale(ahead, throw_lead * fixed.one);
        const damage = combat.leveled(
            spec.damage,
            scene.skilltree.blade_gain(.glowy),
        );
        fight_shot.shoot(scene, .glowy, .player, hand(scene.player) + lead, ahead, damage);
        self.* = .{};
    }
    return null;
}

/// while the blade flies the hands are bare: a light calls it home, or close to the hand arms
/// the catch's cut; the heavy, the parry and the spell do nothing, the roll goes on
pub fn bare(self: *Glowy, scene: Scene, press: combat.Press) combat.Press {
    // the press first: most ticks press nothing, and that needs no scan for the thrown blade
    switch (press) {
        .none, .roll => return press,
        .light, .heavy, .parry, .spell => {},
    }
    const i = thrown(scene.shots) orelse return press;
    if (press != .light) return .none;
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
pub fn step(self: *Glowy, context: Context, blade_box: ?[4]i32) void {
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
    const glowy = Shots.specs.getPtrConst(.glowy);
    const next_speed = Shots.speed_at(glowy, shots.age[i] +| 1);
    if (fixed.within(hand(scene.player), shots.pos[i], next_speed)) {
        return self.catch_it(scene, i);
    }

    const home = fixed.unit(to);
    const bow = if (steer) |way| fixed.scale(way, home_bow) else @Vector(2, i32){ 0, 0 };
    shots.dir[i] = fixed.unit_or(home + bow, home);
}

// by blade level (the user 2026-12-14: "the sword seems boring without such", "especially when
// leveled"); embers live long in a small pool: one every `ember_every` ticks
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

fn shed(scene: Scene, blade_box: [4]i32) void {
    if (scene.player.fighter() != .glowy) return;
    const box = fixed.box_to_float(blade_box);
    const parts = scene.parts;
    const each = sheds[scene.skilltree.blade_gain(.glowy)];
    const facing = scene.player.dir.ahead();
    const drift = facing * @as(@Vector(2, f32), @splat(flame_drift));
    const ember = each.ember_every > 0 and scene.player.mode_ticks % each.ember_every == 0;
    const total = each.glints + each.flames + @intFromBool(ember);
    const feet = fixed.to_float(scene.player.feet_middle());
    const reach_x = @max(@abs(box[0] - feet[0]), @abs(box[0] + box[2] - feet[0]));
    const reach_y = @max(@abs(box[1] - feet[1]), @abs(box[1] + box[3] - feet[1]));
    const far = vecmath.len(.{ reach_x, reach_y });
    for (0..total) |k| {
        const in_box = @Vector(2, f32){
            box[0] + parts.range(0, box[2]),
            box[1] + parts.range(0, box[3]),
        };
        // a point behind the body is mirrored in front of it: the blade sweeps the facing's side
        const any = vecmath.unit_or(in_box - feet, facing);
        const behind = @min(any[0] * facing[0] + any[1] * facing[1], 0);
        const out = any - facing * @as(@Vector(2, f32), @splat(2 * behind));
        const along = far * parts.range(edge_share[0], edge_share[1]);
        const edge = out * @as(@Vector(2, f32), @splat(along));
        const at = engine_particle.shifted(scene.player.feet_middle(), edge);
        const height = parts.range(blade_z[0], blade_z[1]);
        const kind: particle_kind.Id = kind: {
            if (k < each.glints) break :kind .glint;
            if (k < each.glints + each.flames) break :kind .flame;
            break :kind .ember;
        };
        const rise = if (kind == .glint) 0 else parts.range(flame_rise[0], flame_rise[1]);
        parts.emit(kind, at, height, .{ drift[0], drift[1], rise });
    }
}

fn spin(self: *Glowy, scene: Scene, i: usize) void {
    const shots = scene.shots;
    const spec = Shots.specs.getPtrConst(.glowy);
    const resting = shots.age[i] >= spec.speeds.len and !shots.homing(i);
    if (resting and shots.struck[i].count() > 0) return;
    if (scene.skilltree.blade_gain(.glowy) > 0 and shots.age[i] % trail_every == 0) {
        const rise = scene.parts.range(flame_rise[0], flame_rise[1]);
        scene.parts.emit(.flame, shots.ground(i), @floatFromInt(spec.up), .{ 0, 0, rise });
    }

    const speed = Shots.speed_at(spec, shots.age[i]);
    const before = @divFloor(self.flown, whoosh);
    // FIXME wpx: a blade resting unstuck spins flown up for good, i32 overflow after ~64 h;
    //   fix: @mod by the whoosh and turn period (10752 is a multiple of both)
    self.flown += speed + idle;
    if (speed < whoosh_from or @divFloor(self.flown, whoosh) == before) return;

    // a float temporary: the whoosh's gain and pitch curve
    const over: f32 = @floatFromInt(@min(speed, whoosh_top) - whoosh_from);
    const share = over / (whoosh_top - whoosh_from);
    const gain: u8 = @intFromFloat(@round(Mixer.full * (0.45 + 0.55 * share)));
    const pitch: i8 = @intFromFloat(@round(-40 + 90 * share));
    const x = shots.pos[i][0];
    scene.play_pitched(.glowy_spin, x, gain, pitch);
    if (fire(scene, .glowy_spin)) |burning| {
        scene.play_pitched(burning, x, gain, pitch);
    }
}

// `one` long, null when let go
fn stick(scene: Scene) ?@Vector(2, i32) {
    const x: i32 = input_control.axis(scene.held, .empty, .left, .right);
    const y: i32 = input_control.axis(scene.held, .empty, .up, .down);
    if (x == 0 and y == 0) return null;
    return fixed.unit(.{ x, y });
}

// FIXME wpx: the cross product inline; fix: fixed.cross(dir, way)
// `dir` turned toward `way` (both `one` long) by at most the turn `most`
fn turned(dir: @Vector(2, i32), way: @Vector(2, i32), most: @Vector(2, i32)) @Vector(2, i32) {
    if (fixed.dot(dir, way) >= @as(i64, most[0]) * fixed.one) return way;
    const cross = @as(i64, dir[0]) * way[1] - @as(i64, dir[1]) * way[0];
    const side: i32 = if (cross < 0) -1 else 1;
    return fixed.unit(fixed.rotate(dir, most * @Vector(2, i32){ 1, side }));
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
    var left = fixed.distance(hand(scene.player), shots.pos[i]);
    var age = shots.age[i];
    for (0..cut_window) |_| {
        age +|= 1;
        left -= Shots.speed_at(Shots.specs.getPtrConst(.glowy), age);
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
    system_fx_particle.burst_off(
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
        const full = health.in_parts(scene.skilltree.vessel);
        const back = health.in_parts(class.spec(.glowy, .charged).stamina);
        scene.vitals.stamina = @min(full, scene.vitals.stamina + back);
    } else if (player.mode != .roll) start(scene, .caught);
}

// out of the hand's catch: the cut's blade comes out at once
fn start(scene: Scene, move: combat.Move) void {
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
