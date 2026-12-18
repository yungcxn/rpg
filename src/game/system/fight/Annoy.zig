//! the annoying status: the mobs near an annoying one or the bait go for it, not the player

const std = @import("std");
const Scene = @import("../Scene.zig");
const EntityStatus = @import("../../entity/Status.zig");
const ItemUses = @import("../../item/Uses.zig");
const world_use = @import("../world/use.zig");
const engine_fixed = @import("engine:fixed.zig");
const entity_mob = @import("../../entity/mob.zig");

const Annoy = @This();

/// `away`: a point away from a flare's light
pub const Aim = union(enum) { player, away: engine_fixed.Vec, bait, mob: u8 };

const max_sources = entity_mob.max + 1;
const bait_source = std.math.maxInt(u8);

// the sources this tick: where each is, how far it reaches, which mob (or the bait)
at: [max_sources]engine_fixed.Vec = undefined,
reach: [max_sources]i32 = undefined,
who: [max_sources]u8 = undefined,
n: u8 = 0,

/// once a tick before the mobs move: every annoying mob standing and the bait
pub fn gather(scene: Scene) Annoy {
    var sources: Annoy = .{};
    const mobs = scene.mobs;
    for (0..mobs.n) |i| {
        if (!mobs.alive(i)) continue;
        const stacks = scene.statuses.stacks(EntityStatus.Carrier.mob(i), .annoying);
        if (stacks > 0) sources.put(mobs.middle(i), stacks, @intCast(i));
    }
    const bait = ItemUses.bait_stacks(scene.uses);
    if (bait > 0) sources.put(bait_at(scene), bait, bait_source);
    return sources;
}

fn put(self: *Annoy, at: engine_fixed.Vec, stacks: u3, who: u8) void {
    self.at[self.n] = at;
    self.reach[self.n] = EntityStatus.annoy_reach[stacks];
    self.who[self.n] = who;
    self.n += 1;
}

// the light first (a scared mob swings at nothing), then a source in reach of it or of the
// collie it follows; an annoying one goes for another annoying one in reach, else it takes the
// blows and keeps on the player
pub fn aim(self: *const Annoy, scene: Scene, i: usize, player_at: engine_fixed.Vec) Aim {
    if (world_use.shied(scene, i, player_at)) |away| return .{ .away = away };
    const mobs = scene.mobs;
    const own = self.nearest(mobs.middle(i), i);
    const lone = self.annoying(i) and (own == null or self.who[own.?] == bait_source);
    if (lone) return .player;

    const lead = if (own == null) mobs.herd.leader(mobs, i) else null;
    const by_leader = if (lead) |leader| self.nearest(mobs.middle(leader), i) else null;
    const index = own orelse by_leader orelse return .player;
    return if (self.who[index] == bait_source) .bait else .{ .mob = self.who[index] };
}

pub fn point(scene: Scene, at: Aim, player_at: engine_fixed.Vec) engine_fixed.Vec {
    return switch (at) {
        .player => player_at,
        .away => |spot| spot,
        .bait => bait_at(scene),
        .mob => |j| scene.mobs.middle(j),
    };
}

// shortcut: the item uses keep px floats until fp-sweep
pub fn bait_at(scene: Scene) engine_fixed.Vec {
    return engine_fixed.from_floats(scene.uses.bait.at);
}

fn annoying(self: *const Annoy, i: usize) bool {
    return std.mem.indexOfScalar(u8, self.who[0..self.n], @intCast(i)) != null;
}

// the nearest source reaching `at`, never the asking mob itself
fn nearest(self: *const Annoy, at: engine_fixed.Vec, asker: usize) ?usize {
    var best: ?usize = null;
    var best_distance: i64 = std.math.maxInt(i64);
    for (0..self.n) |k| {
        if (self.who[k] == asker) continue;
        const distance = engine_fixed.squared(self.at[k] - at);
        const reach: i64 = self.reach[k];
        const passed = distance >= reach * reach or distance >= best_distance;
        if (passed) continue;
        best = k;
        best_distance = distance;
    }
    return best;
}

test "annoying: only a mob that is a source" {
    var sources: Annoy = .{};
    sources.put(.{ 0, 0 }, 1, 1);
    try std.testing.expect(sources.annoying(1) and !sources.annoying(2));
}

test "nearest, fuzzed: in reach, not itself, none closer; null only when none qualifies" {
    const t = std.testing;
    var prng = std.Random.DefaultPrng.init(0x5eed);
    const rand = prng.random();
    const span = 200 * engine_fixed.one;
    for (0..4000) |_| {
        var sources: Annoy = .{};
        const count = rand.uintAtMost(usize, max_sources);
        for (0..count) |k| {
            const x = rand.intRangeLessThan(i32, 0, span);
            const at = engine_fixed.Vec{ x, rand.intRangeLessThan(i32, 0, span) };
            const who: u8 =
                if (rand.boolean()) bait_source else @intCast(k % entity_mob.max);
            sources.put(at, rand.intRangeAtMost(u3, 1, 3), who);
        }
        const from_x = rand.intRangeLessThan(i32, 0, span);
        const from = engine_fixed.Vec{ from_x, rand.intRangeLessThan(i32, 0, span) };
        const asker = rand.uintLessThan(usize, entity_mob.max);
        const got = sources.nearest(from, asker);
        for (0..sources.n) |k| {
            const distance = engine_fixed.squared(sources.at[k] - from);
            const reach: i64 = sources.reach[k];
            const fits = sources.who[k] != asker and distance < reach * reach;
            if (got) |best_index| {
                if (k == best_index) try t.expect(fits);
                if (fits) {
                    const best = engine_fixed.squared(sources.at[best_index] - from);
                    try t.expect(best <= distance);
                }
            } else try t.expect(!fits);
        }
    }
}
