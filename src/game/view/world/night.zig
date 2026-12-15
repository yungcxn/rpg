//! the night: fireflies, the lit window glass and the colours of lamps and windows
const View = @import("../../View.zig");
const world_lighting = @import("../../world/lighting.zig");
const engine_cull = @import("engine:cull.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const overworld = @import("../../overworld.zig");

pub const max_fireflies = 8;

// the fireflies' own night: world_lighting.is_night differs on some ticks (checked over every tick
// 2026-12-11), so these bounds stay
const night_from = 20.5;
const night_to = 5;

const firefly_fade_below = -0.4;
const firefly_fade_rate = 1.3;
const firefly_fade_phase = 2.1;

const firefly_drift_rate = [2]f32{ 0.6, 0.9 };
const firefly_drift_phase = [2]f32{ 1.7, 2.3 };
const firefly_drift = [2]f32{ 14, 8 };

pub const firefly_glow_dy = 1;
pub const firefly_light_radius = 14;
pub const firefly_color = 0x9c8a30;
pub const firefly_height = 12;

pub const lamp_light_radius = 60;
pub const lamp_color = 0xffb060;
pub const window_color = 0xffd070;
const glass_from = 0x80;

pub fn fireflies(hour: f32, tick: u32, look: View, out: *[max_fireflies][2]f32) [][2]f32 {
    if (hour < night_from and hour >= night_to) return out[0..0];
    const ticks = @as(f32, @floatFromInt(tick)) + look.world_t;
    const seconds = ticks / engine_shaders_layout.ticks_per_second;
    var n: usize = 0;
    const flies = overworld.baked.fireflies;
    for (flies[0..@min(flies.len, max_fireflies)], 0..) |spot, i| {
        const index: f32 = @floatFromInt(i);
        const fade = @sin(seconds * firefly_fade_rate + index * firefly_fade_phase);
        if (fade < firefly_fade_below) continue;
        const drift_x = @sin(seconds * firefly_drift_rate[0] + index * firefly_drift_phase[0]);
        const drift_y = @sin(seconds * firefly_drift_rate[1] + index * firefly_drift_phase[1]);
        out[n] = .{ spot[0] + drift_x * firefly_drift[0], spot[1] + drift_y * firefly_drift[1] };
        n += 1;
    }

    return out[0..n];
}

pub fn window_glass(
    out: []engine_shaders_layout.Sprite,
    hour: f32,
    cam: [2]f32,
    view: [2]f32,
) usize {
    if (world_lighting.by_night(0xff, hour) < glass_from) return 0;
    var n: usize = 0;
    for (overworld.baked.houses) |house| for (house.windows) |window| {
        if (window.tiles == 0) continue;
        const x = house.at[0] + @as(f32, @floatFromInt(window.x));
        const y = house.at[1] + @as(f32, @floatFromInt(window.y));
        const cell = engine_sheet_cell.glowing(engine_sheet_cell.at(window.tx, window.ty));
        const sprite =
            engine_sheet_cell.flat(engine_sheet_cell.sprite(x, y, cell, 1, window.tiles));
        if (!engine_cull.visible(sprite, cam, view)) continue;
        if (n == out.len) return n;
        out[n] = sprite;
        n += 1;
    };

    return n;
}
