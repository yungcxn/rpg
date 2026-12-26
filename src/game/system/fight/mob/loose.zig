//! the mobs' loose things in play: each a tick further, then what its mob's file has it do

const fixed = @import("engine:fixed.zig");
const Loose = @import("../../../entity/Loose.zig");
const Guard = @import("../../../fight/Guard.zig");
const Scene = @import("../../Scene.zig");
const fight_hit = @import("../hit.zig");
const hurt = @import("../hurt.zig");
const fight_mob_ogre = @import("ogre.zig");
const fight_mob_cobra = @import("cobra.zig");
const fight_mob_suit = @import("suit.zig");
const fight_mob_demon = @import("demon.zig");
const fight_mob_berserker = @import("berserker.zig");
const fight_mob_sackman = @import("sackman.zig");
const fight_mob_headless = @import("headless.zig");
const fight_mob_imp = @import("imp.zig");
const fight_mob_hellhound = @import("hellhound.zig");
const fight_mob_gunslinger = @import("gunslinger.zig");
const fight_mob_beekeeper = @import("beekeeper.zig");
const fight_mob_skeleton = @import("skeleton.zig");
const fight_mob_hag = @import("hag.zig");
const fight_mob_cursed = @import("cursed.zig");
const fight_mob_mecha = @import("mecha.zig");
const fight_mob_cowboy = @import("cowboy.zig");
const statue = @import("../statue.zig");

pub fn step(scene: Scene) void {
    const loose = scene.loose;
    var k: usize = 0;
    while (k < loose.n) {
        const lives = loose.fly(k);
        const kind = loose.kind[k];
        const stays = switch (kind) {
            inline .stump,
            .chip,
            .tear,
            .rift,
            .hole,
            => |its| fight_mob_ogre.loose(scene, k, Loose.part(its), lives),
            inline .glob,
            .pool,
            .rag,
            .bone,
            .trail,
            => |its| fight_mob_cobra.loose(scene, k, Loose.part(its), lives),
            inline .cloud => |its| fight_mob_suit.loose(scene, k, Loose.part(its), lives),
            inline .fire,
            .blaze,
            .scorch,
            => |its| fight_mob_demon.loose(scene, k, Loose.part(its), lives),
            inline .arm => |its| fight_mob_berserker.loose(scene, k, Loose.part(its), lives),
            inline .furrow,
            .limb,
            .soul,
            => |its| fight_mob_sackman.loose(scene, k, Loose.part(its), lives),
            inline .head,
            .head_lies,
            .head_hops,
            .head_sent,
            .head_rid,
            .noise,
            => |its| fight_mob_headless.loose(scene, k, Loose.part(its), lives),
            inline .passed,
            .hurled,
            .sent,
            .coal,
            .tongue,
            => |its| fight_mob_imp.loose(scene, k, Loose.part(its), lives),
            inline .snout_flies,
            .snout_hops,
            .snout_squats,
            .snout_snaps,
            .snout_rests,
            .snout_dead,
            .neck,
            => |its| fight_mob_hellhound.loose(scene, k, Loose.part(its), lives),
            inline .slug,
            .slug_sent,
            .hat,
            .eye,
            .iron,
            => |its| fight_mob_gunslinger.loose(scene, k, Loose.part(its), lives),
            inline .swarm,
            .swarm_lost,
            .swarm_home,
            .swarm_gone,
            .comb,
            .wax,
            => |its| fight_mob_beekeeper.loose(scene, k, Loose.part(its), lives),
            inline .bone_flies,
            .bone_creeps,
            .bone_leaps,
            .bone_dust,
            .bone_bit,
            => |its| fight_mob_skeleton.loose(scene, k, Loose.part(its), lives),
            inline .shard,
            .veil,
            .stub,
            => |its| fight_mob_hag.loose(scene, k, Loose.part(its), lives),
            inline .gash,
            .gore,
            .relic,
            => |its| fight_mob_cursed.loose(scene, k, Loose.part(its), lives),
            inline .gouge,
            .lump,
            .fallen,
            => |its| fight_mob_mecha.loose(scene, k, Loose.part(its), lives),
            inline .bike_runs,
            .bike_comes,
            .bike_waits,
            .bike_sent,
            .bike_lies,
            .lasso,
            .rut,
            .ride_bit,
            .skull_rolls,
            => |its| fight_mob_cowboy.loose(scene, k, Loose.part(its), lives),
            inline .husk_bit => |its| statue.loose(scene, k, Loose.part(its), lives),
        };
        if (stays) k += 1 else loose.drop(k);
    }
}

/// whom a thing's blow met: other mobs, the player (a guard or a card may have stopped it)
const Met = struct {
    mobs: bool = false,
    player: enum { missed, stopped, hurt } = .missed,

    pub fn nobody(self: Met) bool {
        return !self.mobs and self.player == .missed;
    }
};

/// a blow of thing `k` on every body standing in `box` (whole px) it has not struck yet
pub fn strike(scene: Scene, k: usize, box: [4]i32, harm: u16, kind: Guard.Kind) Met {
    var met: Met = .{};
    const loose = scene.loose;
    const from = loose.at[k] - loose.step[k];
    const mobs = scene.mobs;
    for (0..mobs.n) |i| {
        if (i == loose.by[k] or loose.struck[k].isSet(i) or !mobs.alive(i)) continue;
        if (!fixed.overlaps(box, mobs.base_of(i))) continue;
        loose.struck[k].set(i);
        met.mobs = true;
        fight_hit.mob_blow(scene, i, harm, from, blow_sparks);
    }
    if (loose.struck[k].isSet(Loose.player_bit)) return met;
    if (!fixed.overlaps(box, scene.player.feet()) or !hurt.allowed(scene)) return met;
    loose.struck[k].set(Loose.player_bit);
    met.player = if (hurt.by_mob(scene, harm, from, kind)) .hurt else .stopped;
    return met;
}

const blow_sparks = 6;
