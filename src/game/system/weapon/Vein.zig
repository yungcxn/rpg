//! the vampire's Veinleash: the lashes and the veins they root, the haul, the tear, the reel

// the veins out, each rooted in a mob
roots: [root_most]Root = @splat(.{}),
// the mobs hauled off their feet on their veins
hauls: [root_most]Haul = @splat(.{}),
// the last lash's crack, where the whip struck a mob lately
crack: Crack = .{},
strikes: Trail(Mark, 6) = .{},
// veins broken lately and mobs felled by him, the prints slammed bodies left
breaks: Trail(Break, 8) = .{},
prints: Trail(Mark, print_most) = .{},
// blood on its way home, a stack each
homes: Trail(Mark, 8) = .{},
// the crimson reel's ring under way, the loop let go too early
ring: Ring = .{},
slack: Slack = .{},
// pulses that reached him (a stack every few)
pumped: u8 = 0,

const Vein = @This();

const std = @import("std");
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const Status = @import("../../entity/Status.zig");
const Mobs = @import("../../entity/Mobs.zig");
const entity_mob = @import("../../entity/mob.zig");
const Dummy = @import("../../entity/Dummy.zig");
const combat = @import("../../fight/combat.zig");
const class = @import("../../fight/class.zig");
const Player = @import("../../Player.zig");
const health = @import("../../player/health.zig");
const particle_kind = @import("../../fx/particle/kind.zig");
const fight_form_vampire_vein = @import("../../fight/form/vampire/vein.zig");
const vampire_ink = @import("../../art/form/vampire/ink.zig");
const trig = @import("engine:trig.zig");
const game_overworld = @import("../../overworld.zig");
const Scene = @import("../Scene.zig");
const fight_hit = @import("../fight/hit.zig");
const system_fx_particle = @import("../fx/particle.zig");
const system_world_cloud = @import("../world/cloud.zig");
const Context = @import("Context.zig");
const foe = @import("foe.zig");

// the full reel roots every mob in its ring; the lash and the shorter stages keep a few out
const root_most = entity_mob.max;
pub const few = 4;
const print_most = 8;

/// a vein rooted in mob `mob`: `left` ticks it holds, `wait` ticks to its next pulse; `pumps`: the
/// mob has a wound, else it hangs dead (kb/design/forms.txt); `woke` the tick it came alive
pub const Root = struct {
    live: bool = false,
    mob: u8 = 0,
    born: u32 = 0,
    left: u16 = 0,
    wait: u8 = 0,
    pumps: bool = false,
    woke: u32 = 0,
};

/// a mob in the air: from its spot to the one it is slammed on (subpixels, its middle), `lift` px
/// off the ground; `cut`: nobody pulls any more, it only falls
const Haul = struct {
    live: bool = false,
    mob: u8 = 0,
    from: @Vector(2, i32) = .{ 0, 0 },
    to: @Vector(2, i32) = .{ 0, 0 },
    lift: f32 = 0,
    fall: f32 = 0,
    cut: bool = false,
};

const Crack = struct {
    tick: u32 = 0,
    live: bool = false,
    hit: bool = false,
    across: bool = false,
};

/// something at a mob: its middle and foot line then (px), what it bleeds
pub const Mark = struct {
    tick: u32 = 0,
    live: bool = false,
    mob: u8 = 0,
    x: f32 = 0,
    ground: f32 = 0,
    bleeds: particle_kind.Bleed = .blood,

    fn of(scene: Scene, i: usize) Mark {
        return .{
            .tick = scene.tick,
            .live = true,
            .mob = @intCast(i),
            .x = fixed.float_of(scene.mobs.middle(i)[0]),
            .ground = fixed.float_of(scene.mobs.foot_y(i)),
            .bleeds = scene.mobs.row(i).bleeds,
        };
    }
};

/// far: stretched past its length; dry: its time ran out, or he put the set away; fell: its mob is
/// down; torn: out of a heavy mob; felled: a mob down by his blow, no vein in it
const End = enum { far, dry, fell, torn, felled };

pub const Break = struct { at: Mark = .{}, how: End = .dry, dead: bool = false };

/// ticks a stack's blood flies home
pub const home_ticks = 24;

pub const Ring = struct {
    tick: u32 = 0,
    live: bool = false,
    stage: u8 = 0,
    struck: Mobs.Set = .empty,
    drunk: u8 = 0,
    // the mobs its veins still drag toward him
    pulled: Mobs.Set = .empty,
};

const Slack = struct { tick: u32 = 0, live: bool = false, held: u16 = 0 };

/// the last `most` of a kind of mark, a new one in the oldest's place
fn Trail(comptime Item: type, comptime most: usize) type {
    return struct {
        items: [most]Item = @splat(.{}),
        next: u8 = 0,

        fn add(self: *@This(), item: Item) void {
            self.items[self.next] = item;
            self.next = @intCast((self.next + 1) % most);
        }
    };
}

// a vein holds 6 s, a second more a level; it snaps stretched past this many px
const hold_ticks = 6 * 60;
const hold_gain = 60;
pub const snap_px = 112;
// ticks between a live vein's pulses by its mob's wounds, before its first one; a pulse drains and
// heals this much, a blood stack every few
const pulse_ticks = [4]u8{ 60, 60, 44, 30 };
// from the second level on every beat comes this share sooner (tenths of its ticks)
const quick_tenths = 7;
const first_pulse = 36;
const pulse_hp = 1;
const pulses_a_stack = 3;
const pump_gain = 220;
// px the levels add to the lashes' reach, a level to the slam's; the across one's fan: the cosine
// of half its opening; ticks its whoosh runs before the crack; the crack of a miss, thinner and
// higher
pub const lash_gains = [3]u8{ 0, 10, 14 };
const slam_gain = 4;
const fan_cosine = 0.42;
const whoosh_before = 5;
const air_crack_gain = 150;
const air_crack_pitch = 24;
// px the slammed mobs land before him (facing down further: they hang up the screen, never over
// his face), apart from each other; the slam's area and the hp its
// shock takes of every other mob in it
const slam_ahead = 30;
const slam_below = 46;
const slam_apart = 18;
const slam_row = 4;
const slam_radius = 28;
const shock_hp = 12;
const shock_poise = 2;
// a slammed mob's live vein pumps at once
const slam_pulse = 10;
// px a hauled mob hangs at, past its landing spot, its bob there
const lift_px = 24;
const hang_px = fixed.sub(6);
const hang_bob = 3;
const haul_step = fixed.sub(7);
const haul_steps = 5;
const haul_stagger = 20;
// px a tick a mob let go in the air falls faster each tick
const fall_pull = 0.6;
// the tear's hp a wound on its mob; how far his feet slip toward it, then stagger back
const torn_hp = 8;
const slip_ticks = 6;
const slip_step = fixed.sub(7.0 / 6.0);
const stagger_ticks = 10;
const stagger_step = fixed.sub(1.25);
const strain_pitch = 36;
// a blow's blood sets off home one after the other
const home_every = 6;

/// the crimson reel by the stage its charge reached (0 the tap): its ring's reach, the share of
/// the move's damage (tenths), the wounds it cuts, the stacks it may drink, the most veins out
const Stage = struct { reach: f32, tenths: u16, wounds: u8, drinks: u8, veins: usize = few };
const reel_stages = [4]Stage{
    .{ .reach = 44, .tenths = 10, .wounds = 0, .drinks = 0 },
    .{ .reach = 56, .tenths = 5, .wounds = 1, .drinks = 1 },
    .{ .reach = 72, .tenths = 7, .wounds = 1, .drinks = 2 },
    .{ .reach = 88, .tenths = 10, .wounds = 2, .drinks = 3, .veins = root_most },
};
pub const ring_ticks = 16;
// the ring lies on the ground: its depth over its width; a body this near its rope is struck; a
// mob's middle to the ground it stands on, about
pub const ring_flat = 0.6;
const rope_px = 8;
const foot_drop = fixed.sub(6);
// the reel drags its mobs this long, up to this near his feet, so far a tick by their heft
const pull_ticks = 44;
const pull_near = fixed.sub(30);
const pull_small = fixed.sub(2.6);
const pull_big = fixed.sub(1.4);
const pull_stagger = 12;
// the loop's whoosh: its first tick, the ticks a turn takes from slow to fast, its rise in pitch
const spin_from = 4;
const spin_slow = 16;
const spin_fast = 9;
const spin_pitch = 60;
const spin_gain = 200;
const stage_pitch = 40;
const ring_pitch = 14;
// the dark closes round his chest, px over the feet
const chest_up = 13;

/// a respawn: nothing of a move left over (flags cleared, no copy of the whole)
pub fn reset(self: *Vein, _: Context) void {
    for (&self.roots) |*root| root.live = false;
    for (&self.hauls) |*haul| haul.live = false;
    for (&self.strikes.items) |*mark| mark.live = false;
    for (&self.breaks.items) |*broken| broken.at.live = false;
    for (&self.prints.items) |*mark| mark.live = false;
    for (&self.homes.items) |*home| home.live = false;
    self.crack.live = false;
    self.ring.live = false;
    self.ring.pulled = .empty;
    self.slack.live = false;
    self.pumped = 0;
}

pub fn step(self: *Vein, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    if (context.held != .vein or player.mode == .morph) return self.let_go(scene);
    self.bring_home(scene);
    const attacks = player.mode == .attack;
    if (attacks) {
        if (player.move == .heavy or player.move == .heavy2) self.press(scene);
        if (player.move == .charge) self.charge(scene);
        const thrown = player.move == .charged and player.mode_ticks == player.spec().windup;
        if (thrown) self.throw_ring(scene, stage_of(player.niche.held_ticks, player.gain));
        const motion = player.spec().motion;
        const lashes = motion == .lash or motion == .lash_across;
        if (lashes and player.spec().cast == .own) self.lash(scene);
    }
    const answers = attacks and (player.move == .reel or player.move == .leap);
    if (answers) self.answer(scene);
    self.fly(scene, answers);
    self.sweep(scene, attacks);
}

/// after the mobs moved: each vein's hold, its pulse, its end
pub fn after_mobs(self: *Vein, context: Context) void {
    const scene = context.scene;
    const mobs = scene.mobs;
    for (&self.roots) |*root| {
        if (!root.live) continue;
        const i = root.mob;
        root.left -|= 1;
        const apart = mobs.middle(i) - scene.player.feet_middle();
        const near = fixed.within(apart, .{ 0, 0 }, fixed.sub(snap_px));
        if (!mobs.alive(i)) {
            self.break_off(scene, root, .fell);
        } else if (!near or mobs.asleep(i)) {
            self.break_off(scene, root, .far);
        } else if (root.left == 0 and self.hauled(i) == null) {
            self.break_off(scene, root, .dry);
        } else self.pump(scene, root);
    }
}

/// ticks between a vein's pulses with `wounds` on its mob
pub fn pulse_every(wounds: u3, gain: u2) u8 {
    const slow = pulse_ticks[@min(wounds, pulse_ticks.len - 1)];
    return if (gain == 0) slow else @intCast(@as(u16, slow) * quick_tenths / 10);
}

// a live vein pumps its mob's blood home, faster the more wounds; a dead one waits for a wound
fn pump(self: *Vein, scene: Scene, root: *Root) void {
    const i = root.mob;
    const wounds = scene.statuses.stacks(Status.Carrier.mob(i), .wound);
    if (wounds == 0) {
        root.pumps = false;
        return;
    }
    const every = pulse_every(wounds, scene.player.gain);
    if (!root.pumps) {
        root.pumps = true;
        root.woke = scene.tick;
        root.wait = first_pulse;
        const wakes = scene.tick != root.born;
        if (wakes) scene.play_at(.vamp_vein_wake, scene.mobs.middle(i)[0]);
        return;
    }
    root.wait = @min(root.wait, every) -| 1;
    if (root.wait > 0) return;
    root.wait = every;
    const mark = Mark.of(scene, i);
    const full = scene.skilltree.max_health;
    scene.vitals.health = health.heal(scene.vitals.health, scene.player.drunk(pulse_hp), full);
    scene.play_pitched(.vamp_vein_pump, scene.player.feet_middle()[0], pump_gain, 0);
    self.pumped = (self.pumped + 1) % pulses_a_stack;
    if (self.pumped == 0) _ = scene.player.feed_blood();
    if (!fight_hit.drain(scene, i, pulse_hp, .blow)) return;
    root.live = false;
    self.breaks.add(.{ .at = mark, .how = .fell });
}

fn break_off(self: *Vein, scene: Scene, root: *Root, how: End) void {
    root.live = false;
    self.breaks.add(.{ .at = .of(scene, root.mob), .how = how, .dead = !root.pumps });
    const x = scene.mobs.middle(root.mob)[0];
    switch (how) {
        .far => scene.play_at(.vamp_vein_snap, x),
        .dry, .fell => scene.play_at(.vamp_vein_dry, x),
        .torn, .felled => {},
    }
}

// another set in hand or the change back: every vein lets go, what hangs in the air drops
fn let_go(self: *Vein, scene: Scene) void {
    for (&self.roots) |*root| if (root.live) self.break_off(scene, root, .dry);
    for (&self.homes.items) |*home| home.live = false;
    self.ring.live = false;
    self.ring.pulled = .empty;
    self.fly(scene, false);
}

/// the vein in mob i, null: none
pub fn rooted(self: *const Vein, i: usize) ?usize {
    for (&self.roots, 0..) |*root, k| if (root.live and root.mob == i) return k;
    return null;
}

pub fn hauled(self: *const Vein, i: usize) ?*const Haul {
    for (&self.hauls) |*haul| if (haul.live and haul.mob == i) return haul;
    return null;
}

// a vein into mob i (one there starts its time over); `most` out, the one nearest its end goes
fn root_in(self: *Vein, scene: Scene, i: usize, most: usize) void {
    const left = hold_ticks + hold_gain * @as(u16, scene.player.gain);
    if (self.rooted(i)) |k| {
        self.roots[k].left = left;
        return;
    }
    var slot: usize = 0;
    var free: ?usize = null;
    for (&self.roots, 0..) |*root, k| {
        if (!root.live and free == null) free = k;
        const ends = root.live and (!self.roots[slot].live or root.left < self.roots[slot].left);
        if (ends) slot = k;
    }
    if (self.veins_out() < most) slot = free.? else self.break_off(scene, &self.roots[slot], .dry);
    self.roots[slot] = .{
        .live = true,
        .mob = @intCast(i),
        .born = scene.tick,
        .left = left,
    };
    scene.play_at(.vamp_vein_root, scene.mobs.middle(i)[0]);
}

fn cut_wounds(scene: Scene, i: usize, count: usize) void {
    if (count == 0) return;
    const most = Status.max_for(scene.mobs.kind[i], .wound);
    _ = scene.statuses.inflict(i, .wound, most, count);
}

// a blow of his on mob i; true while it lives and the blow went in
fn strike(
    self: *Vein,
    scene: Scene,
    i: usize,
    weight: combat.Weight,
    hp: u16,
    poise: u8,
) bool {
    const mark = Mark.of(scene, i);
    const player = scene.player;
    const from = player.feet_middle();
    const sound = fight_hit.sounds_of(.vein).hit;
    const went_in = fight_hit.hit_mob(scene, i, weight, hp, poise, from, sound);
    player.landed = true;
    if (scene.mobs.alive(i)) return went_in;
    self.breaks.add(.{ .at = mark, .how = .felled });
    return false;
}

/// the lash: its whoosh as the whip comes round, its crack: every mob on its fixed arc struck and a
/// vein rooted in it, the second lash cutting a wound first
fn lash(self: *Vein, scene: Scene) void {
    const player = scene.player;
    const spec = player.spec();
    const x = player.feet_middle()[0];
    if (player.mode_ticks + whoosh_before == spec.windup) scene.play_at(.vamp_lash, x);
    if (player.mode_ticks != spec.windup) return;
    const across = spec.motion == .lash_across;
    var lane = spec;
    lane.reach += lash_gains[player.gain];
    const box = player.reach_box(lane);
    const hp = combat.leveled(spec.damage, player.gain);
    self.crack = .{ .tick = scene.tick, .live = true, .across = across };
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) continue;
        const body = scene.mobs.body_of(i);
        const met = if (across) in_fan(player, body, lane.reach) else fixed.overlaps(box, body);
        if (!met) continue;
        self.crack.hit = true;
        self.strikes.add(.of(scene, i));
        if (!self.strike(scene, i, .light, hp, spec.poise)) continue;
        if (across) cut_wounds(scene, i, 1);
        self.root_in(scene, i, few);
    }
    strike_things(scene, box, hp);
    if (player.landed) return;
    scene.play_pitched(.vamp_lash_crack, x, air_crack_gain, air_crack_pitch);
}

// the dummy, pots, bushes and the grass a blow of his meets
fn strike_things(scene: Scene, box: [4]i32, hp: u16) void {
    system_fx_particle.graze(scene, box);
    system_world_cloud.cut(scene, box);
    if (fixed.overlaps(box, Dummy.body(game_overworld.built.dummy))) {
        const side: i8 = if (scene.player.dir == .left) -1 else 1;
        fight_hit.hit_dummy(scene, side, hp, .light);
        scene.player.landed = true;
    }
    fight_hit.hit_objects(scene, box, .light);
}

// a body within `reach` px of the feet, in the fan open the way he faces
fn in_fan(player: *const Player, body: [4]i32, reach: i32) bool {
    const feet = fixed.px(player.feet_middle());
    const corner = @Vector(2, i32){ body[0], body[1] };
    const size = @Vector(2, i32){ body[2], body[3] };
    const near = @max(corner, @min(feet, corner + size)) - feet;
    const most = reach + @divFloor(player.feet()[2], 2);
    if (@reduce(.Add, near * near) > most * most) return false;
    const way: @Vector(2, f32) = @floatFromInt(fixed.middle(body));
    const from: @Vector(2, f32) = @floatFromInt(player.feet_middle());
    const facing: @Vector(2, f32) = @floatFromInt(player.dir.way());
    const ahead = @reduce(.Add, (way - from) * facing);
    const far = @reduce(.Add, (way - from) * (way - from));
    return ahead > 0 and ahead * ahead >= fan_cosine * fan_cosine * far;
}

/// the heavy pressed: with a vein out it is answered at once, with none the loop turns; let go
/// before the first stage of its charge the loop only slackens
fn press(self: *Vein, scene: Scene) void {
    const player = scene.player;
    if (player.mode_ticks == 0) if (self.answer_of(scene.mobs)) |into| return player.follow(into);
    spin(scene);
    if (player.mode_ticks != player.spec().windup) return;
    if (player.niche.held_ticks == 0) return self.throw_ring(scene, 0);
    self.slack = .{ .tick = scene.tick, .live = true, .held = player.niche.held_ticks };
    scene.play_at(.vamp_reel_slack, player.feet_middle()[0]);
    player.follow(.finisher);
}

/// a vein's heavy lifts mob i off its feet (else tears the vein out of it): every small one and
/// the crab, broad but all legs, as the mockup hauls it
pub fn lifts(mobs: *const Mobs, i: usize) bool {
    return foe.light(mobs, i);
}

// what a heavy with veins out does: a heavy mob among them needs the tear, null: no vein out
fn answer_of(self: *const Vein, mobs: *const Mobs) ?combat.Move {
    var into: ?combat.Move = null;
    for (&self.roots) |*root| if (root.live and mobs.alive(root.mob)) {
        if (!lifts(mobs, root.mob)) return .leap;
        into = .reel;
    };
    return into;
}

/// the stages of the charge a hold of `held` ticks reached at the set's level
fn stage_of(held: u32, gain: u2) u8 {
    var stage: u8 = 0;
    for (open_stages(gain)) |ticks| stage += @intFromBool(held >= ticks);
    return stage;
}

/// the hold's ticks to each stage of the charge the set's level opened
pub fn open_stages(gain: u2) []const u16 {
    return fight_form_vampire_vein.stage_ticks[0 .. @as(usize, gain) + 1];
}

/// the loop turning overhead, wider the longer it is held; each stage rings, the last one closes
/// the dark round him
fn charge(_: *Vein, scene: Scene) void {
    const player = scene.player;
    const feet = player.feet_middle();
    spin(scene);
    const open = open_stages(player.gain);
    const opens_all = open.len == fight_form_vampire_vein.stage_ticks.len;
    for (open, 0..) |ticks, k| if (player.mode_ticks == ticks) {
        const last = opens_all and k == open.len - 1;
        const sound: recipe.Id = if (last) .vamp_reel_full else .vamp_reel_stage;
        scene.play_pitched(sound, feet[0], Mixer.full, if (last) 0 else @intCast(k * stage_pitch));
    };
    if (!opens_all or player.mode_ticks < open[1]) return;
    const share = float(player.mode_ticks - open[1]) / float(open[2] - open[1]);
    const at = fixed.to_float(feet);
    scene.juice.focus.hold(.blood, .{ at[0], at[1] - chest_up }, share);
}

// a whoosh each turn of the loop, the turns quicker and higher as it widens
fn spin(scene: Scene) void {
    const player = scene.player;
    const full = fight_form_vampire_vein.stage_ticks[fight_form_vampire_vein.stage_ticks.len - 1];
    const held: u32 = @min(player.mode_ticks, full);
    if (held < spin_from) return;
    const every = spin_slow - (spin_slow - spin_fast) * held / full;
    const turned = player.mode_ticks - spin_from;
    // a constant a case: no divide
    const into = switch (every) {
        inline spin_fast...spin_slow => |ticks| turned % ticks,
        else => unreachable,
    };
    if (into != 0) return;
    const pitch: i8 = @intCast(held * spin_pitch / full);
    scene.play_pitched(.vamp_reel_spin, player.feet_middle()[0], spin_gain, pitch);
}

fn throw_ring(self: *Vein, scene: Scene, stage: u8) void {
    const pitch = -@as(i8, @intCast(stage)) * ring_pitch;
    const x = scene.player.feet_middle()[0];
    scene.play_pitched(.vamp_reel_sweep, x, Mixer.full, pitch);
    self.ring = .{ .tick = scene.tick, .live = true, .stage = stage };
}

/// how far the ring's rope is out `age` ticks after the throw, px
pub fn ring_px(ring: Ring, age: u32) f32 {
    const out = vampire_ink.ease_out(@as(f64, float(age)) / ring_ticks);
    return reel_stages[ring.stage].reach * @as(f32, @floatCast(out));
}

const Rope = struct {
    feet: @Vector(2, i32),
    out: f32,

    fn meets(self: Rope, ground: [2]f32) bool {
        const way = fixed.to_float(fixed.from_floats(ground) - self.feet);
        const deep = way[1] / ring_flat;
        return way[0] * way[0] + deep * deep <= self.out * self.out;
    }
};

/// the ring running out: each mob its rope meets is struck, veined and reeled toward him as long as
/// he stands in the move
fn sweep(self: *Vein, scene: Scene, attacks: bool) void {
    const ring = &self.ring;
    if (!ring.live) return;
    const age = scene.tick -% ring.tick;
    if (!attacks or age >= pull_ticks) {
        ring.pulled = .empty;
        ring.live = age < ring_ticks;
        return;
    }
    const mobs = scene.mobs;
    const feet = scene.player.feet_middle();
    const out = ring_px(ring.*, age) + rope_px;
    const rope: Rope = .{ .feet = feet, .out = out };
    if (age <= ring_ticks) fight_hit.hit_objects_where(scene, .flown, rope, Rope.meets);
    if (age <= ring_ticks) for (0..mobs.n) |i| {
        if (ring.struck.isSet(i) or !mobs.alive(i)) continue;
        const foot = mobs.middle(i) + @Vector(2, i32){ 0, foot_drop };
        if (!rope.meets(fixed.to_float(foot))) continue;
        ring.struck.set(i);
        self.catch_in_ring(scene, i);
    };
    var pulled = ring.pulled.iterator(.{});
    while (pulled.next()) |i| {
        const way = mobs.middle(i) - feet;
        const there = fixed.within(way, .{ 0, 0 }, pull_near);
        if (!mobs.alive(i) or self.rooted(i) == null or there) {
            ring.pulled.unset(i);
            continue;
        }
        const speed: i32 = switch (mobs.row(i).heft) {
            .small => pull_small,
            .big => pull_big,
        };
        const to = feet + fixed.scale(fixed.unit(way), pull_near);
        mobs.reel_to(i, to, speed, 1, pull_stagger, scene.solid);
    }
}

fn catch_in_ring(self: *Vein, scene: Scene, i: usize) void {
    const ring = &self.ring;
    const stage = reel_stages[ring.stage];
    const spec = scene.player.spec();
    const hp = combat.leveled(spec.damage * stage.tenths / 10, scene.player.gain);
    // the full ring flashes the world once, on the first it meets
    const flashes = ring.stage == reel_stages.len - 1 and ring.struck.count() == 1;
    if (flashes) fight_hit.jar(scene, .heavy);
    self.strikes.add(.of(scene, i));
    if (!self.strike(scene, i, .flown, hp, spec.poise)) return;
    cut_wounds(scene, i, stage.wounds);
    if (self.rooted(i) == null and self.veins_out() >= stage.veins) return;
    self.root_in(scene, i, stage.veins);
    ring.pulled.set(i);
    if (ring.drunk == stage.drinks) return;
    if (scene.statuses.stacks(Status.Carrier.mob(i), .wound) == 0) return;
    self.send_home(.of(scene, i), ring.drunk);
    ring.drunk += 1;
}

// the veins out now
fn veins_out(self: *const Vein) usize {
    var n: usize = 0;
    for (&self.roots) |*root| n += @intFromBool(root.live);
    return n;
}

// the k-th stack's blood of a blow leaves for home
fn send_home(self: *Vein, from: Mark, k: usize) void {
    var home = from;
    home.tick +%= @intCast(k * home_every);
    self.homes.add(home);
}

// the blood that reaches him: a stack each
fn bring_home(self: *Vein, scene: Scene) void {
    for (&self.homes.items) |*home| {
        const age: i32 = @bitCast(scene.tick -% home.tick);
        if (!home.live or age < home_ticks) continue;
        home.live = false;
        _ = scene.player.feed_blood();
    }
}

/// the pull down the veins: the light mobs come off their feet and are slammed before him, the
/// vein is torn out of each heavy one after his feet slipped and planted
fn answer(self: *Vein, scene: Scene) void {
    const player = scene.player;
    const ticks = player.mode_ticks;
    if (ticks == fight_form_vampire_vein.haul_up) self.haul_up(scene);
    if (ticks == fight_form_vampire_vein.haul_land) self.slam(scene);
    if (player.move != .leap) return;
    const x = player.feet_middle()[0];
    const held_for = fight_form_vampire_vein.tear_rip + 1;
    if (ticks == 0) for (&self.roots) |*root| {
        const heavy = root.live and !lifts(scene.mobs, root.mob);
        if (heavy) scene.mobs.grab(root.mob, player.feet_middle(), held_for);
    };
    if (ticks == strain_at) scene.play_at(.vamp_tear_strain, x);
    if (ticks == fight_form_vampire_vein.tear_brace) {
        scene.play_pitched(.vamp_tear_strain, x, Mixer.full, strain_pitch);
    }
    if (ticks == fight_form_vampire_vein.tear_rip) self.tear(scene);
    const slid = slide_at(ticks);
    player.move_by(player.dir.way() * @as(@Vector(2, i32), @splat(slid)), scene.solid);
}

const strain_at = 4;

// subpixels his feet go toward the mob on a tick of the tear: slipped forward, thrown back
fn slide_at(ticks: u32) i32 {
    const slip = fight_form_vampire_vein.tear_slip;
    const rip = fight_form_vampire_vein.tear_rip;
    if (ticks >= slip and ticks < slip + slip_ticks) return slip_step;
    if (ticks >= rip and ticks < rip + stagger_ticks) return -stagger_step;
    return 0;
}

fn haul_up(self: *Vein, scene: Scene) void {
    const mobs = scene.mobs;
    const player = scene.player;
    var light: [root_most]u8 = undefined;
    var n: usize = 0;
    for (&self.roots) |*root| {
        if (!root.live or !mobs.alive(root.mob) or !lifts(mobs, root.mob)) continue;
        light[n] = root.mob;
        n += 1;
    }
    if (n == 0) return;
    const feet = player.feet_middle();
    scene.play_at(.vamp_haul_yank, feet[0]);
    const way = player.dir.way();
    const aside: @Vector(2, i32) = .{ -way[1], way[0] };
    for (light[0..n], 0..) |i, k| {
        // a row of a few at a time, each behind the last; in it -1, 1 for two; -2, 0, 2 for three:
        // half the gap each
        const row = k / slam_row;
        const in_row = @min(slam_row, n - row * slam_row);
        const off = 2 * @as(i32, @intCast(k % slam_row)) - @as(i32, @intCast(in_row - 1));
        const beside = off * comptime fixed.sub(slam_apart / 2);
        const near: i32 = if (player.dir == .down) slam_below else slam_ahead;
        const ahead = near + slam_apart * @as(i32, @intCast(row));
        const spot = way * @as(@Vector(2, i32), @splat(ahead * fixed.one)) +
            aside * @as(@Vector(2, i32), @splat(beside));
        const drop = @Vector(2, i32){ 0, mobs.foot_y(i) - mobs.middle(i)[1] };
        mobs.grab(i, feet, haul_stagger);
        self.hauls[k] =
            .{ .live = true, .mob = i, .from = mobs.middle(i), .to = feet + spot - drop };
    }
}

/// the hauled mobs through the air on the mockup's arc; let go of (the move cut, the mob dead) one
/// only falls
fn fly(self: *Vein, scene: Scene, answers: bool) void {
    const mobs = scene.mobs;
    const player = scene.player;
    // a new answer begun over the last one's haul lets that one go as a cut does
    const holds = answers and player.mode_ticks >= fight_form_vampire_vein.haul_up;
    for (&self.hauls) |*haul| {
        if (!haul.live) continue;
        const i = haul.mob;
        if (!holds or !mobs.alive(i)) haul.cut = true;
        if (haul.cut) {
            haul.fall += fall_pull;
            haul.lift -= haul.fall;
            if (haul.lift > 0) continue;
            haul.live = false;
            const feet = @Vector(2, i32){ mobs.middle(i)[0], mobs.foot_y(i) + fixed.one };
            scene.parts.burst(.dust, feet, 1, 6, 1.0, 0.2);
            scene.play_at(.thud, feet[0]);
            continue;
        }
        const pose = arc_at(player.mode_ticks - fight_form_vampire_vein.haul_up);
        const past = player.dir.way() * @as(@Vector(2, i32), @splat(hang_px));
        const goal = fixed.to_float(haul.to + past - haul.from);
        const gone = goal * @as(@Vector(2, f32), @splat(pose.way));
        const flown = haul.from + fixed.from_floats(gone);
        haul.lift = pose.lift;
        const at = if (pose.falls) haul.to else flown;
        mobs.reel_to(i, at, haul_step, haul_steps, haul_stagger, scene.solid);
    }
}

// the mockup's arc, ticks from the ground up: the share of the way to its hanging spot, its height
const Arc = struct { way: f32, lift: f32, falls: bool = false };

fn arc_at(age: u32) Arc {
    const up = fight_form_vampire_vein.haul_top - fight_form_vampire_vein.haul_up;
    const down = fight_form_vampire_vein.haul_slam - fight_form_vampire_vein.haul_up;
    const whole = fight_form_vampire_vein.haul_land - fight_form_vampire_vein.haul_up;
    if (age < up) {
        const u: f32 = @floatCast(vampire_ink.ease_out(@as(f64, float(age + 1)) / up));
        return .{ .way = u, .lift = u * lift_px };
    }
    if (age < down) {
        const u = float(age - up) / (down - up);
        const bob: f32 = @floatCast(trig.sin(u * std.math.pi));
        return .{ .way = 1, .lift = lift_px + hang_bob * bob };
    }
    const fallen = float(age - down + 1) / (whole - down);
    return .{ .way = 1, .lift = lift_px * (1 - fallen), .falls = true };
}

/// the slam: every hauled mob lands at once, one shock through all that stand there, a print of its
/// blood under each
fn slam(self: *Vein, scene: Scene) void {
    const mobs = scene.mobs;
    const gain = scene.player.gain;
    var n: i32 = 0;
    var sum: @Vector(2, i32) = .{ 0, 0 };
    for (&self.hauls) |*haul| if (haul.live and !haul.cut) {
        n += 1;
        sum += mobs.middle(haul.mob);
    };
    if (n == 0) return;
    // a constant a case: no divide
    const middle = switch (n) {
        inline 1...root_most => |count| @divTrunc(sum, @as(@Vector(2, i32), @splat(count))),
        else => unreachable,
    };
    const spread = slam_radius + slam_gain * @as(i32, gain) +
        @divTrunc((@min(n, slam_row) - 1) * slam_apart, 2);
    const spec = class.spec(.vein, .reel);
    const own = combat.leveled(spec.damage, gain);
    const shock = combat.leveled(shock_hp, gain);
    scene.play_at(.vamp_haul_slam, middle[0]);
    // a tear follows: the rip holds the world, once a move
    const weight: combat.Weight = if (scene.player.move == .leap) .flown else .heavy;
    if (weight == .flown) fight_hit.jar(scene, .heavy);
    var slammed: Mobs.Set = .empty;
    for (&self.hauls) |*haul| {
        if (!haul.live or haul.cut) continue;
        haul.live = false;
        slammed.set(haul.mob);
        self.prints.add(.of(scene, haul.mob));
        _ = self.strike(scene, haul.mob, weight, own, spec.poise);
        if (self.rooted(haul.mob)) |k| {
            self.roots[k].wait = @min(self.roots[k].wait, slam_pulse);
        }
    }
    for (0..mobs.n) |i| {
        if (slammed.isSet(i) or !mobs.alive(i)) continue;
        if (!fixed.within(mobs.middle(i), middle, spread * fixed.one)) continue;
        _ = self.strike(scene, i, .flown, shock, shock_poise);
    }
    const around = fixed.box_about(middle, @splat(2 * spread));
    strike_things(scene, around, shock);
}

/// the vein torn out of every heavy mob: more hp the more wounds, each wound's blood home a stack
fn tear(self: *Vein, scene: Scene) void {
    const mobs = scene.mobs;
    const spec = scene.player.spec();
    var sent: usize = 0;
    for (&self.roots) |*root| {
        const i = root.mob;
        if (!root.live or !mobs.alive(i) or lifts(mobs, i)) continue;
        const wounds = scene.statuses.stacks(Status.Carrier.mob(i), .wound);
        const mark = Mark.of(scene, i);
        self.break_off(scene, root, .torn);
        const hp = combat.leveled(spec.damage + torn_hp * @as(u16, wounds), scene.player.gain);
        _ = self.strike(scene, i, .heavy, hp, spec.poise);
        for (0..@min(wounds, scene.player.most_blood() -| sent)) |_| {
            self.send_home(mark, sent);
            sent += 1;
        }
        scene.play_at(.vamp_tear_rip, mobs.middle(i)[0]);
    }
}

fn float(n: anytype) f32 {
    return @floatFromInt(n);
}
