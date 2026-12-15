//! the annoying status: the mobs near an annoying one or the bait go for it, not the player

const std = @import("std");
const Scene = @import("../Scene.zig");
const EntitiesStatus = @import("../../entities/Status.zig");
const ItemsUses = @import("../../items/Uses.zig");
const world_uses = @import("../world/uses.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const entities_mobs_types = @import("../../entities/mobs/types.zig");

const Annoy = @This();

/// what mob i goes for this tick: the player, a point away from a flare's light, the bait
/// or an annoying mob
pub const Aim = union(enum) { player, away: @Vector(2, f32), bait, mob: usize };

const max_sources = entities_mobs_types.max + 1;
const bait_source = std.math.maxInt(u8);

// the sources this tick: where each is, how far it reaches, which mob (or the bait)
at: [max_sources]@Vector(2, f32) = undefined,
reach: [max_sources]f32 = undefined,
who: [max_sources]u8 = undefined,
n: usize = 0,

/// once a tick before the mobs move: every annoying mob standing and the bait
pub fn gather(scene: Scene) Annoy {
    var sources: Annoy = .{};
    const mobs = scene.mobs;
    for (0..mobs.n) |i| {
        if (!mobs.alive(i)) continue;
        const stacks = scene.statuses.stacks(EntitiesStatus.Carrier.mob(i), .annoying);
        if (stacks > 0) sources.put(mobs.middle(i), stacks, @intCast(i));
    }
    const bait = ItemsUses.bait_stacks(scene.uses);
    if (bait > 0) sources.put(scene.uses.bait.at, bait, bait_source);
    return sources;
}

fn put(self: *Annoy, at: @Vector(2, f32), stacks: u3, who: u8) void {
    self.at[self.n] = at;
    self.reach[self.n] = EntitiesStatus.annoy_reach[stacks];
    self.who[self.n] = who;
    self.n += 1;
}

// the light first (a scared mob swings at nothing), then a source in reach of it or of the
// collie it follows; an annoying one goes for another annoying one in reach, else it takes the
// blows and keeps on the player
pub fn aim(self: *const Annoy, scene: Scene, i: usize, player_at: @Vector(2, f32)) Aim {
    if (world_uses.shied(scene, i, player_at)) |away| return .{ .away = away };
    const mobs = scene.mobs;
    const own = self.nearest(mobs.middle(i), i);
    const lone = self.annoying(i) and (own == null or self.who[own.?] == bait_source);
    if (lone) return .player;

    const lead = if (own == null) mobs.herd.leader(mobs, i) else null;
    const by_leader = if (lead) |leader| self.nearest(mobs.middle(leader), i) else null;
    const index = own orelse by_leader orelse return .player;
    return if (self.who[index] == bait_source) .bait else .{ .mob = self.who[index] };
}

/// the point an aim goes for
pub fn point(scene: Scene, at: Aim, player_at: @Vector(2, f32)) @Vector(2, f32) {
    return switch (at) {
        .player => player_at,
        .away => |spot| spot,
        .bait => scene.uses.bait.at,
        .mob => |j| scene.mobs.middle(j),
    };
}

fn annoying(self: *const Annoy, i: usize) bool {
    return std.mem.indexOfScalar(u8, self.who[0..self.n], @intCast(i)) != null;
}

// the nearest source reaching `at`, never the asking mob itself
fn nearest(self: *const Annoy, at: @Vector(2, f32), asker: usize) ?usize {
    var best: ?usize = null;
    var best_distance: f32 = std.math.inf(f32);
    for (0..self.n) |k| {
        if (self.who[k] == asker) continue;
        const off = self.at[k] - at;
        const distance = @reduce(.Add, off * off);
        const passed = distance >= self.reach[k] * self.reach[k] or distance >= best_distance;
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
    for (0..4000) |_| {
        var sources: Annoy = .{};
        const count = rand.uintAtMost(usize, max_sources);
        for (0..count) |k| {
            const at = @Vector(2, f32){ rand.float(f32) * 200, rand.float(f32) * 200 };
            const who: u8 =
                if (rand.boolean()) bait_source else @intCast(k % entities_mobs_types.max);
            sources.put(at, rand.intRangeAtMost(u3, 1, 3), who);
        }
        const from = @Vector(2, f32){ rand.float(f32) * 200, rand.float(f32) * 200 };
        const asker = rand.uintLessThan(usize, entities_mobs_types.max);
        const got = sources.nearest(from, asker);
        for (0..sources.n) |k| {
            const distance = engine_vecmath.distance(sources.at[k], from);
            const fits = sources.who[k] != asker and distance < sources.reach[k];
            if (got) |best_index| {
                if (k == best_index) try t.expect(fits);
                if (fits) {
                    const best = engine_vecmath.distance(sources.at[best_index], from);
                    try t.expect(best <= distance);
                }
            } else try t.expect(!fits);
        }
    }
}
