//! the fire his boots strike as he leaps, and the foes that catch from it or as he rolls through

// kb/design/combat.txt player levels: from the third level a fire stays where he leapt, at the
// fifth who he rolls through untouched burns too; one stack a foe and roll
strikes: [most]Strike = @splat(.{}),
newest: u8 = 0,
catches: [catches_most]Catch = @splat(.{}),
next_catch: u8 = 0,

const BootFire = @This();

const fixed = @import("engine:fixed.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Status = @import("../../entity/Status.zig");
const game_overworld = @import("../../overworld.zig");
const art_player_boot_fire = @import("../../art/player/boot_fire.zig");
const Scene = @import("../Scene.zig");
const system_fx_particle = @import("../fx/particle.zig");
const system_world_cloud = @import("../world/cloud.zig");

pub const fire_level = 3;
pub const through_level = 5;
/// ticks a frame of the drawing lasts
pub const frame_ticks = 2;
const life_ticks = art_player_boot_fire.life * frame_ticks;
const gone_ticks = art_player_boot_fire.gone_at * frame_ticks;
// it takes a moment to stand up
const takes_ticks = 8;
/// rolls one after the other, till the first one's ground has healed
pub const most = 8;
const catches_most = 8;
// px round its middle a foe's base touches it
const half = [2]i32{ 6, 5 };

pub const Strike = struct {
    // it stands or its ground still shows; not over water
    lit: bool = false,
    furrows: bool = false,
    grass: bool = false,
    tick: u32 = 0,
    // the ground under his feet, px
    at: [2]f32 = .{ 0, 0 },
    way: [2]f32 = .{ 1, 0 },
    met: Mobs.Set = .empty,
    flared: u32 = 0,

    /// as the drawing takes it; null: gone
    pub fn drawn(strike: *const Strike, tick: u32) ?art_player_boot_fire.Strike {
        const age = tick -| strike.tick;
        if (!strike.lit or age >= gone_ticks) return null;
        return .{
            .frame = age / frame_ticks + 1,
            .way = .{ strike.way[0], strike.way[1] },
            .furrows = strike.furrows,
            .grass = strike.grass,
            .flared = if (strike.flared == 0) gone_ticks else (tick -| strike.flared) / frame_ticks,
        };
    }
};

/// a foe that just caught: the fire jumps on it from `from`, or his coat drags it through
const Catch = struct {
    live: bool = false,
    mob: u8 = 0,
    through: bool = false,
    tick: u32 = 0,
    from: [2]f32 = .{ 0, 0 },
    way: [2]f32 = .{ 1, 0 },
};

/// a respawn: no fire of the last life
pub fn reset(self: *BootFire) void {
    for (&self.strikes) |*strike| strike.lit = false;
    for (&self.catches) |*one| one.live = false;
}

pub fn step(self: *BootFire, scene: Scene) void {
    const player = scene.player;
    const burns = player.form == .human and player.level >= fire_level;
    if (burns and player.events.rolled) self.leap(scene);
    if (burns and player.level >= through_level) self.through(scene);
    for (&self.strikes) |*strike| if (strike.lit) self.burn(scene, strike);
}

fn leap(self: *BootFire, scene: Scene) void {
    const player = scene.player;
    const middle = player.feet_middle();
    const feet = player.feet();
    const tile = game_overworld.tile_index(fixed.px(middle));
    self.newest = (self.newest + 1) % most;
    const strike = &self.strikes[self.newest];
    strike.* = .{
        .lit = !scene.wetness.is_water(fixed.px(middle)),
        .furrows = player.level >= through_level,
        .grass = game_overworld.grids.surface[tile] == .grass,
        .tick = scene.tick,
        .at = .{ @round(fixed.float_of(middle[0])), @floatFromInt(feet[1] + feet[3]) },
        .way = fixed.to_float(fixed.unit_or(player.roll_vel, player.dir.way())),
    };
    if (!strike.lit) return;
    const behind = system_fx_particle.behind_roll(player);
    const parts = scene.parts;
    const big: usize = @intFromBool(strike.furrows);
    parts.spray(.clod, middle, 1, 9 + 2 * big, behind, 0.8, 1.2, 1.5);
    if (strike.grass) parts.spray(.blade, middle, 1, 7 + 2 * big, behind, 1.0, 1.0, 1.3);
    parts.spray(.spark, middle, 1, 12 + 3 * big, behind, 0.6, 1.65, 0.8);
    parts.burst(.ember_mote, middle, 2, 9 + 2 * big, 0.75, 0.9);
    scene.juice.shake = @max(scene.juice.shake, 2);
    scene.play_at(.boot_strike, middle[0]);
}

// who he rolls through while nothing can hit him
fn through(self: *BootFire, scene: Scene) void {
    const player = scene.player;
    if (player.mode != .roll or !player.invulnerable()) return;
    const strike = &self.strikes[self.newest];
    var meets = scene.mobs.meet(player.feet(), .base, &strike.met);
    while (meets.next()) |i| {
        if (!catches_fire(scene, i)) continue;
        self.note(.{
            .live = true,
            .mob = @intCast(i),
            .through = true,
            .tick = scene.tick,
            .way = strike.way,
        });
        const along = fixed.angle_of(player.roll_vel);
        const middle = scene.mobs.middle(i);
        scene.parts.spray(.spark, middle, 7, 16, along, 0.7, 1.9, 0.9);
        scene.parts.spray(.ember_mote, middle, 7, 14, along, 1.1, 1.3, 1.0);
        scene.juice.shake = @max(scene.juice.shake, 3);
        scene.play_at(.boot_through, middle[0]);
    }
}

fn burn(self: *BootFire, scene: Scene, strike: *Strike) void {
    const age = scene.tick -| strike.tick;
    if (age >= gone_ticks) {
        strike.lit = false;
        return;
    }
    self.smokes(scene, strike, age);
    if (age < takes_ticks or age >= life_ticks) return;
    const at = [2]i32{ @round(strike.at[0]), @round(strike.at[1]) };
    const box = [4]i32{ at[0] - half[0], at[1] - half[1] - 3, 2 * half[0], 2 * half[1] };
    var meets = scene.mobs.meet(box, .base, &strike.met);
    while (meets.next()) |i| {
        if (!catches_fire(scene, i)) continue;
        strike.flared = scene.tick;
        self.note(.{
            .live = true,
            .mob = @intCast(i),
            .tick = scene.tick,
            .from = strike.at,
        });
        const middle = scene.mobs.middle(i);
        scene.parts.burst(.ember_mote, middle, 6, 14, 1.0, 1.1);
        scene.parts.burst(.spark, middle, 5, 7, 1.3, 0.8);
        scene.play_at(.boot_catch, middle[0]);
    }
}

// a stack of burn; false: it cannot burn
fn catches_fire(scene: Scene, i: usize) bool {
    const kind = scene.mobs.kind[i];
    const stacks = Status.max_for(kind, .burn);
    if (stacks == 0) return false;
    const ticks = Status.lasts(kind, .burn, Status.rules.get(.burn).ticks);
    scene.statuses.add(.mob(i), .burn, ticks, stacks);
    return true;
}

fn note(self: *BootFire, caught: Catch) void {
    self.catches[self.next_catch] = caught;
    self.next_catch = (self.next_catch + 1) % catches_most;
}

const ember_every = 3 * frame_ticks;
const smoke_every = 11 * frame_ticks;
const smoulder_every = 6 * frame_ticks;
const smoulder_ticks = 26 * frame_ticks;
const dies_embers = 8;

fn smokes(_: *BootFire, scene: Scene, strike: *const Strike, age: u32) void {
    const burns = age < life_ticks;
    if (age >= life_ticks + smoulder_ticks) return;
    const pick = scene.parts.rand() % 8;
    const way = [2]f64{ strike.way[0], strike.way[1] };
    const off = art_player_boot_fire.root(way, strike.furrows, pick);
    const at = [2]f32{
        strike.at[0] + @as(f32, @floatCast(off[0])),
        strike.at[1] + @as(f32, @floatCast(off[1])),
    };
    const ground = fixed.from_floats(at);
    if (age == life_ticks) scene.parts.burst(.ember_mote, ground, 2, dies_embers, 0.55, 0.8);
    if (burns and age % ember_every == 0) {
        scene.parts.emit(.ember, ground, 9, .{ scene.parts.range(-0.2, 0.2), 0, 0.5 });
    }
    const puffs = if (burns)
        age % smoke_every == smoke_every / 2
    else
        age % smoulder_every == smoulder_every / 2;
    if (puffs) system_world_cloud.puff(scene.clouds, .smoke, at, 1);
}

test {
    _ = @import("test_boot_fire.zig");
}
