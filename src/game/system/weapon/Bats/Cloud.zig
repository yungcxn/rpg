//! Batcall's light hold: bats gather on the coat in two stages, let go they sweep out as a cloud

// gathering since the light turned into the hold
gathering: bool = false,
gathered: u32 = 0,
level: u8 = 1,
// the cloud sent: the tick it left, where from and which way, its stage's look and deeds
live: bool = false,
sent: u32 = 0,
stage: u8 = 1,
from: [2]f32 = .{ 0, 0 },
way: @FieldType(Player, "dir") = .right,
struck: Mobs.Set = .empty,
dummy_struck: bool = false,
// bats that drank from a wound: each heals him once home
fed: u8 = 0,
// where he is now from where he let it go (ahead, aside): the way home
home: [2]f64 = .{ 0, 0 },
healed: bool = false,

const Cloud = @This();

const fixed = @import("engine:fixed.zig");
const Bats = @import("../Bats.zig");
const Bites = @import("Bites.zig");
const Context = @import("../Context.zig");
const Knocks = @import("../Knocks.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Dummy = @import("../../../entity/Dummy.zig");
const Player = @import("../../../Player.zig");
const Scene = @import("../../Scene.zig");
const combat = @import("../../../fight/combat.zig");
const class = @import("../../../fight/class.zig");
const fight_form_vampire_bats = @import("../../../fight/form/vampire/bats.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const health = @import("../../../player/health.zig");
const fight_hit = @import("../../fight/hit.zig");
const game_overworld = @import("../../../overworld.zig");
const path = @import("../../../art/form/vampire/swarm.zig").cloud;

const home_ticks = (path.sweep - 2 + path.homing) * Bats.tick_frames;
const sweep_ticks = path.sweep * Bats.tick_frames;
/// ticks from its release to its last trace (a healed coat glows on a little)
const cloud_ticks = 84;
const bat_heal = 2;
const throw_speed = fixed.sub(2.6);
// the marks a body shows, one alone past the first few of a crowd
const bat_nips = 3;
const few_struck = 5;

const first_bats = 4;

/// ticks after the hold's press bat `b` breaks in at the edge: four first, the first stage's
/// rest, then the second stage's
pub fn arrival(b: usize, level: usize) u32 {
    const late = path.count(1);
    if (b < level) return hold_from;
    if (b < first_bats) return hold_from + @as(u32, @intCast(b)) * 4;
    if (b < late) return hold_from + 12 + @as(u32, @intCast(b - first_bats)) * 2;
    const at: u32 = @intCast(b - late);
    return fight_form_vampire_bats.cloud_from - 8 + at * 2;
}
/// the tick of the press the light turns into the hold
const hold_from: u32 = class.spec(.bats, .light1).windup;

/// the stage a hold of `held` ticks has reached at `level`, 0: none yet
fn stage_of(held: u32, level: u8) u8 {
    if (held < fight_form_vampire_bats.cloud_from) return 0;
    return if (level >= 2 and held >= fight_form_vampire_bats.cloud_whole_from) level else 1;
}

pub fn step(self: *Cloud, bats: *Bats, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const held = context.held == .bats and player.mode == .attack and player.move == .channel;
    if (held) self.gather(bats, scene) else if (self.gathering) self.release(bats, context);
    if (self.live) self.sweep(bats, context);
}

fn gather(self: *Cloud, bats: *Bats, scene: Scene) void {
    const player = scene.player;
    const x = player.feet_middle()[0];
    const ticks = player.mode_ticks;
    if (!self.gathering) {
        bats.flick.settle();
        self.gathering = true;
        self.gathered = scene.tick -% ticks;
        self.level = @as(u8, player.gain) + 1;
        scene.play_at(.vamp_gather, x);
    }
    if (ticks == fight_form_vampire_bats.cloud_from) scene.play_at(.vamp_gather_ready, x);
    if (self.level < 2) return;
    if (ticks == fight_form_vampire_bats.cloud_from - 4) scene.play_at(.vamp_gather, x);
    if (ticks != fight_form_vampire_bats.cloud_whole_from) return;
    scene.play_pitched(.vamp_gather_ready, x, Mixer.full, ready_up);
}
const ready_up = 48;

// let go: the stage reached flies out for its mana; too soon it is a flick off the coat; cut
// short by a hit or a roll the bats leave
fn release(self: *Cloud, bats: *Bats, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    self.gathering = false;
    const ticks = scene.tick -% self.gathered;
    const landed = self.on_coat(ticks);
    const channeled = player.mode == .attack and player.move == .channeled;
    const flicked = player.mode == .attack and player.spec().motion == .flick;
    if (!channeled and !flicked) return bats.scatter(context, landed, false);

    const stage = stage_of(player.niche.held_ticks, self.level);
    const price = class.spec(.bats, .channeled).mana;
    const pays = scene.vitals.mana >= health.in_parts(price);
    if (stage > 0 and pays) {
        if (flicked) player.follow(.channeled);
        return self.send(scene, stage);
    }
    if (stage > 0) player.events.no_mana = true;
    if (channeled) return bats.scatter(context, landed, false);
    bats.flick.call(scene, .flung);
    bats.scatter(context, landed -| self.level, false);
}

/// the bats clinging to the coat `ticks` after the press
fn on_coat(self: *const Cloud, ticks: u32) usize {
    var n: usize = 0;
    for (0..path.count(self.level)) |b| n += @intFromBool(ticks >= arrival(b, self.level));
    return n;
}

fn send(self: *Cloud, scene: Scene, stage: u8) void {
    if (self.live) self.come_home(scene);
    const player = scene.player;
    self.live = true;
    self.sent = scene.tick;
    self.stage = stage;
    self.from = fixed.to_float(player.feet_middle());
    self.way = player.dir;
    self.struck = .empty;
    self.dummy_struck = false;
    self.fed = 0;
    self.healed = false;
    self.home = .{ 0, 0 };
    scene.play_at(.vamp_cloud, player.feet_middle()[0]);
}

fn sweep(self: *Cloud, bats: *Bats, context: Context) void {
    const scene = context.scene;
    const age = scene.tick -% self.sent;
    if (age >= cloud_ticks) {
        self.live = false;
        return;
    }
    self.home = self.way_home(fixed.to_float(scene.player.feet_middle()));
    if (age == home_ticks) self.come_home(scene);
    if (spent_for(age) != null) return;
    const out = Bats.frames_of(age);
    const clock = Bats.frames_of(scene.tick);
    for (0..path.count(self.stage)) |b| {
        const place = path.at(self.stage, b, out, clock, self.home) orelse continue;
        const at = Bats.beside(self.from, self.way, place.ahead, place.aside);
        const point: Bats.Point = .{ .x = at[0], .ground = at[1], .up = @floatCast(place.up) };
        self.pass(bats, context, point, b);
    }
}

/// ticks since the cloud `age` ticks after its release can bite nobody any more, null while it can
pub fn spent_for(age: u32) ?u32 {
    return if (age > sweep_ticks) age - sweep_ticks else null;
}

fn way_home(self: *const Cloud, feet: [2]f32) [2]f64 {
    const x = feet[0] - self.from[0];
    const y = feet[1] - self.from[1];
    return switch (self.way) {
        .right => .{ x, y },
        .left => .{ -x, y },
        .down => .{ y, -x },
        .up => .{ -y, x },
    };
}

// bat `b` over what it passes: each body bitten once by the cloud
fn pass(self: *Cloud, bats: *Bats, context: Context, point: Bats.Point, b: usize) void {
    const scene = context.scene;
    const spec = class.spec(.bats, .channeled);
    const damage = combat.leveled(spec.damage, @intCast(self.level - 1));
    const box = point.box(self.stage);
    fight_hit.hit_objects(scene, box, .flown);
    if (!self.dummy_struck and fixed.overlaps(box, Dummy.body(game_overworld.built.dummy))) {
        self.dummy_struck = true;
        fight_hit.hit_dummy(scene, if (self.way == .left) -1 else 1, damage, .flown);
    }
    var met = scene.mobs.meet(box, .body, &self.struck);
    while (met.next()) |i| {
        const from = fixed.from_floats(self.from);
        const wounds = Bites.wounds(scene, i);
        const at = Bats.target(scene.mobs, i, from, 0);
        const bit = bats.bites.land(scene, i, at, from, .{
            .damage = damage,
            .poise = spec.poise,
            .sound = .vamp_cloud_bite,
            .seed = b,
        });
        if (!bit) continue;
        const few = self.struck.count() <= few_struck;
        if (few) for (1..bat_nips) |k| {
            const side: f32 = if (k % 2 == 0) -4 else 5;
            const more: Bats.Point = .{ .x = at.x + side, .ground = at.ground, .up = at.up + 3 };
            bats.bites.mark(scene, i, more, b + k);
        };
        // the bats that come home carry their blood themselves
        const carried = self.stage >= 2;
        if (carried) self.fed += wounds;
        bats.bites.drink(scene, i, at, wounds, if (carried) 0 else 1, 0);
        if (self.stage < 3) continue;
        const way = self.way.way() * @as(@Vector(2, i32), @splat(fixed.one));
        bats.bites.toss(scene, i);
        context.knocks.hurl(scene, i, way, throw_speed, Knocks.slam_harm(damage));
    }
}

// the bats back in his coat: each that drank heals him
fn come_home(self: *Cloud, scene: Scene) void {
    if (self.stage < 2 or self.healed) return;
    self.healed = true;
    const full = scene.skilltree.max_health;
    const hp = @as(u16, self.fed) * bat_heal;
    scene.vitals.health = health.heal(scene.vitals.health, scene.player.drunk(hp), full);
    scene.play_at(.vamp_cloud_home, scene.player.feet_middle()[0]);
}
