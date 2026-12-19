//! the player as sprites: body, its form's own, sword overlay, held lantern, carried thing, wading

const engine_fixed = @import("engine:fixed.zig");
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
const system_world_lantern = @import("../system/world/lantern.zig");
const player_carry = @import("player/carry.zig");
const fight_rewind = @import("fight/rewind.zig");
const form = @import("form.zig");
const art_prop = @import("../art/prop.zig");
const engine_cull = @import("engine:cull.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const CardWorn = @import("../card/Worn.zig");
const world_grid = @import("../world/grid.zig");
const player_look = @import("../player/look.zig");

const blink_ticks = 4;
const Stance = struct { figure: engine_shader_layout.Sprite, feet_key: f32 };

fn stance(player: *const Player, look: View) Stance {
    const on_ground = player_look.sprite_at(player, look.draw_t);
    var figure = on_ground;
    figure.y -= player.hop_lift();
    return .{ .figure = figure, .feet_key = engine_cull.bottom(on_ground) };
}

pub fn add(sorted: *EngineSorted, game: *const Game, look: View, seen: FightSeen) world_flora.Wade {
    const here = stance(&game.player, look);
    const figure = here.figure;
    const feet_key = here.feet_key;
    // the hurt blink stops with the world: the body rides the rewind seen
    const blinked = game.vitals.hurt_cool > 0 and game.vitals.hurt_cool / blink_ticks % 2 == 1;
    const shown = !blinked or game.worn.rewind.holding();
    const wade = CardWorn.wade(&game.player);

    if (wade.kind != .none) {
        sorted.add_keyed(world_flora.parted(wade), feet_key + key_bias.wade_back);
        const body: engine_shader_layout.Size = @bitCast(figure.size);
        const player = &game.player;
        const stepping = player.mode == .walk or player.mode == .run;
        const half_steps = player_look.frame(player) * 2 / player_look.strip(player).frames % 2;
        const rustle: u1 = if (stepping) @intCast(half_steps) else 0;
        if (shown) for (0..body.w) |object| {
            const x = figure.x + @as(f32, @floatFromInt(object * engine_shader_layout.tile_px));
            const front = world_flora.front(wade, x, feet_key, rustle);
            sorted.add_keyed(front, feet_key + key_bias.wade_front);
        };
    }

    if (game.worn.soul.shown()) |soul| sorted.add_keyed(soul, engine_cull.bottom(soul));
    fight_rewind.add(sorted, &game.worn.rewind, look.draw_t);
    if (shown) {
        const body = player_carry.body(
            &game.player,
            &game.carry,
            figure,
        ) orelse player_look.drawn(&game.player, figure);
        sorted.add_keyed(body, feet_key);
        form.add(sorted, game, look.draw_t, body, feet_key);
        const dir = player_look.shown_dir(&game.player);
        const side = dir == .left or dir == .right;
        const wound_up = game.player.swing_phase() == 0;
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
        if (fight_blade.off_hand(&game.player, seen.blade_look, figure)) |blade| {
            const far = game.player.dir != .down;
            const bias = if (far) key_bias.sword_behind else key_bias.sword_front;
            sorted.add_keyed(blade, feet_key + bias);
        }
        if (system_world_lantern.held(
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
    const max_tile = [2]f32{ world_grid.w - 1, world_grid.h - 1 };
    const middle = engine_fixed.to_float(engine_fixed.middle(player.feet()));
    const feet_tile = [2]usize{
        @intFromFloat(std.math.clamp(middle[0] / engine_shader_layout.tile_px, 0, max_tile[0])),
        @intFromFloat(std.math.clamp(middle[1] / engine_shader_layout.tile_px, 0, max_tile[1])),
    };
    const wading = overworld.baked.shallow[feet_tile[1] * world_grid.w + feet_tile[0]];

    if (wading and player.ledge_hop == null) {
        const ripple = engine_sheet_cell.sprite(
            figure.x,
            figure.y + engine_shader_layout.tile_px,
            art_prop.objects.ripple,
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
