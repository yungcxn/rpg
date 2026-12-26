//! what a blow of the captain's does to whom it meets: harm, the way it throws them, whom it frees

const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const Status = @import("../../../entity/Status.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const fight_form_pirate_captain = @import("../../../fight/form/pirate/captain.zig");
const fight_hit = @import("../../fight/hit.zig");
const Scene = @import("../../Scene.zig");
const Context = @import("../Context.zig");
const foe = @import("../foe.zig");
const Doomed = @import("../Doomed.zig");
const Gun = @import("../Gun.zig");
const Zone = @import("../Gun/Zone.zig");
const Captain = @import("../Captain.zig");
const arm_calls = @import("arm_calls.zig");

// who stands nearer to him than that is thrown away from him, wherever the blow fell
const near_px = 40;

pub const Blow = struct {
    harm: u16,
    poise: u8 = 2,
    /// null: away from where it falls
    way: ?[2]f32 = null,
    /// px a small one goes, px a big one is pushed
    px: f32,
    big_px: f32,
    /// px a small one flies up, ticks until it is down, ticks it lies then
    up: f32 = 0,
    ticks: u16 = 12,
    lies: u16,
    /// ticks it burns
    burns: u16 = 0,
};

/// every foe in `zone` round `spot` that is not in `met` yet, and what stands there; how many foes
pub fn strikes(
    captain: *Captain,
    context: Context,
    spot: [2]f32,
    zone: Zone,
    met: *Mobs.Set,
    struck: *Gun.Struck,
    blow: Blow,
) usize {
    const scene = context.scene;
    var count: usize = 0;
    for (0..scene.mobs.n) |i| {
        if (!meets(scene, i, spot, zone) or met.isSet(i)) continue;
        met.set(i);
        hits(captain, context, i, spot, blow);
        count += 1;
    }
    Gun.cuts(scene, zone.box(spot), blow.harm, struck);
    return count;
}

pub fn meets(scene: Scene, i: usize, spot: [2]f32, zone: Zone) bool {
    const mobs = scene.mobs;
    if (!mobs.alive(i) or mobs.aloft(i) or mobs.asleep(i)) return false;
    const at = fixed.px_float(mobs.feet(i));
    return zone.meets(.{ at[0] - spot[0], at[1] - spot[1] }, Zone.stout(mobs, i));
}

/// foe i struck by a blow that falls on `spot`: who is in an arm's hold takes its harm there
pub fn hits(captain: *Captain, context: Context, i: usize, spot: [2]f32, blow: Blow) void {
    const scene = context.scene;
    const mobs = scene.mobs;
    const mob: u8 = @intCast(i);
    const small = foe.light(mobs, i);
    const flies = small and blow.up > 0 and !captain.arms.holds(mob);
    const doom = if (flies and mobs.shield[i].hot()) Doomed.room(&captain.doomed, mob) else null;
    const harm = if (doom == null) blow.harm else 0;
    const from = fixed.from_floats(spot);
    const sound = fight_form_pirate_captain.sounds.hit;
    scene.player.landed = true;
    if (!fight_hit.goes_in(scene, i, .flown, harm, blow.poise, from, sound)) return;
    if (!mobs.alive(i)) return;
    if (blow.burns > 0) scene.statuses.add(
        .mob(i),
        .burn,
        Status.lasts(mobs.kind[i], .burn, blow.burns),
        Status.max_for(mobs.kind[i], .burn),
    );
    if (captain.arms.of(mob)) |arm| if (arm.closed != null) {
        arm_calls.takes_blow(arm, scene.tick);
        return;
    };
    // a big one goes a quarter of its px (Tosses.fling)
    const px = if (small) blow.px else blow.big_px * 4;
    captain.tosses.fling(context, mob, .{
        .way = fixed.unit_or(fixed.from_floats(blow.way orelse away(scene, i, spot)), .{
            fixed.one,
            0,
        }),
        .px = px,
        .from = captain.tosses.height(i, scene.tick),
        .up = blow.up,
        .ticks = blow.ticks,
        .lies = blow.lies,
    });
    if (doom) |one| one.* = .{
        .live = true,
        .mob = mob,
        .due = scene.tick + blow.ticks,
        .harm = blow.harm,
    };
}

fn away(scene: Scene, i: usize, spot: [2]f32) [2]f32 {
    const at = fixed.px_float(scene.mobs.feet(i));
    const him = fixed.px_float(scene.player.feet_middle());
    const off = [2]f32{ at[0] - him[0], at[1] - him[1] };
    if (trig.hypot(off[0], off[1]) < near_px and (off[0] != 0 or off[1] != 0)) return off;
    const out = [2]f32{ at[0] - spot[0], at[1] - spot[1] };
    return if (out[0] == 0 and out[1] == 0) scene.player.dir.ahead() else out;
}

pub fn stops(scene: Scene, ticks: u8) void {
    scene.juice.hit_stop = @max(scene.juice.hit_stop, ticks);
}

pub fn shakes(scene: Scene, ticks: u8) void {
    scene.juice.shake = @max(scene.juice.shake, ticks);
}
