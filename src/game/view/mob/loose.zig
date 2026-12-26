//! the mobs' loose things as sprites: each through its mob's file

const cull = @import("engine:cull.zig");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const Loose = @import("../../entity/Loose.zig");
const view_mob_ogre = @import("ogre.zig");
const view_mob_cobra = @import("cobra.zig");
const view_mob_suit = @import("suit.zig");
const view_mob_demon = @import("demon.zig");
const view_mob_berserker = @import("berserker.zig");
const view_mob_sackman = @import("sackman.zig");
const view_mob_headless = @import("headless.zig");
const view_mob_imp = @import("imp.zig");
const view_mob_hellhound = @import("hellhound.zig");
const view_mob_gunslinger = @import("gunslinger.zig");
const view_mob_beekeeper = @import("beekeeper.zig");
const view_mob_skeleton = @import("skeleton.zig");
const view_mob_hag = @import("hag.zig");
const view_mob_cursed = @import("cursed.zig");
const view_mob_mecha = @import("mecha.zig");
const view_mob_cowboy = @import("cowboy.zig");
const view_mob_gargoyle = @import("gargoyle.zig");

// a cloud is two, before and behind who stands in it
const most_each = 2;
/// the most sprites they take of each list
pub const max_sprites = most_each * Loose.max;

pub fn add(sorted: *Sorted, things: *const Loose, cam: [2]f32, view: [2]f32) void {
    for (0..things.n) |k| {
        const at = fixed.px_float(things.at[k]);
        if (!cull.near(at[0], at[1], layout.cast_reach[1], cam, view)) continue;
        switch (things.kind[k]) {
            inline .stump,
            .chip,
            .tear,
            .rift,
            .hole,
            => |its| view_mob_ogre.add_loose(sorted, things, k, Loose.part(its), at),
            inline .glob,
            .pool,
            .rag,
            .bone,
            .trail,
            => |its| view_mob_cobra.add_loose(sorted, things, k, Loose.part(its), at),
            inline .cloud => |its| view_mob_suit.add_loose(sorted, things, k, Loose.part(its), at),
            inline .fire,
            .blaze,
            .scorch,
            => |its| view_mob_demon.add_loose(sorted, things, k, Loose.part(its), at),
            inline .arm => |its| {
                view_mob_berserker.add_loose(sorted, things, k, Loose.part(its), at);
            },
            inline .furrow,
            .limb,
            .soul,
            => |its| view_mob_sackman.add_loose(sorted, things, k, Loose.part(its), at),
            inline .head,
            .head_lies,
            .head_hops,
            .head_sent,
            .head_rid,
            .noise,
            => |its| view_mob_headless.add_loose(sorted, things, k, Loose.part(its), at),
            inline .passed,
            .hurled,
            .sent,
            .coal,
            .tongue,
            => |its| view_mob_imp.add_loose(sorted, things, k, Loose.part(its), at),
            inline .snout_flies,
            .snout_hops,
            .snout_squats,
            .snout_snaps,
            .snout_rests,
            .snout_dead,
            .neck,
            => |its| view_mob_hellhound.add_loose(sorted, things, k, Loose.part(its), at),
            inline .slug,
            .slug_sent,
            .hat,
            .eye,
            .iron,
            => |its| view_mob_gunslinger.add_loose(sorted, things, k, Loose.part(its), at),
            inline .swarm,
            .swarm_lost,
            .swarm_home,
            .swarm_gone,
            .comb,
            .wax,
            => |its| view_mob_beekeeper.add_loose(sorted, things, k, Loose.part(its), at),
            inline .bone_flies,
            .bone_creeps,
            .bone_leaps,
            .bone_dust,
            .bone_bit,
            => |its| view_mob_skeleton.add_loose(sorted, things, k, Loose.part(its), at),
            inline .shard,
            .veil,
            .stub,
            => |its| view_mob_hag.add_loose(sorted, things, k, Loose.part(its), at),
            inline .gash,
            .gore,
            .relic,
            => |its| view_mob_cursed.add_loose(sorted, things, k, Loose.part(its), at),
            inline .gouge,
            .lump,
            .fallen,
            => |its| view_mob_mecha.add_loose(sorted, things, k, Loose.part(its), at),
            inline .bike_runs,
            .bike_comes,
            .bike_waits,
            .bike_sent,
            .bike_lies,
            .lasso,
            .rut,
            .ride_bit,
            .skull_rolls,
            => |its| view_mob_cowboy.add_loose(sorted, things, k, Loose.part(its), at),
            inline .husk_bit => |its| {
                view_mob_gargoyle.add_loose(sorted, things, k, Loose.part(its), at);
            },
        }
    }
}

/// a burning thing's own light by night
pub fn light(things: *const Loose, k: usize, tick: u32, at: [2]f32) ?layout.Light {
    return switch (things.kind[k]) {
        inline .fire,
        .blaze,
        .scorch,
        => |its| view_mob_demon.light_of(things, k, Loose.part(its), tick, at),
        inline .passed,
        .hurled,
        .sent,
        .coal,
        .tongue,
        => |its| view_mob_imp.light_of(things, k, Loose.part(its), tick, at),
        inline .slug,
        .slug_sent,
        .hat,
        .eye,
        .iron,
        => |its| view_mob_gunslinger.light_of(Loose.part(its), at),
        .stump, .chip, .tear, .rift, .hole, .glob, .pool, .rag, .bone, .trail => null,
        .cloud, .arm, .furrow, .limb, .soul => null,
        .head, .head_lies, .head_hops, .head_sent, .head_rid, .noise => null,
        .snout_flies, .snout_hops, .snout_squats, .snout_snaps, .snout_rests => null,
        .snout_dead, .neck => null,
        .swarm, .swarm_lost, .swarm_home, .swarm_gone, .comb, .wax => null,
        .bone_flies, .bone_creeps, .bone_leaps, .bone_dust, .bone_bit => null,
        .stub => view_mob_hag.stub_light(things, k, tick, at),
        .shard, .veil => null,
        .gash, .gore, .relic => null,
        .gouge, .lump, .fallen => null,
        .bike_runs, .bike_comes, .bike_waits, .bike_sent => view_mob_cowboy.lamp(things, k, at),
        .bike_lies => if (things.age[k] < view_mob_cowboy.dies_at)
            view_mob_cowboy.lamp(things, k, at)
        else
            null,
        .skull_rolls => view_mob_cowboy.coals(things, k, at),
        .lasso, .rut, .ride_bit => null,
        .husk_bit => null,
    };
}
