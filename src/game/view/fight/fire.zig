//! Back To Ashes drawn: its fire circle of flames round the player, each flickering out of step

const fixed = @import("engine:fixed.zig");
const FightSeen = @import("Seen.zig");
const Sorted = @import("engine:Sorted.zig");
const art_fx = @import("../../art/fx.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const Fire = @import("../../system/weapon/Fire.zig");

const circle_frame_ticks = 4;
// px from a flame cell's top down to its foot
const flame_foot = 14;

pub fn add(sorted: *Sorted, seen: FightSeen) void {
    const circle = &seen.runs.fire;
    if (!circle.on) return;
    const feet = fixed.to_float(fixed.middle(seen.player.feet()));
    for (Fire.flames(circle, feet), 0..) |flame, index| {
        const frame = art_fx.flame[(seen.tick / circle_frame_ticks + index) % art_fx.flame.len];
        const sprite = cell.sprite(
            @round(flame[0] - layout.tile_px / 2),
            @round(flame[1] - flame_foot),
            frame,
            1,
            1,
        );
        sorted.add_keyed(sprite, flame[1]);
    }
}

pub fn hand(_: *Sorted, _: FightSeen, _: layout.Sprite, _: f32) bool {
    return false;
}
