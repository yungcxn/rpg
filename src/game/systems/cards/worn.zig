//! what the worn cards do to the run: Homesick's snap and rewind, Ring True's stagger,
// Featherweight's knock, Slow Soul's soak (their state: cards/Worn.zig)

const Scene = @import("../Scene.zig");
const CardsWorn = @import("../../cards/Worn.zig");
const CardsHomesick = @import("../../cards/Homesick.zig");
const CardsHomesickRewind = @import("../../cards/Homesick/Rewind.zig");
const player_health = @import("../../player/health.zig");
const fight_combat = @import("../../fight/combat.zig");
const fx_particles = @import("../fx/particles.zig");
const recipes = @import("recipes");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const player_look = @import("../../player/look.zig");
const WorldAmbienceHeard = @import("../../world/ambience/Heard.zig");
const world_ambience_beds = @import("../../world/ambience/beds.zig");

const clang_reach_px = 24;
const soak_sparks = 10;
const stagger_sparks = 6;
const snap_dust = 8;

// after the player's update
pub fn moved(scene: Scene) void {
    const worn = scene.worn;
    const player = scene.player;
    const first = player_look.drawn(player, player_look.sprite_at(player, 0));
    // the image takes the step before the roll, not its first frame (the user's pick, 2026-12-07)
    const pose = worn.stood orelse first;
    const moment = CardsWorn.context(scene.player, scene.inventory, scene.hour);
    const out = worn.tick(scene.cards, moment, .{
        .rolled = if (player.events.rolled) pose else null,
        .roll_ticks = player.rolling.ticks,
        .at = player.pos,
        .hit = scene.vitals.health < worn.health_was,
    });
    if (out.home != null) {
        const left_from = player.feet_middle();
        fx_particles.burst_off(scene.parts, .dust, left_from, left_from[1], snap_dust, 0.6);
        player.place(player.pos);
        const feet = player.feet_middle();
        worn.rewind.begin(&worn.home, feet - player.pos);
        scene.juice.shake = 0;
        scene.sounds.insert(.home_freeze);
    }
    worn.health_was = scene.vitals.health;
    worn.stood = player_look.drawn(player, player_look.sprite(player));
}

// before the world steps: true while Homesick's rewind holds it still (every actor,
// particle and clock, the ambience hushed), the player riding the line home
pub fn rewinding(
    scene: Scene,
    calls: *WorldAmbienceHeard.Calls,
    beds: *world_ambience_beds.Levels,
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
        const back = CardsHomesick.returns_hp;
        scene.vitals.health = player_health.heal(scene.vitals.health, back, full);
        scene.vitals.stamina = 0;
        const feet = player.feet_middle();
        fx_particles.burst_off(scene.parts, .dust, feet, feet[1], snap_dust, 0.6);
        scene.sounds.insert(.home_snap);
    }
    return true;
}

comptime {
    const per_tick = 1.0 / @as(f32, engine_shaders_layout.ticks_per_second);
    const freeze: f32 = CardsHomesickRewind.freeze_ticks * per_tick;
    const trace: f32 = CardsHomesickRewind.trace_ticks * per_tick;
    const off = @abs(seconds(.home_freeze) - freeze) + @abs(seconds(.home_rewind) - trace);
    if (off > 1e-4) @compileError("Homesick's freeze and rewind sounds no longer last their beats");
}

fn seconds(sound: recipes.Id) f32 {
    var sum: f32 = 0;
    for (recipes.segments.get(sound)) |seg| sum += seg.dur;
    return sum;
}

// after a landed parry opened mob `opened`: Ring True staggers the mobs near
pub fn parried(scene: Scene, opened: usize) void {
    const moment = CardsWorn.context(scene.player, scene.inventory, scene.hour);
    if (!scene.worn.clang(scene.cards, moment)) return;
    const player_at = scene.player.feet_middle();
    const mobs = scene.mobs;
    for (0..mobs.n) |i| {
        if (i == opened) continue;
        const middle = mobs.middle(i);
        const offset = middle - player_at;
        if (@reduce(.Add, offset * offset) > clang_reach_px * clang_reach_px) continue;
        if (!mobs.stagger(i, player_at)) continue;
        fx_particles.spark_off(scene.parts, middle, mobs.foot_y(i), player_at, stagger_sparks);
    }
}

pub const feather_knock = 2;

// the player was just knocked back by a hit: Featherweight doubles it
pub fn knocked(scene: Scene) void {
    const moment = CardsWorn.context(scene.player, scene.inventory, scene.hour);
    if (!CardsWorn.armed(scene.cards, .featherweight, moment)) return;
    const knock = &scene.player.knock;
    knock.* = .{ knock[0] * feather_knock, knock[1] * feather_knock };
}

// before the player's update: Featherweight ends the flight so a roll starts at once
pub fn roll_out(scene: Scene, press: fight_combat.Press) void {
    if (press != .roll or !scene.player.flinching()) return;
    const moment = CardsWorn.context(scene.player, scene.inventory, scene.hour);
    if (CardsWorn.armed(scene.cards, .featherweight, moment)) scene.player.knock = .{ 0, 0 };
}

// a hit aimed at the player: true when a perk takes it instead
pub fn soaks(scene: Scene, from: @Vector(2, f32)) bool {
    const at = scene.worn.soul.middle();
    switch (scene.worn.take_hit(scene.cards)) {
        .none => return false,
        .spared => return true,
        .took => {
            const soul_at = at.?;
            fx_particles.spark_off(scene.parts, soul_at, soul_at[1] + 8, from, soak_sparks);
            scene.play_at(.soul_break, soul_at[0]);
            return true;
        },
    }
}

test {
    _ = @import("test_cards.zig");
}
