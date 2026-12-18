//! what the worn cards do to the run: Homesick, Ring True, Featherweight, Slow Soul (card/Worn.zig)

const Scene = @import("../Scene.zig");
const CardWorn = @import("../../card/Worn.zig");
const CardHomesick = @import("../../card/Homesick.zig");
const CardHomesickRewind = @import("../../card/Homesick/Rewind.zig");
const player_health = @import("../../player/health.zig");
const fight_combat = @import("../../fight/combat.zig");
const fx_particle = @import("../fx/particle.zig");
const recipe = @import("recipe");
const engine_shader_layout = @import("engine:shader/layout.zig");
const player_look = @import("../../player/look.zig");
const WorldAmbienceHeard = @import("../../world/ambience/Heard.zig");
const world_ambience_bed = @import("../../world/ambience/bed.zig");

const clang_reach_px = 24;
const soak_sparks = 10;
const stagger_sparks = 6;
const snap_dust = 8;

pub fn after_update(scene: Scene) void {
    const worn = scene.worn;
    const player = scene.player;
    // FIXME perf: built every tick but read only through `worn.stood orelse first`; `moment` below
    //   is also built every tick and read only on a roll
    //   fix: `worn.stood orelse player_look.drawn(...)`, and build moment only when
    //   player.events.rolled
    //   gain: tens of ns release, ~1 us debug
    const first = player_look.drawn(player, player_look.sprite_at(player, 0));
    // the image takes the step before the roll, not its first frame (the user's pick, 2026-12-07)
    const pose = worn.stood orelse first;
    const moment = CardWorn.context(scene.player, scene.inventory, scene.hour);
    const out = worn.tick(scene.cards, moment, .{
        .rolled = if (player.events.rolled) pose else null,
        .roll_ticks = player.rolling.ticks,
        .at = player.pos,
        .lost_health = scene.vitals.health < worn.health_was,
    });
    if (out.home != null) {
        const left_from = player.feet_middle();
        fx_particle.burst_off(scene.parts, .dust, left_from, left_from[1], snap_dust, 0.6);
        player.place(player.pos);
        const feet = player.feet_middle();
        worn.rewind.begin(&worn.home, feet - player.pos);
        scene.juice.shake = 0;
        scene.sounds.insert(.home_freeze);
    }
    worn.health_was = scene.vitals.health;
    // FIXME perf: built every tick (3 strip(), frame() with 2 divisions, drawn()) but read only on
    //   the tick a roll starts; the FIXME above covers `first` and `moment`
    //   fix: take it in roll_out when press or buffered is .roll, or from the per tick Shown
    //   (player/look.zig sprite_at FIXME); systems between after_update and the next update may
    //   move the body: check the Slow Soul and Homesick goldens
    //   gain: 50-100 ns a tick release, 1-2 us debug
    worn.stood = player_look.drawn(player, player_look.sprite(player));
}

// before the world steps: true while Homesick's rewind holds it still (every actor,
// particle and clock, the ambience hushed), the player riding the line home
pub fn rewinding(
    scene: Scene,
    calls: *WorldAmbienceHeard.Calls,
    beds: *world_ambience_bed.Levels,
) bool {
    const rewind = &scene.worn.rewind;
    if (rewind.beat() == .none) return false;
    rewind.step();
    if (!rewind.holding()) return false;
    scene.sounds.* = .empty;
    calls.* = .{};
    scene.juice.shake = 0;
    for (&beds.values) |*bed| bed.gain = 0;
    const player = scene.player;
    if (rewind.beat() == .trace) {
        if (rewind.traced() == 1) scene.sounds.insert(.home_rewind);
        player.prev_pos = player.pos;
        player.pos = rewind.head(rewind.traced());
    }
    if (rewind.landed()) {
        player.set_mode(.idle);
        const full = scene.skilltree.max_health;
        const back = CardHomesick.returns_hp;
        scene.vitals.health = player_health.heal(scene.vitals.health, back, full);
        scene.vitals.stamina = 0;
        const feet = player.feet_middle();
        fx_particle.burst_off(scene.parts, .dust, feet, feet[1], snap_dust, 0.6);
        scene.sounds.insert(.home_snap);
    }
    return true;
}

comptime {
    const per_tick = 1.0 / @as(f32, engine_shader_layout.ticks_per_second);
    const freeze: f32 = CardHomesickRewind.freeze_ticks * per_tick;
    const trace: f32 = CardHomesickRewind.trace_ticks * per_tick;
    const off = @abs(seconds(.home_freeze) - freeze) + @abs(seconds(.home_rewind) - trace);
    if (off > 1e-4) @compileError("Homesick's freeze and rewind sounds no longer last their beats");
}

fn seconds(sound: recipe.Id) f32 {
    var sum: f32 = 0;
    for (recipe.segments.get(sound)) |seg| sum += seg.dur;
    return sum;
}

// after a landed parry opened mob `opened`: Ring True staggers the mobs near
pub fn parried(scene: Scene, opened: usize) void {
    const moment = CardWorn.context(scene.player, scene.inventory, scene.hour);
    if (!scene.worn.clang(scene.cards, moment)) return;
    const player_at = scene.player.feet_middle();
    const mobs = scene.mobs;
    for (0..mobs.n) |i| {
        if (i == opened) continue;
        const middle = mobs.middle(i);
        const offset = middle - player_at;
        if (@reduce(.Add, offset * offset) > clang_reach_px * clang_reach_px) continue;
        if (!mobs.stagger(i, player_at)) continue;
        fx_particle.spark_off(scene.parts, middle, mobs.foot_y(i), player_at, stagger_sparks);
    }
}

pub const feather_knock = 2;

// the player was just knocked back by a hit: Featherweight doubles it
pub fn knocked(scene: Scene) void {
    const moment = CardWorn.context(scene.player, scene.inventory, scene.hour);
    if (!CardWorn.armed(scene.cards, .featherweight, moment)) return;
    const knock = &scene.player.knock;
    knock.* = .{ knock[0] * feather_knock, knock[1] * feather_knock };
}

// before the player's update: Featherweight ends the flight so a roll starts at once
pub fn roll_out(scene: Scene, press: fight_combat.Press) void {
    if (press != .roll or !scene.player.flinching()) return;
    const moment = CardWorn.context(scene.player, scene.inventory, scene.hour);
    if (CardWorn.armed(scene.cards, .featherweight, moment)) scene.player.knock = .{ 0, 0 };
}

// a hit aimed at the player: true when a perk takes it instead
pub fn soaks(scene: Scene, from: @Vector(2, f32)) bool {
    const at = scene.worn.soul.middle();
    switch (scene.worn.take_hit(scene.cards)) {
        .none => return false,
        .spared => return true,
        .took => {
            const soul_at = at.?;
            fx_particle.spark_off(scene.parts, soul_at, soul_at[1] + 8, from, soak_sparks);
            scene.play_at(.soul_break, soul_at[0]);
            return true;
        },
    }
}

test {
    _ = @import("test_card.zig");
}
