//! the player as sprites: body, its form's own, sword overlay, held lantern, carried thing, wading

const fixed = @import("engine:fixed.zig");
const Wet = @import("../overworld/Wet.zig");
const Game = @import("../Game.zig");
const GameView = @import("../View.zig");
const Player = @import("../Player.zig");
const mist_step = @import("form/vampire/mist_step.zig");
const lighting = @import("../world/lighting.zig");
const world_flora = @import("../world/flora.zig");
const Sorted = @import("engine:Sorted.zig");
const key_bias = @import("key_bias.zig");
const fight = @import("fight.zig");
const FightSeen = @import("fight/Seen.zig");
const fight_blade = @import("fight/blade.zig");
const in_hand = @import("fight/in_hand.zig");
const fight_dreck = @import("fight/dreck.zig");
const view_fight_status = @import("fight/status.zig");
const lantern = @import("../system/world/lantern.zig");
const player_carry = @import("player/carry.zig");
const rise = @import("player/rise.zig");
const rewind = @import("fight/rewind.zig");
const view_form = @import("form.zig");
const view_form_wolf = @import("form/wolf.zig");
const view_form_pirate_under = @import("form/pirate/under.zig");
const view_form_dragon = @import("form/dragon.zig");
const furnace = @import("form/cyborg/furnace.zig");
const prop = @import("../art/prop.zig");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const Worn = @import("../card/Worn.zig");
const player_look = @import("../player/look.zig");
const blink = @import("blink.zig");

const Stance = struct { figure: layout.Sprite, feet_key: f32 };

fn stance(player: *const Player, look: GameView) Stance {
    const on_ground = player_look.sprite_at(player, look.draw_t);
    // his shadow stays on the ground he is over
    const figure = cell.off_ground(on_ground, player.hop_lift());
    const clings = player.mode == .attack and player.niche.clings;
    const over: f32 = if (clings) key_bias.clinging else 0;
    return .{ .figure = figure, .feet_key = cull.bottom(on_ground) + over };
}

pub fn add(sorted: *Sorted, game: *const Game, look: GameView, seen: FightSeen) world_flora.Wade {
    const here = stance(&game.player, look);
    const figure = here.figure;
    const feet_key = here.feet_key;
    const shown = !blink.off(game);
    const wade = Worn.wade(&game.player);

    if (wade.kind != .none) {
        sorted.add_keyed(world_flora.parted(wade), feet_key + key_bias.wade_back);
        const body: layout.Size = @bitCast(figure.size);
        const player = &game.player;
        const stepping = player.mode == .walk or player.mode == .run;
        const rustle: u1 = if (stepping) player_look.stride_half(player) else 0;
        if (shown) for (0..body.w) |object| {
            const x = figure.x + @as(f32, @floatFromInt(object * layout.tile_px));
            const front = world_flora.front(wade, x, feet_key, rustle);
            sorted.add_keyed(front, feet_key + key_bias.wade_front);
        };
    }

    if (game.worn.soul.shown()) |soul| sorted.add_keyed(soul, cull.bottom(soul));
    rewind.add(sorted, &game.worn.rewind, look.draw_t);
    view_form.add_field(sorted, game);
    if (shown) {
        const carried = player_carry.body(&game.player, &game.carry, figure);
        const body = carried orelse
            coated(&game.player, figure, game.hour());
        const rising = rise.add(sorted, game, figure, feet_key, seen.cam);
        const gone = game.player.niche.gone or game.player.arms.deep > 0 or rising or
            view_form_pirate_under.body(sorted, game, figure, feet_key, seen.cam);
        const bodied = !gone and mist_step.whole(&game.player);
        const tinted = view_fight_status.tinted(&game.statuses, game.tick, .player, .none, body);
        if (bodied and !fight_dreck.add_leaned(sorted, &game.player, figure, feet_key)) {
            sorted.add_keyed(tinted, feet_key);
        }
        if (bodied and carried == null) {
            const shown_cell = player_look.shown_cell(&game.player);
            furnace.add(sorted, game, shown_cell, figure, feet_key + key_bias.lit);
        }
        view_fight_status.add_player(sorted, &game.statuses, game.tick, body, feet_key);
        const bow_light = player_look.glow(&game.player, figure);
        if (bow_light) |light| sorted.add_keyed(light, feet_key + key_bias.lit);
        view_form.add(sorted, game, look.draw_t, body, feet_key);
        const dir = player_look.shown_dir(&game.player);
        const side = dir == .left or dir == .right;
        // out of a move the last move's spec is stale: no wind up holds a blade behind
        const wound_up = game.player.mode == .attack and game.player.swing_phase() == 0;
        const blade_behind = switch (player_look.pose(&game.player).blade_side) {
            .side => side,
            .before => false,
            .behind => true,
        };
        const behind = dir == .up or (wound_up and blade_behind);
        const blade_key = feet_key + if (behind) key_bias.sword_behind else key_bias.sword_front;
        const claimed = fight.hand(sorted, seen, figure, blade_key);
        if (!claimed) if (fight_blade.held(&game.player, seen.blade_look, figure)) |blade| {
            sorted.add_keyed(blade, blade_key);
            const glint = fight_blade.charge_glint(&game.player, seen.blade_look, figure);
            if (glint) |lit| sorted.add_keyed(lit, blade_key);
        };
        in_hand.add(sorted, seen, figure, feet_key);
        if (fight_blade.off_hand(&game.player, seen.blade_look, figure)) |blade| {
            const far = game.player.dir != .down;
            const bias = if (far) key_bias.sword_behind else key_bias.sword_front;
            sorted.add_keyed(blade, feet_key + bias);
        }
        if (lantern.held(
            &game.player,
            &game.inventory,
            &game.lamp,
            figure,
        )) |lamp| sorted.add(lamp);
        if (game.carry.held) |object| player_carry.add_object(
            sorted,
            &game.player,
            &game.carry,
            figure,
            feet_key,
            object,
        );
    }

    return wade;
}

// the vampire's violet night coat dithered in as the night comes, in its own colours whatever the
// light (lit, the night turned it all ink); the change and a blow's flash stay in the light
fn coated(player: *const Player, figure: layout.Sprite, hour: f32) layout.Sprite {
    if (player.drawn_id() == .dragon) return view_form_dragon.body(player, figure, hour);
    const body = player_look.drawn(player, figure);
    if (player.drawn_id() == .wolf) return view_form_wolf.by_night(body, hour);
    if (player.drawn_id() != .vampire) return body;
    const day = 1 - lighting.night_share(hour);
    var coat: layout.Cell = @bitCast(body.cell);
    coat.ticks = @intFromFloat(@round(day * layout.mix_whole));
    const in_light = coat.ticks == layout.mix_whole or player.mode == .morph or player.flinching();
    var out = if (in_light) body else cell.unlit(body);
    out.cell = @bitCast(coat);
    return out;
}

pub fn add_ripple(sorted: *Sorted, player: *const Player, wet: Wet, look: GameView) void {
    const figure = stance(player, look).figure;
    const middle = fixed.px(fixed.middle(player.feet()));
    const wading = wet.is_water(middle);

    if (wading and player.ledge_hop == null) {
        const ripple = cell.sprite(
            figure.x,
            figure.y + layout.tile_px,
            prop.objects.ripple,
            1,
            1,
        );
        sorted.add_keyed(ripple, stance(player, look).feet_key + key_bias.ripple);
    }
}

test {
    _ = rewind;
    _ = fight_blade;
}
