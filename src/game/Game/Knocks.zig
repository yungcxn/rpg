//! knock slams (kb/design.txt): a machine a knock hurls into a wall, rock or machine is slammed

const std = @import("std");
const art = @import("../art/art.zig");
const combat = @import("../fight/combat.zig");
const robots_mod = @import("../machines/robots.zig");
const grid = @import("../land/world/grid.zig");
const Game = @import("../Game.zig");
const Hits = @import("Hits.zig");
const Robots = @import("Robots.zig");
const Boulderhead = @import("Boulderhead.zig");

const Knocks = @This();

// px a tick a hurled machine must still fly at for what it meets to slam it
pub const slam_speed = 1.0;

// the machines in flight and the hp the slam each one meets takes
flying: u16 = 0,
harm: [robots_mod.max]u8 = @splat(0),

/// machine i struck from `from` by the player's move `s`: its knock hurls it straight away from
/// the blow, or along Boulderhead's pendulum swing
pub fn struck(game: *Game, i: usize, s: combat.Spec, from: [2]f32) void {
    if (s.knock == 0) return;
    hurl(game, i, Boulderhead.knock_way(game, i, from), s.knock, slam_harm(s.damage));
}

/// machine i thrown along the unit `way` at `speed` px a tick; what it meets in flight takes
/// `harm`
pub fn hurl(game: *Game, i: usize, way: [2]f32, speed: f32, harm: u8) void {
    if (!game.robots.hurl(i, .{ way[0] * speed, way[1] * speed })) return;
    game.knocks.flying |= bit_of(i);
    game.knocks.harm[i] = harm;
}

// a slam takes half the blow's own hp, at least one
pub fn slam_harm(damage: u8) u8 {
    return @max(1, (damage + 1) / 2);
}

/// before the machines move: one flying into another machine this tick slams both, one flying
/// into a wall or rock slams itself and bounces off; a slowed or fallen one lands
pub fn step(game: *Game) void {
    const k = &game.knocks;
    const r = &game.robots;
    var left = k.flying;
    while (left != 0) : (left &= left - 1) {
        const i: usize = @ctz(left);
        const v = r.aim[i];
        if (!in_flight(r, i) or @sqrt(v[0] * v[0] + v[1] * v[1]) < slam_speed) {
            k.flying &= ~bit_of(i);
            continue;
        }
        if (into_machine(r, i)) |j| {
            k.flying &= ~bit_of(i);
            const at = r.middle(i);
            Hits.machine_blow(game, j, k.harm[i], at, 0);
            Hits.machine_blow(game, i, k.harm[i], r.middle(j), 0);
            Robots.bumped(game, i, false);
            game.play_at(.machine_clash, at[0]);
        } else if (into_wall(game, i)) |wall| {
            k.flying &= ~bit_of(i);
            Hits.machine_blow(game, i, k.harm[i], wall, 0);
            Robots.bumped(game, i, false);
            game.play_at(.wall_slam, wall[0]);
        }
    }
}

fn in_flight(r: *const robots_mod.Robots, i: usize) bool {
    if (!r.alive(i)) return false;
    return switch (r.state[i]) {
        .stagger, .open, .flipped => true,
        else => false,
    };
}

// the first other live machine machine i's body meets on this tick's flight
fn into_machine(r: *const robots_mod.Robots, i: usize) ?usize {
    const v = r.aim[i];
    const b = r.body_of(i);
    const next = [4]f32{ b[0] + v[0], b[1] + v[1], b[2], b[3] };
    for (0..r.n) |j| {
        if (j == i or !r.alive(j)) continue;
        if (Hits.overlap(b, r.body_of(j))) continue;
        if (Hits.overlap(next, r.body_of(j))) return j;
    }
    return null;
}

// where machine i's base meets a wall or rock on this tick's flight, on either axis
fn into_wall(game: *const Game, i: usize) ?[2]f32 {
    const r = &game.robots;
    const v = r.aim[i];
    const m = r.middle(i);
    inline for (0..2) |axis| {
        if (@abs(v[axis]) >= slam_speed) {
            var b = r.base_of(i);
            b[axis] += v[axis];
            if (grid.first_solid_in(&game.solid, b) != null) {
                var at = m;
                at[axis] += std.math.sign(v[axis]) * @as(f32, art.tile_px) / 2;
                return at;
            }
        }
    }
    return null;
}

// FIXME: a set of machines is hand rolled as a u16 with 1 << i at 16 sites in 9 files (here,
// Spear, Hits, Fire, Thunder, Dreck, Hedge, WellChain, Boulderhead) and Swing.robots: one
// robots_mod.Set = std.StaticBitSet(robots_mod.max), the bound then checked by its type
fn bit_of(i: usize) u16 {
    comptime std.debug.assert(robots_mod.max <= @bitSizeOf(u16));
    return @as(u16, 1) << @intCast(i);
}
