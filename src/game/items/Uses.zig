//! the held consumables laid on the ground: the flares burning, the bait
// (their use and burn down: systems/world/uses.zig)

const catalog = @import("catalog.zig");
const EntitiesStatus = @import("../entities/Status.zig");
const engine = @import("engine");

const Uses = @This();

const max_flares = 4;
pub const flare_light: catalog.Light = .{ .radius = 80, .color = 0xff3820 };
pub const flare_height = 5;
// the bait's annoying stacks drop one by one on the status clock; how wide it is to a blow
pub const bait_stack_ticks = EntitiesStatus.rules.get(.annoying).ticks;
const bait_box_px = 6;

pub const Spot = struct {
    at: @Vector(2, f32) = .{ 0, 0 },
    left: u16 = 0,

    pub fn live(self: Spot) bool {
        return self.left > 0;
    }
};

flares: engine.Pool(Spot, max_flares) = .{},
bait: Spot = .{},

/// the bait's annoying stacks: full when laid, one fewer each stack's time, none once gone
pub fn bait_stacks(self: *const Uses) u3 {
    return @intCast((self.bait.left + bait_stack_ticks - 1) / bait_stack_ticks);
}

pub fn bait_box(self: *const Uses) [4]f32 {
    const half = bait_box_px / 2;
    return .{ self.bait.at[0] - half, self.bait.at[1] - half, bait_box_px, bait_box_px };
}
