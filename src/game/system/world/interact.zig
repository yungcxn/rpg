//! what is in the player's reach: interactables, pickups and their use
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../overworld.zig");
const Player = @import("../../Player.zig");
const Progress = @import("../../entity/Progress.zig");
const Talk = @import("../../ui/dialogue/Talk.zig");
const Scene = @import("../Scene.zig");
const layout = @import("engine:shader/layout.zig");
const interactable = @import("../../entity/interactable.zig");
const reaction = @import("../../ui/dialogue/reaction.zig");
const Onlooker = @import("../../entity/Onlooker.zig");
pub const talk_reach_px = 12;
const well_reach_px = 40;

pub fn feet_and_reach(player: *const Player) [2]@Vector(2, f32) {
    const dir = player.dir.ahead();
    const mid = fixed.to_float(player.feet_middle());
    return .{ mid, .{ mid[0] + dir[0] * talk_reach_px, mid[1] + dir[1] * talk_reach_px } };
}

/// the whole px a hand reaches ahead of the feet
pub fn reach_px(player: *const Player) @Vector(2, i32) {
    const reach = player.dir.way() * @as(@Vector(2, i32), @splat(talk_reach_px));
    return fixed.px(player.feet_middle() + fixed.from_px(reach));
}

/// the whole px `at` inside the tile whose corner is the whole px `corner`
pub fn on_tile(at: @Vector(2, i32), corner: [2]i32) bool {
    const tile = layout.tile_px;
    return fixed.overlaps(.{ corner[0], corner[1], tile, tile }, .{ at[0], at[1], 1, 1 });
}

pub fn in_tile(point: @Vector(2, f32), top_left: @Vector(2, f32)) bool {
    return point[0] >= top_left[0] and point[0] < top_left[0] + layout.tile_px and
        point[1] >= top_left[1] and point[1] < top_left[1] + layout.tile_px;
}

pub fn can_talk(player: *const Player) bool {
    const princess = game_overworld.built.princess;
    return in_tile(
        feet_and_reach(player)[1],
        .{ princess[0], princess[1] + layout.tile_px },
    );
}

// one path for every speaker: the words for the player's form, a gift handed over once
pub fn talk_to(scene: Scene, talk: *?Talk, who: Onlooker.Person) void {
    const response = reaction.reaction(who, scene.player.form);
    talk.* = .{ .said = .{ .reply = .{ .who = who, .form = scene.player.form } } };
    const gift = response.gift orelse return;
    if (scene.progress.gifts.contains(who) or !scene.inventory.add(gift, 1)) return;
    scene.progress.gifts.insert(who);
    scene.sounds.insert(.pickup);
}

pub fn pickup_in_reach(player: *const Player, progress: *const Progress) ?usize {
    const at = feet_and_reach(player);
    for (game_overworld.built.pickup_pos, 0..) |spot, i| {
        if (progress.taken.isSet(i)) continue;
        if (in_tile(at[0], spot) or in_tile(at[1], spot)) return i;
    }
    return null;
}

pub fn interactable_in_reach(player: *const Player) ?usize {
    const ahead = reach_px(player);
    for (
        game_overworld.built.interactable_pos,
        game_overworld.built.interactable_kind,
        0..,
    ) |spot, kind, i| {
        const foot = interactable.foot(kind, spot);
        if (fixed.overlaps(foot, .{ ahead[0], ahead[1], 1, 1 })) return i;
    }
    return null;
}

pub fn use_interactable(scene: Scene, talk: *?Talk, i: usize) void {
    const map = &game_overworld.built;
    const placed: interactable.Placed = .of(
        map.interactable_kind[i],
        map.interactable_arg[i],
    );
    switch (placed) {
        .sign => |text| {
            talk.* = .{ .said = .{ .sign = text } };
            scene.sounds.insert(.page);
        },
        .chest => |apples| if (!scene.progress.used.isSet(i) and
            scene.inventory.add(.apple, apples))
        {
            scene.progress.used.set(i);
            scene.sounds.insert(.pickup);
        },
        .well => |text| {
            scene.vitals.health = scene.skilltree.max_health;
            talk.* = .{ .said = .{ .sign = text } };
            scene.sounds.insert(.bucket);
        },
        .dish, .door => |text| {
            talk.* = .{ .said = .{ .sign = text } };
            scene.sounds.insert(.page);
        },
        .vending => if (!scene.progress.used.isSet(i) and scene.inventory.add(.soda, 1)) {
            scene.progress.used.set(i);
            scene.sounds.insert(.clunk);
        } else {
            talk_to(scene, talk, .vending);
            scene.sounds.insert(.clunk);
        },
    }
}

/// a well within reach of the feet: the binder lets cards be changed there
pub fn near_well(player: *const Player) bool {
    const feet = player.feet_middle();
    for (
        game_overworld.built.interactable_pos,
        game_overworld.built.interactable_kind,
    ) |pos, kind| {
        if (kind != .well) continue;
        const well = fixed.middle(interactable.foot(kind, pos));
        if (fixed.within(feet, well, well_reach_px * fixed.one)) return true;
    }
    return false;
}
