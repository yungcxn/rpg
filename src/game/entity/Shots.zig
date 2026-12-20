//! shots in flight: every projectile of the player and the mobs, one kind table

// a kind says how its shots fly and what a hit does; a shot runs its kind's speed curve, one
// speed a tick, and is spent after the last (kb/design/combat.txt shots)
const std = @import("std");
const fixed = @import("engine:fixed.zig");
const particle_kind = @import("../fx/particle/kind.zig");
const recipe = @import("recipe");
const combat = @import("../fight/combat.zig");
const entity_mob = @import("mob.zig");
const game_fight_status = @import("../fight/status.zig");
const Status = @import("Status.zig");

const Shots = @This();

// a long chain's mists (3.5 s each) and a crescent's wakes (one each 8 ticks, 2.5 s) all hang
pub const max = 32;

pub const Side = enum(u1) { player, mob };

pub const Kind = enum(u8) {
    // the moon sword's level 3 heavy: a slow wide slash slowing every body it passes
    moon,
    // the mist a moon sword swing leaves (kb/design/weapons.txt moon sword): level 1 thin, then
    // full
    mist_thin,
    mist,
    // the mist the moon's crescent sheds behind it as it flies, specks off its rim
    wake,
    // Back To Ashes' inferno bomb: lobbed a short way, it bursts where it comes down
    inferno,
    // Back To Ashes' small fireballs, thrown two at a time: each sets what it hits burning
    fire_ball,
    // Glowy's boomerang throw (its charged heavy, kb/design/weapons.txt): out, a rest, home
    glowy,
    // Kittygun's: a burst's round, a shotgun pellet (its level reaches further: skip), level 3's
    // heavy round
    bullet,
    pellet,
    slug,
    // Ebur's: an arrow, of light (level 3, every arrow slows); the fan's and the volley's slower,
    // the level 2 volley's slowing (ember); the piercing shot by level alike
    arrow,
    light_arrow,
    fan_arrow,
    fan_ember_arrow,
    fan_light_arrow,
    piercing,
    piercing_slow,
    light_piercing,
};

/// a status a shot leaves on a body: `ticks` a stack, up to `max` (one more on a weak mob)
const Inflict = struct { kind: game_fight_status.Kind, ticks: u16, max: u3 };

pub const Spec = struct {
    // subpixels a tick over its life
    speeds: []const i32,
    // its box along the flight and across it, whole px
    along: i32,
    across: i32,
    // its middle over the ground it flies above, whole px
    up: i32,
    // the bodies it passes before the next one stops it
    pierce: u4 = 0,
    poise: u8 = 0,
    status: ?Inflict = null,
    // a cloud harms nothing: it leaves its status on each body once, passes bodies, objects
    // and walls and fades out with its curve (drawn as puffs, view/scene.zig)
    cloud: bool = false,
    // a bomb: it stops at a wall, the first body or the end of its flight and bursts there
    // (system/fight/burn.zig blast) instead of hitting
    blast: bool = false,
    // it hops along the ground as it flies (the view lifts it, `hop`), a puff at each landing
    bounce: bool = false,
    // a returning blade: going out it rests `hang` ticks where its curve, a wall or the first body
    // stops it, then homes to the hand on `home` (its last speed held) striking every body it
    // passes once, a light blow at `home_share` of the damage (caught: system/weapon/Glowy.zig)
    home: []const i32 = &.{},
    hang: u8 = 0,
    weight: combat.Weight = .light,
    // subpixels a struck mob is driven on along the flight (Kittygun's blast and heavy round)
    shove: i32 = 0,
    launch: ?recipe.Id = null,
    hit: ?recipe.Id = null,
    // a wall or an object stopping it (null: its hit)
    wall: ?recipe.Id = null,
    trail: ?particle_kind.Id,
    // the trail's start along the flight: this share of the shot's speed (a streak behind it)
    trail_follow: f32 = 0,
    // ticks it sticks in a wall, quivering, instead of bursting there (Ebur's real arrows)
    lodge: u8 = 0,
    shards: particle_kind.Id,
    shards_n: u8 = 3,
    shards_back: bool = false,
    // one pop where it strikes, over the trail's burst and the shards
    impact: ?particle_kind.Id = null,
    glow_z: f32,
};

pub const specs = std.EnumArray(Kind, Spec).init(.{
    .moon = .{
        .speeds = &ramp(2.4, 0.8, 70),
        .along = 6,
        .across = 28,
        .up = 16,
        .pierce = 3,
        .poise = 2,
        .status = full_mist,
        .launch = .moon_shot,
        .hit = .moon_shot_hit,
        .trail = .slow_mist,
        .shards = .slow_mist,
        .glow_z = 16,
    },
    .mist_thin = mist_of(.{ .kind = .slow, .ticks = 2 * 60, .max = 1 }),
    .mist = mist_of(full_mist),
    .wake = .{
        .speeds = &steady(0, wake_ticks),
        .along = 8,
        .across = 24,
        .up = 16,
        .status = full_mist,
        .cloud = true,
        .hit = .mist_hiss,
        .trail = .slow_mist,
        .shards = .slow_mist,
        .glow_z = 16,
    },
    .inferno = .{
        .speeds = &eased(34, 28),
        .along = 8,
        .across = 8,
        .up = 16,
        .blast = true,
        .launch = .inferno_throw,
        .trail = .ember,
        .shards = .ember,
        .glow_z = 10,
    },
    .fire_ball = .{
        .speeds = &steady(3.0, 36),
        .along = 5,
        .across = 5,
        .up = 8,
        .bounce = true,
        .poise = 1,
        .status = .{ .kind = .burn, .ticks = Status.rules.get(.burn).ticks, .max = 3 },
        .launch = .fire_ball_throw,
        .hit = .fire_ball_hit,
        .trail = .flame,
        .shards = .ember,
        .glow_z = 10,
    },
    // the user 2026-12-13: "much heavier and not so far, use a better acceleration curve": 56 px
    // out slowing hard (ease out cubic), a rest, home speeding up (ease in quad) to its top
    .glowy = .{
        .speeds = &launched(56, 16),
        .home = &rising(7.5, 14),
        .hang = 5,
        .along = 12,
        .across = 12,
        .up = 10,
        .poise = 6,
        .weight = .heavy,
        .hit = .sizzle_hit,
        .trail = .glint,
        .shards = .spark,
        .glow_z = 10,
    },
    .bullet = .{
        .launch = .kitty_bullet,
        .hit = .kitty_round_hit,
        .speeds = &steady(6, 16),
        .along = 6,
        .across = 3,
        .up = kitty_up,
        .poise = 1,
        .weight = .graze,
        .trail = .spark,
        .shards = .spark,
        .impact = .round_hit,
        .glow_z = kitty_up,
    },
    .pellet = .{
        .launch = .kitty_blast,
        .hit = .kitty_pellet_hit,
        .speeds = &steady(4, 16),
        .along = 4,
        .across = 4,
        .up = kitty_up,
        .poise = 2,
        .shove = fixed.sub(6),
        .trail = .spark,
        .shards = .spark,
        .impact = .round_hit,
        .glow_z = kitty_up,
    },
    .slug = .{
        .launch = .kitty_slug,
        .hit = .kitty_slug_hit,
        .speeds = &steady(6, 16),
        .along = 6,
        .across = 4,
        .up = kitty_up,
        .poise = 6,
        .weight = .heavy,
        .shove = fixed.sub(10),
        .trail = .spark,
        .shards = .spark,
        .impact = .round_hit,
        .glow_z = kitty_up,
    },
    .arrow = arrow_of(arrow_speed, arrow_ticks, null, ivory_arrow, .ivory),
    .light_arrow = arrow_of(arrow_speed, arrow_ticks, slowing, light_arrow, .light),
    .fan_arrow = arrow_of(fan_speed, fan_ticks, null, ivory_fan, .ivory),
    .fan_ember_arrow = arrow_of(fan_speed, fan_ticks, slowing, ember_fan, .ember),
    .fan_light_arrow = arrow_of(fan_speed, fan_ticks, slowing, light_fan, .light),
    .piercing = piercing_of(null, ivory_bolt, .ivory),
    .piercing_slow = piercing_of(slowing, ember_bolt, .ember),
    .light_piercing = piercing_of(slowing, light_bolt, .light),
});

// Ebur's arrows fly at the bow's height, slow enough to follow (the user 2026-12-19: "WAY
// slower", the fan slower still); a level reaches a tile further by skipping less of the flight,
// the ticks cover the top level's (system/weapon/Ebur.zig checks); each stacks a slow up to
// `slowing.max`
const arrow_up = 8;
pub const arrow_speed = 3;
const arrow_ticks = 54;
const fan_speed = 2;
const fan_ticks = 80;
const piercing_speed = 6;
const piercing_ticks = 38;
const slowing: Inflict = .{
    .kind = .slow,
    .ticks = Status.rules.get(.slow).ticks,
    .max = Status.rules.get(.slow).max,
};

// an arrow's sounds: off the bow, into a machine, into a wall; a fan's arrows flutter off together,
// the piercing shot's tear the air and punch through
const ArrowSounds = struct { launch: recipe.Id, hit: recipe.Id, wall: recipe.Id };
const ivory_arrow: ArrowSounds = .{
    .launch = .ebur_fly_a,
    .hit = .ebur_hit_a,
    .wall = .ebur_wall_a,
};
const light_arrow: ArrowSounds = .{
    .launch = .ebur_fly_light_a,
    .hit = .ebur_hit_light_a,
    .wall = .ebur_wall_light_a,
};
const ivory_fan: ArrowSounds = .{
    .launch = .ebur_rush_a,
    .hit = .ebur_hit_a,
    .wall = .ebur_wall_a,
};
const ember_fan: ArrowSounds = .{
    .launch = .ebur_rush_ember_a,
    .hit = .ebur_hit_ember_a,
    .wall = .ebur_wall_a,
};
const light_fan: ArrowSounds = .{
    .launch = .ebur_rush_light_a,
    .hit = .ebur_hit_light_a,
    .wall = .ebur_wall_light_a,
};
const ivory_bolt: ArrowSounds = .{
    .launch = .ebur_bolt_a,
    .hit = .ebur_pierce_hit_a,
    .wall = .ebur_wall_a,
};
const ember_bolt: ArrowSounds = .{
    .launch = .ebur_bolt_ember_a,
    .hit = .ebur_pierce_hit_ember_a,
    .wall = .ebur_wall_a,
};
const light_bolt: ArrowSounds = .{
    .launch = .ebur_bolt_light_a,
    .hit = .ebur_pierce_hit_light_a,
    .wall = .ebur_wall_light_a,
};

// shortcut: ebur-arrow-fx's concepts side by side until the page picks one: a real arrow, b a
// light trace, c motes and feathers
const arrow_fx_concept: enum { a, b, c } = .c;
const ArrowLook = enum { ivory, ember, light };
const ArrowFx = struct {
    trail: ?particle_kind.Id,
    trail_follow: f32 = 0,
    lodge: u8 = 0,
    shards: particle_kind.Id,
    shards_n: u8 = 3,
    impact: ?particle_kind.Id,
};
fn arrow_fx(look: ArrowLook) ArrowFx {
    return switch (arrow_fx_concept) {
        .a => switch (look) {
            .ivory => .{
                .trail = null,
                .lodge = 50,
                .shards = .a_splinter,
                .shards_n = 7,
                .impact = .a_bite,
            },
            .ember => .{
                .trail = .a_ember_drip,
                .lodge = 50,
                .shards = .a_splinter,
                .shards_n = 7,
                .impact = .a_bite,
            },
            .light => .{
                .trail = .a_light_fleck,
                .shards = .a_light_shard,
                .shards_n = 7,
                .impact = .a_bite,
            },
        },
        .b => switch (look) {
            .ivory => .{
                .trail = .b_cut,
                .trail_follow = 0.85,
                .shards = .glint,
                .impact = .b_star_ivory,
            },
            .ember => .{
                .trail = .b_ember_line,
                .trail_follow = 0.85,
                .shards = .a_ember_drip,
                .impact = .b_star_ember,
            },
            .light => .{
                .trail = .b_light_line,
                .trail_follow = 0.85,
                .shards = .ray,
                .impact = .b_star_light,
            },
        },
        .c => switch (look) {
            .ivory => .{
                .trail = .c_chalk,
                .shards = .c_feather,
                .shards_n = 5,
                .impact = .c_puff,
            },
            .ember => .{
                .trail = .c_ember_mote,
                .shards = .c_ember_flake,
                .shards_n = 6,
                .impact = .c_puff,
            },
            .light => .{
                .trail = .c_light_mote,
                .shards = .c_light_mote,
                .shards_n = 8,
                .impact = .c_puff,
            },
        },
    };
}

fn arrow_of(
    comptime speed: f32,
    comptime ticks: usize,
    status: ?Inflict,
    sounds: ArrowSounds,
    look: ArrowLook,
) Spec {
    const fx = arrow_fx(look);
    return .{
        .speeds = &steady(speed, ticks),
        .along = 8,
        .across = 3,
        .up = arrow_up,
        .poise = 1,
        .status = status,
        .launch = sounds.launch,
        .hit = sounds.hit,
        .wall = sounds.wall,
        .trail = fx.trail,
        .trail_follow = fx.trail_follow,
        .lodge = fx.lodge,
        .shards = fx.shards,
        .shards_n = fx.shards_n,
        .shards_back = true,
        .impact = fx.impact,
        .glow_z = arrow_up,
    };
}

// one long arrow through every body on its line, a heavy blow each
fn piercing_of(status: ?Inflict, sounds: ArrowSounds, look: ArrowLook) Spec {
    const fx = arrow_fx(look);
    return .{
        .speeds = &steady(piercing_speed, piercing_ticks),
        .along = 16,
        .across = 4,
        .up = arrow_up,
        .pierce = std.math.maxInt(u4),
        .poise = 6,
        .status = status,
        .weight = .heavy,
        .launch = sounds.launch,
        .hit = sounds.hit,
        .wall = sounds.wall,
        .trail = fx.trail,
        .trail_follow = fx.trail_follow,
        .lodge = fx.lodge,
        .shards = fx.shards,
        .shards_n = fx.shards_n,
        .shards_back = true,
        .impact = fx.impact,
        .glow_z = arrow_up,
    };
}

// Kittygun's rounds fly at the height of the cat's mouth from the side, their ground on the
// feet's line (system/weapon/Kittygun.zig mouth)
const kitty_up = 6;

/// subpixels a kind flies its whole curve
pub fn flight(kind: Kind) i32 {
    var flown: i32 = 0;
    for (specs.getPtrConst(kind).speeds) |speed| flown += speed;
    return flown;
}

pub const home_share = 2;
/// a lobbed bomb's height, px (the view and the flames it sheds share it)
pub fn lob(age: u16, life: usize) f32 {
    const share = @as(f32, @floatFromInt(age)) / @as(f32, @floatFromInt(life));
    return lob_px * @sin(std.math.pi * share);
}

const lob_px = 12;

/// a bouncing shot's height, px: each hop a little lower
pub fn hop(age: u16, life: usize) f32 {
    const share = @as(f32, @floatFromInt(age % hop_ticks)) / hop_ticks;
    const fade = 1 - 0.5 * @as(f32, @floatFromInt(age)) / @as(f32, @floatFromInt(life));
    return hop_px * fade * @sin(std.math.pi * share);
}

pub const hop_ticks = 10;
const hop_px = 7;

// `ticks` speeds covering `px` slow at the start and the end, fastest halfway: a heavy throw
fn eased(comptime px: f32, comptime ticks: usize) [ticks]i32 {
    var shape: [ticks]f32 = undefined;
    var sum: f32 = 0;
    for (&shape, 0..) |*speed, k| {
        const share = (@as(f32, @floatFromInt(k)) + 0.5) / ticks;
        speed.* = @sin(std.math.pi * share);
        sum += speed.*;
    }
    for (&shape) |*speed| speed.* *= px / sum;
    return subpixels(ticks, shape);
}

fn subpixels(comptime ticks: usize, comptime px: [ticks]f32) [ticks]i32 {
    @setEvalBranchQuota(20 * ticks);
    var out: [ticks]i32 = undefined;
    for (&out, px) |*speed, amount| speed.* = fixed.sub(amount);
    return out;
}

// a swing's mist and a crescent's wake hang longer (the user 2026-12-13: they vanished too
// quickly at 2 s and 1.25 s)
const mist_ticks = 3.5 * 60;
const wake_ticks = 2.5 * 60;
const full_mist: Inflict = .{
    .kind = .slow,
    .ticks = Status.rules.get(.slow).ticks,
    .max = 2,
};

// the moon sword's mist drifts a little forward, slowing to a stop as it fades (the user
// 2026-12-08: "a bit projectily"), about 32 px over 3.5 s
fn mist_of(status: Inflict) Spec {
    return .{
        .speeds = &ramp(0.3, 0.01, mist_ticks),
        .along = 14,
        .across = 30,
        .up = 6,
        .status = status,
        .cloud = true,
        .hit = .mist_hiss,
        .trail = .slow_mist,
        .shards = .slow_mist,
        .glow_z = 6,
    };
}

// `ticks` speeds covering `px` after the unused first, fastest at once and slowing to a stop
// (ease out cubic)
fn launched(comptime px: f32, comptime ticks: usize) [ticks + 1]i32 {
    var shape: [ticks + 1]f32 = undefined;
    shape[0] = 0;
    const steps: f32 = ticks;
    for (shape[1..], 0..) |*speed, k| {
        const left = 1 - k / steps;
        const next = 1 - (k + 1) / steps;
        speed.* = px * (left * left * left - next * next * next);
    }
    return subpixels(ticks + 1, shape);
}

// speeds rising evenly to `top` over `ticks`: the distance grows with the square (ease in quad)
fn rising(comptime top: f32, comptime ticks: usize) [ticks]i32 {
    var shape: [ticks]f32 = undefined;
    for (&shape, 1..) |*speed, k| speed.* = top * k / ticks;
    return subpixels(ticks, shape);
}

fn steady(comptime px: f32, comptime ticks: usize) [ticks]i32 {
    return @splat(fixed.sub(px));
}

fn ramp(comptime from: f32, comptime to: f32, comptime ticks: usize) [ticks]i32 {
    @setEvalBranchQuota(20 * ticks);
    var shape: [ticks]f32 = undefined;
    const last: f32 = ticks - 1;
    for (&shape, 0..) |*speed, k| speed.* = from + (to - from) * @as(f32, @floatFromInt(k)) / last;
    return subpixels(ticks, shape);
}

/// the bodies a shot already hit: mob i at bit i, the dummy at `dummy_bit`
pub const Struck = std.bit_set.Integer(entity_mob.max + 1);
pub const dummy_bit = entity_mob.max;

n: u8 = 0,
kind: [max]Kind = undefined,
side: [max]Side = undefined,
// its middle in the air in subpixels, its way `one` long
pos: [max]@Vector(2, i32) = undefined,
dir: [max]@Vector(2, i32) = undefined,
age: [max]u16 = undefined,
// the hp it takes from what it strikes
damage: [max]u16 = undefined,
pierce: [max]u4 = undefined,
struck: [max]Struck = undefined,

/// a new shot from `at` (its middle in the air) going `dir` (`one` long); the oldest makes room
pub fn spawn(
    self: *Shots,
    kind: Kind,
    side: Side,
    at: @Vector(2, i32),
    dir: @Vector(2, i32),
    damage: u16,
) void {
    if (self.n == max) self.kill(0);

    self.kind[self.n] = kind;
    self.side[self.n] = side;
    self.pos[self.n] = at;
    self.dir[self.n] = dir;
    self.age[self.n] = 0;
    self.damage[self.n] = damage;
    self.pierce[self.n] = specs.getPtrConst(kind).pierce;
    self.struck[self.n] = .empty;
    self.n += 1;
}

/// one tick of flight on each shot's curve; spent shots are gone, a returning one homes on
// a lodged shot's age counts up from here to its spec's `lodge` past it
const lodged_from = std.math.maxInt(u16) - std.math.maxInt(u8);

pub fn fly(self: *Shots) void {
    var i: usize = 0;
    while (i < self.n) {
        const spec = specs.getPtrConst(self.kind[i]);
        self.age[i] +|= 1;
        if (self.lodged(i)) {
            if (self.age[i] >= lodged_from + @as(u16, spec.lodge)) {
                self.kill(i);
                continue;
            }
            i += 1;
            continue;
        }
        if (self.age[i] >= spec.speeds.len and spec.home.len == 0) {
            self.kill(i);
            continue;
        }

        self.pos[i] += fixed.scale(self.dir[i], speed_at(spec, self.age[i]));
        i += 1;
    }
}

/// subpixels a shot of `spec` flies at `age`: its curve, a returning one's rest, then its way
/// home
pub fn speed_at(spec: *const Spec, age: u16) i32 {
    if (age < spec.speeds.len) return spec.speeds[age];
    const home = age - spec.speeds.len;
    if (home < spec.hang) return 0;
    return spec.home[@min(home - spec.hang, spec.home.len - 1)];
}

pub fn homing(self: *const Shots, i: usize) bool {
    const spec = specs.getPtrConst(self.kind[i]);
    return spec.home.len > 0 and self.age[i] >= spec.speeds.len + spec.hang;
}

/// a returning shot stops where it is and rests, then homes
/// it sticks where it is, `sink` subpixels further on into what stopped it
pub fn lodge(self: *Shots, i: usize, sink: i32) void {
    self.pos[i] += fixed.scale(self.dir[i], sink);
    self.age[i] = lodged_from;
}

pub fn lodged(self: *const Shots, i: usize) bool {
    return self.age[i] >= lodged_from;
}

/// ticks since it lodged
pub fn lodged_ticks(self: *const Shots, i: usize) u16 {
    return self.age[i] - lodged_from;
}

pub fn rest(self: *Shots, i: usize) void {
    self.age[i] = @intCast(specs.getPtrConst(self.kind[i]).speeds.len);
}

/// a returning shot turns home at once
pub fn recall(self: *Shots, i: usize) void {
    const spec = specs.getPtrConst(self.kind[i]);
    self.age[i] = @max(self.age[i], @as(u16, @intCast(spec.speeds.len + spec.hang)));
}

/// a shot `ticks` on into its curve already: a shorter flight
pub fn skip(self: *Shots, i: usize, ticks: u16) void {
    self.age[i] +|= ticks;
}

/// keeps the order of the rest
pub fn kill(self: *Shots, i: usize) void {
    const columns = .{
        &self.kind, &self.side,   &self.pos,    &self.dir,
        &self.age,  &self.damage, &self.pierce, &self.struck,
    };
    inline for (columns) |column| {
        const Cell = @TypeOf(column[0]);
        std.mem.copyForwards(Cell, column[i .. self.n - 1], column[i + 1 .. self.n]);
    }
    self.n -= 1;
}

/// the ground under its middle, in subpixels
pub fn ground(self: *const Shots, i: usize) @Vector(2, i32) {
    return self.pos[i] + fixed.from_px(.{ 0, specs.getPtrConst(self.kind[i]).up });
}

/// its box in the air in whole px about the px its middle lies in: `along` on the axis it
/// mostly flies
pub fn box(self: *const Shots, i: usize) [4]i32 {
    const spec = specs.getPtrConst(self.kind[i]);
    const size: @Vector(2, i32) =
        if (self.level(i)) .{ spec.along, spec.across } else .{ spec.across, spec.along };
    return fixed.box_about(self.pos[i], size);
}

/// where a wall stops it, its reach passing wall edges: on the ground line a level flight runs
/// along, at its drawn middle up or down the screen (it stops where it is seen to reach)
pub fn core(self: *const Shots, i: usize) [4]i32 {
    const spec = specs.getPtrConst(self.kind[i]);
    const drop: i32 = if (self.level(i)) spec.up else 0;
    const middle = self.pos[i] + fixed.from_px(.{ 0, drop });
    return fixed.box_about(middle, @splat(spec.along));
}

fn level(self: *const Shots, i: usize) bool {
    return @abs(self.dir[i][0]) >= @abs(self.dir[i][1]);
}

/// where the shot came from this tick: hits push away from it
pub fn back(self: *const Shots, i: usize) @Vector(2, i32) {
    const speed = @max(fixed.one, speed_at(specs.getPtrConst(self.kind[i]), self.age[i]));
    return self.pos[i] - fixed.scale(self.dir[i], speed);
}

const t = std.testing;

test "shots: a steady one flies straight and runs out, the oldest makes room" {
    var shots: Shots = .{};
    const one = fixed.one;
    shots.spawn(.fire_ball, .player, .{ 10 * one, 10 * one }, .{ one, 0 }, 10);
    shots.fly();
    const speed = specs.get(.fire_ball).speeds[1];
    try t.expectEqual(@Vector(2, i32){ 10 * one + speed, 10 * one }, shots.pos[0]);
    for (0..specs.get(.fire_ball).speeds.len) |_| shots.fly();
    try t.expectEqual(@as(usize, 0), shots.n);

    for (0..max + 1) |shot| {
        shots.spawn(.fire_ball, .player, .{ @intCast(shot), 0 }, .{ 0, one }, 1);
    }
    try t.expectEqual(@as(usize, max), shots.n);
    try t.expectEqual(1, shots.pos[0][0]);
    shots.kill(2);
    try t.expectEqual(4, shots.pos[2][0]);
}

test "shots: the moon slash slows down over its curve and lies across its flight" {
    var shots: Shots = .{};
    shots.spawn(.moon, .player, .{ 0, 0 }, .{ 0, fixed.one }, 1);
    shots.fly();
    const early = shots.pos[0][1];
    for (0..10) |_| shots.fly();
    const before = shots.pos[0][1];
    shots.fly();
    try t.expect(shots.pos[0][1] - before < early);

    const bounds = shots.box(0);
    try t.expectEqual(specs.get(.moon).across, bounds[2]);
    try t.expectEqual(specs.get(.moon).along, bounds[3]);
}

test "shots: no kind moves further than its own box in a tick: none skips a thin wall" {
    for (std.enums.values(Kind)) |kind| {
        const spec = specs.get(kind);
        try t.expect(spec.speeds.len > 1);
        const most = spec.along * fixed.one;
        for (spec.speeds) |speed| try t.expect(speed >= 0 and speed <= most);
        for (spec.home) |speed| try t.expect(speed > 0 and speed <= most);
    }
}
