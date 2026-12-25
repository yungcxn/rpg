//! the annoying status: the mobs near an annoying one or the bait go for it, not the player

const std = @import("std");
const Scene = @import("../Scene.zig");
const Status = @import("../../entity/Status.zig");
const Uses = @import("../../item/Uses.zig");
const use = @import("../world/use.zig");
const fixed = @import("engine:fixed.zig");
const Crewman = @import("../../entity/Crewman.zig");
const Hood = @import("../../entity/Hood.zig");
const Blinds = @import("../../entity/Blinds.zig");
const entity_mob = @import("../../entity/mob.zig");

const Annoy = @This();

/// `away`: a point away from a flare's light, or where one under a hood or in the werewolf's night
/// stumbles to, or one turned by spin looks; `man`: of the pirate's crew
pub const Aim = union(enum) { player, away: @Vector(2, i32), bait, mob: u8, man: u8 };

const max_sources = entity_mob.max + 1 + Crewman.most;
const first_man = bait_source - Crewman.most;
const bait_source = std.math.maxInt(u8);

// the sources this tick: where each is, how far it reaches, which mob (or the bait)
at: [max_sources]@Vector(2, i32) = undefined,
reach: [max_sources]i32 = undefined,
who: [max_sources]u8 = undefined,
n: u8 = 0,
// the pirate's crew and the hoods of his flag, whom the werewolf's night blinds
men: []const Crewman = &.{},
hoods: []const Hood = &.{},
blinds: *const Blinds = &.{},
// who was bitten in the leg by the werewolf's pack turns to the wolf that did it
bitten: *const Blinds = &.{},

/// once a tick before the mobs move: every annoying mob standing, the bait and the crew's men
pub fn gather(self: *Annoy, scene: Scene) void {
    self.n = 0;
    const mobs = scene.mobs;
    for (0..mobs.n) |i| {
        if (!mobs.alive(i)) continue;
        const stacks = scene.statuses.stacks(Status.Carrier.mob(i), .annoying);
        if (stacks > 0) self.put(mobs.middle(i), stacks, @intCast(i));
    }
    const bait = Uses.bait_stacks(scene.uses);
    if (bait > 0) self.put(scene.uses.bait.at, bait, bait_source);
    for (self.men, 0..) |*man, k| {
        if (!man.stands()) continue;
        const who = first_man + @as(u8, @intCast(k));
        self.put_reaching(man.at, Crewman.draws_px * fixed.one, who);
    }
}

fn put(self: *Annoy, at: @Vector(2, i32), stacks: u3, who: u8) void {
    self.put_reaching(at, Status.annoy_reach[stacks], who);
}

fn put_reaching(self: *Annoy, at: @Vector(2, i32), reach: i32, who: u8) void {
    self.at[self.n] = at;
    self.reach[self.n] = reach;
    self.who[self.n] = who;
    self.n += 1;
}

// the light first (a scared mob swings at nothing), then a source in reach of it or of the
// collie it follows; an annoying one goes for another annoying one in reach, else it takes the
// blows and keeps on the player
pub fn aim(self: *const Annoy, scene: Scene, i: usize, player_at: @Vector(2, i32)) Aim {
    if (use.shied(scene, i, player_at)) |away| return .{ .away = away };
    if (Hood.blind(self.hoods, i)) |stumbles| return .{ .away = stumbles };
    if (self.blinds.gropes(i)) |gropes| return .{ .away = gropes };
    if (self.bitten.gropes(i)) |biter| return .{ .away = biter };
    const mobs = scene.mobs;
    const past = scene.statuses.spin.looks_past(.mob(i), mobs.middle(i), player_at);
    if (past) |point_past| return .{ .away = point_past };
    const own = self.nearest(mobs.middle(i), i);
    const by_mob = own != null and self.who[own.?] < first_man;
    const lone = self.annoying(i) and !by_mob;
    if (lone) return .player;

    const lead = if (own == null) mobs.herd.leader(mobs, i) else null;
    const by_leader = if (lead) |leader| self.nearest(mobs.middle(leader), i) else null;
    const index = own orelse by_leader orelse return .player;
    const who = self.who[index];
    if (who == bait_source) return .bait;
    return if (who >= first_man) .{ .man = who - first_man } else .{ .mob = who };
}

pub fn point(
    self: *const Annoy,
    scene: Scene,
    at: Aim,
    player_at: @Vector(2, i32),
) @Vector(2, i32) {
    return switch (at) {
        .player => player_at,
        .away => |spot| spot,
        .bait => scene.uses.bait.at,
        .mob => |j| scene.mobs.middle(j),
        .man => |k| self.men[k].at,
    };
}

fn annoying(self: *const Annoy, i: usize) bool {
    return std.mem.indexOfScalar(u8, self.who[0..self.n], @intCast(i)) != null;
}

// the nearest source reaching `at`, never the asking mob itself
fn nearest(self: *const Annoy, at: @Vector(2, i32), asker: usize) ?usize {
    var best: ?usize = null;
    var best_distance: i64 = std.math.maxInt(i64);
    for (0..self.n) |k| {
        if (self.who[k] == asker) continue;
        const distance = fixed.squared(self.at[k] - at);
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
    const span = 200 * fixed.one;
    for (0..4000) |_| {
        var sources: Annoy = .{};
        const count = rand.uintAtMost(usize, max_sources);
        for (0..count) |k| {
            const x = rand.intRangeLessThan(i32, 0, span);
            const at = @Vector(2, i32){ x, rand.intRangeLessThan(i32, 0, span) };
            const who: u8 =
                if (rand.boolean()) bait_source else @intCast(k % entity_mob.max);
            sources.put(at, rand.intRangeAtMost(u3, 1, 3), who);
        }
        const from_x = rand.intRangeLessThan(i32, 0, span);
        const from = @Vector(2, i32){ from_x, rand.intRangeLessThan(i32, 0, span) };
        const asker = rand.uintLessThan(usize, entity_mob.max);
        const got = sources.nearest(from, asker);
        for (0..sources.n) |k| {
            const distance = fixed.squared(sources.at[k] - from);
            const reach: i64 = sources.reach[k];
            const fits = sources.who[k] != asker and distance < reach * reach;
            if (got) |best_index| {
                if (k == best_index) try t.expect(fits);
                if (fits) {
                    const best = fixed.squared(sources.at[best_index] - from);
                    try t.expect(best <= distance);
                }
            } else try t.expect(!fits);
        }
    }
}
