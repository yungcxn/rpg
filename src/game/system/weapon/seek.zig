//! what the weapon in hand goes for by itself: how far, which way he must face, whom it takes now

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Player = @import("../../Player.zig");
const Skilltree = @import("../../Skilltree.zig");
const fight_hit = @import("../fight/hit.zig");
const fight_weapon_ebur = @import("../../fight/weapon/ebur.zig");
const aim = @import("aim.zig");
const Ebur = @import("Ebur.zig");
const Flick = @import("Bats/Flick.zig");
const Glove = @import("Glove.zig");
const Kittygun = @import("Kittygun.zig");
const Nerve = @import("Nerve.zig");
const Shadow = @import("Shadow.zig");
const Thunder = @import("Thunder.zig");
const system_weapon = @import("../weapon.zig");

/// where a foe must be to be taken: on any side, ahead within the angle of a cosine, or in the
/// lane ahead, so many px to each side
pub const Way = union(enum) { around, cone: f32, lane: f32 };

pub const Reach = struct {
    /// px to a foe (`spot`), across and down
    far: [2]f32,
    way: Way,

    /// is a foe `off` px from his feet taken as he faces `facing`
    pub fn holds(reach: Reach, off: [2]f32, facing: [2]f32) bool {
        if (!reach.within(off)) return false;
        const along = off[0] * facing[0] + off[1] * facing[1];
        const across = @abs(off[0] * facing[1]) + @abs(off[1] * facing[0]);
        return switch (reach.way) {
            .around => true,
            .cone => |least| along > least * std.math.hypot(off[0], off[1]),
            .lane => |wide| along >= 0 and across <= @min(along + Shadow.lane_beside, wide),
        };
    }

    pub fn within(reach: Reach, off: [2]f32) bool {
        const x = off[0] / reach.far[0];
        const y = off[1] / reach.far[1];
        return x * x + y * y <= 1;
    }

    /// half the arc of its rim he can strike from, in radians; null: all of it
    pub fn half(reach: Reach) ?f32 {
        return switch (reach.way) {
            .around => null,
            .cone => |least| std.math.acos(least),
            .lane => |wide| std.math.asin(wide / reach.far[0]),
        };
    }
};

/// null: the weapon goes for nobody by itself
pub fn reach_of(player: *const Player, skilltree: *const Skilltree) ?Reach {
    const held = player.fighter();
    const gain = skilltree.blade_gain(held);
    const charging = player.mode == .attack and (player.move == .charge or player.move == .charged);
    return switch (held) {
        .glove => .{ .far = .{ Glove.reach_x, Glove.reach_y }, .way = .around },
        .bats => .{ .far = Flick.hunt, .way = .around },
        .thunder => round(fixed.float_of(Thunder.fork_reach), .{ .cone = Thunder.fork_cone }),
        .kittygun => if (charging)
            round(fixed.float_of(Kittygun.leap_reach), .{ .cone = 0 })
        else
            round(fixed.float_of(Kittygun.bullet_flight), .{ .cone = Kittygun.pull_cos[gain] }),
        .ebur => round(bow_reach(charging, gain), .{
            .cone = @cos(std.math.degreesToRadians(@as(f32, Ebur.pull_degrees))),
        }),
        .shadow => round(Shadow.reach, .{ .lane = Shadow.pool_lane }),
        // once somebody hangs on it, it leaps from the last of them, no more from him
        .nerve => if (player.alien.nerve.holds) null else round(Nerve.Sewn.first_leap, .around),
        .hedgecutter, .bridgebreaker, .glowy, .moon, .fallow, .dreck, .reach, .shears => null,
        .boulderhead, .wellchain, .fire, .claws, .night, .jaw, .tree, .bone, .howl, .ring => null,
        .talons, .vein, .bloodslash, .saber, .buster, .punch, .staff, .fangs, .iron, .wheel => null,
        .umbrella, .thrower, .pipe, .drill, .fork, .flag, .gun, .anchor, .cutlass => null,
        .captain, .redarms, .mantis, .lure, .colony, .plumb, .shard, .driven, .door => null,
        .shovel, .telly, .arm, .irons => null,
        .gallows, .candelabra, .plough, .casket => null,
    };
}

fn round(far: f32, way: Way) Reach {
    return .{ .far = .{ far, far }, .way = way };
}

fn bow_reach(drawn: bool, gain: u2) f32 {
    const range: i32 = if (drawn) fight_weapon_ebur.pierce_range else fight_weapon_ebur.range;
    return @floatFromInt(range + layout.tile_px * @as(i32, gain));
}

pub const Taken = struct {
    mobs: Mobs.Set = .empty,
    dummy: bool = false,

    fn add(taken: *Taken, target: fight_hit.Target) void {
        switch (target) {
            .mob => |i| taken.mobs.set(i),
            .dummy => taken.dummy = true,
            .object => {},
        }
    }
};

/// whom the next press goes for, by the weapon's own pick
pub fn taken_by(
    player: *const Player,
    mobs: *const Mobs,
    runs: *const system_weapon.Runs,
    reach: Reach,
) Taken {
    var taken: Taken = .{};
    switch (player.fighter()) {
        .glove => if (runs.glove.foe(player, mobs)) |target| taken.add(target),
        .thunder => if (Thunder.ahead(player, mobs)) |target| taken.add(target),
        .kittygun, .ebur => {
            const far: i32 = @round(reach.far[0] * fixed.one);
            switch (aim.nearest_ahead(player, mobs, reach.way.cone, far) orelse return taken) {
                .mob => |i| taken.mobs.set(i),
                .dummy => taken.dummy = true,
            }
        },
        .bats => for (0..@as(usize, player.gain) + 1) |_| {
            taken.mobs.set(Flick.nearest(player, mobs, &taken.mobs) orelse break);
        },
        .shadow => {
            var mask: u32 = 0;
            for (0..@as(usize, player.gain) + 1) |_| {
                const i = Shadow.nearest_ahead(player, mobs, mask) orelse break;
                mask |= @as(u32, 1) << @intCast(i);
                taken.mobs.set(i);
            }
        },
        .nerve => if (runs.nerve.next_foe(player, mobs)) |i| taken.mobs.set(i),
        .hedgecutter, .bridgebreaker, .glowy, .moon, .fallow, .dreck, .reach, .shears => {},
        .boulderhead, .wellchain, .fire, .claws, .night, .jaw, .tree, .bone, .howl, .ring => {},
        .talons, .vein, .bloodslash, .saber, .buster, .punch, .staff, .fangs, .iron, .wheel => {},
        .umbrella, .thrower, .pipe, .drill, .fork, .flag, .gun, .anchor, .cutlass => {},
        .captain, .redarms, .mantis, .lure, .colony, .plumb, .shard, .driven, .door => {},
        .shovel, .telly, .arm, .irons => {},
        .gallows, .candelabra, .plough, .casket => {},
    }
    return taken;
}

/// the point of a foe a weapon measures to, the middle of its reach
pub fn spot(player: *const Player, mobs: *const Mobs, i: u8) @Vector(2, i32) {
    const is_shot = player.fighter() == .kittygun or player.fighter() == .ebur;
    return if (is_shot) aim.ground(mobs, .{ .mob = i }) else mobs.feet(i);
}

/// bats and pools go for the living only
pub fn takes_dummy(player: *const Player) bool {
    return player.fighter() != .bats and player.fighter() != .shadow;
}
