//! the dragon as drawn: his coat of the hour, the other half of his wings, the stars of dusk

const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../Game.zig");
const Player = @import("../../Player.zig");
const stored = @import("../../art/base/stored.zig");
const dragon_pack = @import("../../art/form/dragon/pack.zig");
const player_look = @import("../../player/look.zig");
const player_form_dragon = @import("../../player/form/dragon.zig");
const lighting = @import("../../world/lighting.zig");
const view_form_wolf = @import("wolf.zig");
const stars = @import("dragon/stars.zig");

pub const max_sprites = stars.max_sprites + dragon_pack.most_pairs;

// the coat whose px are the most: what the stars change of it are the fewest runs
fn coat_of(night: f32) dragon_pack.Coat {
    return if (night < 0.6) .day else .night;
}

/// his body where the figure `placed` stands
pub fn body(player: *const Player, placed: layout.Sprite, hour: f32) layout.Sprite {
    const night = lighting.night_share(hour);
    const drawn = player_form_dragon.sprite(player, placed, coat_of(night));
    return view_form_wolf.by_night(drawn, hour);
}

pub fn add(
    sorted: *Sorted,
    game: *const Game,
    draw_t: f32,
    _: layout.Sprite,
    feet_key: f32,
) void {
    const player = &game.player;
    if (player.drawn_id() != .dragon) return;
    const hour = game.hour();
    const night = lighting.night_share(hour);
    const frame = player_form_dragon.shown(player).frame();
    const feet = stored.stand(player_look.sprite_at(player, draw_t));
    const flip = player_form_dragon.flips(player);
    const coat = coat_of(night);
    var room: [dragon_pack.most_pairs]dragon_pack.Pair = undefined;
    const pairs = dragon_pack.pairs(frame, &room);
    for (pairs[1..]) |wing| {
        const piece = switch (coat) {
            .day => wing.day,
            .night => wing.night,
        };
        const drawn = player_form_dragon.placed_piece(piece, feet, frame.lift, flip);
        sorted.add_keyed(view_form_wolf.by_night(drawn, hour), feet_key);
    }
    if (night <= 0 or night >= 1) return;
    var fields: stars.Fields = undefined;
    fields.draw(frame, night, game.tick);
    stars.add(sorted, pairs, &fields, coat, .{
        .feet = feet,
        .lift = frame.lift,
        .flip = flip,
        .key = feet_key + over_him,
    });
}
const over_him = 0.01;

pub fn light(_: *const Player, _: [3]f32, _: layout.Sprite) ?layout.Light {
    return null;
}

test {
    _ = @import("test_dragon.zig");
}
