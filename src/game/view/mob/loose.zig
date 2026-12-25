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
        }
    }
}
