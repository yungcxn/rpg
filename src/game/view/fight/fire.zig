//! Back To Ashes as drawn: its fire circle, a ring of flames standing on the ground round the
// player, each flickering out of step, sorted with what stands near it

const Seen = @import("Seen.zig");
const EngineSorted = @import("engine:Sorted.zig");
const art_fx = @import("../../art/fx.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const SystemsWeaponsFire = @import("../../systems/weapons/Fire.zig");

const circle_frame_ticks = 4;
// px from a flame cell's top down to its foot
const flame_foot = 14;

pub fn add(sorted: *EngineSorted, seen: Seen) void {
    const circle = &seen.runs.fire;
    if (!circle.on) return;
    for (SystemsWeaponsFire.flames(circle, seen.player.feet_middle()), 0..) |flame, index| {
        const frame = art_fx.flame[(seen.tick / circle_frame_ticks + index) % art_fx.flame.len];
        const sprite = engine_sheet_cell.sprite(
            @round(flame[0] - engine_shaders_layout.tile_px / 2),
            @round(flame[1] - flame_foot),
            frame,
            1,
            1,
        );
        sorted.add_keyed(sprite, flame[1]);
    }
}

pub fn hand(_: *EngineSorted, _: Seen, _: engine_shaders_layout.Sprite, _: f32) bool {
    return false;
}
