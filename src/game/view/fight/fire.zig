//! Back To Ashes drawn: its fire circle of flames round the player, each flickering out of step

const engine_fixed = @import("engine:fixed.zig");
const Seen = @import("Seen.zig");
const EngineSorted = @import("engine:Sorted.zig");
const art_fx = @import("../../art/fx.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const SystemWeaponFire = @import("../../system/weapon/Fire.zig");

const circle_frame_ticks = 4;
// px from a flame cell's top down to its foot
const flame_foot = 14;

pub fn add(sorted: *EngineSorted, seen: Seen) void {
    const circle = &seen.runs.fire;
    if (!circle.on) return;
    const feet = engine_fixed.to_float(engine_fixed.middle(seen.player.feet()));
    for (SystemWeaponFire.flames(circle, feet), 0..) |flame, index| {
        const frame = art_fx.flame[(seen.tick / circle_frame_ticks + index) % art_fx.flame.len];
        const sprite = engine_sheet_cell.sprite(
            @round(flame[0] - engine_shader_layout.tile_px / 2),
            @round(flame[1] - flame_foot),
            frame,
            1,
            1,
        );
        sorted.add_keyed(sprite, flame[1]);
    }
}

pub fn hand(_: *EngineSorted, _: Seen, _: engine_shader_layout.Sprite, _: f32) bool {
    return false;
}
