//! the night: fireflies and the colour of the lamps
const GameView = @import("../../View.zig");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");
const meadow = @import("../../world/meadow.zig");
const game_overworld = @import("../../overworld.zig");

pub const max_fireflies = 24;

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

/// those round the view, each at its spot by hash
pub fn fireflies(
    hour: f32,
    tick: u32,
    look: GameView,
    cam: [2]f32,
    view: [2]f32,
    out: *[max_fireflies][2]f32,
) [][2]f32 {
    if (hour < night_from and hour >= night_to) return out[0..0];
    const ticks = @as(f32, @floatFromInt(tick)) + look.world_t;
    const seconds = ticks / layout.ticks_per_second;
    // one whose spot lies outside may drift in
    const reach = [2]f32{
        firefly_light_radius + firefly_drift[0],
        firefly_light_radius + firefly_drift[1],
    };
    var n: usize = 0;
    var spots: meadow.Iterator = .over(
        game_overworld.meadow_ground(),
        .{ cam[0] - reach[0], cam[1] - reach[1] },
        .{ cam[0] + view[0] + reach[0], cam[1] + view[1] + reach[1] },
    );
    while (spots.next()) |spot| {
        if (n == out.len) break;
        const index: f32 = @floatFromInt(spot.seed >> 28);
        const fade = @sin(seconds * firefly_fade_rate + index * firefly_fade_phase);
        if (fade < firefly_fade_below) continue;
        const drift_x = @sin(seconds * firefly_drift_rate[0] + index * firefly_drift_phase[0]);
        const drift_y = @sin(seconds * firefly_drift_rate[1] + index * firefly_drift_phase[1]);
        const at = [2]f32{
            spot.at[0] + drift_x * firefly_drift[0],
            spot.at[1] + drift_y * firefly_drift[1],
        };
        if (!cull.near(at[0], at[1], firefly_light_radius, cam, view)) continue;
        out[n] = at;
        n += 1;
    }

    return out[0..n];
}
