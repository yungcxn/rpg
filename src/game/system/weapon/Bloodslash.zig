//! the vampire's Bloodslash: the flying sword, the great sword, the whirl of blades

// every move is paid in blood stacks, never his own hp (fight/form/vampire/bloodslash.zig); the
// drawn swords' ways are art/form/vampire/flying_sword.zig's and
// blades.zig's, so a cut falls where one is
// seen

// a move of this set was made since the last reset: only then anything here can be live
awake: bool = false,
slashes: Slashes = .{},
// the circle he holds open, the great sword let fly out of it
forge: Forge = .{},
great: Great = .{},
whirl: Whirl = .{},
shots: [blades.whirl_blades_most]Flung = @splat(.{}),
// the ring of light the blades left from
ring: Flung.Ring = .{},
// the blows landed lately and the stacks paid, for the view; a new one takes the oldest's place
marks: [mark_most]Mark = @splat(.{}),
next_mark: u8 = 0,
spends: [spend_most]Spend = @splat(.{}),
next_spend: u8 = 0,
// the stacks the move under way has paid already
paid: u8 = 0,
// the red dark's clear ring is widened for this set, given back once it opened
widened: bool = false,

const Bloodslash = @This();

const fixed = @import("engine:fixed.zig");
const recipe = @import("recipe");
const health = @import("../../player/health.zig");
const Player = @import("../../Player.zig");
const Dummy = @import("../../entity/Dummy.zig");
const Shots = @import("../../entity/Shots.zig");
const Focus = @import("../../fx/Focus.zig");
const Status = @import("../../entity/Status.zig");
const particle_kind = @import("../../fx/particle/kind.zig");
const game_overworld = @import("../../overworld.zig");
const world_grid = @import("../../world/grid.zig");
const blades = @import("../../art/form/vampire/blades.zig");
const vampire_ink = @import("../../art/form/vampire/ink.zig");
const Scene = @import("../Scene.zig");
const fight_hit = @import("../fight/hit.zig");
const Blow = @import("Blow.zig");
const Slashes = @import("Bloodslash/Slashes.zig");
const Forge = @import("Bloodslash/Forge.zig");
const Great = @import("Bloodslash/Great.zig");
const Whirl = @import("Bloodslash/Whirl.zig");
const Flung = @import("Bloodslash/Flung.zig");
const Context = @import("Context.zig");

const dummy_bit = Shots.dummy_bit;
/// ticks a frame of the drawn moves lasts
pub const tick_frames = 2;

/// a blow landed: the struck body's middle and ground then (px), the way it came from
pub const Mark = struct {
    live: bool = false,
    kind: Kind = .cut,
    level: u2 = 1,
    from_left: bool = true,
    felled: bool = false,
    bleeds: particle_kind.Bleed = .blood,
    mob: u8 = 0,
    tick: u32 = 0,
    x: f32 = 0,
    ground: f32 = 0,

    pub const Kind = enum { cut, thrust, storm, great, whirl, shot };
};
const mark_most = 12;
pub const mark_ticks = 100;

/// stacks paid out of the shield, or (`short`) asked of it in vain
const Spend = struct { live: bool = false, short: bool = false, tick: u32 = 0 };
const spend_most = 3;
pub const spend_ticks = 18;

/// a respawn or a change back: nothing of a move left over (flags cleared, no copy of the whole)
pub fn reset(self: *Bloodslash, context: Context) void {
    if (!self.awake) return;
    self.awake = false;
    self.slashes.live = false;
    self.forge.open = false;
    self.forge.shut = Forge.shut_ticks;
    self.great.live = false;
    self.whirl.live = false;
    self.whirl.gone = Whirl.gone_ticks;
    for (&self.shots) |*shot| shot.state = .none;
    self.ring.ticks = Flung.Ring.shown;
    for (&self.marks) |*mark| mark.live = false;
    for (&self.spends) |*spent| spent.live = false;
    if (self.widened) give_ring_back(context);
    self.widened = false;
}

fn give_ring_back(context: Context) void {
    context.scene.juice.focus.clear = (Focus{}).clear;
}

pub fn step(self: *Bloodslash, context: Context, _: ?[4]i32) void {
    const player = context.scene.player;
    if (player.form != .vampire or player.mode == .morph) return self.reset(context);
    const fights = context.held == .bloodslash and player.mode == .attack;
    if (!self.awake and !fights) return;
    self.awake = true;
    if (self.widened and (context.scene.juice.focus.strength == 0 or !fights)) {
        give_ring_back(context);
        self.widened = false;
    }
    const motion = if (fights) player.spec().motion else null;
    Great.flying(self, context);
    Flung.all_flying(self, context);
    Slashes.swinging(self, context, motion);
    // a move refused leaves him standing: the rest reads the same tick's move
    Forge.forging(self, context, motion);
    Whirl.whirling(self, context, motion);
}

/// a riposte is the one blade of the set the game strikes itself
pub fn cut(self: *Bloodslash, context: Context, blow: Blow) void {
    if (blow.taken > 0) self.wound(context.scene, blow.mob, .thrust, blow.from[0]);
}

// what the moves cost

/// whether his shield holds `stacks`
pub fn affords(scene: Scene, stacks: u8) bool {
    return scene.player.blood.stacks >= stacks;
}

pub fn pay(self: *Bloodslash, scene: Scene, stacks: u8) bool {
    if (!affords(scene, stacks)) return false;
    if (stacks == 0) return true;
    scene.player.blood.stacks -= @intCast(stacks);
    self.paid += stacks;
    self.show(scene, false);
    scene.sounds.insert(.vamp_blood_paid);
    return true;
}

fn show(self: *Bloodslash, scene: Scene, short: bool) void {
    self.spends[self.next_spend] = .{ .live = true, .short = short, .tick = scene.tick };
    self.next_spend = (self.next_spend + 1) % spend_most;
}

/// nothing left to pay with: the move does not start, its stamina given back, the tired cue, the
/// empty shield shown
pub fn refuse(self: *Bloodslash, scene: Scene) void {
    self.show(scene, true);
    const player = scene.player;
    const back = health.in_parts(player.spec().stamina);
    const full = health.in_parts(scene.skilltree.vessel);
    scene.vitals.stamina = @min(full, scene.vitals.stamina + back);
    player.set_mode(.idle);
    scene.cue(.tired, scene.kit().tired, 0);
}

pub fn level_of(player: *const Player) u2 {
    return @min(player.gain + 1, 3);
}

/// a blow of the set: its look, what it takes; every blade flies, none holds the world
pub const Hurt = struct {
    kind: Mark.Kind,
    damage: u16,
    poise: u8,
    from: @Vector(2, i32),
    sound: recipe.Id,
};

/// the dummy and every mob in `box` (px) not in `struck` yet
pub fn strike(
    self: *Bloodslash,
    scene: Scene,
    box: [4]i32,
    struck: *Shots.Struck,
    hurt: Hurt,
) void {
    if (!struck.isSet(dummy_bit) and on_dummy(box)) {
        struck.set(dummy_bit);
        hit_dummy(scene, hurt);
    }
    for (0..scene.mobs.n) |i| {
        if (struck.isSet(i) or !scene.mobs.alive(i)) continue;
        if (!fixed.overlaps(box, scene.mobs.body_of(i))) continue;
        struck.set(i);
        self.hit(scene, i, hurt);
    }
}

pub fn on_dummy(box: [4]i32) bool {
    return fixed.overlaps(box, Dummy.body(game_overworld.built.dummy));
}

pub fn hit_dummy(scene: Scene, hurt: Hurt) void {
    const middle = Dummy.feet(game_overworld.built.dummy)[0];
    const side: i8 = if (middle < hurt.from[0]) -1 else 1;
    fight_hit.hit_dummy(scene, side, hurt.damage, .flown);
}

pub fn hit(self: *Bloodslash, scene: Scene, i: usize, hurt: Hurt) void {
    const taken = fight_hit.hit_mob(
        scene,
        i,
        .flown,
        hurt.damage,
        hurt.poise,
        hurt.from,
        hurt.sound,
    );
    if (taken > 0) self.wound(scene, i, hurt.kind, hurt.from[0]);
}

// a landed blow opens a wound and leaves its mark
fn wound(self: *Bloodslash, scene: Scene, i: usize, kind: Mark.Kind, from_x: i32) void {
    const mobs = scene.mobs;
    const alive = mobs.alive(i);
    if (alive) {
        _ = scene.statuses.inflict(i, .wound, Status.max_for(mobs.kind[i], .wound), 1);
    }
    self.marks[self.next_mark] = .{
        .live = true,
        .kind = kind,
        .level = level_of(scene.player),
        .from_left = from_x < mobs.middle(i)[0],
        .felled = !alive,
        .bleeds = mobs.row(i).bleeds,
        .mob = @intCast(i),
        .tick = scene.tick,
        .x = fixed.float_of(mobs.middle(i)[0]),
        .ground = fixed.float_of(mobs.foot_y(i)),
    };
    self.next_mark = (self.next_mark + 1) % mark_most;
}

/// bushes, pots and rocks a blade sweeps
pub fn cut_things(scene: Scene, box: [4]i32) void {
    for (game_overworld.built.obj_pos, 0..) |spot, i| {
        if (scene.progress.gone.isSet(i)) continue;
        if (fixed.overlaps(box, fight_hit.object_box(spot))) _ = fight_hit.hit_object(scene, i);
    }
}

/// a wall, or past the map, at a px
pub fn solid_at(scene: Scene, at: @Vector(2, i32)) bool {
    const point = [4]i32{ at[0], at[1], 1, 1 };
    return world_grid.Tiles.first_solid_in(scene.solid, point) != null;
}

/// the red dark closes over the second half of a charge, its middle `ahead` px in front of him
pub fn darken(self: *Bloodslash, scene: Scene, charge: f64, clear: f32, ahead: i32) void {
    const strength = vampire_ink.ease_in((charge - 0.5) * 2);
    if (charge <= 0.5) return;
    const at = scene.player.feet_middle() +
        fixed.from_px(scene.player.dir.way() * @as(@Vector(2, i32), @splat(ahead)));
    const px = fixed.to_float(at);
    scene.juice.focus.hold(.blood, .{ px[0], px[1] - chest_up }, @floatCast(strength));
    scene.juice.focus.clear = clear;
    self.widened = true;
}

const chest_up = 12;
// the shakes of a hold come full and of what it lets fly
pub const full_shake = 2;
pub const throw_shake = 6;
