//! Dreck in play (kb/design/weapons.txt Dreck): gunk, the stuck twist, plunge, clinch, hamstring

const EntityStatus = @import("../../entity/Status.zig");
const engine_fixed = @import("engine:fixed.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_hit = @import("../fight/hit.zig");
const fight_weapon_dreck = @import("../../fight/weapon/dreck.zig");
const EngineRng = @import("engine:Rng.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");

const Dreck = @This();

// the mob a fill just gunked full, flashing snow while `full_left` runs (hit stop holds it)
full_mob: u8 = 0,
full_left: u8 = 0,

pub const full_flash_ticks = 4;
// the gunk a fill throws as it lands: clots, their speed and lift
const full_clots = 12;
const full_clot_speed = 1.8;
const full_clot_lift = 1.5;

const gunk_salt = 0x400;

// percent a landed cut gunks the mob, by the move (the user 2026-12-08: low, never so rare it
// bores; untuned): a stab, the backhand rip, each of the smear's two strokes; the rip out of
// the twist fills it to the max
const stab_percent = 20;
const rip_back_percent = 35;
const smear_percent = 50;

fn percent_of(move: fight_combat.Move) u32 {
    return switch (move) {
        .light4 => rip_back_percent,
        .heavy2 => smear_percent,
        else => stab_percent,
    };
}

fn fills(move: fight_combat.Move) bool {
    return move == .rip;
}

// stun stacks the plunge lays on the mob it lands in (all the stun holds: ~1.5 s)
const plunge_stun = 3;

/// a cut landed on mob i: the plunge stuns it, its impact held a tick longer a level up; the
/// clinch holds it, the hamstring leaves its next wind up slow; by chance a gunk stack up to
/// the level (one more on a weak mob, none on an immune one); the smear rolls twice, the rip
/// fills it
pub fn cut(self: *Dreck, context: Context, blow: Blow) void {
    if (blow.taken == 0) return;
    const scene = context.scene;
    const i = blow.mob;
    const move = scene.player.move;
    const at = scene.mobs.middle(i);
    if (move == .charged) scene.play_at(.dreck_screech, at[0]);
    if (!scene.mobs.alive(i)) return;
    const level = 1 + @as(u3, scene.skilltree.blade_gain(.dreck));
    if (move == .charged) {
        const max = EntityStatus.max_for(scene.mobs.kind[i], .stun);
        _ = scene.statuses.stun(.mob(i), max, plunge_stun);
        fight_hit.deepen(scene, fight_combat.weight(move), level - 1);
    }
    if (move == .lunge) {
        scene.mobs.grab(i, blow.from, fight_weapon_dreck.clinch_ticks);
        scene.play_at(.dreck_grab, at[0]);
    }
    if (move == .back_cut) {
        const limp = EntityStatus.max_for(scene.mobs.kind[i], .hamstrung);
        if (scene.statuses.inflict(i, .hamstrung, limp, 1)) scene.play_at(.dreck_snap, at[0]);
    }
    const most = EntityStatus.max_of(scene.mobs.kind[i], .gunk, level);
    if (most == 0) return;
    const smears = move == .heavy2;
    const rolls: u32 = if (fills(move)) most else @as(u32, 1) + @intFromBool(smears);
    var took = false;
    for (0..rolls) |k| {
        const roll = EngineRng.hash(scene.tick, gunk_salt +% @as(u32, @intCast(i * 7 + k)));
        if (!fills(move) and roll % 100 >= percent_of(move)) continue;
        took = scene.statuses.inflict(i, .gunk, most, 1);
    }
    if (!took) return;
    const full = scene.statuses.stacks(EntityStatus.Carrier.mob(i), .gunk) == most;
    if (!fills(move) or !full) return scene.play_at(.gunk_take, at[0]);
    scene.play_at(.gunk_full, at[0]);
    self.full_mob = @intCast(i);
    self.full_left = full_flash_ticks;
    const dy: f32 = @floatFromInt(scene.mobs.row(i).feet_dy);
    const shown = engine_fixed.to_float(at);
    const feet = .{ shown[0], shown[1] + dy };
    scene.parts.burst(.grime, feet, dy, full_clots, full_clot_speed, full_clot_lift);
}

/// mob i flashes snow: a fill just gunked it full
pub fn flashes(self: *const Dreck, i: usize) bool {
    return self.full_left > 0 and self.full_mob == i;
}

/// the full flash runs out; the twist stuck in its mobs: each struck one stands pinned on the
/// blade while it waits
pub fn step(self: *Dreck, context: Context, _: ?[4]f32) void {
    self.full_left -|= 1;
    const scene = context.scene;
    const player = scene.player;
    if (player.mode != .attack or !player.stuck_in(player.spec())) return;
    for (0..scene.mobs.n) |i| {
        if (!scene.swing.mobs.isSet(i)) continue;
        scene.mobs.pin(i, 2);
    }
}
