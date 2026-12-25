//! the fire of his boots on the world: the torn ground, the flames, how a foe catches from it

const daylight = @import("engine:daylight.zig");
const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");
const Game = @import("../../Game.zig");
const Layer = @import("../fight/Layer.zig");
const Tongues = @import("../../art/fx/Tongues.zig");
const art_player_boot_fire = @import("../../art/player/boot_fire.zig");
const BootFire = @import("../../system/player/BootFire.zig");
const fixed = @import("engine:fixed.zig");

/// the most sprites a frame: three fires standing, the ground of all
pub const max_sprites = 4000;

const under_all = 10_000;
const light_color = 0xffa040;
// the grass behind the fire, the fire, a foe it jumps on
const behind = -5;
const before = 2;
const over_foe = 3;

pub fn add(sorted: *Sorted, game: *const Game, cam: [2]f32) void {
    const boots = &game.boots;
    var layer: Layer = undefined;
    var tongues: Tongues = undefined;

    layer.begin(cam);
    for (&boots.strikes) |*strike| {
        const drawn = strike.drawn(game.tick) orelse continue;
        const glows = drawn.frame < art_player_boot_fire.life + 20;
        const pen = if (glows) layer.pen() else layer.lit_pen();
        art_player_boot_fire.ground(pen, .{ strike.at[0], strike.at[1] }, drawn);
    }
    layer.put(sorted, cam[1] - under_all);

    for (&boots.strikes) |*strike| {
        const drawn = strike.drawn(game.tick) orelse continue;
        const at = [2]f64{ strike.at[0], strike.at[1] };
        layer.begin(cam);
        art_player_boot_fire.grass(layer.lit_pen(), at, drawn, .behind);
        layer.put(sorted, strike.at[1] + behind);
        layer.begin(cam);
        art_player_boot_fire.grass(layer.lit_pen(), at, drawn, .before);
        art_player_boot_fire.flames(layer.pen(), at, drawn, &tongues);
        layer.put(sorted, strike.at[1] + before);
    }

    for (&boots.catches) |*one| {
        if (!one.live) continue;
        const frame = (game.tick -| one.tick) / BootFire.frame_ticks;
        if (frame >= art_player_boot_fire.sickle_frames) continue;
        const mob = game.mobs.drawn_middle(one.mob);
        const ground = fixed.float_of(game.mobs.foot_y(one.mob));
        const at = [2]f64{ @round(fixed.float_of(mob[0])), @round(ground) };
        layer.begin(cam);
        if (one.through) {
            art_player_boot_fire.sickle(layer.pen(), at, .{ one.way[0], one.way[1] }, frame);
        } else if (frame < art_player_boot_fire.jump_frames) {
            art_player_boot_fire.jump(layer.pen(), at, .{ one.from[0], one.from[1] }, frame);
        }
        layer.put(sorted, ground + over_foe);
    }
}

/// the grass round each fire by night
pub fn lights(game: *const Game, sun: [3]f32, out: []layout.Light) usize {
    var n: usize = 0;
    const color = daylight.by_night(light_color, sun);
    if (color == 0) return 0;
    for (&game.boots.strikes) |*strike| {
        const drawn = strike.drawn(game.tick) orelse continue;
        const radius = drawn.light();
        if (radius < 3 or n == out.len) continue;
        out[n] = .{
            .x = strike.at[0],
            .y = strike.at[1] - 2,
            .radius = @floatCast(radius),
            .color = color,
            .height = 8,
        };
        n += 1;
    }
    return n;
}
