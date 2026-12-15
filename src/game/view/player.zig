//! the player as sprites: body, vampire eyes, sword overlay, held lantern, carried thing, wading

const std = @import("std");
const overworld = @import("../overworld.zig");
const Game = @import("../Game.zig");
const View = @import("../View.zig");
const Player = @import("../Player.zig");
const world_flora = @import("../world/flora.zig");
const EngineSorted = @import("engine:Sorted.zig");
const key_bias = @import("key_bias.zig");
const fight = @import("fight.zig");
const FightSeen = @import("fight/Seen.zig");
const fight_blade = @import("fight/blade.zig");
const systems_world_lantern = @import("../systems/world/lantern.zig");
const player_carry = @import("player/carry.zig");
const fight_rewind = @import("fight/rewind.zig");
const player_vampire = @import("player/vampire.zig");
const art_forms_cyborg = @import("../art/forms/cyborg.zig");
const art_props = @import("../art/props.zig");
const engine_cull = @import("engine:cull.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const CardsWorn = @import("../cards/Worn.zig");
const world_grid = @import("../world/grid.zig");
const player_look = @import("../player/look.zig");

const blink_ticks = 4;
const Stance = struct { figure: engine_shaders_layout.Sprite, feet_key: f32 };

fn stance(player: *const Player, look: View) Stance {
    const on_ground = player_look.sprite_at(player, look.draw_t);
    var figure = on_ground;
    figure.y -= player.hop_lift();
    return .{ .figure = figure, .feet_key = engine_cull.bottom(on_ground) };
}

const behind_player = 0.01;

// the dash's afterimages as picked: tinted silhouettes of the lean where the body was, drawn
// between ticks like the body; the dither that thins the older ones is baked in their cells
fn add_afterimages(sorted: *EngineSorted, player: *const Player, draw_t: f32, feet_key: f32) void {
    if (player.form != .cyborg) return;
    var found: [Player.trail_ticks / Player.trail_gap]@Vector(2, f32) = undefined;
    const width = art_forms_cyborg.afterimage_w;
    const centered = @as(f32, @floatFromInt(width - 1)) * engine_shaders_layout.tile_px / 2;
    for (player.afterimages(&found, draw_t), 0..) |was, i| {
        const cell = art_forms_cyborg.afterimage(player.dir, i);
        const ghost = engine_sheet_cell.sprite(
            was[0] - centered,
            was[1] - engine_shaders_layout.tile_px,
            cell,
            width,
            width,
        );
        const age: f32 = @floatFromInt(i + 1);
        const key = feet_key + was[1] - player.pos[1] - behind_player * age;
        sorted.add_keyed(ghost, key);
    }
}

pub fn add(sorted: *EngineSorted, game: *const Game, look: View, seen: FightSeen) world_flora.Wade {
    const here = stance(&game.player, look);
    const figure = here.figure;
    const feet_key = here.feet_key;
    // the hurt blink stops with the world: the body rides the rewind seen
    const blinked = game.vitals.hurt_cool > 0 and game.vitals.hurt_cool / blink_ticks % 2 == 1;
    const shown = !blinked or game.worn.rewind.holding();
    const wade = CardsWorn.wade(&game.player);

    if (wade.kind != .none) {
        sorted.add_keyed(world_flora.parted(wade), feet_key + key_bias.wade_back);
        const body: engine_shaders_layout.Size = @bitCast(figure.size);
        const player = &game.player;
        const stepping = player.mode == .walk or player.mode == .run;
        const half_steps = player_look.frame(player) * 2 / player_look.strip(player).frames % 2;
        const rustle: u1 = if (stepping) @intCast(half_steps) else 0;
        if (shown) for (0..body.w) |object| {
            const x = figure.x + @as(f32, @floatFromInt(object * engine_shaders_layout.tile_px));
            const front = world_flora.front(wade, x, feet_key, rustle);
            sorted.add_keyed(front, feet_key + key_bias.wade_front);
        };
    }

    if (game.worn.soul.shown()) |soul| sorted.add_keyed(soul, engine_cull.bottom(soul));
    fight_rewind.add(sorted, &game.worn.rewind, look.draw_t);
    if (shown) {
        add_afterimages(sorted, &game.player, look.draw_t, feet_key);
        const body = player_carry.body(
            &game.player,
            &game.carry,
            figure,
        ) orelse player_look.drawn(&game.player, figure);
        sorted.add_keyed(body, feet_key);
        player_vampire.add(sorted, game, body, feet_key);
        const dir = player_look.shown_dir(&game.player);
        const side = dir == .left or dir == .right;
        const wound = game.player.swing_phase() == 0;
        const behind = dir == .up or (wound and switch (player_look.pose(&game.player).wound) {
            .side => side,
            .before => false,
            .behind => true,
        });
        const blade_key = feet_key + if (behind) key_bias.sword_behind else key_bias.sword_front;
        const claimed = fight.hand(sorted, seen, figure, blade_key);
        if (!claimed) if (fight_blade.held(&game.player, seen.blade_look, figure)) |blade| {
            sorted.add_keyed(blade, blade_key);
            const glint = fight_blade.charge_glint(&game.player, seen.blade_look, figure);
            if (glint) |lit| sorted.add_keyed(lit, blade_key);
        };
        if (fight_blade.off_hand(&game.player, seen.blade_look, figure)) |blade| {
            const far = game.player.dir != .down;
            const bias = if (far) key_bias.sword_behind else key_bias.sword_front;
            sorted.add_keyed(blade, feet_key + bias);
        }
        if (systems_world_lantern.held(
            &game.player,
            &game.inventory,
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

pub fn add_ripple(sorted: *EngineSorted, player: *const Player, look: View) void {
    const figure = stance(player, look).figure;
    const feet_box = player.feet();
    const max_tile = [2]f32{ world_grid.w - 1, world_grid.h - 1 };
    const middle = [2]f32{ feet_box[0] + feet_box[2] / 2, feet_box[1] + feet_box[3] / 2 };
    const feet_tile = [2]usize{
        @intFromFloat(std.math.clamp(middle[0] / engine_shaders_layout.tile_px, 0, max_tile[0])),
        @intFromFloat(std.math.clamp(middle[1] / engine_shaders_layout.tile_px, 0, max_tile[1])),
    };
    const wading = overworld.baked.shallow[feet_tile[1] * world_grid.w + feet_tile[0]];

    if (wading and player.ledge_hop == null) {
        const ripple = engine_sheet_cell.sprite(
            figure.x,
            figure.y + engine_shaders_layout.tile_px,
            art_props.objects.ripple,
            1,
            1,
        );
        sorted.add_keyed(ripple, stance(player, look).feet_key + key_bias.ripple);
    }
}

test {
    _ = fight_rewind;
    _ = fight_blade;
}
