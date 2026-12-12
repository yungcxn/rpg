//! the annoying status: the mobs near an annoying one or the bait go for it, not the player

const std = @import("std");
const Mobs = @import("../../entities/Mobs.zig");
const Game = @import("../../Game.zig");
const Status = @import("Status.zig");
const Uses = @import("../world/Uses.zig");
const engine = @import("engine");
const mob_types = @import("../../entities/mobs/types.zig");

const Annoy = @This();

/// what mob i goes for this tick: the player, a point away from a flare's light, the bait
/// or an annoying mob
pub const Aim = union(enum) { player, away: @Vector(2, f32), bait, mob: usize };

const max_sources = mob_types.max + 1;
const bait_source = std.math.maxInt(u8);

// the sources this tick: where each is, how far it reaches, which mob (or the bait)
at: [max_sources]@Vector(2, f32) = undefined,
reach: [max_sources]f32 = undefined,
who: [max_sources]u8 = undefined,
n: usize = 0,

/// once a tick before the mobs move: every annoying mob standing and the bait
pub fn gather(game: *const Game) Annoy {
    var a: Annoy = .{};
    const r = &game.mobs;
    for (0..r.n) |i| {
        if (!r.alive(i)) continue;
        const stacks = game.statuses.stacks(Status.Carrier.mob(i), .annoying);
        if (stacks > 0) a.put(r.middle(i), stacks, @intCast(i));
    }
    const bait = Uses.bait_stacks(&game.uses);
    if (bait > 0) a.put(game.uses.bait.at, bait, bait_source);
    return a;
}

fn put(a: *Annoy, at: @Vector(2, f32), stacks: u3, who: u8) void {
    a.at[a.n] = at;
    a.reach[a.n] = Status.annoy_reach[stacks];
    a.who[a.n] = who;
    a.n += 1;
}

// the light first (a scared mob swings at nothing), then a source in reach of it or of the
// collie it follows; an annoying one goes for another annoying one in reach, else it takes the
// blows and keeps on the player
pub fn aim(a: *const Annoy, game: *const Game, i: usize, me: @Vector(2, f32)) Aim {
    if (Uses.shied(game, i, me)) |away| return .{ .away = away };
    const r = &game.mobs;
    const own = a.nearest(r.middle(i), i);
    if (a.annoying(i) and (own == null or a.who[own.?] == bait_source)) return .player;
    const lead = if (own == null) r.herd.leader(r, i) else null;
    const k = own orelse (if (lead) |l| a.nearest(r.middle(l), i) else null) orelse {
        return .player;
    };
    return if (a.who[k] == bait_source) .bait else .{ .mob = a.who[k] };
}

/// the point an aim goes for
pub fn point(game: *const Game, at: Aim, me: @Vector(2, f32)) @Vector(2, f32) {
    return switch (at) {
        .player => me,
        .away => |p| p,
        .bait => game.uses.bait.at,
        .mob => |j| game.mobs.middle(j),
    };
}

fn annoying(a: *const Annoy, i: usize) bool {
    return std.mem.indexOfScalar(u8, a.who[0..a.n], @intCast(i)) != null;
}

// the nearest source reaching `at`, never mob `self` itself
fn nearest(a: *const Annoy, at: @Vector(2, f32), self: usize) ?usize {
    var best: ?usize = null;
    var best_d: f32 = std.math.inf(f32);
    for (0..a.n) |k| {
        if (a.who[k] == self) continue;
        const off = a.at[k] - at;
        const d = @reduce(.Add, off * off);
        if (d >= a.reach[k] * a.reach[k] or d >= best_d) continue;
        best = k;
        best_d = d;
    }
    return best;
}

// FIXME: the fuzz test below covers every case of this one but annoying(): keep one annoying
// line, cut the rest of this test
test "nearest: in reach only, the closer of two, never itself" {
    const t = std.testing;
    var a: Annoy = .{};
    a.put(.{ 0, 0 }, 1, 0);
    a.put(.{ 50, 0 }, 3, 1);
    try t.expectEqual(@as(?usize, 0), a.nearest(.{ 20, 0 }, 5));
    try t.expectEqual(@as(?usize, 1), a.nearest(.{ 40, 0 }, 5));
    try t.expectEqual(@as(?usize, 1), a.nearest(.{ 20, 0 }, 0));
    try t.expectEqual(@as(?usize, null), a.nearest(.{ 120, 0 }, 5));
    try t.expectEqual(@as(?usize, null), a.nearest(.{ 0, 32 }, 1));
    try t.expect(a.annoying(1) and !a.annoying(2));
}

test "nearest, fuzzed: in reach, not itself, none closer; null only when none qualifies" {
    const t = std.testing;
    var prng = std.Random.DefaultPrng.init(0x5eed);
    const rand = prng.random();
    for (0..4000) |_| {
        var a: Annoy = .{};
        const n = rand.uintAtMost(usize, max_sources);
        for (0..n) |k| {
            const at = @Vector(2, f32){ rand.float(f32) * 200, rand.float(f32) * 200 };
            const who: u8 = if (rand.boolean()) bait_source else @intCast(k % mob_types.max);
            a.put(at, rand.intRangeAtMost(u3, 1, 3), who);
        }
        const from = @Vector(2, f32){ rand.float(f32) * 200, rand.float(f32) * 200 };
        const self = rand.uintLessThan(usize, mob_types.max);
        const got = a.nearest(from, self);
        for (0..a.n) |k| {
            const d = engine.vecmath.distance(a.at[k], from);
            const fits = a.who[k] != self and d < a.reach[k];
            if (got) |g| {
                if (k == g) try t.expect(fits);
                if (fits) try t.expect(
                    engine.vecmath.distance(
                        a.at[g],
                        from,
                    ) <= engine.vecmath.distance(a.at[k], from),
                );
            } else try t.expect(!fits);
        }
    }
}
