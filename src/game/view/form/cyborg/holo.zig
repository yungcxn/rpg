//! the wall of light in the wood as drawn: its two posts, the light between them, its shine

const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");
const daylight = @import("engine:daylight.zig");
const Game = @import("../../../Game.zig");
const Layer = @import("../../fight/Layer.zig");
const art_form_cyborg_holo = @import("../../../art/form/cyborg/holo.zig");
const Holo = @import("../../../system/form/cyborg/Holo.zig");

/// both posts, the light at its fullest
pub const max_sprites = 1400;

// px round it that any of it reaches
const wide = 40;
const above = 60;
// before the trees beside it, under all who stand south of it
const in_front = 7;

const foot: [2]f64 = .{ Holo.foot[0], Holo.foot[1] };

pub fn add(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    const x: f32 = @as(f32, Holo.foot[0]) - cam[0];
    const y: f32 = @as(f32, Holo.foot[1]) - cam[1];
    if (x < -wide or x > view[0] + wide or y < -wide or y > view[1] + above) return;
    const look = game.holo.look();
    var layer: Layer = undefined;
    layer.begin(cam);
    art_form_cyborg_holo.light(layer.pen(), foot, &look);
    art_form_cyborg_holo.posts(layer.pen(), foot, look.knows, look.clock);
    layer.put(sorted, @floatCast(foot[1] + in_front));
}

const shine_radius = 30;
const shine_color = 0x9060d0;

pub fn light(sun: [3]f32) layout.Light {
    return .{
        .x = Holo.foot[0],
        .y = Holo.foot[1],
        .radius = shine_radius,
        .color = daylight.by_night(shine_color, sun),
        .height = art_form_cyborg_holo.high / 2,
    };
}

test {
    _ = @import("test_holo_drawn.zig");
}
