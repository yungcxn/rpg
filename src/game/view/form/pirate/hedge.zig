//! the hedge of dead arms as drawn: the holes they grow out of, each arm in its row, who hails

const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const Layer = @import("../../fight/Layer.zig");
const grave_hole = @import("../../../art/form/pirate/hedge/grave_hole.zig");
const crew_weapon = @import("../../../art/form/pirate/flag/crew_weapon.zig");
const Scratch = @import("../../../art/form/cyborg/Scratch.zig");
const Hedge = @import("../../../system/form/pirate/Hedge.zig");
const Hail = @import("../../../system/form/pirate/Hedge/Hail.zig");

/// twelve arms gone for him, their holes, the one who hails
pub const max_sprites = 2000;

// what is torn open in the turf lies under all who stand near
const under_all = 60;
// px round it that any of it reaches
const wide = 80;
const high = 60;

const foot: [2]f64 = .{ Hedge.foot[0], Hedge.foot[1] };

pub fn add(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    const x: f32 = @as(f32, Hedge.foot[0]) - cam[0];
    const y: f32 = @as(f32, Hedge.foot[1]) - cam[1];
    if (x < -wide or x > view[0] + wide or y < -high or y > view[1] + high) return;
    const hedge = &game.hedge;
    var layer: Layer = undefined;
    var scratch: Scratch = undefined;
    const hailing = hedge.hail.shown();

    layer.begin(cam);
    for (&hedge.arms.all) |*arm| arm.hole(layer.lit_pen(), foot);
    if (hailing) |one| {
        const man = who(one);
        grave_hole.draw(layer.lit_pen(), .{ Hail.at[0], Hail.at[1] }, one.hole);
        if (man) |stands| crew_weapon.shade(layer.pen(), stands);
    }
    layer.put(sorted, @floatCast(foot[1] - under_all));

    for (&hedge.arms.all) |*arm| {
        layer.begin(cam);
        arm.draw(layer.lit_pen(), &scratch, foot, hedge.clock);
        layer.put(sorted, @as(f32, @floatCast(foot[1] + arm.root[1])) + arm.before);
    }
    if (hailing) |one| if (who(one)) |man| {
        layer.begin(cam);
        crew_weapon.draw(layer.pen(), &scratch, man);
        layer.put(sorted, Hail.at[1]);
    };
}

fn who(one: Hail.Shown) ?crew_weapon.Man {
    return .{
        .who = .pike,
        .level = 2,
        .move = .hail,
        .frame = one.frame orelse return null,
        .feet = .{ Hail.at[0], Hail.at[1] },
        .left = true,
        .climbed = one.climbed,
    };
}

test {
    _ = @import("test_hedge_drawn.zig");
}
