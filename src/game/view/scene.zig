//! what the renderer sees each frame: camera and the y sorted sprite list
// FIXME: half the drawn systems have their own scene/ file (zaps, thunder, wellchain, tripod, kite,
// the menus) while the other half are inline here (shots, crescents, clouds of mist, nova,
// objects, the fire circle, hedges, Boulderhead's spikes and roll, the dummy, interactables,
// pickups, laid items, heart pieces, the princess): one file a drawn system, scene.zig only
// orders the passes; opposite() is Dir's opposite again (Shears.zig FIXME)

const std = @import("std");
const vec = @import("engine").vec;
const art = @import("../art/art.zig");
const overworld = @import("../world/overworld.zig");
const Game = @import("../Game.zig");
const items = @import("../player/items.zig");
const controls = @import("../input/controls.zig");
const particles = @import("../fx/particles.zig");
const flora = @import("../world/flora.zig");
const tripod = @import("mobs/tripod.zig");
const zaps = @import("fight/zaps.zig");
const wellchain = @import("fight/wellchain.zig");
const palette = @import("palette");
const thunder = @import("fight/thunder.zig");
const Dir = art.Dir;
const Sorted = @import("Sorted.zig");
const key_bias = Sorted.key_bias;
const weather = @import("world/weather.zig");
const cull = @import("engine").cull;
const timings = @import("timings.zig");
const crab = @import("mobs/crab.zig");
const collie = @import("mobs/collie.zig");
const banger = @import("mobs/banger.zig");
const kite = @import("mobs/kite.zig");
const mob = @import("mobs.zig");
const fatigue = @import("fight/fatigue.zig");
const status = @import("fight/status.zig");
const lettering = @import("ui/lettering.zig");
const hud = @import("ui/hud.zig");
const screens = @import("ui/windows.zig");
const tree_menu = @import("ui/tree_menu.zig");
const binder = @import("ui/binder.zig");
const player_sprites = @import("player.zig");
const night = @import("world/night.zig");
const lights_mod = @import("world/lights.zig");
const clouds = @import("world/clouds.zig");

// FIXME: a dead facade: death_frame, stamina_px, Ink, lantern_flame, Flame, nova_lift and
// shot_frame_ticks have no user through scene, and windows() below has no caller at all
// (sprites draws the windows itself): cut them. The imports are named unlike their files
// (screens = windows.zig, clouds = clouds.zig) and palette, crab, collie,
// banger are unused
pub const death_frame = timings.death_frame;
pub const text_at = lettering.text_at;
pub const stamina_px = hud.stamina_px;
pub const Ink = lettering.Ink;
pub const lights = lights_mod.lights;
pub const View = @import("View.zig");
pub const lantern_flame = @import("../Game/forms/Lantern.zig").lantern_flame;
pub const Flame = @import("../Game/forms/Lantern.zig").Flame;

pub fn windows(out: []art.Sprite, game: *const Game, look: View, view: [2]f32) usize {
    return screens.draw(out, game, look, view);
}

const tile_px = art.tile_px;
const dummy_back_from = 11;
const dummy_still_from = 4;

pub const min_view_w = @import("engine").frame.base_view[0];
pub const view_h = 180;

pub const nova_lift = 10;
pub const shot_frame_ticks = 4;
const bubble_dy = 4;
pub const max_ui = 960;

// FIXME: a dev load tool inside the game's frame: Stress, add_stress and the stress lights ride
// every sprites() and lights() call; they belong to dev/, main appends the extra load
pub const Stress = struct {
    sprites: u32 = 0,
    lights: u32 = 0,
};
const stress_spacing = 8;

pub const camera = overworld.camera;

pub fn shake(game: *const Game) [2]f32 {
    if (game.shake == 0) return .{ 0, 0 };
    const side: f32 = if (game.shake % 2 == 0) 1 else -1;
    return .{ side, if (game.shake > 3) side * 0.5 else 0 };
}

pub fn focus(game: *const Game, look: View) [2]f32 {
    const p = game.player.sprite_at(look.draw_t);
    return .{ p.x + tile_px / 2, p.y + tile_px };
}

pub fn sprites(
    out: []art.Sprite,
    game: *const Game,
    look: View,
    cam: [2]f32,
    view: [2]f32,
    blocks: []const art.Sprite,
    stress: Stress,
) []art.Sprite {
    if (game.tree_open) return out[0..tree_menu.draw(out, game, view)];
    if (game.cards_open) return out[0..binder.draw(out, game, view)];
    var sorted: Sorted = .{};
    const wade = player_sprites.add(&sorted, game, look);
    add_shots(&sorted, game);
    add_nova(&sorted, game);
    player_sprites.add_ripple(&sorted, game, look);
    add_objects(&sorted, game, cam, view);
    add_hedges(&sorted, game, cam, view);
    add_spikes(&sorted, game, cam, view);
    add_roll(&sorted, game, cam, view);
    zaps.add(&sorted, game);
    thunder.add(&sorted, game);
    add_fire_circle(&sorted, game);
    add_dummy(&sorted, game, cam, view);
    add_mobs(&sorted, game, cam, view);
    add_loose(&sorted, game, cam, view);
    add_interactables(&sorted, game, cam, view);
    add_fireflies(&sorted, game, look);
    add_pickups(&sorted, game, cam, view);
    add_laid(&sorted, game, cam, view);
    add_heart_pieces(&sorted, game, cam, view);
    add_princess(&sorted, game);
    sorted.sort();

    const room = out.len - max_ui;
    const sky = game.weather();
    var n = merge_world(out[0..room], &sorted, game, wade, sky.rain(), cam, view);
    n += clouds.draw(out[n..room], game, cam, view);

    const pour = sky.of(.rain) + sky.of(.storm) * weather.storm_pour;
    const now = @as(f32, @floatFromInt(game.tick)) + look.world_t;
    n += weather.drops(out[n..room], pour, now, cam, view);
    n += weather.leaves(out[n..room], sky.of(.windy), now, cam, view);
    n += add_blocks(out[n..room], blocks, cam, view);
    n += add_stress(out[n..room], stress.sprites, cam, view);
    n += add_markers(out[n..room], game, cam, view);

    n += hud.draw(out[n..], game, look.pad_glyphs, view[1]);
    if (look.fps) |rate| n += hud.fps(out[n..], view[0], rate);
    n += screens.draw(out[n..], game, look, view);
    return out[0..n];
}

// a cloud shows as its puffs and the moon slash as its crescent (add_crescent): no frames
const shot_frames = std.EnumArray(Game.Shots.Kind, []const u32).init(.{
    .moon = &.{},
    .mist_thin = &.{},
    .mist = &.{},
    .inferno = &art.inferno,
    .fire_ball = &art.fire_ball,
});

fn add_shots(sorted: *Sorted, game: *const Game) void {
    const shots = &game.shots;
    for (0..shots.n) |i| {
        if (Game.Shots.specs.get(shots.kind[i]).cloud) {
            add_cloud(sorted, game, i);
            continue;
        }
        if (shots.kind[i] == .moon) {
            add_crescent(sorted, game, i);
            continue;
        }
        const frames = shot_frames.get(shots.kind[i]);
        const spec = Game.Shots.specs.get(shots.kind[i]);
        const age = shots.age[i];
        const life = spec.speeds.len;
        const arc = if (spec.blast)
            Game.Shots.lob(age, life)
        else if (spec.bounce) Game.Shots.hop(age, life) else 0;
        const lift = spec.up + arc;
        const b = shots.pos[i];
        const at = [2]f32{ b[0] - tile_px / 2, b[1] - tile_px / 2 - lift };
        const frame = frames[game.tick / shot_frame_ticks % frames.len];
        sorted.add_keyed(art.sprite(at[0], at[1], frame, 1, 1), b[1] + lift);
    }
}

// the moon slash: its crescent leading with the convex side, a cell turned per heading
fn add_crescent(sorted: *Sorted, game: *const Game, i: usize) void {
    const shots = &game.shots;
    const lift = Game.Shots.specs.get(.moon).up;
    const d = shots.dir[i];
    const at = shots.pos[i];
    const level = @abs(d[0]) >= @abs(d[1]);
    const crescent = art.moon_crescent;
    const sprite = if (level) blk: {
        var c: art.Cell = @bitCast(crescent.right);
        c.flip = d[0] < 0;
        const x = at[0] - tile_px / 2;
        break :blk art.sprite(x, at[1] - tile_px - lift, @bitCast(c), 1, 2);
    } else art.sprite(
        at[0] - tile_px,
        at[1] - tile_px / 2 - lift,
        if (d[1] > 0) crescent.down else crescent.up,
        2,
        1,
    );
    sorted.add_keyed(sprite, at[1] + lift);
}

// the moon sword's mist: puffs spread across the cloud, sinking a little; they go from snow to
// sky to a dithered blue with a purple underside, the outer ones fading out first
const mist_puffs = 7;
const mist_sink = 4;

fn add_cloud(sorted: *Sorted, game: *const Game, i: usize) void {
    const shots = &game.shots;
    const spec = Game.Shots.specs.get(shots.kind[i]);
    const age = @as(f32, @floatFromInt(shots.age[i])) / @as(f32, @floatFromInt(spec.speeds.len));
    const b = shots.box(i);
    const wide = b[2] >= b[3];
    for (0..mist_puffs) |k| {
        const fk: f32 = @floatFromInt(k);
        const from_middle = @abs(fk - (mist_puffs - 1) / 2.0);
        if (age > 1 - from_middle * 0.08) continue;
        const t = (fk + 0.5) / mist_puffs;
        const off = @as(f32, @floatFromInt(k * 5 % 7)) - 3;
        const x = if (wide) b[0] + t * b[2] else b[0] + b[2] / 2 + off;
        const y = (if (wide) b[1] + b[3] / 2 + off else b[1] + t * b[3]) + age * mist_sink;
        const stage: usize = @intFromFloat(@min(2, age * 3 + from_middle * 0.1));
        const cell = art.moon_mist[stage][k % 3];
        sorted.add_keyed(art.sprite(x - tile_px / 2, y - tile_px / 2, cell, 1, 1), y + spec.up);
    }
}

fn add_nova(sorted: *Sorted, game: *const Game) void {
    if (game.ring.age >= Game.Ring.ticks) return;

    const frame = @as(usize, game.ring.age) * art.nova.len / Game.Ring.ticks;
    const center = game.ring.at;
    const at = [2]f32{ center[0] - 1.5 * tile_px, center[1] - 1.5 * tile_px - nova_lift };
    const nova_frames = if (game.ring.is_howl) art.howl else art.nova;
    var cell: art.Cell = @bitCast(nova_frames[frame]);
    if (game.ring.fire) cell.tint = @backingInt(art.Tint.burn);
    const ring = art.sprite(at[0], at[1], @bitCast(cell), 3, 3);
    sorted.add_keyed(art.flat(ring), center[1] + tile_px);
}

fn add_objects(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    for (game.world.obj_pos, game.world.obj_kind, 0..) |pos, kind, i| {
        if (game.gone.isSet(i)) continue;
        const sp = art.sprite(pos[0], pos[1], timings.object_cell(kind), 1, 1);
        if (cull.casts_in(sp, cam, view)) sorted.add(sp);
    }

    if (game.shot) |shot| {
        const cell = timings.object_cell(game.world.obj_kind[shot.obj]);
        const at = [2]f32{ shot.pos[0] - tile_px / 2, shot.pos[1] - tile_px - shot.z };
        const sp = art.sprite(at[0], at[1], cell, 1, 1);
        sorted.add_keyed(sp, shot.pos[1] + key_bias.shot);
    }
}

// Back To Ashes' fire circle: a ring of flames standing on the ground round the player, each
// flickering out of step, sorted with what stands near it
fn add_fire_circle(sorted: *Sorted, game: *const Game) void {
    if (!game.fire_circle.on) return;
    for (Game.Fire.flames(game), 0..) |f, k| {
        const frame = art.flame[(game.tick / circle_frame_ticks + k) % art.flame.len];
        const sp = art.sprite(@round(f[0] - tile_px / 2), @round(f[1] - 14), frame, 1, 1);
        sorted.add_keyed(sp, f[1]);
    }
}

const circle_frame_ticks = 4;

fn add_hedges(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    for (game.hedge.walls.items) |w| {
        if (!w.stands()) continue;
        var it = w.up.iterator(.{});
        while (it.next()) |k| {
            const b = Game.Hedge.tile_box(w.at[k]);
            const sp = art.sprite(b[0], b[1], Game.Hedge.cell(w, k), 1, 1);
            if (cull.casts_in(sp, cam, view)) sorted.add(sp);
        }
    }
}

// the drop's rock spikes, each 1x2 tiles standing on its foot (Game/weapons/Boulderhead.zig)
fn add_spikes(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    for (game.boulder.spikes.items) |s| {
        if (!s.up()) continue;
        const frame, const lift = s.frame();
        var cell: art.Cell = @bitCast(art.things.spike(s.level, s.size, frame));
        cell.flip = s.flip;
        const x = @round(s.at[0] - tile_px / 2);
        const y = @round(s.at[1] - spike_foot - lift);
        const sp = art.sprite(x, y, @bitCast(cell), 1, 2);
        if (cull.casts_in(sp, cam, view)) sorted.add_keyed(sp, s.at[1]);
    }
}

// px from a spike cell's top down to its foot (the drawn cells stand on it)
const spike_foot = 30;

// Millstone roll: the stone rolling on the ground, its rope from the hands to its eye
fn add_roll(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    const r = game.boulder.roll orelse return;
    const at = r.at();
    const turn: usize = @intFromFloat(@abs(r.out) / roll_turn_px);
    const across = r.way[0] != 0;
    const frame = if (across)
        art.things.rolling[turn % art.things.rolling.len]
    else
        art.things.rolling_edge[turn % art.things.rolling_edge.len];
    var cell: art.Cell = @bitCast(frame);
    cell.flip = r.way[0] < 0;
    const top = [2]f32{ @round(at[0] - tile_px / 2), @round(at[1] - roll_foot) };
    const sp = art.sprite(top[0], top[1], @bitCast(cell), 1, 1);
    const key = r.from[1] + @max(0, r.way[1]) * boulderhead.crack_px + roll_over_spikes;
    if (cull.casts_in(sp, cam, view)) sorted.add_keyed(sp, key);
    const feet = game.player.feet_middle();
    const hands = [2]f32{ feet[0] + r.way[0] * rope_hand_px, feet[1] - rope_hand_up };
    const eye = [2]f32{ at[0], at[1] - roll_eye_up };
    const slack: f32 = if (r.back) 0 else 1;
    const rope: wellchain.Run = .{ .hand = hands, .head = eye, .sag = slack };
    wellchain.add(sorted, rope, wellchain.rope_look, @max(key - 1, feet[1]));
}

// px the stone rolls a furrow turn, its cell's top over its foot, its eye over the ground, the
// hands ahead of and over the feet
const roll_turn_px = 3;
const roll_foot = 14;
const roll_eye_up = 6;
const rope_hand_px = 6;
const rope_hand_up = 8;
// the stone rolls along the spikes' line: it and its rope sort over every one of the run's,
// the tall ones nearest the viewer too, read in front
const roll_over_spikes = 2 * boulderhead.spike_side;
const boulderhead = @import("../fight/combat.zig").boulderhead;

fn add_dummy(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    const dummy_at = game.world.dummy;
    var cell: art.Cell = @bitCast(art.dummy.stand);
    if (game.dummy.wobble >= dummy_back_from) {
        cell = @bitCast(art.dummy.lean);
        cell.flip = game.dummy.side < 0;
    } else if (game.dummy.wobble >= dummy_still_from) {
        cell = @bitCast(art.dummy.lean_back);
        cell.flip = game.dummy.side < 0;
    }
    const sp = art.sprite(dummy_at[0], dummy_at[1], @bitCast(cell), 1, 2);
    if (cull.casts_in(sp, cam, view)) sorted.add(sp);
}

fn add_mobs(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    for (0..game.mobs.n) |i| {
        if (game.mobs.kind[i] == .tripod) {
            var chunks: [tripod.max_sprites]art.Sprite = undefined;
            const r = &game.mobs;
            const n_chunks, const beam_key = tripod.beam_sprites(&chunks, r, i, game.tick);
            for (chunks[0..n_chunks]) |s| sorted.add_keyed(s, beam_key);
            const drawn = tripod.drawn(game, i);
            if (!cull.casts_in(drawn.legs, cam, view)) continue;
            const key = cull.feet(drawn.legs);
            sorted.add_keyed(status.tinted(game, i, drawn.legs), key);
            if (drawn.head) |h| {
                sorted.add_keyed(status.tinted(game, i, h), key + key_bias.tripod_head);
            }
            if (drawn.lens) |l| sorted.add_keyed(l, key + key_bias.tripod_lens);
            mob.poise_bar(sorted, &game.mobs, i, key);
            fatigue.add(sorted, &game.mobs, i, key, game.tick);
            status.add(sorted, game, i, key);
            continue;
        }
        const sp = status.tinted(game, i, mob.sprite(game, i));
        if (!cull.casts_in(sp, cam, view)) continue;
        sorted.add_keyed(sp, cull.feet(sp));
        mob.poise_bar(sorted, &game.mobs, i, cull.feet(sp));
        fatigue.add(sorted, &game.mobs, i, cull.feet(sp), game.tick);
        status.add(sorted, game, i, cull.feet(sp));
        if (game.mobs.kind[i] == .kite) kite.add_flight(sorted, game, i);
    }
}

fn add_loose(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    const parts = &game.parts;
    for (0..parts.n) |i| {
        const s = parts.sprite(i);
        if (cull.visible(s, cam, view)) sorted.add_keyed(s, parts.ground(i)[1]);
    }

    for (game.drops.items) |dropped| if (dropped.alive) {
        const icon = items.info.get(dropped.item).icon;
        sorted.add(art.sprite(dropped.pos[0], dropped.pos[1], icon, 1, 1));
    };
}

fn add_interactables(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    for (game.world.interactable_pos, game.world.interactable_kind, 0..) |pos, kind, i| {
        const s = switch (kind) {
            .sign => art.sprite(pos[0], pos[1], art.things.sign, 1, 1),
            .chest => art.sprite(pos[0], pos[1], if (game.used.isSet(i))
                art.things.chest_open
            else
                art.things.chest, 1, 1),
            .vending => art.sprite(pos[0], pos[1], art.things.vending, 1, 2),
            .well, .dish, .door => continue,
        };
        if (!cull.casts_in(s, cam, view)) continue;
        sorted.add(s);
    }
}

fn add_fireflies(sorted: *Sorted, game: *const Game, look: View) void {
    var flies: [night.max_fireflies][2]f32 = undefined;
    for (night.fireflies(game, look, &flies)) |fly| {
        sorted.add(art.sprite(fly[0], fly[1], art.things.firefly, 1, 1));
    }
}

fn add_pickups(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    for (game.world.pickup_pos, game.world.pickup_item, 0..) |pos, it, i| {
        if (game.taken.isSet(i)) continue;
        const s = art.sprite(pos[0], pos[1], items.info.get(it).icon, 1, 1);
        if (!cull.casts_in(s, cam, view)) continue;
        sorted.add(s);
    }
}

// the burning flares and the bait lie on the ground as their icons, the icon's foot at the spot
fn add_laid(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    const u = &game.uses;
    for (u.flares.items) |f| {
        if (f.live()) add_laid_one(sorted, f.at, art.items.scare_em, cam, view);
    }
    if (u.bait.left > 0) add_laid_one(sorted, u.bait.at, art.items.ragebait, cam, view);
}

const laid_foot = [2]f32{ art.tile_px / 2, 13 };

fn add_laid_one(sorted: *Sorted, at: [2]f32, icon: u32, cam: [2]f32, view: [2]f32) void {
    const s = art.sprite(at[0] - laid_foot[0], at[1] - laid_foot[1], icon, 1, 1);
    if (cull.casts_in(s, cam, view)) sorted.add(s);
}

fn add_heart_pieces(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    for (game.world.heart_piece_pos, 0..) |pos, i| {
        if (game.pieces_taken.isSet(i)) continue;
        const s = art.sprite(pos[0], pos[1], art.heart_full, 1, 1);
        if (!cull.casts_in(s, cam, view)) continue;
        sorted.add(s);
    }
}

fn add_princess(sorted: *Sorted, game: *const Game) void {
    const spot = game.world.princess;
    const looker = game.princess;
    const player_at = game.player.sprite();
    const toward = [2]f32{ player_at.x - spot[0], player_at.y - spot[1] };
    const to_player = art.facing(toward);
    const len = @max(vec.len(toward), 1);
    const back: f32 = @floatFromInt(looker.back);
    const startle = looker.startle_px();
    const x = spot[0] - toward[0] / len * back + startle[0];
    const y = spot[1] - toward[1] / len * back + startle[1];
    const faces = if (looker.turned(.princess)) opposite(to_player) else to_player;
    sorted.add(art.sprite(x, y, art.princess.get(faces), 1, 2));

    if (game.talk == null and Game.Interact.can_talk(game)) {
        sorted.add(art.sprite(x, y + bubble_dy, art.talk_bubble, 1, 1));
    }
}

fn opposite(d: art.Dir) art.Dir {
    return switch (d) {
        .down => .up,
        .up => .down,
        .right => .left,
        .left => .right,
    };
}

fn merge_world(
    out: []art.Sprite,
    sorted: *const Sorted,
    game: *const Game,
    wade: flora.Wade,
    rain: f32,
    cam: [2]f32,
    view: [2]f32,
) usize {
    var n: usize = 0;
    var dyn_next: usize = 0;
    for (game.world.props) |prop| {
        if (n == out.len) break;
        if (!cull.is_flat(prop) or !cull.casts_in(prop, cam, view)) continue;
        out[n] = prop;
        n += 1;
    }
    for (sorted.ground[0..@min(sorted.n_ground, out.len - n)]) |s| {
        out[n] = s;
        n += 1;
    }

    n += night.window_glass(out[n..], game, cam, view);
    n += weather.splashes(out[n..], rain, game.tick, cam, view);
    n += weather.puddles(out[n..], game, cam, view);

    for (game.world.props) |prop| {
        if (n == out.len) break;
        if (cull.is_flat(prop) or !cull.casts_in(prop, cam, view)) continue;
        const drawn = flora.shown(prop, wade) orelse continue;
        while (dyn_next < sorted.n and n < out.len and
            sorted.items[dyn_next].key <= overworld.bottom(prop))
        {
            out[n] = sorted.items[dyn_next].s;
            n += 1;
            dyn_next += 1;
        }
        if (n == out.len) break;
        out[n] = drawn;
        n += 1;
    }

    while (dyn_next < sorted.n and n < out.len) : (dyn_next += 1) {
        out[n] = sorted.items[dyn_next].s;
        n += 1;
    }
    return n;
}

fn add_blocks(out: []art.Sprite, blocks: []const art.Sprite, cam: [2]f32, view: [2]f32) usize {
    var n: usize = 0;
    for (blocks) |b| {
        if (n == out.len) break;
        if (!cull.block_casts_in(b, cam, view)) continue;
        out[n] = b;
        n += 1;
    }
    return n;
}

fn add_stress(out: []art.Sprite, count: u32, cam: [2]f32, view: [2]f32) usize {
    var n: usize = 0;
    const cols: u32 = @max(1, @as(u32, @intFromFloat(view[0])) / stress_spacing);
    for (0..count) |i| {
        if (n == out.len) break;
        const index: u32 = @intCast(i);
        const x: f32 = @floatFromInt(index % cols * stress_spacing);
        const y: f32 = @floatFromInt(index / cols * stress_spacing);
        out[n] = art.sprite(cam[0] + x, cam[1] + @mod(y, view[1]), art.props.sunflower, 1, 2);
        n += 1;
    }
    return n;
}

fn add_markers(out: []art.Sprite, game: *const Game, cam: [2]f32, view: [2]f32) usize {
    var n: usize = 0;
    for (0..game.mobs.n) |i| {
        if (n == out.len or game.mobs.kind[i] != .tripod) continue;
        const s = tripod.marker(&game.mobs, i, cam, view, game.tick) orelse continue;
        out[n] = s;
        n += 1;
    }
    return n;
}

test "props just outside the view stay in the list for their sun shadows" {
    var g = Game.init(&overworld.baked);
    g.teleport(56, 24);
    var buf: [2048]art.Sprite = undefined;
    const view = [2]f32{ 329, 180 };
    const cam = camera(focus(&g, .{}), view);
    var off_screen: usize = 0;
    for (sprites(&buf, &g, .{}, cam, view, &.{}, .{})) |s| {
        if (@as(art.Size, @bitCast(s.size)).screen) continue;
        try std.testing.expect(cull.casts_in(s, cam, view));
        off_screen += @intFromBool(!cull.visible(s, cam, view));
    }
    try std.testing.expect(off_screen > 0);
}

test "camera clamps and centers" {
    const t = std.testing;
    const map_w: f32 = overworld.w * tile_px;
    try t.expectEqual([2]f32{ 0, 0 }, camera(.{ 10, 10 }, .{ 320, 180 }));
    try t.expectEqual([2]f32{ map_w - 320, 0 }, camera(.{ map_w, 0 }, .{ 320, 180 }));
    try t.expectEqual([2]f32{ 500.5 - 160, 400 - 90 }, camera(.{ 500.5, 400 }, .{ 320, 180 }));
    try t.expectEqual((map_w - 4000) / 2, camera(.{ 0, 0 }, .{ 4000, 180 })[0]);
}

fn expect_flat_first(list: []const art.Sprite) !struct { flats: usize, world_part: usize } {
    var world_part: usize = 0;
    for (list) |s| {
        const size: art.Size = @bitCast(s.size);
        if (size.screen) break;
        world_part += 1;
    }
    var flats: usize = 0;
    while (flats < world_part and cull.is_flat(list[flats])) flats += 1;
    try std.testing.expect(flats > 0);
    for (list[flats..world_part]) |sp| try std.testing.expect(!cull.is_flat(sp));
    return .{ .flats = flats, .world_part = world_part };
}

test "sprites: flat ground first, standing back to front, the hud last" {
    var g = Game.init(&overworld.baked);
    g.weather_forced = .{};
    var buf: [2048]art.Sprite = undefined;
    const view = [2]f32{ 427, 180 };
    const list = sprites(&buf, &g, .{}, camera(focus(&g, .{}), view), view, &.{}, .{});
    const order = try expect_flat_first(list);
    const flats, const world_part = .{ order.flats, order.world_part };
    const hearts = g.tree.max_health / 2;
    const hud_count = hearts + 2 * hud.bar_pieces(g.tree.stamina_max) + 4 * art.stamina.pieces +
        4 + art.items.pips.len;
    try std.testing.expectEqual(list.len - hud_count, world_part);
    for (flats + 1..world_part) |i|
        try std.testing.expect(overworld.bottom(list[i - 1]) <= overworld.bottom(list[i]));
}

test "sprites: a kite in the cast reach keeps its shadow and wire dots in the order" {
    var g = Game.init(&overworld.baked);
    g.weather_forced = .{};
    const kite_at = for (overworld.baked.mob_kinds, 0..) |kind, i| {
        if (kind == .kite) break g.mobs.middle(i);
    } else return error.NoKite;
    g.player.place(.{ kite_at[0] + 20, kite_at[1] - 26 });
    var buf: [2048]art.Sprite = undefined;
    const view = [2]f32{ 427, 180 };
    const list = sprites(&buf, &g, .{}, camera(focus(&g, .{}), view), view, &.{}, .{});
    const flats = (try expect_flat_first(list)).flats;
    const wire: art.Cell = @bitCast(particles.shape_cell(.dot, .snow, false));
    var wire_dots: usize = 0;
    for (list[0..flats]) |sp| {
        const c: art.Cell = @bitCast(sp.cell);
        wire_dots += @intFromBool(cull.is_flat(sp) and c.tx == wire.tx and c.ty == wire.ty);
    }
    try std.testing.expect(wire_dots > 0);
}

test "particles draw with the world, keyed by their ground y, inside the view" {
    var g = Game.init(&overworld.baked);
    g.weather_forced = .{};
    g.teleport(24, 30);
    var run: controls.Actions = .empty;
    run.insert(.right);
    run.insert(.run);
    for (0..40) |_| g.step(run);
    try std.testing.expect(g.parts.n > 0);
    var buf: [2048]art.Sprite = undefined;
    const view = [2]f32{ 320, 180 };
    const cam = camera(focus(&g, .{}), view);
    var drawn: usize = 0;
    for (sprites(&buf, &g, .{}, cam, view, &.{}, .{})) |s| {
        const c: art.Cell = @bitCast(s.cell);
        if (c.ty < 6 or c.ty > 9 or @as(art.Size, @bitCast(s.size)).screen) continue;
        drawn += 1;
    }
    try std.testing.expect(drawn > 0);
}

test {
    _ = clouds;
    _ = tree_menu;
    _ = binder;
    _ = mob;
    _ = fatigue;
    _ = @import("player/vampire.zig");
    _ = @import("fight/wellchain.zig");
    _ = lights_mod;
}
