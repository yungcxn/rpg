//! Kittygun in play: the rounds and their pull, the shotgun's pellets, the pounce
const std = @import("std");
const recipe = @import("recipe");
const fight_shot = @import("../fight/shot.zig");
const fight_hit = @import("../fight/hit.zig");
const combat = @import("../../fight/combat.zig");
const class = @import("../../fight/class.zig");
const Scene = @import("../Scene.zig");
const Shots = @import("../../entity/Shots.zig");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");

const Context = @import("Context.zig");
const Player = @import("../../Player.zig");
const art_player = @import("../../art/player.zig");
const aim = @import("aim.zig");
const fight_weapon_kittygun = @import("../../fight/weapon/kittygun.zig");

const Kittygun = @This();

// kb/design/weapons.txt Kittygun levels: by blade gain, the pull's half angle, the shotgun cone's
// half angle and the ticks its pellets skip (a tile less flight a level below the top)
pub const pull_degrees = [3]f32{ 30, 45, 60 };
const cone_degrees = [3]f32{ 24, 18, 12 };
pub const pull_cos = blk: {
    var out: [pull_degrees.len]f32 = undefined;
    for (&out, pull_degrees) |*least, degrees| least.* = @cos(std.math.degreesToRadians(degrees));
    break :blk out;
};
const pellet_skip = [3]u16{ 8, 4, 0 };
pub const pellets = 7;
// each pellet's turn off the aim, spread evenly over the cone
const pellet_turns = blk: {
    var out: [cone_degrees.len][pellets]@Vector(2, i32) = undefined;
    for (&out, cone_degrees) |*turns, degrees| for (turns, 0..) |*turn, k| {
        const share = @as(f32, @floatFromInt(k)) / (pellets - 1) * 2 - 1;
        turn.* = fixed.turn_of(share * std.math.degreesToRadians(degrees));
    };
    break :blk out;
};

// the pounce: px a tick out and home, px from the hand it reaches at most, ticks between rakes
const leap_speed = fixed.sub(4);
const home_speed = fixed.sub(5);
pub const leap_reach = fixed.sub(64);
pub const rakes = 3;
pub const rake_ticks = 8;

// idle with the cat in the arms: ticks before it purrs, then a purr each cycle on and on, quiet
const purr_after = 3 * layout.ticks_per_second;
const purr_cycle = 66;
const purr_gain = 200;

pub const Leap = enum { home, out, rake, back };

// the cat out of the arms: where it is (in the air, as a shot's middle), the facing it leapt
// at and what it rakes
leap: Leap = .home,
pos: @Vector(2, i32) = .{ 0, 0 },
dir: SheetStrip.Dir = .down,
prey: ?aim.Prey = null,
ticks: u16 = 0,
raked: u8 = 0,
// the mob the riposte's blast went at: it stays down past the riposte's end, as a blade's does
// (system/weapon.zig strike), once the pellets have struck
riposted: ?u8 = null,

/// the cat's mouth, where its rounds go out and its leap starts: its firing cell's flash point
/// (art_player.kitty.flash_at), the cell's middle over the feet's, its top on the body's
pub fn mouth(player: *const Player, level: u2) @Vector(2, i32) {
    const at = art_player.kitty.flash_at[level].get(player.dir);
    const cell_half = art_player.kitty.cell_px / 2;
    const feet_x = fixed.middle(player.feet())[0];
    const top = fixed.px(player.pos)[1];
    const x = feet_x + (@as(i32, at[0]) - cell_half) * fixed.one;
    return .{ x, (top + at[1]) * fixed.one };
}

fn held_mouth(scene: Scene) @Vector(2, i32) {
    return mouth(scene.player, scene.skilltree.blade_gain(.kittygun));
}

// a round leaves the mouth, its ground at most `round_lead` px over the feet's: from the back the
// flash shows over the head and the round rises from behind it
fn round_from(scene: Scene, kind: Shots.Kind) @Vector(2, i32) {
    const from = held_mouth(scene);
    const up = Shots.specs.getPtrConst(kind).up;
    const lowest = scene.player.feet_middle()[1] - (round_lead + up) * fixed.one;
    return .{ from[0], @max(from[1], lowest) };
}

const round_lead = 6;

/// the rounds go out on their ticks and the release lets the cat go; no move strikes a blade
pub fn blade(self: *Kittygun, context: Context, box: ?[4]i32) ?[4]i32 {
    const scene = context.scene;
    const player = scene.player;
    const shooting = context.held == .kittygun and player.mode == .attack;
    if (!shooting) return box;

    const spec = player.spec();
    const ticks = player.mode_ticks;
    if (!spec.out(ticks)) return null;
    if (player.move == .charged) {
        if (ticks == spec.windup and self.leap == .home) self.launch(scene);
        return null;
    }
    const since = ticks - spec.windup;
    const round = since / combat.round_ticks;
    if (since % combat.round_ticks == 0 and round < spec.niche.rounds) self.fire(scene, spec);
    return null;
}

pub const Fired = struct { kind: Shots.Kind, ticks: u16 };

/// the round a firing move let go last and the ticks since (its muzzle flash); none before the
/// first or in the pounce
pub fn last_round(player: *const Player) ?Fired {
    const firing = player.mode == .attack and player.move != .charged and
        player.fighter() == .kittygun;
    if (!firing) return null;
    const spec = player.spec();
    if (player.mode_ticks < spec.windup or spec.niche.rounds == 0) return null;
    const since = player.mode_ticks - spec.windup;
    const fired = @min(since / combat.round_ticks, spec.niche.rounds - 1);
    const ticks = since - fired * combat.round_ticks;
    return .{ .kind = round_of(player.move), .ticks = @intCast(ticks) };
}

fn fire(self: *Kittygun, scene: Scene, spec: combat.Spec) void {
    const gain = scene.skilltree.blade_gain(.kittygun);
    const damage = combat.leveled(spec.damage, gain);
    const least = pull_cos[gain];
    const prey = aim.nearest_ahead(scene.player, scene.mobs, least, bullet_flight);
    if (scene.player.move == .riposte) self.riposted = aim.mob(prey);
    const player = scene.player;
    const kind = round_of(player.move);
    const from = round_from(scene, kind);
    const ground = from + fixed.from_px(.{ 0, Shots.specs.getPtrConst(kind).up });
    const way = aim.toward(scene, prey, ground);
    if (kind != .bullet) scene.sounds.insert(voice(scene).hiss);
    if (kind != .pellet) return fight_shot.shoot(scene, kind, .player, from, way, damage);

    for (pellet_turns[gain]) |turn| {
        const turned = fixed.rotate(way, turn);
        fight_shot.shoot(scene, .pellet, .player, from, turned, damage);
        scene.shots.skip(scene.shots.n - 1, pellet_skip[gain]);
    }
}

pub const bullet_flight = Shots.flight(.bullet);

/// what a move fires: the blasts pellets, level 3's heavy round a slug, the rest bullets
fn round_of(move: combat.Move) Shots.Kind {
    return switch (move) {
        .heavy, .heavy2, .riposte => .pellet,
        .finisher => .slug,
        .light1, .light2, .light3, .light4, .charge, .charged, .roll_attack => .bullet,
        .sprint_attack, .parry, .flurry, .rip, .whirl, .reel, .leap => .bullet,
        .reach_level, .reach_run => .bullet,
        .run_hop, .late_light, .late_heavy, .lunge, .back_cut, .side_cut, .caught => .bullet,
        .catch_cut,
        .stage1,
        .stage2,
        .stage3,
        .stage4,
        .stage5,
        .arm_light1,
        .arm_light2,
        .arm_light3,
        .arm_light4,
        .arm_heavy1,
        .arm_heavy2,
        .arm_heavy3,
        .arm_heavy4,
        => .bullet,
        .channel, .channeled => .bullet,
    };
}

fn voice(scene: Scene) fight_weapon_kittygun.Calls {
    return fight_weapon_kittygun.calls[scene.skilltree.blade_gain(.kittygun)];
}

/// the charge's growl while the cat is held (system/player/sound.zig charge_growl)
pub fn growl(scene: Scene) ?recipe.Id {
    return if (scene.player.fighter() == .kittygun) voice(scene).growl else null;
}

// the nearest prey ahead within the leap's reach; none: the cat leaps out and back
fn launch(self: *Kittygun, scene: Scene) void {
    scene.sounds.insert(voice(scene).yowl);
    self.* = .{
        .leap = .out,
        .pos = held_mouth(scene),
        .dir = scene.player.dir,
        .prey = aim.nearest_ahead(scene.player, scene.mobs, 0, leap_reach),
    };
}

/// the cat out: it leaps to its prey, rakes it, springs home to the arms; a level's longer bursts
/// are set outside a move (Player.Niche.volley_levels); the second blast's kick hops back
pub fn step(self: *Kittygun, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const holding = context.held == .kittygun;
    if (holding and player.mode != .attack) {
        player.niche.volley_levels = scene.skilltree.blade_gain(.kittygun);
    }
    const riposting = holding and player.mode == .attack and player.move == .riposte;
    if (!riposting) self.riposted = null;
    if (riposting) if (self.riposted) |i| {
        const left: u16 = @intCast(player.spec().total() - player.mode_ticks);
        scene.mobs.keep_down(i, left + combat.riposte_lead);
    };
    if (holding and player.mode == .attack and player.move == .heavy2) {
        player.niche.hops_back = true;
        _ = player.hop_back(player.spec(), scene.solid);
    }
    switch (self.leap) {
        .home => {},
        .out => self.leaping(scene),
        .rake => self.raking(scene),
        .back => {
            const hand = held_mouth(scene);
            self.pos = fixed.toward(self.pos, hand, home_speed);
            if (@reduce(.And, self.pos == hand)) {
                self.* = .{};
                scene.sounds.insert(voice(scene).chirp);
            }
        },
    }
    player.niche.cat_out = self.leap != .home;
    const idle = holding and player.mode == .idle and self.leap == .home;
    const ticks = player.mode_ticks;
    if (idle and ticks >= purr_after and (ticks - purr_after) % purr_cycle == 0) {
        scene.put(voice(scene).purr, purr_gain, 0, 0);
    }
}

fn leaping(self: *Kittygun, scene: Scene) void {
    self.claws_things(scene);
    defer self.claws_things(scene);
    const prey = self.prey orelse {
        const facing = fixed.from_px(scene.player.dir.way());
        const spot = held_mouth(scene) + fixed.scale(facing, leap_reach);
        self.pos = fixed.toward(self.pos, spot, leap_speed);
        self.prey = self.met(scene);
        if (self.prey == null and @reduce(.And, self.pos == spot)) self.leap = .back;
        return;
    };
    if (!aim.alive(scene.mobs, prey)) {
        self.leap = .back;
        return;
    }
    const target = aim.middle(scene, prey);
    self.pos = fixed.toward(self.pos, target, leap_speed);
    if (!@reduce(.And, self.pos == target)) return;
    self.leap = .rake;
    self.ticks = 0;
}

// its leap is seen from the hand, the prey it seeks from his feet: who stands past that, or comes
// into its way, is what it lands on
fn met(self: *const Kittygun, scene: Scene) ?aim.Prey {
    const body = fight_shot.target(scene, fixed.box_about(self.pos, @splat(lands_on)), .empty);
    return switch (body orelse return null) {
        .mob => |i| .{ .mob = @intCast(i) },
        .dummy => .dummy,
        .object => null,
    };
}
const lands_on = 10;

fn claws_things(self: *const Kittygun, scene: Scene) void {
    const wide = 20;
    fight_hit.hit_objects(scene, fixed.box_about(self.pos, @splat(wide)), .heavy);
}

// a rake on landing, then every `rake_ticks`; the cat rides its prey till the last or its fall
fn raking(self: *Kittygun, scene: Scene) void {
    const prey = self.prey.?;
    if (!aim.alive(scene.mobs, prey) or self.raked == rakes) {
        self.leap = .back;
        return;
    }
    self.pos = aim.middle(scene, prey);
    defer self.ticks += 1;
    if (self.ticks % rake_ticks != 0) return;

    self.raked += 1;
    const spec = class.spec(.kittygun, .charged);
    const damage = combat.leveled(spec.damage, scene.skilltree.blade_gain(.kittygun));
    const from = scene.player.feet_middle();
    switch (prey) {
        .mob => |i| {
            const sound = fight_hit.sounds_of(.kittygun).hit;
            _ = fight_hit.hit_mob(scene, i, .heavy, damage, spec.poise, from, sound);
        },
        .dummy => {
            fight_hit.hit_dummy(scene, if (self.pos[0] < from[0]) -1 else 1, damage, .heavy);
            scene.play_at(fight_hit.sounds_of(.kittygun).hit, self.pos[0]);
        },
    }
}

/// while the cat is out the arms are empty: no shot, blast or parry; the roll goes on, and
/// another class in hand fights on
pub fn bare(
    self: *const Kittygun,
    fighter: combat.Weapon,
    press: combat.Press,
) combat.Press {
    if (self.leap == .home or fighter != .kittygun) return press;
    return switch (press) {
        .none, .roll => press,
        .light, .heavy, .parry, .spell => .none,
    };
}

/// a respawn puts the cat back in the arms
pub fn reset(self: *Kittygun, _: Context) void {
    self.* = .{};
}
