//! the stress load (ctl stress): extra sprites and lights spread over the view, for perf runs

const std = @import("std");
const art_ground = @import("../art/ground.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");

pub const Stress = struct {
    sprites: u32 = 0,
    lights: u32 = 0,
};

const spacing = 8;
const light_radius = 48;
const light_color = 0x604830;
const walk = [2]f32{ 97, 61 };

/// `count` sunflowers on an 8 px grid over the view
pub fn sprites(
    out: []engine_shaders_layout.Sprite,
    count: u32,
    cam: [2]f32,
    view: [2]f32,
) []engine_shaders_layout.Sprite {
    var n: usize = 0;
    const cols: u32 = @max(1, @as(u32, @intFromFloat(view[0])) / spacing);
    for (0..count) |i| {
        if (n == out.len) break;
        const index: u32 = @intCast(i);
        const x: f32 = @floatFromInt(index % cols * spacing);
        const y: f32 = @floatFromInt(index / cols * spacing);
        out[n] = engine_sheet_cell.sprite(
            cam[0] + x,
            cam[1] + @mod(y, view[1]),
            art_ground.props.sunflower,
            1,
            2,
        );
        n += 1;
    }
    return out[0..n];
}

/// `count` lights walked over the view after the frame's own, up to the cap
pub fn lights(out: []engine_shaders_layout.Light, count: u32, cam: [2]f32, view: [2]f32) usize {
    var n: usize = 0;
    for (0..count) |i| {
        if (n == out.len) break;
        const step: f32 = @floatFromInt(i);
        out[n] = .{
            .x = cam[0] + @mod(step * walk[0], view[0]),
            .y = cam[1] + @mod(step * walk[1], view[1]),
            .radius = light_radius,
            .color = light_color,
        };
        n += 1;
    }
    return n;
}

test "stress sprites go before the hud, stress lights fill up to the cap" {
    const Game = @import("../Game.zig");
    const overworld = @import("../overworld.zig");
    const view_scene = @import("../view/scene.zig");
    const view_camera = @import("../view/camera.zig");
    const view_world_lights = @import("../view/world/lights.zig");
    const game = Game.init();
    const view = [2]f32{ 427, 180 };
    const cam = overworld.camera(view_camera.focus(&game.player, .{}), view);
    var sprite_buf: [2048]engine_shaders_layout.Sprite = undefined;
    var load_buf: [100]engine_shaders_layout.Sprite = undefined;
    const plain = view_scene.sprites(&sprite_buf, &game, .{}, cam, view, &.{}, &.{}).len;
    const load = sprites(&load_buf, 100, cam, view);
    const loaded = view_scene.sprites(&sprite_buf, &game, .{}, cam, view, &.{}, load);
    try std.testing.expectEqual(plain + 100, loaded.len);
    const last: engine_shaders_layout.Size = @bitCast(loaded[loaded.len - 1].size);
    try std.testing.expect(last.screen);
    var light_buf: [engine_shaders_layout.max_lights]engine_shaders_layout.Light = undefined;
    const own = view_world_lights.lights(&light_buf, &game, .{}, cam, view);
    const more = lights(light_buf[own.len..], 99, cam, view);
    try std.testing.expectEqual(engine_shaders_layout.max_lights, own.len + more);
}
