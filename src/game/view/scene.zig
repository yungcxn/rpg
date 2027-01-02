//! what the renderer sees each frame: camera and the y sorted sprite list

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const cull = @import("engine:cull.zig");
const draw = @import("engine:draw.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const palette = @import("palette");
const lighting = @import("../world/lighting.zig");
const Wet = @import("../overworld/Wet.zig");
const weather = @import("../world/weather.zig");
const game_overworld = @import("../overworld.zig");
const Game = @import("../Game.zig");
const input_control = @import("../input/control.zig");
const game_fx_particle = @import("../fx/particle.zig");
const world_flora = @import("../world/flora.zig");
const view_mob_tripod = @import("mob/tripod.zig");
const fight_ebur = @import("fight/ebur.zig");
const reach_ring = @import("fight/reach_ring.zig");
const fight_glove = @import("fight/glove.zig");
const fight_bridgebreaker = @import("fight/bridgebreaker.zig");
const fight_moon = @import("fight/moon.zig");
const fight_dreck = @import("fight/dreck.zig");
const fight_reach = @import("fight/reach.zig");
const fight_fallow = @import("fight/fallow.zig");
const in_hand = @import("fight/in_hand.zig");
const fight_hedgecutter = @import("fight/hedgecutter.zig");
const zap = @import("fight/zap.zig");
const fight_thunder = @import("fight/thunder.zig");
const Sorted = @import("engine:Sorted.zig");
const key_bias = @import("key_bias.zig");
const camera = @import("camera.zig");
const view_form_vampire = @import("form/vampire.zig");
const blood_shield = @import("form/blood_shield.zig");
const vampire_talons = @import("form/vampire/talons.zig");
const vampire_bite = @import("form/vampire/bite.zig");
const drain = @import("form/vampire/drain.zig");
const focus = @import("fight/focus.zig");
const Layer = @import("fight/Layer.zig");
const sets = @import("form/vampire/sets.zig");
const cyborg_arms = @import("form/cyborg/arms.zig");
const tumbled = @import("form/cyborg/drill/tumbled.zig");
const wisps = @import("form/cyborg/wisps.zig");
const furnace = @import("form/cyborg/furnace.zig");
const spun_coils = @import("form/cyborg/spun_coils.zig");
const chain_links = @import("chain_links.zig");
const rewind = @import("fight/rewind.zig");
const entity_mob = @import("../entity/mob.zig");
const rain = @import("world/rain.zig");
const leaf = @import("world/leaf.zig");
const view_mob_kite = @import("mob/kite.zig");
const view_mob = @import("mob.zig");
const view_mob_loose = @import("mob/loose.zig");
const view_mob_beekeeper = @import("mob/beekeeper.zig");
const view_mob_cowboy = @import("mob/cowboy.zig");
const view_mob_butcher = @import("mob/butcher.zig");
const view_mob_sackman = @import("mob/sackman.zig");
const view_mob_lumberjack = @import("mob/lumberjack.zig");
const view_mob_gargoyle = @import("mob/gargoyle.zig");
const fight_shield = @import("fight/shield.zig");
const fight_numbers = @import("fight/numbers.zig");
const view_fight_status = @import("fight/status.zig");
const ui_hud = @import("ui/hud.zig");
const window = @import("ui/window.zig");
const skilltree_menu = @import("ui/skilltree_menu.zig");
const binder = @import("ui/binder.zig");
const land_map = @import("ui/land_map.zig");
const view_player = @import("player.zig");
const view_player_boot_fire = @import("player/boot_fire.zig");
const rise = @import("player/rise.zig");
const burning = @import("fight/burning.zig");
const world_night = @import("world/night.zig");
const WorldStand = @import("world/Stand.zig");
const spray = @import("world/spray.zig");
const moving = @import("world/moving.zig");
const place_air = @import("world/place_air.zig");
const things = @import("../overworld/things.zig");
const woods = @import("../overworld/woods.zig");
const light = @import("world/light.zig");
const view_world_cloud = @import("world/cloud.zig");
const effect = @import("fight/effect.zig");
const fight = @import("fight.zig");
const view_form_pirate_silver = @import("form/pirate/silver.zig");
const view_form_pirate_under = @import("form/pirate/under.zig");
const view_form_pirate_hedge = @import("form/pirate/hedge.zig");
const view_form_cyborg_holo = @import("form/cyborg/holo.zig");
const crow_field_drawn = @import("form/zombie/crow_field_drawn.zig");
const view_form_pirate_flag = @import("form/pirate/flag.zig");
const view_form_pirate_gun = @import("form/pirate/gun.zig");
const Ground = @import("form/pirate/Ground.zig");
const view_form_pirate_anchor = @import("form/pirate/anchor.zig");
const view_form_pirate_cutlass = @import("form/pirate/cutlass.zig");
const view_form_alien = @import("form/alien.zig");
const seen_through = @import("form/alien/seen_through.zig");
const view_form_pirate_captain = @import("form/pirate/captain.zig");
const view_form_wolf = @import("form/wolf.zig");
const view_form_wolf_night = @import("form/wolf/night.zig");
const view_form_wolf_swap = @import("form/wolf/swap.zig");
const view_form_wolf_change = @import("form/wolf/change.zig");
const view_form_wolf_ring = @import("form/wolf/ring.zig");
const view_form_zombie = @import("form/zombie.zig");
const view_form_dragon = @import("form/dragon.zig");
const thing = @import("world/thing.zig");
const giant_shade = @import("world/giant_shade.zig");
const view_world_onlooker = @import("world/onlooker.zig");
const GameView = @import("../View.zig");
const prop = @import("../art/prop.zig");
const base_sheet = @import("../art/base/sheet.zig");
const world_grid = @import("../world/grid.zig");
const hp = @import("../fight/hp.zig");
const Juice = @import("../fx/Juice.zig");
const Player = @import("../Player.zig");
const Mobs = @import("../entity/Mobs.zig");

pub const max_ui = 990;

// the frame's sorted list holds every drawer's most at once; the ground list the rewind's line
// over a kite's wire
const most_sorted = 256 + game_fx_particle.max + game_fx_particle.line_dots_most +
    entity_mob.max * (2 * view_mob.bar_w + 2) +
    entity_mob.max * fight_shield.sprites_most + view_mob_tripod.max_sprites +
    view_form_vampire.max_sprites + blood_shield.max_sprites + vampire_talons.max_sprites +
    vampire_bite.max_sprites + drain.max_sprites + sets.max_sprites + cyborg_arms.max_sprites +
    view_form_pirate_under.max_sprites + view_form_pirate_hedge.max_sprites +
    view_form_cyborg_holo.max_sprites +
    crow_field_drawn.max_sprites +
    view_form_pirate_silver.max_sprites + wisps.max_sprites +
    spun_coils.max_sprites + furnace.max_sprites + pirate_most +
    view_player_boot_fire.max_sprites +
    rise.max_sprites + burning.max_sprites + focus.max_sprites + zap.max_sprites +
    chain_links.max_sprites + fight_glove.max_sprites + fight_numbers.max_sprites +
    in_hand.max_sprites + by_rule_most +
    view_mob_loose.max_sprites +
    entity_mob.max * view_mob.most_skins +
    view_mob_butcher.max_sprites + view_mob_sackman.max_sprites +
    view_mob_beekeeper.max_sprites +
    view_mob_cowboy.max_sprites +
    view_mob_lumberjack.max_sprites + view_mob_lumberjack.max_trees + spray.max_sprites +
    view_mob_gargoyle.max_sprites +
    moving.max_sprites + place_air.max_sprites + view_form_wolf_change.max_sprites +
    view_form_wolf_ring.max_sprites + view_form_alien.max_sprites + seen_through.max_sprites +
    view_form_zombie.max_sprites + view_form_dragon.max_sprites;
const most_ground = 192 + moving.max_ground + place_air.max_ground +
    view_mob_loose.max_sprites + entity_mob.max +
    fight_thunder.max_sprites + fight_glove.max_ground + reach_ring.max_ground +
    view_form_wolf_night.max_ground + view_form_wolf_swap.max_ground +
    view_form_wolf_change.max_ground + view_form_wolf_ring.max_ground +
    view_form_alien.max_ground + view_form_zombie.max_ground + Ground.max_shades;

// one of the pirate's weapons and half another: it dies down through the swap and the next one's
// charge
const pirate_most = one_and_a_half(&.{
    view_form_pirate_flag.max_sprites,
    view_form_pirate_gun.max_sprites,
    view_form_pirate_anchor.max_sprites,
    view_form_pirate_cutlass.max_sprites,
    view_form_pirate_captain.max_sprites,
});
// so do the marks of the weapons drawn by rule
const by_rule_most = one_and_a_half(&.{
    fight_hedgecutter.max_sprites, fight_bridgebreaker.max_sprites, fight_moon.max_sprites,
    fight_dreck.max_sprites,       fight_ebur.max_sprites,          fight_reach.max_sprites,
    fight_fallow.max_sprites,
});

fn one_and_a_half(comptime each: []const usize) usize {
    var weapons = each[0..each.len].*;
    std.mem.sort(usize, &weapons, {}, std.sort.desc(usize));
    return weapons[0] + weapons[1] / 2;
}

// a giant from under the tallest view up
const most_giant_parts = 16;
/// px the tallest flat piece of the land lies down the screen
const tallest_flat = layout.max_sprite_tiles * layout.tile_px;

const Buffers = Sorted.Buffers(most_sorted, most_ground);
/// the lists and the layer each of sets, arms, flag, gun, anchor, cutlass, the alien, wisps, coils,
/// the boots' fire, the change of coat, what burns, the carried weapon and the Hedgecutter's marks
/// (with their scratch, no bigger) draws through, on the stack at once; the captain's is kept off
/// it (form/pirate/captain/her_room.zig)
pub const stack_most = @sizeOf(Buffers) + 14 * @sizeOf(Layer);

comptime {
    std.debug.assert(view_mob_kite.max_wire_dots + 1 + rewind.max_sprites <= most_ground);
    // past the frame's room he and all else that is drawn last are gone: the pirate's weapons, what
    // burns and the boots' fire at once leave place for the world (trees, plants, two kinds of
    // cloud over the whole view, the cliffs' shadows), the cut in and the hud
    const world_most = 6000;
    const dearest = pirate_most + view_player_boot_fire.max_sprites + burning.max_sprites;
    std.debug.assert(dearest + world_most + max_ui + fight_glove.cut_in_most <= layout.max_sprites);
}

/// what the drawing keeps from frame to frame written once at load: its pages do not fault later
pub const load = view_form_pirate_captain.load;

pub fn shake(juice: *const Juice) [2]f32 {
    if (juice.shake == 0) return .{ 0, 0 };
    const side: f32 = if (juice.shake % 2 == 0) 1 else -1;
    return .{ side, if (juice.shake > 3) side * 0.5 else 0 };
}

pub fn sprites(
    out: []layout.Sprite,
    game: *const Game,
    look: GameView,
    cam: [2]f32,
    view: [2]f32,
    blocks: []const layout.Sprite,
    // sprites a dev tool lays over the world, before the hud (dev/stress.zig)
    extra: []const layout.Sprite,
) []layout.Sprite {
    if (game.windows.open(.skilltree)) {
        return out[0..skilltree_menu.draw(out, &game.windows.skilltree, &game.skilltree, view)];
    }
    if (game.windows.open(.cards)) {
        return out[0..binder.sprites(out, &game.windows.cards, &game.cards, view)];
    }
    if (game.windows.open(.map)) {
        const feet = game.player.feet_middle();
        return out[0..land_map.draw(out[0..land_map.max_sprites], game.windows.map_t, feet, view)];
    }
    var buffers: Buffers = .{};
    var sorted = buffers.sorted();
    const fight_seen = fight.seen(game, cam, view);
    const wade = view_player.add(&sorted, game, look, fight_seen);
    effect.add_shots(&sorted, game);
    effect.add_nova(&sorted, &game.ring);
    view_player.add_ripple(&sorted, &game.player, .of(&game.counters), look);
    thing.add_objects(&sorted, &game.progress, &game.carry, cam, view);
    fight.add(&sorted, fight_seen);
    thing.add_dummy(&sorted, &game.dummy, game.tick, cam, view);
    add_mobs(&sorted, game, cam, view);
    view_mob_loose.add(&sorted, &game.loose, cam, view);
    view_mob_lumberjack.add_trees(&sorted, &game.grove, game.tick, cam, view);
    view_mob_gargoyle.add_statues(&sorted, &game.mobs, &game.progress, game.tick, cam, view);
    fight_numbers.add(&sorted, &game.mobs, &game.numbers, game.tick);
    thing.add_loose(&sorted, &game.parts, &game.carry, cam, view);
    thing.add_interactables(&sorted, &game.progress, cam, view);
    add_fireflies(&sorted, game.hour(), game.tick, look, cam, view);
    add_giants(&sorted, cam, view);
    spray.add(&sorted, game.tick, cam, view);
    moving.add(&sorted, game.tick, cam, view);
    place_air.add(&sorted, game, cam, view);
    thing.add_pickups(&sorted, &game.progress, cam, view);
    thing.add_laid(&sorted, &game.uses, cam, view);
    thing.add_heart_pieces(&sorted, &game.progress, cam, view);
    view_world_onlooker.add_princess(
        &sorted,
        &game.princess,
        &game.player,
        game.talk != null,
        cam,
        view,
    );
    // last: hundreds at about one key, whatever came after them would be sorted past them all
    sets.add(&sorted, game, look, cam);
    cyborg_arms.add(&sorted, game, look, cam);
    view_form_pirate_under.add(&sorted, game, cam);
    view_form_pirate_hedge.add(&sorted, game, cam, view);
    view_form_cyborg_holo.add(&sorted, game, cam, view);
    crow_field_drawn.add(&sorted, game, cam, view);
    view_form_pirate_silver.add(&sorted, game, cam);
    view_form_pirate_flag.add(&sorted, game, look, cam);
    view_form_pirate_gun.add(&sorted, game, look, cam);
    view_form_alien.add(&sorted, game, look, cam);
    view_form_pirate_anchor.add(&sorted, game, look, cam);
    view_form_pirate_cutlass.add(&sorted, game, look, cam);
    view_form_zombie.add_blade(&sorted, game, look.draw_t, cam);
    view_form_pirate_captain.add(&sorted, game, look, cam);
    view_player_boot_fire.add(&sorted, game, cam);
    burning.add(&sorted, game, cam, view);
    wisps.add(&sorted, game, cam, view);
    spun_coils.add(&sorted, game, cam, view);
    focus.add(&sorted, &game.juice.focus, game.tick);
    sorted.sort();

    const room = out.len - max_ui - fight_glove.cut_in_most;
    const sky = fight_seen.sky;
    var n = merge_world(
        out[0..room],
        &sorted,
        game.tick,
        weather.wet_share(game.counters.wetness),
        wade,
        fixed.px(game.player.feet_middle()),
        sky.rain(),
        cam,
        view,
    );
    n += seen_through.add(out[0..room], n, game, look, cam);
    n += view_world_cloud.draw(out[n..room], &game.clouds, &game.player, cam, view);

    const pour = sky.of(.rain) + sky.of(.storm) * rain.storm_pour;
    const now = @as(f32, @floatFromInt(game.tick)) + look.world_t;
    n += rain.drops(out[n..room], pour, now, cam, view);
    n += leaf.leaves(out[n..room], sky.of(.windy), now, cam, view);
    n += add_blocks(out[n..room], blocks, cam, view);
    n += add_blocks(out[n..room], shaded_rims(game.hour()), cam, view);
    const laid = @min(extra.len, room - n);
    @memcpy(out[n..][0..laid], extra[0..laid]);
    n += laid;
    n += add_markers(out[n..room], &game.mobs, game.tick, cam, view);
    n += fight_glove.add_cut_in(out[n..], &game.runs.glove, game.juice.hit_stop, view);

    n += ui_hud.sprites(out[n..], game, look.pad_glyphs, view[1]);
    if (look.fps) |rate| n += ui_hud.fps(out[n..], view[0], rate);
    n += window.sprites(out[n..], game, look, view);
    return out[0..n];
}

// a Dreck fill gunked it full or a blow whitens it: snow; in the werewolf's night it is dark
fn tint_over(game: *const Game, i: usize) palette.Tint {
    const white = game.runs.dreck.flashes(i) or game.mobs.whitened[i].shows(game.tick);
    if (white) return .flash;
    return if (game.runs.night.dims(&game.mobs, i)) .dark else .none;
}

fn add_mobs(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    for (0..game.mobs.n) |i| {
        if (game.mobs.drowned(i) or game.runs.lure.swallowed(i)) continue;
        const over = tint_over(game, i);
        const sag = view_fight_status.limp_dy(&game.mobs, &game.statuses, game.tick, i);
        if (game.mobs.row(i).beam != null) {
            var chunks: [view_mob_tripod.max_sprites]layout.Sprite = undefined;
            const n_chunks, const beam_key = view_mob_tripod.beam_sprites(
                &chunks,
                &game.mobs,
                i,
                game.tick,
                sag,
            );
            for (chunks[0..n_chunks]) |chunk| sorted.add_keyed(chunk, beam_key);
            const tick = game.statuses.shown_tick(.mob(i), game.tick);
            const drawn = view_mob_tripod.drawn(&game.mobs, tick, i);
            if (!cull.casts_in(drawn.legs, cam, view)) continue;
            const key = cull.feet(drawn.legs);
            sorted.add_keyed(
                view_fight_status.tinted(&game.statuses, game.tick, .mob(i), over, drawn.legs),
                key,
            );
            if (drawn.head) |head| {
                var sagged = view_fight_status.tinted(
                    &game.statuses,
                    game.tick,
                    .mob(i),
                    over,
                    head,
                );
                sagged.y += sag;
                sorted.add_keyed(sagged, key + key_bias.tripod_head);
                fight_dreck.add_worn(sorted, &game.runs.dreck, i, sagged, key);
            }
            if (drawn.lens) |lens| {
                var sagged = lens;
                sagged.y += sag;
                sorted.add_keyed(sagged, key + key_bias.tripod_lens);
            }
            view_mob.poise_bar(sorted, &game.mobs, i, key);
            fight_shield.add(sorted, &game.mobs, i, key, game.tick);
            view_fight_status.add(sorted, &game.mobs, &game.statuses, game.tick, i, key);
            view_form_pirate_cutlass.add_worn(sorted, game, i, key);
            continue;
        }
        const plain = view_mob.sprite(game, i);
        var sprite = view_fight_status.tinted(&game.statuses, game.tick, .mob(i), over, plain);
        if (!cull.casts_in(sprite, cam, view)) continue;
        const key = cull.feet(sprite);
        view_mob.add_beside(sorted, game, i);
        sprite.y += sag;
        const standing = sprite.y;
        sets.lift(game, i, &sprite);
        cyborg_arms.lift(game, i, &sprite);
        view_form_pirate_gun.lift(game, i, &sprite);
        view_form_pirate_anchor.lift(game, i, &sprite);
        view_form_pirate_cutlass.lift(game, i, &sprite);
        view_form_pirate_captain.lift(game, i, &sprite);
        view_form_wolf.lift(game, i, &sprite);
        view_form_zombie.lift(game, i, &sprite);
        sprite.x += view_mob.jolt(&game.mobs, i, game.tick);
        const by_px = tumbled.add(sorted, game, i, sprite, key) or
            view_form_zombie.turned(sorted, game, i, sprite, key) or
            view_form_pirate_cutlass.squashed(sorted, game, i, sprite, key) or
            view_form_pirate_captain.bent(sorted, game, i, sprite, key);
        if (!by_px) sorted.add_keyed(sprite, key);
        var skins: [view_mob.most_skins]layout.Sprite = undefined;
        const worn_apart = if (view_form_zombie.wears_inside(game, i))
            0
        else
            view_mob.skins(game, i, &skins);
        for (skins[0..worn_apart]) |skin| {
            var worn =
                view_fight_status.tinted(&game.statuses, game.tick, .mob(i), over, skin);
            worn.x += sprite.x - plain.x;
            worn.y += sprite.y - plain.y;
            sorted.add_keyed(worn, key + key_bias.lit);
        }
        if (!by_px) fight_dreck.add_worn(sorted, &game.runs.dreck, i, sprite, key);
        const marks_from = sorted.n;
        view_mob.poise_bar(sorted, &game.mobs, i, key);
        fight_shield.add(sorted, &game.mobs, i, key, game.tick);
        view_fight_status.add(sorted, &game.mobs, &game.statuses, game.tick, i, key);
        view_form_pirate_cutlass.add_worn(sorted, game, i, key);
        // its bar, signs and wounds go up and down with it
        const lifted = standing - sprite.y - view_mob.deep(game, i);
        if (lifted != 0) for (sorted.items[marks_from..sorted.n]) |*mark| {
            mark.s.y -= lifted;
        };
        if (game.mobs.row(i).winding) view_mob_kite.add_flight(sorted, &game.mobs, game.tick, i);
    }
}

// the great tree goes on to the top of the view until its root is out of it
fn add_giants(sorted: *Sorted, cam: [2]f32, view: [2]f32) void {
    const bottom: i32 = @intFromFloat(@floor(cam[1] + view[1]));
    for (game_overworld.built.rising) |giant| {
        const foot: f32 = @floatFromInt(giant.foot - giant.step);
        if (foot >= cam[1] + view[1]) continue;
        var parts: [most_giant_parts]layout.Sprite = undefined;
        const n = things.rise(giant, @intFromFloat(@floor(cam[1])), &parts);
        for (parts[0..n]) |part| {
            if (!cull.casts_in(part, cam, view)) continue;
            const lowest: i32 = @intFromFloat(cull.bottom(part));
            const trunk = giant_shade.trunk(part, giant.foot, giant.foot - lowest, bottom);
            sorted.add_keyed(trunk, @floatFromInt(giant.foot));
        }
    }
}

fn add_fireflies(
    sorted: *Sorted,
    hour: f32,
    tick: u32,
    look: GameView,
    cam: [2]f32,
    view: [2]f32,
) void {
    var flies: [world_night.max_fireflies][2]f32 = undefined;
    for (world_night.fireflies(hour, tick, look, cam, view, &flies)) |fly| {
        sorted.add(cell.sprite(fly[0], fly[1], prop.things.firefly, 1, 1));
    }
}

fn merge_world(
    out: []layout.Sprite,
    sorted: *const Sorted,
    tick: u32,
    wetness: f32,
    wade: world_flora.Wade,
    him: @Vector(2, i32),
    rain_amount: f32,
    cam: [2]f32,
    view: [2]f32,
) usize {
    var n: usize = 0;
    var next_sorted: usize = 0;
    const built = game_overworld.built;
    const flats = cull.band(built.flats, cam, view, cull.flat_reach, tallest_flat);
    for ([_][]const layout.Sprite{ flats, built.decks }) |list| for (list) |placed_prop| {
        if (n == out.len) break;
        if (!cull.flat_casts_in(placed_prop, cam, view)) continue;
        out[n] = placed_prop;
        n += 1;
    };
    var plants: [woods.most_plants]woods.Item = undefined;
    const seen: woods.Rect = .of_view(cam, view, .{ 0, 0 });
    for (woods.plants(&game_overworld.grids.woods, seen, &plants)) |plant| {
        if (n == out.len) break;
        out[n] = woods.sprite(plant);
        n += 1;
    }
    for (sorted.ground[0..@min(sorted.n_ground, out.len - n)]) |sprite| {
        out[n] = sprite;
        n += 1;
    }

    n += rain.splashes(out[n..], rain_amount, tick, cam, view);
    n += rain.puddles(out[n..], wetness, cam, view);

    var room: WorldStand.Room = undefined;
    var standing: WorldStand = .over(&room, wade, him, cam, view);
    while (standing.next()) |one| {
        while (next_sorted < sorted.n and n < out.len and
            sorted.items[next_sorted].key <= one.key)
        {
            out[n] = sorted.items[next_sorted].s;
            n += 1;
            next_sorted += 1;
        }
        if (n == out.len) break;
        out[n] = one.sprite;
        n += 1;
    }

    while (next_sorted < sorted.n and n < out.len) : (next_sorted += 1) {
        out[n] = sorted.items[next_sorted].s;
        n += 1;
    }
    return n;
}

// the cliffs' sides away from the sun
fn shaded_rims(hour: f32) []const layout.Sprite {
    const is_west = lighting.sun_shadow(hour)[0] < 0;
    return if (is_west) game_overworld.built.rims_west else game_overworld.built.rims_east;
}

fn add_blocks(
    out: []layout.Sprite,
    blocks: []const layout.Sprite,
    cam: [2]f32,
    view: [2]f32,
) usize {
    var n: usize = 0;
    for (blocks) |block| {
        if (n == out.len) break;
        if (!cull.block_casts_in(block, cam, view)) continue;
        out[n] = block;
        n += 1;
    }
    return n;
}

fn add_markers(
    out: []layout.Sprite,
    the_mobs: *const Mobs,
    tick: u32,
    cam: [2]f32,
    view: [2]f32,
) usize {
    var n: usize = 0;
    for (0..the_mobs.n) |i| {
        if (n == out.len or the_mobs.kind[i] != .tripod) continue;
        const marker = view_mob_tripod.marker(the_mobs, i, cam, view, tick) orelse continue;
        out[n] = marker;
        n += 1;
    }
    return n;
}

test "props just outside the view stay in the list for their sun shadows" {
    var game = Game.init();
    var buf: [2048]layout.Sprite = undefined;
    const view = [2]f32{ 329, 180 };
    const cam = camera.corner(&game.player, .{}, view);
    var off_screen: usize = 0;
    for (sprites(&buf, &game, .{}, cam, view, &.{}, &.{})) |sprite| {
        if (@as(layout.Size, @bitCast(sprite.size)).screen) continue;
        try std.testing.expect(cull.casts_in(sprite, cam, view));
        off_screen += @intFromBool(!cull.visible(sprite, cam, view));
    }
    try std.testing.expect(off_screen > 0);
}

test "sprites: nothing is cut in the gun's biggest burst, in a storm, over what burns" {
    const t = std.testing;
    const test_gun = @import("../system/weapon/test_gun.zig");
    const placed = @import("../system/weapon/test_wheel.zig").placed;
    const list = try t.allocator.alloc(layout.Sprite, layout.max_sprites);
    defer t.allocator.free(list);
    var game = test_gun.gunner(3);
    game.weather_forced = .{ .kind = .storm, .strength = 1 };
    placed(&game, .crab, 4, .{ .{ 24, 0 }, .{ -24, 4 }, .{ 0, 20 }, .{ 0, -20 } });
    for (0..4) |i| game.mobs.hp[i] = 60_000;
    const view = [2]f32{ 427, 240 };
    const room = list.len - max_ui - fight_glove.cut_in_most;
    var most: usize = 0;
    for (0..220) |tick| {
        test_gun.ticks(&game, if (tick < 100) test_gun.heavy else .empty, 1);
        const cam = camera.corner(&game.player, .{}, view);
        const drawn = sprites(list, &game, .{}, cam, view, &.{}, &.{});
        var world_part: usize = 0;
        for (drawn) |sprite| {
            world_part += @intFromBool(!@as(layout.Size, @bitCast(sprite.size)).screen);
        }
        most = @max(most, world_part);
        try t.expect(@as(layout.Size, @bitCast(drawn[drawn.len - 1].size)).screen);
    }
    errdefer std.debug.print("most {d}\n", .{most});
    // the room it had as a ubo, 4096, cut him out of this very frame
    try t.expect(most > 4096 and most < room);
}

test "sprites: nothing is cut as the anchor springs out of the black among foes, in a storm" {
    const t = std.testing;
    const test_anchor_drawn = @import("form/pirate/test_anchor_drawn.zig");
    const list = try t.allocator.alloc(layout.Sprite, layout.max_sprites);
    defer t.allocator.free(list);
    var game = test_anchor_drawn.sailor(3, .right);
    game.weather_forced = .{ .kind = .storm, .strength = 1 };
    test_anchor_drawn.springs(&game, 5);
    const view = [2]f32{ 427, 240 };
    const room = list.len - max_ui - fight_glove.cut_in_most;
    const cam = camera.corner(&game.player, .{}, view);
    var world_part: usize = 0;
    const drawn = sprites(list, &game, .{}, cam, view, &.{}, &.{});
    for (drawn) |sprite| {
        world_part += @intFromBool(!@as(layout.Size, @bitCast(sprite.size)).screen);
    }
    errdefer std.debug.print("{d}\n", .{world_part});
    try t.expect(world_part > view_form_pirate_anchor.max_sprites / 2 and world_part < room);
    try t.expect(@as(layout.Size, @bitCast(drawn[drawn.len - 1].size)).screen);
}

test "sprites: nothing is cut as twelve foes are shot under the skull, in a storm" {
    const t = std.testing;
    const test_cutlass_drawn = @import("form/pirate/test_cutlass_drawn.zig");
    const list = try t.allocator.alloc(layout.Sprite, layout.max_sprites);
    defer t.allocator.free(list);
    var game = test_cutlass_drawn.thief(3, .right);
    game.weather_forced = .{ .kind = .storm, .strength = 1 };
    test_cutlass_drawn.bursts(&game, 12);
    const view = [2]f32{ 427, 240 };
    const room = list.len - max_ui - fight_glove.cut_in_most;
    const cam = camera.corner(&game.player, .{}, view);
    var world_part: usize = 0;
    const drawn = sprites(list, &game, .{}, cam, view, &.{}, &.{});
    for (drawn) |sprite| {
        world_part += @intFromBool(!@as(layout.Size, @bitCast(sprite.size)).screen);
    }
    errdefer std.debug.print("{d}\n", .{world_part});
    try t.expect(world_part > view_form_pirate_cutlass.max_sprites / 2 and world_part < room);
    try t.expect(@as(layout.Size, @bitCast(drawn[drawn.len - 1].size)).screen);
}

test "sprites: nothing is cut in his ship's last salvo among ten foes, in a storm" {
    const t = std.testing;
    const test_captain_drawn = @import("form/pirate/test_captain_drawn.zig");
    const list = try t.allocator.alloc(layout.Sprite, layout.max_sprites);
    defer t.allocator.free(list);
    var game = test_captain_drawn.captain_of(3, .right);
    game.weather_forced = .{ .kind = .storm, .strength = 1 };
    test_captain_drawn.last_salvo(&game, 32);
    const view = [2]f32{ 427, 240 };
    const room = list.len - max_ui - fight_glove.cut_in_most;
    const cam = camera.corner(&game.player, .{}, view);
    var world_part: usize = 0;
    const drawn = sprites(list, &game, .{}, cam, view, &.{}, &.{});
    for (drawn) |sprite| {
        world_part += @intFromBool(!@as(layout.Size, @bitCast(sprite.size)).screen);
    }
    errdefer std.debug.print("{d}\n", .{world_part});
    try t.expect(world_part > view_form_pirate_captain.max_sprites / 2 and world_part < room);
    try t.expect(@as(layout.Size, @bitCast(drawn[drawn.len - 1].size)).screen);
}

test "camera clamps and centers" {
    const t = std.testing;
    const map_w: i32 = world_grid.w * layout.tile_px;
    try t.expectEqual([2]i32{ 0, 0 }, game_overworld.camera(.{ 10, 10 }, .{ 320, 180 }));
    try t.expectEqual(
        [2]i32{ map_w - 320, 0 },
        game_overworld.camera(.{ map_w, 0 }, .{ 320, 180 }),
    );
    const view = [2]i32{ 320, 180 };
    try t.expectEqual([2]i32{ 500 - 160, 400 - 90 }, game_overworld.camera(.{ 500, 400 }, view));
    try t.expectEqual(
        -500,
        game_overworld.camera(.{ 0, 0 }, .{ map_w + 1000, 180 })[0],
    );
}

// a calm scene has no flat sprite drawn after the ground part (particles, rain, leaves): one
// there is ground drawn out of order
fn expect_ground_first(
    list: []const layout.Sprite,
) !struct { flats: usize, world_part: usize } {
    var world_part: usize = 0;
    for (list) |sprite| {
        const size: layout.Size = @bitCast(sprite.size);
        if (size.screen) break;
        world_part += 1;
    }
    var flats: usize = 0;
    while (flats < world_part and cull.is_flat(list[flats])) flats += 1;
    try std.testing.expect(flats > 0);
    for (list[flats..world_part]) |sprite| try std.testing.expect(!cull.is_flat(sprite));
    return .{ .flats = flats, .world_part = world_part };
}

test "sprites: flat ground first, standing back to front, the hud last" {
    var game = Game.init();
    const test_util = @import("../system/test_util.zig");
    test_util.feet_at(&game, test_util.by_well());
    // a weapon drawn by rule goes under his own key, not its runs' feet
    game.player.weapon = .glowy;
    game.weather_forced = .{};
    var buf: [2048]layout.Sprite = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = camera.corner(&game.player, .{}, view);
    const list = sprites(&buf, &game, .{}, cam, view, &.{}, &.{});
    const order = try expect_ground_first(list);
    const flats, const world_part = .{ order.flats, order.world_part };
    const hearts = game.skilltree.max_health / hp.heart;
    const hud_count = hearts + 6 * ui_hud.bar_pieces(game.skilltree.vessel) + 4 +
        prop.items.pips.len;
    try std.testing.expectEqual(list.len - hud_count, world_part);
    for (flats + 1..world_part) |i|
        try std.testing.expect(cull.feet(list[i - 1]) <= cull.feet(list[i]));
}

test "sprites: a kite in the cast reach keeps its shadow and wire dots in the order" {
    var game = Game.init();
    game.weather_forced = .{};
    const kite_at = for (game_overworld.built.mob_kinds, 0..) |kind, i| {
        if (kind == .kite) break game.mobs.middle(i);
    } else return error.NoKite;
    game.player.place(kite_at + fixed.from_px(.{ 20, -26 }));
    var buf: [2048]layout.Sprite = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = camera.corner(&game.player, .{}, view);
    const list = sprites(&buf, &game, .{}, cam, view, &.{}, &.{});
    const flats = (try expect_ground_first(list)).flats;
    const wire: layout.Cell = @bitCast(game_fx_particle.shape_cell(.dot, .snow, false));
    var wire_dots: usize = 0;
    for (list[0..flats]) |sprite| {
        const sheet_cell: layout.Cell = @bitCast(sprite.cell);
        const wire_cell = sheet_cell.tx == wire.tx and sheet_cell.ty == wire.ty;
        wire_dots += @intFromBool(cull.is_flat(sprite) and wire_cell);
    }
    try std.testing.expect(wire_dots > 0);
}

test "particles draw with the world, keyed by their ground y, inside the view" {
    var game = Game.init();
    game.weather_forced = .{};
    game.teleport(24, 30);
    var run: input_control.Actions = .empty;
    run.insert(.right);
    run.insert(.run);
    for (0..40) |_| game.step(run);
    try std.testing.expect(game.parts.n > 0);
    var buf: [2048]layout.Sprite = undefined;
    const view = [2]f32{ 320, 180 };
    const cam = camera.corner(&game.player, .{}, view);
    var drawn: usize = 0;
    for (sprites(&buf, &game, .{}, cam, view, &.{}, &.{})) |sprite| {
        const sheet_cell: layout.Cell = @bitCast(sprite.cell);
        const size: layout.Size = @bitCast(sprite.size);
        if (sheet_cell.ty < 6 or sheet_cell.ty > 9 or size.screen) continue;
        drawn += 1;
    }
    try std.testing.expect(drawn > 0);
}

test {
    _ = view_world_cloud;
    _ = skilltree_menu;
    _ = binder;
    _ = view_mob;
    _ = fight_shield;
    _ = @import("form.zig");
    _ = fight;
    _ = light;
}

/// focused on the player, shaken by hits
pub fn frame_cam(
    the_player: *const Player,
    juice: *const Juice,
    look: GameView,
    view: [2]f32,
) [2]f32 {
    const still = camera.corner(the_player, look, view);
    const jolt = shake(juice);
    return .{ still[0] + jolt[0], still[1] + jolt[1] };
}

/// the frame the renderer draws: the sky's and the weather's light, the given sprites and
/// lights, the effect switches
pub fn frame(
    game: *const Game,
    cam: [2]f32,
    sprite_list: []const layout.Sprite,
    light_list: []const layout.Light,
    fx: Fx,
) draw.Frame {
    const sky = game.weather_now();
    const day = .{ lighting.ambient(game.hour()), lighting.sun(game.hour()) };
    const lit = weather.light(sky, game.tick, day[0], day[1]);
    // the full count's cut in dims the world under its banner: no sun (by day a ramp step down,
    // the mockup's dark palette), no lamps
    const dimmed = game.runs.glove.cut_in;
    return .{
        .cam = cam,
        .time = game.tick,
        .palette = &palette.rgb,
        .ramps = &base_sheet.ramps,
        .glow = base_sheet.glow_mask,
        .warm = &base_sheet.warm,
        .clear_color = @backingInt(palette.Color.ink),
        .sprites = sprite_list,
        .ambient = lit.sky,
        .sun = if (fx.sun and !dimmed) lit.sun else .{ 0, 0, 0 },
        .sun_shadow = lighting.sun_shadow(game.hour()),
        .lights = if (dimmed) &.{} else light_list,
        .shadows = fx.shadows,
        .normals = fx.normals,
        .clouds = fx.clouds,
        .wind = fx.wind,
        .impact = fx.impact and game.juice.impact > 0,
        .fog = sky.of(.fog),
        .gust = sky.gusts(),
        .veil = game.juice.focus.veil(game.tick),
        .gloom = game.runs.lure.gloom.shown(),
        .tide = Wet.level(&game.counters),
    };
}

/// the render effects a frame shows, all on in play (ctl fx switches them)
pub const Fx = struct {
    shadows: bool = true,
    normals: bool = true,
    sun: bool = true,
    clouds: bool = true,
    wind: bool = true,
    // impact frames on big hits (off for photosensitive players and frame tests)
    impact: bool = true,
};
