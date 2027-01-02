//! the mobs' turn: their sounds, steam, bangs and tripod beams over the game state

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const audio_sfx = @import("../../audio/sfx.zig");
const Mobs = @import("../../entity/Mobs.zig");
const cue = @import("../../entity/mob/cue.zig");
const entity_mob_tripod = @import("../../entity/mob/tripod.zig");
const game_overworld = @import("../../overworld.zig");
const Scene = @import("../Scene.zig");
const hurt = @import("hurt.zig");
const system_fx_particle = @import("../fx/particle.zig");
const grip = @import("grip.zig");
const card_worn = @import("../card/worn.zig");
const entity_mob_special = @import("../../entity/mob/special.zig");
const fight_hit = @import("hit.zig");
const Annoy = @import("Annoy.zig");
const afloat = @import("afloat.zig");
const Crewman = @import("../../entity/Crewman.zig");
const Hood = @import("../../entity/Hood.zig");
const Blinds = @import("../../entity/Blinds.zig");
const Uses = @import("../../item/Uses.zig");
const use = @import("../world/use.zig");
const tide = @import("../world/tide.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const Rng = @import("engine:Rng.zig");
const fight_mob_loose = @import("mob/loose.zig");
const fight_mob_ogre = @import("mob/ogre.zig");
const fight_mob_cobra = @import("mob/cobra.zig");
const fight_mob_suit = @import("mob/suit.zig");
const fight_mob_demon = @import("mob/demon.zig");
const fight_mob_berserker = @import("mob/berserker.zig");
const fight_mob_butcher = @import("mob/butcher.zig");
const fight_mob_sackman = @import("mob/sackman.zig");
const fight_mob_lumberjack = @import("mob/lumberjack.zig");
const fight_mob_headless = @import("mob/headless.zig");
const fight_mob_imp = @import("mob/imp.zig");
const fight_mob_hellhound = @import("mob/hellhound.zig");
const fight_mob_gunslinger = @import("mob/gunslinger.zig");
const fight_mob_wolves = @import("mob/wolves.zig");
const fight_mob_vultures = @import("mob/vultures.zig");
const fight_mob_beekeeper = @import("mob/beekeeper.zig");
const fight_mob_skeleton = @import("mob/skeleton.zig");
const fight_mob_hag = @import("mob/hag.zig");
const fight_mob_cursed = @import("mob/cursed.zig");
const fight_mob_mecha = @import("mob/mecha.zig");
const fight_mob_cowboy = @import("mob/cowboy.zig");
const fight_mob_gargoyle = @import("mob/gargoyle.zig");
const statue = @import("statue.zig");
const Bresenham = @import("engine:Bresenham.zig");
const layout = @import("engine:shader/layout.zig");
const vecmath = @import("engine:vecmath.zig");
const world_grid = @import("../../world/grid.zig");
const Mound = @import("../../entity/Mound.zig");
const mob_kind = @import("../../entity/mob/kind.zig");
const Status = @import("../../entity/Status.zig");
const entity_mob = @import("../../entity/mob.zig");
const Reel = @import("../../entity/mob/Reel.zig");
const system_world_cloud = @import("../world/cloud.zig");
const recipe = @import("recipe");

// the tick rolls' salts, a mob or a step apart below the next
const crackle_salt = 0x100;
const parry_salt = 0x180;
const banger_from = 6;
const banger_until = 20;
const banger_mouth_px: f32 = 10;
const banger_mouth_z: f32 = 20;
const banger_dust_speed: f32 = 4.5;
const banger_front_rings = 3;
const banger_front_rays = 5;
const tripod_dust_px = 16;
const tripod_chest = 12;
const roll_dust_ticks = 3;
const roll_glint_ticks = 6;
const blind_spark_ticks = 12;
const lamp_z: f32 = 10;
const stray_dots = 12;
const crab_roll = mob_kind.table.get(.crab).freewheel.?;

/// each awake mob acts, then its blows land; `closed` free tiles no mob may enter
/// (weapon/Hedgecutter.zig brambles), `men` and `hoods` of the pirate's flag, `blinds` of the night
/// and `bitten` of the werewolf's pack
pub fn step(
    scene: Scene,
    closed: []const u32,
    men: []Crewman,
    hoods: []const Hood,
    blinds: *const Blinds,
    bitten: *const Blinds,
) void {
    const player_at = scene.player.feet_middle();
    const hour = scene.hour;
    scene.mobs.quiet = hour < banger_from or hour >= banger_until;
    scene.mobs.track(player_at);
    const view = [2]i32{ layout.max_view[0], layout.max_view[1] };
    scene.mobs.awake_band = .of_view(
        game_overworld.camera(fixed.px(player_at), view),
        view,
        entity_mob.band_padding_px,
    );
    // who hauls the player takes hold again on each of his turns
    const kept = if (scene.player.grip) |held| held.kept else false;
    if (scene.grip.* == null and !kept) scene.player.grip = null;
    var annoy: Annoy = .{ .men = men, .hoods = hoods, .blinds = blinds, .bitten = bitten };
    annoy.gather(scene);
    fight_mob_headless.listen(scene);
    fight_mob_imp.lead(scene);
    fight_mob_wolves.lead(scene);
    fight_mob_vultures.lead(scene);
    for (0..scene.mobs.n) |i| {
        if (scene.mobs.asleep(i)) {
            scene.mobs.rest(i);
            scene.statuses.clear(Status.Carrier.mob(i));
            continue;
        }
        if (tide.drown_mob(scene, i)) continue;
        const stood_at = scene.mobs.pos[i];
        afloat.holds(scene, i);
        for (0..scene.statuses.turns(.mob(i), scene.mobs.flung(i))) |_| {
            turn(scene, i, &annoy, men, player_at, closed);
        }
        afloat.slides(scene, i, stood_at);
    }
    step_loose(scene);
    fight_mob_lumberjack.trees(scene);
    statue.step(scene);
    poison(scene);
    burn(scene);
    blows_answered(scene);
    fight_hit.shields(scene);
}

// what they threw flies against the hill of the zombie's shovel as against a wall; closed for that
// alone, so nobody is ever stuck in it
fn step_loose(scene: Scene) void {
    var held: [Mound.most_tiles]u32 = undefined;
    const closed = if (scene.shots.mound) |*mound| mound.tiles(scene.solid, &held) else &.{};
    for (closed) |tile| scene.solid.set(tile);
    fight_mob_loose.step(scene);
    for (closed) |tile| scene.solid.unset(tile);
}

// one turn of mob i: an agile one takes two on some ticks
fn turn(
    scene: Scene,
    i: usize,
    annoy: *const Annoy,
    men: []Crewman,
    player_at: @Vector(2, i32),
    closed: []const u32,
) void {
    if (limps(scene, i)) return;
    const winding = scene.mobs.state[i] == .windup;
    const aim = annoy.aim(scene, i, player_at);
    const point = annoy.point(scene, aim, player_at);
    const target = switch (scene.mobs.kind[i]) {
        .headless => fight_mob_headless.after(scene, i, aim, point),
        .wolves => fight_mob_wolves.after(scene, i, aim, point),
        .hag => fight_mob_hag.after(scene, i, point),
        .grazer, .crab, .collie, .banger, .tripod, .kite, .pigeonhole => point,
        .ogre, .cobra, .suit, .demon, .berserker, .butcher, .sackman => point,
        .lumberjack, .imp, .hellhound, .gunslinger, .vultures, .beekeeper => point,
        .skeleton => point,
        .cursed => point,
        .mecha, .gargoyle => point,
        .cowboy => fight_mob_cowboy.after(scene, i, point),
    };
    // set in place and taken back: a copy of the walls would grow with the map
    for (closed) |tile| scene.solid.set(tile);
    const event = scene.mobs.update(
        i,
        target,
        scene.tick,
        scene.solid,
        &game_overworld.grids.cover,
    );
    for (closed) |tile| scene.solid.unset(tile);
    if (winding and scene.mobs.state[i] != .windup)
        _ = scene.statuses.spend(Status.Carrier.mob(i), .hamstrung);
    const breathless = scene.statuses.breath.gone(.mob(i));
    if (breathless and scene.mobs.state[i] == .windup) {
        scene.mobs.stall(i);
        return;
    }
    const attacks = if (event) |fired| attack_events.contains(fired) else false;
    if (attacks and misfire(scene, i, event.?)) return;
    if (attacks and breathless) {
        scene.mobs.stall(i);
        return;
    }
    if (attacks) afloat.recoils(scene, i);
    voice(scene, i, event, player_at);
    steam(scene, i);
    huff(scene, i);
    special_effects(scene, i, event);
    of_kind(scene, i, event, ground_under(annoy, scene, aim, player_at));
    if (scene.mobs.row(i).beam != null) tripod_tick(scene, i, event);
    if (body_blows(scene, i, player_at)) return;
    if (scene.mobs.lunging(i) and !scene.mobs.strike(i).thrown) lunge(scene, i, aim, men);
}

// the ground what it throws comes down on
fn ground_under(
    annoy: *const Annoy,
    scene: Scene,
    aim: Annoy.Aim,
    player_at: @Vector(2, i32),
) @Vector(2, i32) {
    return switch (aim) {
        .mob => |j| scene.mobs.feet(j),
        .player, .away, .bait, .man => annoy.point(scene, aim, player_at),
    };
}

// what only its kind does after its turn, `at` the ground whoever it is after stands on
fn of_kind(scene: Scene, i: usize, event: ?entity_mob.Event, at: @Vector(2, i32)) void {
    switch (scene.mobs.kind[i]) {
        .ogre => fight_mob_ogre.turned(scene, i, event, at),
        .cobra => fight_mob_cobra.turned(scene, i, event, at),
        .suit => fight_mob_suit.turned(scene, i, event),
        .demon => fight_mob_demon.turned(scene, i, event, at),
        .berserker => fight_mob_berserker.turned(scene, i, event, at),
        .butcher => fight_mob_butcher.turned(scene, i, event),
        .sackman => fight_mob_sackman.turned(scene, i, event, at),
        .lumberjack => fight_mob_lumberjack.turned(scene, i, event),
        .headless => fight_mob_headless.turned(scene, i, event),
        .imp => fight_mob_imp.turned(scene, i, event, at),
        .hellhound => fight_mob_hellhound.turned(scene, i, event, at),
        .gunslinger => fight_mob_gunslinger.turned(scene, i, event, at),
        .wolves => fight_mob_wolves.turned(scene, i, event),
        .vultures => fight_mob_vultures.turned(scene, i, event),
        .beekeeper => fight_mob_beekeeper.turned(scene, i, event, at),
        .skeleton => fight_mob_skeleton.turned(scene, i, event),
        .hag => fight_mob_hag.turned(scene, i, event),
        .cursed => fight_mob_cursed.turned(scene, i, event),
        .mecha => fight_mob_mecha.turned(scene, i, event),
        .cowboy => fight_mob_cowboy.turned(scene, i, event),
        .gargoyle => fight_mob_gargoyle.turned(scene, i, event),
        .grazer, .crab, .collie, .banger, .tripod, .kite, .pigeonhole => {},
    }
}

// a flesh mob's voice to a blow that neither cracked its shield nor ended it
fn blows_answered(scene: Scene) void {
    const mobs = scene.mobs;
    for (mobs.shield[0..mobs.n], mobs.kind[0..mobs.n], 0..) |shield, kind, i| {
        if (shield.fresh(.cracked) or shield.fresh(.split)) cracked(scene, i);
        if (!shield.fresh(.struck) and !shield.fresh(.glint)) continue;
        switch (kind) {
            .ogre => fight_mob_ogre.struck(scene, i),
            .cobra => fight_mob_cobra.struck(scene, i),
            .suit => fight_mob_suit.struck(scene, i),
            // each blow lights a flame on him, heard as it catches
            .demon => {},
            .berserker => fight_mob_berserker.struck(scene, i),
            // skull and steel ring by the blow's own clink; straw has no voice yet
            .butcher, .sackman, .lumberjack, .hellhound, .gunslinger => {},
            .headless => fight_mob_headless.struck(scene, i),
            .imp => fight_mob_imp.struck(scene, i),
            .wolves => fight_mob_wolves.struck(scene, i),
            .vultures => fight_mob_vultures.struck(scene, i),
            .beekeeper => fight_mob_beekeeper.struck(scene, i),
            .skeleton => fight_mob_skeleton.struck(scene, i),
            // stone rings by its own clink
            .hag => {},
            .cursed => fight_mob_cursed.struck(scene, i),
            // boards and steel ring by their own clink
            .mecha, .cowboy => {},
            .gargoyle => statue.rings(scene, i),
            .grazer, .crab, .collie, .banger, .tripod, .kite, .pigeonhole => {},
        }
    }
}

// the voice of whom the player's own blow cracks: the others' cracks are heard where they happen
fn cracked(scene: Scene, i: usize) void {
    switch (scene.mobs.kind[i]) {
        .butcher => fight_mob_butcher.cut_open(scene, i),
        .lumberjack => fight_mob_lumberjack.teeth_out(scene, i),
        .ogre, .cobra, .suit, .demon, .berserker, .sackman => {},
        .headless, .imp, .hellhound, .gunslinger, .wolves, .vultures, .beekeeper => {},
        .skeleton, .hag, .cursed, .mecha, .cowboy, .gargoyle => {},
        .grazer, .crab, .collie, .banger, .tripod, .kite, .pigeonhole => {},
    }
}

// fading with distance unless its kind rings at full; a bang's blast
fn voice(
    scene: Scene,
    i: usize,
    event: ?entity_mob.Event,
    player_at: @Vector(2, i32),
) void {
    if (cue.mob_sound(scene.mobs, i, event, scene.tick + 1)) |heard| {
        const offset = fixed.to_float(scene.mobs.middle(i) - player_at);
        const falls = scene.mobs.row(i).sound_falls_off;
        const gain =
            if (falls) audio_sfx.gain_of(vecmath.len(offset)) else Mixer.full;
        if (gain > 0) {
            scene.sounds.put(heard.sound, gain, audio_sfx.pan_of(offset[0]), heard.pitch);
        }
        if (event) |fired| if (fired == .bang or fired == .ring) blast(scene, i, fired == .ring);
    }
}

// a crab rolling into the player or a banger's bang over it: true when its turn ends here
fn body_blows(scene: Scene, i: usize, player_at: @Vector(2, i32)) bool {
    if (scene.mobs.state[i] == .roll) {
        if (!fixed.overlaps(scene.mobs.body_of(i), scene.player.feet())) return true;
        if (!hurt.allowed(scene)) return true;
        _ = hurt.by_mob(scene, crab_roll.hit_harm, scene.mobs.middle(i), .claw);
        const recover = scene.mobs.row(i).guard.?.then.recover;
        entity_mob_special.rolled_into(scene.mobs, i, recover);
        return true;
    }
    if (scene.mobs.state[i] == .bang and scene.mobs.in_blast(i, player_at)) {
        if (scene.mobs.blasters.is_spent(i) or !hurt.allowed(scene)) return true;
        const harm = scene.mobs.row(i).blast.?.harm;
        const middle = scene.mobs.middle(i);
        // the bang stands for ticks: met once by a guard it is one blow
        if (hurt.stopped(scene, harm, middle, .blast)) {
            scene.mobs.blasters.spend(i);
            return true;
        }
        _ = hurt.by_mob(scene, harm, middle, .blast);
        return true;
    }
    return false;
}

// mob i's lunge lands on what it aims at: another mob, the bait, a man of the crew, or the
// player (parried, gripped by a decoy's post, or hit)
fn lunge(scene: Scene, i: usize, aim: Annoy.Aim, men: []Crewman) void {
    switch (aim) {
        .mob => |j| {
            if (!meets(scene, i, scene.mobs.middle(j), scene.mobs.body_of(j))) return;
            const harm = scene.mobs.strike(i).harm;
            fight_hit.mob_blow(scene, j, harm, scene.mobs.middle(i), mob_blow_sparks);
            scene.play_at(.mob_clash, scene.mobs.middle(j)[0]);
            scene.mobs.landed(i);
            return;
        },
        .bait => {
            const uses = scene.uses;
            if (!meets(scene, i, uses.bait.at, Uses.bait_box(uses))) return;
            use.swatted(scene);
            scene.mobs.landed(i);
            return;
        },
        .man => |k| {
            const man = &men[k];
            if (!meets(scene, i, man.at, man.body()) or !man.struck()) return;
            scene.play_from(.flag_crew_broken, man.at, 0);
            scene.mobs.landed(i);
            return;
        },
        .player, .away => {},
    }
    if (!meets(scene, i, scene.player.feet_middle(), scene.player.feet())) return;
    if (scene.player.parrying() and scene.mobs.strike(i).parry) {
        const middle = scene.mobs.middle(i);
        scene.mobs.parried(i, scene.player.feet_middle());
        card_worn.parried(scene, i);
        scene.player.set_mode(.idle);
        const dy = scene.mobs.row(i).feet_dy;
        const ground = @Vector(2, i32){ middle[0], middle[1] + (dy + 1) * fixed.one };
        scene.parts.burst(.spark, ground, @floatFromInt(dy), 12, 1.8, 1.4);
        parry_sound(scene, middle[0]);
        scene.juice.hit_stop = parry_stop_ticks;
        scene.juice.shake = fight_hit.shake_ticks;
        scene.juice.impact = fight_hit.impact_ticks;
        return;
    }
    if (scene.mobs.kind[i] == .mecha and fight_mob_mecha.slipped(scene, i)) return;
    if (!hurt.allowed(scene)) return;
    const harm = scene.mobs.strike(i).harm;
    const middle = scene.mobs.middle(i);
    if (scene.mobs.row(i).decoy != null and !hurt.stopped(scene, harm, middle, .claw)) {
        grip.grab(scene, i);
        return;
    }
    const hurts = scene.mobs.row(i).decoy == null and hurt.by_mob(scene, harm, middle, .claw);
    if (hurts) if (scene.mobs.strike(i).leaves) |kind| {
        const rule = Status.rules.get(kind);
        hurt.afflict(scene, kind, rule.ticks, rule.max);
    };
    if (hurts and scene.mobs.kind[i] == .suit) fight_mob_suit.bitten(scene, i);
    if (hurts and scene.mobs.kind[i] == .wolves) fight_mob_wolves.bitten(scene, i);
    if (hurts and scene.mobs.kind[i] == .mecha) fight_mob_mecha.hits(scene, i);
    if (hurts and scene.mobs.kind[i] == .gargoyle) fight_mob_gargoyle.hits(scene, i);
    if (hurts and scene.mobs.kind[i] == .butcher) fight_mob_butcher.tossed(scene, i);
    if (hurts and scene.mobs.kind[i] == .hag) fight_mob_hag.clawed(scene, i);
    if (hurts and scene.mobs.kind[i] == .cursed) fight_mob_cursed.feeds(scene, i);
    scene.mobs.landed(i);
}

const mob_blow_sparks = 6;

// an annoying mob fumes
fn huff(scene: Scene, i: usize) void {
    const stacks = scene.statuses.stacks(Status.Carrier.mob(i), .annoying);
    if (stacks == 0 or scene.tick % huff_every[stacks] != 0) return;
    const mobs = scene.mobs;
    const feet = @Vector(2, i32){ mobs.middle(i)[0], mobs.foot_y(i) };
    const top = @as(f32, @floatFromInt(mobs.row(i).body[3])) + huff_over;
    const parts = scene.parts;
    for ([_]f32{ -1, 1 }) |side| for (0..huff_puffs) |_| {
        const at = feet + fixed.from_floats(.{ side * huff_apart + parts.range(-1, 1), 0 });
        const velocity = [3]f32{
            side * parts.range(0.25, 0.5),
            parts.range(-0.05, 0.05),
            parts.range(0.4, 0.65),
        };
        parts.emit(.huff, at, top + parts.range(-1, 1), velocity);
    };
}

const huff_every = [_]u32{ 0, 48, 32, 20 };
const huff_apart = 3;
const huff_puffs = 3;
const huff_over = 2;

// mob i's blow under way meets a thing at `at`, `box` its body: a kite's wire sweeping
// through the point, any other's strike box on the body
fn meets(scene: Scene, i: usize, at: @Vector(2, i32), box: [4]i32) bool {
    if (scene.mobs.row(i).winding) return Reel.sweeps(scene.mobs, i, at);
    return fixed.overlaps(scene.mobs.strike_box(i), box);
}

// a hamstrung mob winds up at a share of its pace (entity/Status.zig limp_stretch): it skips
// the other ticks; the stack is spent as the wind up ends
fn limps(scene: Scene, i: usize) bool {
    if (scene.mobs.state[i] != .windup) return false;
    if (scene.statuses.stacks(Status.Carrier.mob(i), .hamstrung) == 0) return false;
    return scene.tick % Status.limp_stretch != 0;
}

// the events that start an attack a gunked mob misfires
const attack_events: std.EnumSet(entity_mob.Event) = .initMany(&.{ .lunge, .bang, .burst });

// a gunked mob's attack misfires as it starts (a lunge, a bang, a tripod's beam): it stalls in
// sparks and its own blow lands on itself, a share by the stacks it held (entity/Status.zig
// misfire_percent); one stack spent
fn misfire(scene: Scene, i: usize, fired: entity_mob.Event) bool {
    const held = scene.statuses.spend(Status.Carrier.mob(i), .gunk);
    if (held == 0) return false;
    const shares = Status.misfire_percent;
    const share: u32 = shares[@min(held, shares.len - 1)];
    const blow = if (fired == .burst) scene.mobs.row(i).beam.?.harm else scene.mobs.strike(i).harm;
    scene.mobs.stall(i);
    const middle = scene.mobs.middle(i);
    const dy = scene.mobs.row(i).feet_dy;
    const ground = @Vector(2, i32){ middle[0], middle[1] + dy * fixed.one };
    scene.parts.burst(.spark, ground, @floatFromInt(dy), 8, 1.4, 1.2);
    scene.play_at(scene.mobs.row(i).misfire_sound, middle[0]);
    _ = fight_hit.drain(scene, i, @intCast((blow * share + 50) / 100), .gunk);
    return true;
}

// the poison drains each mob by how far it moved this tick, steps and knocks alike; one
// drained to nothing falls as a blow would fell it
fn poison(scene: Scene) void {
    for (0..scene.mobs.n) |i| {
        const hp = scene.statuses.drain(Status.Carrier.mob(i), scene.mobs.middle(i));
        if (hp == 0) continue;
        scene.play_at(.sap_drip, scene.mobs.middle(i)[0]);
        _ = fight_hit.drain(scene, i, hp, .poison);
    }
}

// a crackle at no fixed beat; one burnt to nothing falls as a blow would fell it
fn burn(scene: Scene) void {
    for (0..scene.mobs.n) |i| {
        const carrier = Status.Carrier.mob(i);
        const hp = scene.statuses.burn(carrier);
        if (scene.statuses.stacks(carrier, .burn) == 0 or !scene.mobs.alive(i)) continue;
        const roll = Rng.hash(scene.tick, crackle_salt +% @as(u32, @intCast(i)));
        if (roll % crackle_every == 0) {
            scene.play_at(.burn_crackle, scene.mobs.middle(i)[0]);
        }
        _ = fight_hit.drain(scene, i, hp, .burn);
    }
}

const crackle_every = 12;

fn special_effects(scene: Scene, i: usize, event: ?entity_mob.Event) void {
    const mobs = scene.mobs;
    const ground = @Vector(2, i32){ mobs.middle(i)[0], mobs.foot_y(i) };
    const parts = scene.parts;
    if (event) |fired| switch (fired) {
        .brake => parts.burst(.dust, ground + @Vector(2, i32){ 0, fixed.one }, 1, 8, 1.2, 0.2),
        .blind => parts.burst(.zap, ground, lamp_z, 5, 1.2, 1.4),
        .slam, .bump => bumped(scene, i, fired == .bump),
        else => {},
    };
    if (mobs.state[i] == .blind and mobs.timer[i] % blind_spark_ticks == 0) {
        parts.burst(.spark, ground, lamp_z, 2, 0.8, 0.6);
    }
    if (mobs.state[i] == .roll) {
        const aim = fixed.to_float(mobs.aim[i]);
        const back = @Vector(2, f32){ -aim[0] * 0.2, -aim[1] * 0.15 };
        const trail = [3]f32{ back[0], back[1], 0.1 };
        if (scene.tick % roll_dust_ticks == 0) parts.emit(.dust, ground, 1, trail);
        if (scene.tick % roll_glint_ticks == 0) {
            parts.emit(.glint, ground, 8, .{ 0, 0, 0 });
        }
    }
    if (mobs.row(i).shed != null and scene.tick % entity_mob_special.stray_dot_ticks == 0) {
        if (mobs.herd.nearest_stray(mobs, i) == null) return;
        const ring = fixed.float_of(mob_kind.table.getPtrConst(.grazer).lawn.?.herd);
        const dot: f32 =
            @floatFromInt(scene.tick / entity_mob_special.stray_dot_ticks % stray_dots);
        const angle = dot * std.math.tau / stray_dots;
        const round = @Vector(2, f32){ @cos(angle) * ring, @sin(angle) * ring };
        const at = mobs.home_middle(i) + fixed.from_floats(round);
        parts.emit(.speck, at, 1, .{ 0, 0, 0 });
    }
}

pub fn bumped(scene: Scene, i: usize, partner: bool) void {
    const mobs = scene.mobs;
    const middle = mobs.middle(i);
    const foot = mobs.foot_y(i);
    system_fx_particle.spark_off(scene.parts, middle, foot, middle, 6);
    scene.parts.burst(.dust, .{ middle[0], foot + fixed.one }, 1, 6, 1.0, 0.3);
    scene.juice.shake = fight_hit.shake_ticks;
    if (mobs.state[i] == .down) system_fx_particle.burst_off(
        scene.parts,
        .scrap,
        middle,
        foot,
        8,
        1.4,
    );
    if (!partner or mobs.bump[i] == Mobs.no_bump) return;
    const j = mobs.bump[i];
    const at = mobs.middle(j);
    const at_foot = mobs.foot_y(j);
    system_fx_particle.spark_off(scene.parts, at, at_foot, middle, 6);
    if (mobs.state[j] == .down) {
        system_fx_particle.burst_off(scene.parts, .scrap, at, at_foot, 8, 1.4);
        scene.play_at(.mob_down, at[0]);
    }
}

pub fn blast(scene: Scene, i: usize, ring: bool) void {
    const mobs = scene.mobs;
    const rule = mobs.row(i).blast.?;
    const middle_at = mobs.middle(i);
    const harm = if (ring) rule.ring_harm else rule.harm;
    var caught_any = false;
    for (0..mobs.n) |j| {
        if (j == i or !mobs.alive(j)) continue;
        const at = mobs.middle(j);
        const caught = if (ring) mobs.in_ring(i, at) else mobs.in_blast(i, at);
        if (!caught) continue;
        caught_any = true;
        fight_hit.mob_blow(scene, j, harm, middle_at, mob_blow_sparks);
    }
    // the banger's own way: its bang into a wall or a mob, never into him
    const wasted = !ring and !mobs.in_blast(i, scene.player.feet_middle());
    if (wasted and (caught_any or walled(scene, i, rule.depth))) mobs.shield[i].crack();
    const ground = @Vector(2, i32){ middle_at[0], mobs.foot_y(i) };
    scene.juice.shake = fight_hit.shake_ticks;
    if (ring) {
        scene.parts.burst(.dust, ground, 1, 18, banger_dust_speed / 2, 0.3);
        scene.parts.burst(.zap, ground, banger_mouth_z / 2, 10, 1.6, 1.4);
        const in_ring = mobs.in_ring(i, scene.player.feet_middle());
        if (in_ring and hurt.allowed(scene)) _ = hurt.by_mob(scene, harm, middle_at, .blast);
        return;
    }
    const cone = fixed.to_float(mobs.blasters.cone(i));
    const dir = fixed.angle_of(mobs.blasters.cone(i));
    const half_cone_angle: f32 = std.math.pi / 4.0;
    const reach: @Vector(2, f32) = @splat(banger_mouth_px);
    const mouth = ground + fixed.from_floats(cone * reach);
    scene.parts.spray(.dust, mouth, 1, 8, dir, half_cone_angle, banger_dust_speed, 0.2);
    for (1..banger_front_rings + 1) |k| for (0..banger_front_rays) |j| {
        const out = fixed.float_of(rule.depth) * @as(f32, @floatFromInt(k)) /
            banger_front_rings;
        const spread = @as(f32, @floatFromInt(j)) / (banger_front_rays - 1) * 2 - 1;
        const angle = dir + spread * half_cone_angle;
        const at = ground + fixed.from_floats(.{ @cos(angle) * out, @sin(angle) * out * 0.6 });
        scene.parts.emit(.dust, at, 1, .{ @cos(angle) * 0.8, @sin(angle) * 0.5, 0.15 });
    };
    scene.parts.spray(.zap, mouth, banger_mouth_z, 10, dir, half_cone_angle * 0.5, 2.4, 0.6);
    scene.parts.burst(.arc, mouth, banger_mouth_z, 2, 0.2, 0);
    scene.hush.start(middle_at);
    system_world_cloud.bang(scene, i);
}

// a wall stands before mob i's cone within its depth
fn walled(scene: Scene, i: usize, depth: i32) bool {
    const from = scene.mobs.feet(i);
    const to = from + fixed.scale(scene.mobs.blasters.cone(i), depth);
    return !world_grid.Sight.clear(scene.solid, fixed.px(from), fixed.px(to));
}

pub fn tripod_tick(scene: Scene, i: usize, event: ?entity_mob.Event) void {
    const mobs = scene.mobs;
    const feet_at = mobs.feet(i);
    const feet = fixed.to_float(feet_at);
    const parts = scene.parts;
    if (event == .plant) for (entity_mob_tripod.feet_px) |offset| {
        parts.burst(.dust, feet_at + fixed.from_floats(offset), 1, 2, 0.35, 0.15);
    };
    if (entity_mob_tripod.stepped(mobs, i, scene.tick + 1)) |leg| {
        const offset = entity_mob_tripod.feet_px[leg];
        parts.burst(.dust, feet_at + fixed.from_floats(offset), 1, 1, 0.3, 0.1);
    }
    const lens = entity_mob_tripod.lens_at(mobs, i);
    const height = fixed.px_float(feet_at)[1] - lens[1];
    const smoking =
        mobs.state[i] == .cool and mobs.timer[i] > entity_mob_tripod.beam.cool / 3 and
        scene.tick % 5 == 0;
    if (smoking) {
        const velocity = [3]f32{ parts.range(-0.1, 0.1), 0, parts.range(0.15, 0.3) };
        const at = fixed.from_floats(.{ lens[0] + parts.range(-3, 3), feet[1] });
        parts.emit(.dust, at, height + 4, velocity);
        system_world_cloud.puff(
            scene.clouds,
            .smoke,
            .{ lens[0], feet[1] },
            system_world_cloud.lens_smoke,
        );
    }
    if (mobs.state[i] != .burst) return;
    if (!mobs.tripods.of(i).spent) tripod_hit(scene, i);
    if (event != .burst) return;
    const line = mobs.beam_line(i, &game_overworld.grids.cover);
    const from = fixed.from_px(line[0]);
    const to = fixed.from_px(line[1]);
    const delta: @Vector(2, f32) = @floatFromInt(@as(@Vector(2, i32), line[1]) - line[0]);
    const len = vecmath.len(delta);
    var along: f32 = tripod_dust_px;
    while (along < len) : (along += tripod_dust_px) {
        const at = from + fixed.from_floats(delta * @as(@Vector(2, f32), @splat(along / len)));
        parts.emit(.dust, at, 1, .{ delta[0] / len * 0.3, delta[1] / len * 0.2, 0.12 });
    }
    parts.burst(.spark, to, 2, 10, 1.6, 1.2);
    parts.burst(.zap, feet_at, height, 6, 1.2, 0.4);
    scene.juice.shake = fight_hit.shake_ticks;
}

// the beam walks its line px by px: the first live mob body or the player (a little wider)
// it meets takes the blow, a mob before the player on the same px; the beam then ends there
fn tripod_hit(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const line = mobs.beam_line(i, &game_overworld.grids.cover);
    const ends = [2]@Vector(2, i32){ line[0], line[1] };
    const lo = @min(ends[0], ends[1]);
    const hi = @max(ends[0], ends[1]);
    const line_box = [4]i32{ lo[0], lo[1], hi[0] - lo[0] + 1, hi[1] - lo[1] + 1 };
    var near: [entity_mob.max]u8 = undefined;
    var near_n: usize = 0;
    for (0..mobs.n) |j| {
        if (j == i or !mobs.alive(j)) continue;
        if (!fixed.overlaps(mobs.body_of(j), line_box)) continue;
        near[near_n] = @intCast(j);
        near_n += 1;
    }
    const feet = scene.player.feet();
    const grown = [4]i32{ feet[0] - 2, feet[1] - 2, feet[2] + 4, feet[3] + 4 };
    const player_near = hurt.allowed(scene) and fixed.overlaps(grown, line_box);
    const mound = scene.shots.mound;
    if (near_n == 0 and !player_near and mound == null) return;

    var line_px: Bresenham = .init(line[0], line[1]);
    const Struck = struct { what: union(enum) { mob: usize, player, mound }, at: [2]i32 };
    const struck: Struck = walk: while (line_px.next()) |point| {
        const dot = [4]i32{ point[0], point[1], 1, 1 };
        for (near[0..near_n]) |j| {
            const on_mob = fixed.overlaps(mobs.body_of(j), dot);
            if (on_mob) break :walk .{ .what = .{ .mob = j }, .at = point };
        }
        const on_player = player_near and fixed.overlaps(grown, dot);
        if (on_player) break :walk .{ .what = .player, .at = point };
        const on_mound = if (mound) |*hill| hill.holds(fixed.from_px(point)) else false;
        if (on_mound) break :walk .{ .what = .mound, .at = point };
    } else return;
    mobs.tripods.at(i).beam = fixed.from_px(struck.at);
    mobs.tripods.at(i).spent = true;
    switch (struck.what) {
        .mob => |j| {
            const harm = entity_mob_tripod.beam.harm;
            return fight_hit.mob_blow(scene, j, harm, mobs.feet(i), beam_sparks);
        },
        .mound => return scene.parts.burst(
            .clod,
            fixed.from_px(struck.at),
            tripod_chest,
            8,
            1.4,
            1,
        ),
        .player => {},
    }
    const player_at = scene.player.feet_middle();
    scene.parts.burst(.spark, player_at, tripod_chest, 8, 1.4, 1);
    const way = fixed.unit_or(@as(@Vector(2, i32), line[1]) - line[0], .{ 0, 0 });
    _ = hurt.by_mob(scene, entity_mob_tripod.beam.harm, player_at - way, .shot);
}

const beam_sparks = 8;
const parry_stop_ticks = 5;

/// a landed parry's ring and its body, ting, blend or shwing by the tick, at a wandered pitch
pub const parry_rings = [_][2]recipe.Id{
    .{ .parry_ting, .parry_ting_body },
    .{ .parry_blend, .parry_blend_body },
    .{ .parry_shwing, .parry_shwing_body },
};

fn parry_ring(tick: u32) usize {
    return Rng.hash(tick, parry_salt) % parry_rings.len;
}

test "a landed parry rings each of its three sounds within a few parries" {
    var seen: [parry_rings.len]bool = @splat(false);
    for (0..16) |tick| seen[parry_ring(@intCast(tick))] = true;
    for (seen) |rang| try std.testing.expect(rang);
}

fn parry_sound(scene: Scene, x: i32) void {
    const pick = parry_rings[parry_ring(scene.tick)];
    const pan = scene.pan_at(x);
    const pitch = scene.wander(Scene.hit_wander);
    for (pick) |sound| scene.put(sound, Mixer.full, pan, pitch);
}

pub fn steam(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const rule = mobs.row(i).blast orelse return;
    const every: u32 = switch (mobs.state[i]) {
        .hiss => if (mobs.timer[i] <= rule.hiss / 3) 3 else 8,
        .vent => 8,
        .down => if (mobs.timer[i] > 0) 3 else return,
        else => return,
    };
    if (scene.tick % every != 0) return;
    const middle = mobs.middle(i);
    const face = fixed.to_float(mobs.blasters.cone(i));
    const way = if (mobs.state[i] == .vent) @Vector(2, f32){ -face[0], -face[1] } else face;
    const out: f32 = if (mobs.state[i] == .down) 0 else banger_mouth_px;
    const ground = @Vector(2, i32){ middle[0], middle[1] + mobs.row(i).feet_dy * fixed.one };
    const at = ground + fixed.from_floats(way * @as(@Vector(2, f32), @splat(out)));
    const parts = scene.parts;
    const velocity = [3]f32{
        way[0] * 0.4 + parts.range(-0.2, 0.2),
        way[1] * 0.3,
        parts.range(0.1, 0.3),
    };
    parts.emit(.dust, at, banger_mouth_z, velocity);
    system_world_cloud.puff(scene.clouds, .mist, fixed.to_float(at), system_world_cloud.steam_puff);
}
