//! Dreck, the never washed knife (kb/design/weapons.txt Dreck): gunk on its cuts, the stuck twist

const EntitiesStatus = @import("../../entities/Status.zig");
const fight_combat = @import("../../fight/combat.zig");
const EngineRng = @import("engine:Rng.zig");
const Bite = @import("Bite.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");

const gunk_salt = 0x400;

// percent a landed cut gunks the mob, by the move (the user 2026-12-08: low, never so rare it
// bores; untuned): a stab, the backhand rip, each of the smear's two strokes; the rip out of
// the twist fills it to the max
const stab_percent = 20;
const rip_back_percent = 35;
const smear_percent = 50;

pub fn blade(_: *@This(), _: Context, box: ?[4]f32) ?[4]f32 {
    return box;
}
pub fn bite(_: *@This(), _: Context, base: u16, _: ?usize, _: @Vector(2, f32)) Bite {
    return .{ .damage = base };
}
pub fn landed(_: *@This(), _: Context, _: [4]f32) void {}
pub fn after_mobs(_: *@This(), _: Context) void {}
pub fn reset(_: *@This(), _: Context) void {}

fn percent_of(move: fight_combat.Move) u32 {
    return switch (move) {
        .light4 => rip_back_percent,
        .heavy2 => smear_percent,
        else => stab_percent,
    };
}

/// a cut landed on mob i: by chance a gunk stack up to the level (one more on a weak mob, none
/// on an immune one); the smear rolls twice, the rip out of the twist fills it
pub fn cut(_: *@This(), context: Context, blow: Blow) void {
    if (blow.taken == 0) return;
    const scene = context.scene;
    const i = blow.mob;
    if (!scene.mobs.alive(i)) return;
    const level = 1 + @as(u3, scene.skilltree.blade_gain(.dreck));
    const most = EntitiesStatus.max_of(scene.mobs.kind[i], .gunk, level);
    if (most == 0) return;
    const move = scene.player.move;
    const rolls: u32 = switch (move) {
        .rip => most,
        .heavy2 => 2,
        else => 1,
    };
    var took = false;
    for (0..rolls) |k| {
        const roll = EngineRng.hash(scene.tick, gunk_salt +% @as(u32, @intCast(i * 7 + k)));
        if (move != .rip and roll % 100 >= percent_of(move)) continue;
        took = scene.statuses.inflict(i, .gunk, most, 1);
    }
    if (took) scene.play_at(.gunk_take, scene.mobs.middle(i)[0]);
}

/// the twist stuck in its mobs: each struck one stands pinned on the blade while it waits
pub fn step(_: *@This(), context: Context, _: ?[4]f32) void {
    const scene = context.scene;
    const player = scene.player;
    if (player.mode != .attack or !player.stuck_in(player.spec())) return;
    for (0..scene.mobs.n) |i| {
        if (!scene.swing.mobs.isSet(i)) continue;
        scene.mobs.pin(i, 2);
    }
}
