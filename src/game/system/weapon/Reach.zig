//! Shepherd's Reach in play: the point's hold off, run, bell, rake (kb/design/weapons.txt)

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const fight_combat = @import("../../fight/combat.zig");
const EntityMobs = @import("../../entity/Mobs.zig");
const Scene = @import("../Scene.zig");
const fx_particle = @import("../fx/particle.zig");
const Knocks = @import("Knocks.zig");
const EntityStatus = @import("../../entity/Status.zig");
const player_sound = @import("../player/sound.zig");
const Wellchain = @import("Wellchain.zig");
const fight_weapon_reach = @import("../../fight/weapon/reach.zig");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const recipe = @import("recipe");

const Bite = @import("Bite.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");

const Reach = @This();

// the light mobs the rake has caught this round
caught: EntityMobs.Set = .empty,

/// the rake strikes by the slice it passes this tick, as wide as the blade level's ring; every
/// other blow keeps its box
pub fn blade(self: *Reach, context: Context, box: ?[4]i32) ?[4]i32 {
    const scene = context.scene;
    const player = scene.player;
    const no_rake = box == null or context.held != .reach or player.move != .charged;
    if (no_rake) return box;
    const spec = player.spec();
    const passed = player.mode_ticks - spec.windup;
    if (passed == 0) self.caught = .empty;
    const level = scene.skilltree.blade_gain(.reach);
    const radius = fight_weapon_reach.rake_reach[level] * engine_fixed.one;
    const mid = player.feet_middle();
    var low = mid;
    var high = mid;
    for ([_]u32{ passed, passed + 1 }) |tick| {
        const tip = mid + engine_fixed.scale(rake_way(player.dir.way(), tick), radius);
        low = @min(low, tip);
        high = @max(high, tip);
    }
    const corner = engine_fixed.px(low);
    const far = engine_fixed.px(high + @as(engine_fixed.Vec, @splat(engine_fixed.one - 1)));
    return .{ corner[0], corner[1], far[0] - corner[0], far[1] - corner[1] };
}

// the rake's turn from the facing at each tick of a round
const rake_turns = turns: {
    var turns: [fight_weapon_reach.rake_round]engine_fixed.Vec = undefined;
    for (&turns, 0..) |*turn, tick| {
        const share = @as(f32, @floatFromInt(tick)) / fight_weapon_reach.rake_round;
        turn.* = engine_fixed.turn_of(std.math.tau * share);
    }
    break :turns turns;
};

// the way the rake points `passed` ticks into its rounds, `one` long: from the facing `way` (whole
// px) round the feet
fn rake_way(way: engine_fixed.Vec, passed: u32) engine_fixed.Vec {
    return engine_fixed.rotate(engine_fixed.from_px(way), rake_turns[passed % rake_turns.len]);
}

// `passed` ticks into its rounds about the feet, from the facing back to it each round
fn rake_angle(start: f32, active: u16, passed: u32) f32 {
    const share = @as(f32, @floatFromInt(passed)) / @as(f32, @floatFromInt(active));
    return start + std.math.tau * fight_weapon_reach.rake_rounds * share;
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
    if (hopping and !light) scene.player.niche.hops_back = true;
    switch (scene.player.move) {
        .light1, .light2, .light3, .roll_attack, .sprint_attack => if (light) hold_off(
            scene,
            knocks,
            i,
        ),
        .reach_run => if (light) aside(scene, knocks, i),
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
pub fn bite(_: *Reach, context: Context, base: u16, _: ?usize, _: engine_fixed.Vec) Bite {
    return .{ .damage = base, .sound = hit_sound(context.scene) };
}

fn hit_sound(scene: Scene) ?recipe.Id {
    return switch (scene.player.move) {
        .light3, .sprint_attack, .riposte => .reach_pierce,
        .reach_run => .reach_shove,
        .heavy, .heavy2 => bells[scene.skilltree.blade_gain(.reach)],
        .charged => .reach_catch,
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
    const each = EntityStatus.rules.get(.annoying).ticks;
    for (1..@as(usize, count) + 1) |k| {
        scene.statuses.add(.mob(i), .annoying, each * @as(u16, @intCast(k)), count);
    }
}

// thrown straight back until its near side stands at the point's end
fn hold_off(scene: Scene, knocks: *Knocks, i: usize) void {
    const way = engine_fixed.from_px(scene.player.dir.way());
    const want = scene.player.spec().reach - fight_weapon_reach.bay_short;
    const out = Wellchain.out_to(scene, scene.mobs.body_of(i));
    const gap = (want - out) * engine_fixed.one;
    if (gap <= 0) return;
    knocks.hurl(scene, i, way, EntityMobs.push_for(gap), harm_of(scene));
}

// out of the run's way to the side it stands on, leaning ahead; with Black sheep (the level 3
// node) the herd turns on it behind the player
fn aside(scene: Scene, knocks: *Knocks, i: usize) void {
    const ahead = engine_fixed.from_px(scene.player.dir.way());
    const off = scene.mobs.middle(i) - scene.player.feet_middle();
    const side: i32 = if (engine_fixed.dot(.{ -ahead[1], ahead[0] }, off) >= 0) 1 else -1;
    const out = engine_fixed.Vec{ -ahead[1] * side, ahead[0] * side };
    const lean = engine_fixed.hundredths(ahead, fight_weapon_reach.aside_ahead);
    const way = engine_fixed.unit(out + lean);
    knocks.hurl(scene, i, way, fight_weapon_reach.aside_knock, harm_of(scene));
    if (scene.skilltree.has_class_art(.reach)) draw_onto(scene, i, 1);
}

fn harm_of(scene: Scene) u16 {
    return Knocks.slam_harm(scene.player.spec().damage);
}

/// after the blade's hits: the run stops short of a heavy body, the rake carries its catch round
/// into one heap ahead and makes all it struck annoying, then a heavy that met a heavy body
/// hops back out of reach
pub fn step(self: *Reach, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    if (context.held != .reach or player.mode != .attack) return;
    if (player.move == .reach_run and heavy_ahead(scene)) {
        player.move = .run_hop;
        player.mode_ticks = 0;
        player.hold = false;
        player.niche.run_ticks = 0;
        player.niche.hops_back = true;
    }

    const spec = player.spec();
    if (player.move == .charged and spec.out(player.mode_ticks)) {
        self.rake(scene, spec.active, player.mode_ticks - spec.windup + 1);
    }

    const hop = player.hop_back(spec, scene.solid) orelse return;
    if (hop == 0) scene.sounds.insert(.reach_hop);
    if (hop + 1 == fight_combat.back_hop_ticks) land(scene);
}

// a body the run cannot throw aside within `bump_px` ahead of the feet, before it touches
fn heavy_ahead(scene: Scene) bool {
    const gap: engine_fixed.Vec = @splat(fight_weapon_reach.bump_px);
    const box = engine_fixed.stretched(scene.player.feet(), scene.player.dir.way() * gap);
    const mobs = scene.mobs;
    for (0..mobs.n) |i| {
        if (!mobs.alive(i) or mobs.row(i).heft == .small) continue;
        if (engine_fixed.overlaps(box, mobs.body_of(i))) return true;
    }
    return false;
}

// both feet come down together out of the hop
fn land(scene: Scene) void {
    player_sound.step_sound(scene, 0, EngineAudioMixer.full);
    scene.sounds.insert(.reach_land);
    fx_particle.kick_up_ground(
        scene.parts,
        scene.vitals.wetness,
        engine_fixed.to_float(scene.player.feet_middle()),
        0,
        std.math.pi,
        landing_dust,
    );
}

const landing_dust = 3;

// px a step a caught mob is dragged at most (under half a tile: never past a wall), and the
// steps a tick
const drag_step = engine_fixed.sub(7);
const drag_steps = 4;
// ticks the heap stays off balance once the rake lets go
const heap_stagger = 30;

// pitch each round of the rake whooshes higher than the one before
const round_pitch = 6;

fn rake(self: *Reach, scene: Scene, active: u16, passed: u32) void {
    const into = passed - 1;
    if (into > 0 and into % fight_weapon_reach.rake_round == 0) {
        const round: i8 = @intCast(into / fight_weapon_reach.rake_round);
        scene.sounds.put(.reach_rake, EngineAudioMixer.full, 0, round * round_pitch);
    }
    const angle = rake_angle(scene.player.dir.angle(), active, passed);
    const out = rake_way(scene.player.dir.way(), passed);
    const feet = scene.player.feet_middle();
    const mobs = scene.mobs;
    const level = scene.skilltree.blade_gain(.reach);
    const wide = fight_weapon_reach.rake_reach[level] * engine_fixed.one;
    const tip = engine_fixed.to_float(feet + engine_fixed.scale(out, wide));
    fx_particle.kick_up_ground(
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
        const across = (@as(i32, place % 3) - 1) * fight_weapon_reach.heap_across;
        const row: i32 = place / 3;
        const deep = fight_weapon_reach.heap_px + row * fight_weapon_reach.heap_behind;
        place += 1;
        const beside = engine_fixed.Vec{ -out[1], out[0] };
        const to_at = feet + engine_fixed.scale(out, deep * engine_fixed.one) +
            engine_fixed.scale(beside, across * engine_fixed.one);
        mobs.reel_to(i, to_at, drag_step, drag_steps, heap_stagger, scene.solid);
    }
    if (passed < active) return;
    for (0..mobs.n) |i| if (scene.swing.mobs.isSet(i)) draw_onto(scene, i, stacks(scene));
}
