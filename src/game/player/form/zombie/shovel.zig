//! the zombie with his shovel: the picture of him, and the shovel's own on the same tick

const form_pack = @import("form_pack");
const Player = @import("../../../Player.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const zombie_spade_places = @import("../../../art/form/zombie/spade_places.zig");
const fight_form_zombie = @import("../../../fight/form/zombie.zig");
const fight_form_zombie_shovel = @import("../../../fight/form/zombie/shovel.zig");
const player_form_zombie = @import("../zombie.zig");

const Tables = zombie_pack.Tables;
pub const Body = fight_form_zombie_shovel.Strips;
pub const Spade = fight_form_zombie_shovel.Spade;
const Shown = player_form_zombie.Shown;

/// the shovel as it is drawn on a tick
pub const Held = struct {
    level: u2,
    flip: bool,
    strip: form_pack.Strip,
    at: u8,

    pub fn frame(self: Held) *const Tables.Frame {
        return &Tables.frames[self.strip.first + self.at];
    }

    /// which of its level's frames it is
    pub fn nth(self: Held) usize {
        return self.strip.first + self.at - player_form_zombie.first_of(Spade, self.level);
    }

    pub fn blade(self: Held) *const zombie_spade_places.Blade {
        return zombie_spade_places.blade(self.level, self.nth());
    }
};

const Pose = fight_form_zombie_shovel.Pose;

/// the shovel's own level
pub fn level_of(player: *const Player) u2 {
    return @max(1, player.zombie.held.levels.get(.shovel));
}

/// he turns with it: the picture of a place round him, whichever way he looks
pub fn whirling(player: *const Player) bool {
    return pose_of(player).move == .spin;
}

/// the way he looks in the picture shown: as he turns he looks after the blade
pub fn looks(player: *const Player) form_pack.Facing {
    return if (whirling(player)) looks_at(place(player)) else player_form_zombie.facing(player);
}

/// a place round him, 36 to a round from his right on, clockwise: how he looks after it
pub fn looks_at(at: u8) form_pack.Facing {
    return switch (at) {
        0...4, 32...35 => .right,
        5...13 => .down,
        14...22 => .right,
        else => .up,
    };
}

/// that picture is of him looking left
pub fn looks_left(player: *const Player) bool {
    return if (whirling(player)) is_left(place(player)) else player.dir == .left;
}

pub fn is_left(at: u8) bool {
    return at >= 14 and at <= 22;
}

fn place(player: *const Player) u8 {
    return fight_form_zombie_shovel.place(player.dir, player.mode_ticks);
}

fn pose_of(player: *const Player) Pose {
    // his crows have it: it hangs as at rest, whatever he does
    if (player.fighter() != .shovel) return looped(.idle, player.mode_ticks);
    if (player.grip != null) return .{ .move = .hurt, .tick = 0 };
    return switch (player.mode) {
        .attack => fight_form_zombie_shovel.pose(player.move, player.mode_ticks, player.dir),
        .walk => looped(.walk, player.mode_ticks),
        .run => runs: {
            const into = fight_form_zombie_shovel.ticks_of(.run_in);
            if (player.mode_ticks < into) break :runs .{
                .move = .run_in,
                .tick = player.mode_ticks,
            };
            break :runs looped(.run, player.mode_ticks - into);
        },
        .roll => if (player.mode_ticks < fight_form_zombie.lurch.falls)
            .{ .move = .dash, .tick = player.mode_ticks }
        else
            .{ .move = .land, .tick = player.mode_ticks - fight_form_zombie.lurch.falls },
        .idle, .swap, .morph => stands(player),
    };
}

// what brought him to a stand plays out as long as he then stands
fn stands(player: *const Player) Pose {
    const ticks_of = fight_form_zombie_shovel.ticks_of;
    const risen = @as(u32, player.since_roll) + fight_form_zombie.lurch.rises;
    if (risen < ticks_of(.land)) return .{ .move = .land, .tick = risen };
    const since_struck = player.zombie.since_struck;
    if (since_struck < ticks_of(.hurt)) return .{ .move = .hurt, .tick = since_struck };
    const halting = player.zombie.halts and player.since_run <= ticks_of(.run_out);
    if (halting) return .{ .move = .run_out, .tick = player.since_run -| 1 };
    return looped(if (player.tired) .tired else .idle, player.mode_ticks);
}

fn looped(move: Body.Move, ticks: u32) Pose {
    // floats: the release lib takes no runtime integer divide, exact for every u32 of ticks
    const length: f64 = @floatFromInt(fight_form_zombie_shovel.ticks_of(move));
    const all: f64 = @floatFromInt(ticks);
    return .{ .move = move, .tick = @intFromFloat(all - @floor(all / length) * length) };
}

pub fn shown(player: *const Player) Shown {
    const pose = pose_of(player);
    const own = player_form_zombie.body_level(player);
    const side = side_of(player, pose);
    const strip = Body.strip(pose.move, own, side);
    return .{
        .move = null,
        .sheet = .shovel,
        .level = own,
        .facing = side,
        .strip = strip,
        .at = Tables.frame_at(strip, pose.tick),
        .tick = pose.tick,
    };
}

/// the shovel beside `shown`, on the same tick
pub fn held(player: *const Player) Held {
    const pose = pose_of(player);
    const own = level_of(player);
    const strip = Spade.strip(
        fight_form_zombie_shovel.spade_of(pose.move),
        own,
        side_of(player, pose),
    );
    return .{
        .level = own,
        .flip = flips(player),
        .strip = strip,
        .at = Tables.frame_at(strip, pose.tick),
    };
}

/// the pictures are turned over: the whirl's are drawn all the way round
pub fn flips(player: *const Player) bool {
    return player.dir == .left and !whirling(player);
}

fn side_of(player: *const Player, pose: Pose) form_pack.Facing {
    return if (pose.move == .spin) .right else player_form_zombie.facing(player);
}
