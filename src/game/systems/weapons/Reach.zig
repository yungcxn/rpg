//! Shepherd's Reach in play: the point's hold off, the run, the bell, the rake
// kb/design/weapons.txt

const std = @import("std");
const fight_combat = @import("../../fight/combat.zig");
const EntitiesMobs = @import("../../entities/Mobs.zig");
const Scene = @import("../Scene.zig");
const fx_particles = @import("../fx/particles.zig");
const Knocks = @import("Knocks.zig");
const EntitiesStatus = @import("../../entities/Status.zig");
const audio_player_sounds = @import("../audio/player_sounds.zig");
const Wellchain = @import("Wellchain.zig");
const fight_weapons_reach = @import("../../fight/weapons/reach.zig");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const recipes = @import("recipes");

const Bite = @import("Bite.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");

const Reach = @This();

// the light mobs the rake has caught this round
caught: EntitiesMobs.Set = .empty,

pub fn landed(_: *Reach, _: Context, _: [4]f32) void {}
pub fn after_mobs(_: *Reach, _: Context) void {}
pub fn reset(_: *Reach, _: Context) void {}

/// the rake strikes by the slice it passes this tick, as wide as the blade level's ring; every
/// other blow keeps its box
pub fn blade(self: *Reach, context: Context, box: ?[4]f32) ?[4]f32 {
    const scene = context.scene;
    const player = scene.player;
    const no_rake = box == null or player.fighter() != .reach or player.move != .charged;
    if (no_rake) return box;
    const passed = player.mode_ticks - player.spec().windup;
    if (passed == 0) self.caught = .empty;
    const radius = fight_weapons_reach.rake_reach[scene.skilltree.blade_gain(.reach)];
    const mid = player.feet_middle();
    var low = mid;
    var high = mid;
    for ([_]f32{ rake_angle(scene, passed), rake_angle(scene, passed + 1) }) |angle| {
        const tip = @Vector(2, f32){ mid[0] + @cos(angle) * radius, mid[1] + @sin(angle) * radius };
        low = @min(low, tip);
        high = @max(high, tip);
    }
    return .{ low[0], low[1], high[0] - low[0], high[1] - low[1] };
}

// the rake's angle `n` ticks into its rounds about the feet, from the facing back to it each
fn rake_angle(scene: Scene, passed: u32) f32 {
    const active: f32 = @floatFromInt(scene.player.spec().active);
    const share = @as(f32, @floatFromInt(passed)) / active;
    return scene.player.dir.angle() + std.math.tau * fight_weapons_reach.rake_rounds * share;
}

/// a Reach blow landed on mob i: a thrust holds a light one off at the point, the run throws
/// it aside, the bell makes it annoying, the rake catches it; a heavy one is only struck, and
/// a heavy or the rake landed on it hops back out after
pub fn cut(self: *Reach, context: Context, blow: Blow) void {
    if (blow.taken == 0) return;
    const scene = context.scene;
    const knocks = context.knocks;
    const i = blow.mob;
    if (bell_under(scene)) |bell| scene.play_at(bell, scene.mobs.middle(i)[0]);
    const light = scene.mobs.row(i).heft == .small;
    const hopping = scene.player.move == .heavy or scene.player.move == .heavy2 or
        scene.player.move == .charged;
    if (hopping and !light) scene.player.niche.hops = true;
    switch (scene.player.move) {
        .light1, .light2, .light3, .roll_attack, .sprint_attack => if (light) hold_off(
            scene,
            knocks,
            i,
        ),
        .ram => if (light) aside(scene, knocks, i),
        .heavy, .heavy2 => draw_onto(scene, i, stacks(scene)),
        .charged => {
            // one full stop and flash a round, not one a mob
            if (self.caught.count() != 0) {
                scene.juice.hit_stop = @min(scene.juice.hit_stop, later_stop);
                scene.juice.impact = @min(scene.juice.impact, later_stop);
            }
            if (light) self.caught.set(i);
        },
        else => {},
    }
}

const later_stop = 1;

/// what a Reach blow sounds on a mob: the thrust drives the point in, the run shoulders with
/// the haft, the heavies ring the crook's bell by blade level, the rake's crook catches; null
/// for the jabs (the class's own hit)
pub fn bite(_: *Reach, context: Context, base: u16, _: ?usize, _: @Vector(2, f32)) Bite {
    return .{ .damage = base, .sound = hit_sound(context.scene) };
}

fn hit_sound(scene: Scene) ?recipes.Id {
    return switch (scene.player.move) {
        .light3, .sprint_attack, .riposte => .reach_pierce,
        .ram => .reach_shove,
        .heavy, .heavy2 => bells[scene.skilltree.blade_gain(.reach)],
        .charged => .reach_catch,
        else => null,
    };
}

const bells = [3]recipes.Id{ .reach_bell_1, .reach_bell_2, .reach_bell_3 };

// the bell struck smaller under every other Reach blow on a mob, by blade level: a tap under
// the jabs, the run and the rake's catch, a ring under the thrusts; null under the heavies
// (their own bell)
fn bell_under(scene: Scene) ?recipes.Id {
    const level = scene.skilltree.blade_gain(.reach);
    return switch (scene.player.move) {
        .light1, .light2, .roll_attack, .ram, .charged => taps[level],
        .light3, .sprint_attack, .riposte => rings[level],
        else => null,
    };
}

pub const taps = [3]recipes.Id{ .reach_tap_1, .reach_tap_2, .reach_tap_3 };
pub const rings = [3]recipes.Id{ .reach_ring_1, .reach_ring_2, .reach_ring_3 };

fn stacks(scene: Scene) u3 {
    return @as(u3, scene.skilltree.blade_gain(.reach)) + 1;
}

/// mob i draws the others onto it: `n` stacks, dropping one every stack's time
fn draw_onto(scene: Scene, i: usize, count: u3) void {
    if (!scene.mobs.alive(i)) return;
    const each = EntitiesStatus.rules.get(.annoying).ticks;
    for (1..@as(usize, count) + 1) |k| {
        scene.statuses.add(.mob(i), .annoying, each * @as(u16, @intCast(k)), count);
    }
}

// thrown straight back until its near side stands at the point's end
fn hold_off(scene: Scene, knocks: *Knocks, i: usize) void {
    const way = scene.player.dir.ahead();
    const want = scene.player.spec().reach - fight_weapons_reach.bay_short;
    const gap = want - Wellchain.out_to(scene, scene.mobs.body_of(i));
    if (gap <= 0) return;
    knocks.hurl(scene, i, way, EntitiesMobs.push_for(gap), harm_of(scene));
}

// out of the run's way to the side it stands on, leaning ahead; with Black sheep (the level 3
// node) the herd turns on it behind the player
fn aside(scene: Scene, knocks: *Knocks, i: usize) void {
    const ahead = scene.player.dir.ahead();
    const feet = scene.player.feet_middle();
    const middle = scene.mobs.middle(i);
    const across = ahead[0] * (middle[1] - feet[1]) - ahead[1] * (middle[0] - feet[0]);
    const side: f32 = if (across >= 0) 1 else -1;
    const lean = fight_weapons_reach.aside_ahead;
    const way = @Vector(2, f32){
        -ahead[1] * side + ahead[0] * lean,
        ahead[0] * side + ahead[1] * lean,
    };
    const len = @sqrt(1 + lean * lean);
    const unit = @Vector(2, f32){ way[0] / len, way[1] / len };
    knocks.hurl(scene, i, unit, fight_weapons_reach.aside_knock, harm_of(scene));
    if (scene.skilltree.has_class_art(.reach)) draw_onto(scene, i, 1);
}

fn harm_of(scene: Scene) u16 {
    return Knocks.slam_harm(scene.player.spec().damage);
}

/// after the blade's hits: the run stops short of a heavy body, the rake carries its catch round
/// into one heap ahead and makes all it struck annoying, then a heavy that met a heavy body
/// hops back out of reach
pub fn step(self: *Reach, context: Context, _: ?[4]f32) void {
    const scene = context.scene;
    const player = scene.player;
    if (player.fighter() != .reach or player.mode != .attack) return;
    if (player.move == .ram and heavy_ahead(scene)) {
        player.move = .ram_hop;
        player.mode_ticks = 0;
        player.hold = false;
        player.niche.running = 0;
        player.niche.hops = true;
    }

    const spec = player.spec();
    if (player.move == .charged and spec.out(player.mode_ticks)) {
        self.rake(scene, player.mode_ticks - spec.windup + 1);
    }

    const hop = spec.hopped(player.mode_ticks) orelse return;
    if (hop == 0) scene.sounds.insert(.reach_hop);
    if (hop + 1 == fight_combat.back_hop_ticks) land(scene);
    // a leap's even pace through the air under the lift's arc (Player.hop_lift)
    const stride = spec.niche.back_hop / fight_combat.back_hop_ticks;
    const ahead = player.dir.ahead();
    player.move_by(.{ -ahead[0] * stride, -ahead[1] * stride }, scene.solid);
}

// a body the run cannot throw aside within `bump_px` ahead of the feet, before it touches
fn heavy_ahead(scene: Scene) bool {
    const feet = scene.player.feet();
    const ahead = scene.player.dir.ahead();
    const gap = fight_weapons_reach.bump_px;
    const box = [4]f32{
        feet[0] + @min(0, ahead[0] * gap),
        feet[1] + @min(0, ahead[1] * gap),
        feet[2] + @abs(ahead[0]) * gap,
        feet[3] + @abs(ahead[1]) * gap,
    };
    const mobs = scene.mobs;
    for (0..mobs.n) |i| {
        if (!mobs.alive(i) or mobs.row(i).heft == .small) continue;
        if (engine_vecmath.overlaps(box, mobs.body_of(i))) return true;
    }
    return false;
}

// both feet come down together out of the hop, a puff of dust round them
fn land(scene: Scene) void {
    audio_player_sounds.step_sound(scene, 0, EngineAudioMixer.full);
    scene.sounds.insert(.reach_land);
    fx_particles.kick_up_ground(
        scene.parts,
        scene.vitals.wetness,
        scene.player.feet_middle(),
        0,
        std.math.pi,
        landing_dust,
    );
}

const landing_dust = 3;

// px a step a caught mob is dragged at most (under half a tile: never past a wall), and the
// steps a tick
const drag_step = 7;
const drag_steps = 4;
// ticks the heap stays off balance once the rake lets go
const heap_stagger = 30;

// pitch each round of the rake whooshes higher than the one before
const round_pitch = 6;

fn rake(self: *Reach, scene: Scene, passed: u32) void {
    const into = passed - 1;
    if (into > 0 and into % fight_weapons_reach.rake_round == 0) {
        const round: i8 = @intCast(into / fight_weapons_reach.rake_round);
        scene.sounds.put(.reach_rake, EngineAudioMixer.full, 0, round * round_pitch);
    }
    const angle = rake_angle(scene, passed);
    const out = @Vector(2, f32){ @cos(angle), @sin(angle) };
    const feet = scene.player.feet_middle();
    const mobs = scene.mobs;
    // the ground torn up where the point passes, the ring as wide as the blade level strikes
    const wide = fight_weapons_reach.rake_reach[scene.skilltree.blade_gain(.reach)];
    const tip = @Vector(2, f32){ feet[0] + out[0] * wide, feet[1] + out[1] * wide };
    fx_particles.kick_up_ground(
        scene.parts,
        scene.vitals.wetness,
        tip,
        angle - std.math.pi / 2.0,
        0.6,
        2,
    );
    var left = self.caught.iterator(.{});
    var place: u8 = 0;
    while (left.next()) |i| {
        if (!mobs.alive(i)) continue;
        const across = (@as(f32, @floatFromInt(place % 3)) - 1) * fight_weapons_reach.heap_across;
        const row: f32 = @floatFromInt(place / 3);
        const deep = fight_weapons_reach.heap_px + row * fight_weapons_reach.heap_behind;
        place += 1;
        const to = @Vector(2, f32){
            feet[0] + out[0] * deep - out[1] * across,
            feet[1] + out[1] * deep + out[0] * across,
        };
        mobs.reel_to(i, to, drag_step, drag_steps, heap_stagger, scene.solid);
    }
    if (passed < scene.player.spec().active) return;
    for (0..mobs.n) |i| if (scene.swing.mobs.isSet(i)) draw_onto(scene, i, stacks(scene));
}
