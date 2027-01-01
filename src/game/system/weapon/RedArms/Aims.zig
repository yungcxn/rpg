//! whom his arms strike, and all his limbs moved on by a tick

const Aims = @This();

/// before him, behind him
foes: [2]?Target = @splat(null),
/// their middles, px from his feet, heights up; they stay where the blow met them
places: [2]?[2]f64 = @splat(null),

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Posts = @import("Posts.zig");
const Target = @import("Target.zig");
const Scene = @import("../../Scene.zig");
const Player = @import("../../../Player.zig");
const alien_arms = @import("../../../fight/form/alien/arms.zig");
const AlienRig = @import("../../../art/form/alien/Rig.zig");
const stored = @import("../../../art/base/stored.zig");
const player_look = @import("../../../player/look.zig");
const player_form_alien = @import("../../../player/form/alien.zig");

/// px a foe may still come nearer before the blow is there
const may_come = 6;
/// ticks a blow taken keeps his fire out
const out_for = 9;

/// as a light begins: the nearest on each side of him its blow will meet
pub fn pick(self: *Aims, scene: Scene) void {
    const player = scene.player;
    const feet = player.feet_middle();
    const ahead: @Vector(2, f32) = @floatFromInt(player.dir.way());
    const both = player.move == alien_arms.twin;
    const reach = alien_arms.reach[player.gain] + may_come;
    const box = alien_arms.box_of(
        .{ .ahead = reach, .back = if (both) reach else 0 },
        fixed.px(feet),
        player.dir,
    );
    var least: [2]f32 = @splat(std.math.floatMax(f32));
    self.* = .{};
    for (0..scene.mobs.n + 1) |n| {
        const foe: Target = if (n == scene.mobs.n) .dummy else .of(n);
        if (!foe.there(scene) or !fixed.overlaps(box, foe.body(scene))) continue;
        const off = fixed.to_float(foe.middle(scene) - feet);
        const along = @reduce(.Add, @as(@Vector(2, f32), off) * ahead);
        const side: usize = @intFromBool(along < 0);
        if ((side == 1 and !both) or @abs(along) >= least[side]) continue;
        least[side] = @abs(along);
        self.foes[side] = foe;
    }
}

pub fn move(self: *Aims, scene: Scene, rig: *AlienRig, posts: *const Posts) void {
    const player = scene.player;
    const shown = player_form_alien.shown(player);
    const feet = stored.stand(player_look.sprite_at(player, 1));
    const strikes = player.mode == .attack and alien_arms.lashes(player.move);
    if (!strikes) self.* = .{};
    if (strikes and !alien_arms.is_over(player.move, player.mode_ticks, player.gain)) {
        for (&self.places, self.foes) |*place, slot| if (slot) |foe| if (foe.there(scene)) {
            const at = fixed.to_float(foe.middle(scene));
            place.* = .{ at[0] - feet[0], feet[1] - at[1] };
        };
    }
    var given: AlienRig.Given = .{
        .now = shown.limbs(shown.at),
        .strip = shown.strip.first,
        .at = shown.at,
        .level = shown.level,
        .flip = player.dir == .left,
        .moved = fixed.to_float(player.pos - player.prev_pos),
        .stands = switch (player.mode) {
            .walk, .run, .roll => false,
            .idle, .attack, .swap, .morph => true,
        },
        .foes = self.places,
        .holder = holder(player, shown),
    };
    for (&given.lashes, posts.blows) |*lash, slot| if (slot) |blow| {
        lash.* = lash_of(scene, feet, blow);
    };
    rig.step(&given);
}

fn holder(player: *const Player, shown: player_form_alien.Shown) ?u8 {
    if (player.flinching() and player.reeled <= out_for) return null;
    const own = shown.limbs(shown.at).fire() orelse return null;
    // the strips have him rest with it in the first arm
    const rests = switch (player.mode) {
        .idle, .walk, .run, .swap => true,
        .attack, .roll, .morph => false,
    };
    return if (rests and player.alien.coal.second) 2 else own;
}

fn lash_of(scene: Scene, feet: [2]f32, blow: Posts.Blow) AlienRig.Lash {
    const x = fixed.to_float(blow.foe.middle(scene))[0] - feet[0];
    const ground, const middle = blow.foe.foot(scene);
    const inside = blow.foe.half(scene) - 3;
    return .{
        .on = .{ if (x > 0) x - inside else x + inside, ground + 1 - feet[1] },
        // he is about twice as high as his middle
        .up = 2 * middle * 0.7,
        .ticks = blow.ticks,
    };
}
