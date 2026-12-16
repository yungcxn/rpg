//! Kittygun in play: the rounds and their pull, the shotgun's pellets, the pounce
const std = @import("std");
const recipe = @import("recipe");
const fight_shot = @import("../fight/shot.zig");
const fight_hit = @import("../fight/hit.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_class = @import("../../fight/class.zig");
const Scene = @import("../Scene.zig");
const EntityShots = @import("../../entity/Shots.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");

const Context = @import("Context.zig");
const Player = @import("../../Player.zig");
const art_player = @import("../../art/player.zig");
const EntityDummy = @import("../../entity/Dummy.zig");
const overworld = @import("../../overworld.zig");
const fight_weapon_kittygun = @import("../../fight/weapon/kittygun.zig");

const Kittygun = @This();

// kb/design/weapons.txt Kittygun levels: by blade gain, the pull's half angle, the shotgun cone's
// half angle and the ticks its pellets skip (a tile less flight a level below the top)
const pull_degrees = [3]f32{ 30, 45, 60 };
const cone_degrees = [3]f32{ 24, 18, 12 };
const pellet_skip = [3]u16{ 8, 4, 0 };
pub const pellets = 7;

// the pounce: px a tick out and home, px from the hand it reaches at most, ticks between rakes
const leap_speed = 4;
const home_speed = 5;
const leap_reach = 64;
pub const rakes = 3;
pub const rake_ticks = 8;

// idle with the cat in the arms: ticks before it purrs, then a purr each cycle on and on, quiet
const purr_after = 3 * engine_shader_layout.ticks_per_second;
const purr_cycle = 66;
const purr_gain = 200;

pub const Leap = enum { home, out, rake, back };

/// what the pull draws a round onto and the pounce leaps at: a living mob or the training dummy
pub const Prey = union(enum) { mob: u8, dummy };

// the cat out of the arms: where it is (in the air, as a shot's middle), the facing it leapt
// at and what it rakes
leap: Leap = .home,
pos: @Vector(2, f32) = .{ 0, 0 },
dir: EngineSheetStrip.Dir = .down,
prey: ?Prey = null,
ticks: u16 = 0,
raked: u8 = 0,
// the mob the riposte's blast went at: it stays down past the riposte's end, as a blade's does
// (system/weapon.zig strike), once the pellets have struck
riposted: ?u8 = null,

/// the cat's mouth, where its rounds go out and its leap starts: its firing cell's flash point
/// (art_player.kitty.flash_at), the cell's middle over the feet's, its top on the body's
pub fn mouth(player: *const Player, level: u2) @Vector(2, f32) {
    const at = art_player.kitty.flash_at[level].get(player.dir);
    const cell_half = art_player.kitty.cell_px / 2;
    const corner: @Vector(2, f32) = .{ player.feet_middle()[0] - cell_half, player.pos[1] };
    return corner + @Vector(2, f32){ @floatFromInt(at[0]), @floatFromInt(at[1]) };
}

fn held_mouth(scene: Scene) @Vector(2, f32) {
    return mouth(scene.player, scene.skilltree.blade_gain(.kittygun));
}

// a round leaves the mouth, its ground at most `round_lead` px over the feet's: from the back the
// flash shows over the head and the round rises from behind it
fn round_from(scene: Scene, kind: EntityShots.Kind) @Vector(2, f32) {
    const from = held_mouth(scene);
    const lowest = scene.player.feet_middle()[1] - round_lead - EntityShots.specs.get(kind).up;
    return .{ from[0], @max(from[1], lowest) };
}

const round_lead = 6;

// where prey stands: its middle over its feet, the line a round's ground track must meet
fn ground(scene: Scene, prey: Prey) @Vector(2, f32) {
    return switch (prey) {
        .mob => |i| .{ scene.mobs.middle(i)[0], scene.mobs.foot_y(i) },
        .dummy => EntityDummy.feet(overworld.baked.dummy),
    };
}

// where the cat rakes prey: its body's middle
fn middle(scene: Scene, prey: Prey) @Vector(2, f32) {
    return switch (prey) {
        .mob => |i| scene.mobs.middle(i),
        .dummy => overworld.baked.dummy + EntityDummy.hit_at,
    };
}

fn alive(scene: Scene, prey: Prey) bool {
    return switch (prey) {
        .mob => |i| scene.mobs.alive(i),
        .dummy => true,
    };
}

// the nearest prey within `reach` px of the feet whose way leaves the facing by less than the
// angle of cosine `least`
fn nearest_ahead(scene: Scene, least: f32, reach: f32) ?Prey {
    var best: ?Prey = null;
    var nearest = reach;
    for (0..scene.mobs.n + 1) |i| {
        const prey: Prey = if (i == scene.mobs.n) .dummy else .{ .mob = @intCast(i) };
        if (!alive(scene, prey)) continue;
        const to = ground(scene, prey) - scene.player.feet_middle();
        const away = engine_vecmath.len(to);
        if (away > nearest or @reduce(.Add, to * scene.player.dir.ahead()) <= least * away) {
            continue;
        }
        nearest = away;
        best = prey;
    }
    return best;
}

/// the rounds go out on their ticks and the release lets the cat go; no move strikes a blade
pub fn blade(self: *Kittygun, context: Context, box: ?[4]f32) ?[4]f32 {
    const scene = context.scene;
    const player = scene.player;
    const shooting = player.fighter() == .kittygun and player.mode == .attack;
    if (!shooting) return box;

    const spec = player.spec();
    const ticks = player.mode_ticks;
    if (!spec.out(ticks)) return null;
    if (player.move == .charged) {
        if (ticks == spec.windup and self.leap == .home) self.launch(scene);
        return null;
    }
    const since = ticks - spec.windup;
    const round = since / fight_combat.round_ticks;
    if (since % fight_combat.round_ticks == 0 and round < spec.niche.rounds) self.fire(scene, spec);
    return null;
}

pub const Fired = struct { kind: EntityShots.Kind, ticks: u16 };

/// the round a firing move let go last and the ticks since (its muzzle flash); none before the
/// first or in the pounce
pub fn last_round(player: *const Player) ?Fired {
    const firing = player.fighter() == .kittygun and player.mode == .attack and
        player.move != .charged;
    if (!firing) return null;
    const spec = player.spec();
    if (player.mode_ticks < spec.windup or spec.niche.rounds == 0) return null;
    const since = player.mode_ticks - spec.windup;
    const fired = @min(since / fight_combat.round_ticks, spec.niche.rounds - 1);
    const ticks = since - fired * fight_combat.round_ticks;
    return .{ .kind = round_of(player.move), .ticks = @intCast(ticks) };
}

fn fire(self: *Kittygun, scene: Scene, spec: fight_combat.Spec) void {
    const gain = scene.skilltree.blade_gain(.kittygun);
    const damage = fight_combat.leveled(spec.damage, gain);
    const least = @cos(std.math.degreesToRadians(pull_degrees[gain]));
    const prey = nearest_ahead(scene, least, bullet_flight);
    if (scene.player.move == .riposte) self.riposted = if (prey) |p| switch (p) {
        .mob => |i| i,
        .dummy => null,
    } else null;
    const player = scene.player;
    const kind = round_of(player.move);
    const from = round_from(scene, kind);
    const way = aim(scene, prey, from + @Vector(2, f32){ 0, EntityShots.specs.get(kind).up });
    if (kind != .bullet) scene.sounds.insert(voice(scene).hiss);
    if (kind != .pellet) return fight_shot.shoot(scene, kind, .player, from, way, damage);

    const cone = std.math.degreesToRadians(cone_degrees[gain]);
    for (0..pellets) |k| {
        const share = @as(f32, @floatFromInt(k)) / (pellets - 1) * 2 - 1;
        fight_shot.shoot(scene, .pellet, .player, from, turned(way, share * cone), damage);
        scene.shots.skip(scene.shots.n - 1, pellet_skip[gain]);
    }
}

/// what a move fires: the blasts pellets, level 3's heavy round a slug, the rest bullets
fn round_of(move: fight_combat.Move) EntityShots.Kind {
    return switch (move) {
        .heavy, .heavy2, .riposte => .pellet,
        .finisher => .slug,
        .light1, .light2, .light3, .light4, .charge, .charged, .roll_attack => .bullet,
        .sprint_attack, .parry, .howl, .flurry, .rip, .whirl, .reel, .leap => .bullet,
        .reach_level, .reach_run => .bullet,
        .run_hop, .late_light, .late_heavy, .lunge, .back_cut, .side_cut, .caught => .bullet,
        .catch_cut, .level1, .level2, .level3, .level4, .level5 => .bullet,
    };
}

/// onto the prey's ground from the ground under the mouth (the round flies its height over that
/// line), else along the facing
fn aim(scene: Scene, prey: ?Prey, from: @Vector(2, f32)) @Vector(2, f32) {
    const target = prey orelse return scene.player.dir.ahead();
    return engine_vecmath.unit(ground(scene, target) - from);
}

const bullet_flight = flight(.bullet);

// px a kind flies its whole curve
fn flight(kind: EntityShots.Kind) f32 {
    var px: f32 = 0;
    for (EntityShots.specs.get(kind).speeds) |speed| px += speed;
    return px;
}

fn turned(way: @Vector(2, f32), radians: f32) @Vector(2, f32) {
    const cos = @cos(radians);
    const sin = @sin(radians);
    return .{ way[0] * cos - way[1] * sin, way[0] * sin + way[1] * cos };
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
        .prey = nearest_ahead(scene, 0, leap_reach),
    };
}

/// the cat out: it leaps to its prey, rakes it, springs home to the arms; a level's longer bursts
/// are set outside a move (Player.Niche.volley_levels); the second blast's kick hops back
pub fn step(self: *Kittygun, context: Context, _: ?[4]f32) void {
    const scene = context.scene;
    const player = scene.player;
    const holding = player.fighter() == .kittygun;
    if (holding and player.mode != .attack) {
        player.niche.volley_levels = scene.skilltree.blade_gain(.kittygun);
    }
    const riposting = holding and player.mode == .attack and player.move == .riposte;
    if (!riposting) self.riposted = null;
    if (riposting) if (self.riposted) |i| {
        const left: u16 = @intCast(player.spec().total() - player.mode_ticks);
        scene.mobs.keep_down(i, left + fight_combat.riposte_lead);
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
            self.pos = engine_vecmath.toward(self.pos, hand, home_speed);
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
    const prey = self.prey orelse {
        const ahead: @Vector(2, f32) = @splat(leap_reach);
        const facing = scene.player.dir.ahead();
        const spot = held_mouth(scene) + facing * ahead;
        self.pos = engine_vecmath.toward(self.pos, spot, leap_speed);
        if (@reduce(.And, self.pos == spot)) self.leap = .back;
        return;
    };
    if (!alive(scene, prey)) {
        self.leap = .back;
        return;
    }
    const target = middle(scene, prey);
    self.pos = engine_vecmath.toward(self.pos, target, leap_speed);
    if (!@reduce(.And, self.pos == target)) return;
    self.leap = .rake;
    self.ticks = 0;
}

// a rake on landing, then every `rake_ticks`; the cat rides its prey till the last or its fall
fn raking(self: *Kittygun, scene: Scene) void {
    const prey = self.prey.?;
    if (!alive(scene, prey) or self.raked == rakes) {
        self.leap = .back;
        return;
    }
    self.pos = middle(scene, prey);
    defer self.ticks += 1;
    if (self.ticks % rake_ticks != 0) return;

    self.raked += 1;
    const spec = fight_class.spec(.kittygun, .charged);
    const damage = fight_combat.leveled(spec.damage, scene.skilltree.blade_gain(.kittygun));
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
    fighter: fight_combat.Weapon,
    press: fight_combat.Press,
) fight_combat.Press {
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
