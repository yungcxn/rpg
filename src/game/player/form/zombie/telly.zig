//! the zombie with his old screen: the picture of him, and the screen's own on the same tick

const form_pack = @import("form_pack");
const Player = @import("../../../Player.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const zombie_tube_places = @import("../../../art/form/zombie/tube_places.zig");
const fight_form_zombie = @import("../../../fight/form/zombie.zig");
const fight_form_zombie_telly = @import("../../../fight/form/zombie/telly.zig");
const player_form_zombie = @import("../zombie.zig");

const Tables = zombie_pack.Tables;
pub const Body = fight_form_zombie_telly.Strips;
pub const Tube = fight_form_zombie_telly.Tube;
const Shown = player_form_zombie.Shown;
const Pose = fight_form_zombie_telly.Pose;

/// the screen as it is drawn on a tick
pub const Held = struct {
    level: u2,
    flip: bool,
    move: Tube.Move,
    strip: form_pack.Strip,
    at: u8,

    pub fn frame(self: Held) *const Tables.Frame {
        return &Tables.frames[self.strip.first + self.at];
    }

    /// where it and its glass are
    pub fn set(self: Held) *const zombie_tube_places.Set {
        const first = player_form_zombie.first_of(Tube, self.level);
        return zombie_tube_places.set(self.level, self.strip.first + self.at - first);
    }
};

/// the screen's own level
pub fn level_of(player: *const Player) u2 {
    return @max(1, player.zombie.held.levels.get(.telly));
}

pub fn state_of(player: *const Player) fight_form_zombie_telly.State {
    return .{
        .gain = level_of(player) - 1,
        .cable = player.zombie.cable,
        .back = player.zombie.swung_back,
        .dir = player.dir,
        .held = player.niche.held_ticks,
        .walks = player.niche.run_ticks,
    };
}

/// it goes round him and he looks after it: the picture of a place, whichever way he looks
pub fn whirling(player: *const Player) bool {
    const his = player.fighter() == .telly and player.mode == .attack;
    return his and player.move == fight_form_zombie_telly.whirls;
}

/// the place it is at round him
pub fn place(player: *const Player) u8 {
    const state = state_of(player);
    return fight_form_zombie_telly.place(state.dir, state.back, player.mode_ticks, state.gain);
}

/// the way he looks in the picture shown
pub fn looks(player: *const Player) form_pack.Facing {
    if (!whirling(player)) return player_form_zombie.facing(player);
    return switch (place(player)) {
        0...4, 32...35 => .right,
        5...13 => .down,
        14...22 => .right,
        else => .up,
    };
}

/// that picture is of him looking left
pub fn looks_left(player: *const Player) bool {
    if (!whirling(player)) return player.dir == .left;
    return switch (place(player)) {
        14...22 => true,
        else => false,
    };
}

/// the pictures are turned over: those of it going round are drawn all the way
pub fn flips(player: *const Player) bool {
    return player.dir == .left and !whirling(player);
}

fn pose_of(player: *const Player) Pose {
    const hangs = level_of(player) == 1;
    const same = fight_form_zombie_telly.same;
    // his crows have it: it hangs as at rest, whatever he does
    if (player.fighter() != .telly) return looped(if (hangs) .idle1 else .idle2, player.mode_ticks);
    return switch (player.mode) {
        .attack => fight_form_zombie_telly.pose(player.move, player.mode_ticks, state_of(player)),
        .walk => looped(if (hangs) .walk1 else .walk2, player.mode_ticks),
        .run => looped(if (hangs) .run1 else .run2, player.mode_ticks),
        .roll => if (player.mode_ticks < fight_form_zombie.lurch.falls)
            same(if (hangs) .dash1 else .dash2, player.mode_ticks)
        else
            same(if (hangs) .land1 else .land2, player.mode_ticks - fight_form_zombie.lurch.falls),
        .idle, .swap, .morph => stands(player, hangs),
    };
}

// what brought him to a stand plays out as long as he then stands
fn stands(player: *const Player, hangs: bool) Pose {
    const land: Body.Move = if (hangs) .land1 else .land2;
    const risen = @as(u32, player.since_roll) + fight_form_zombie.lurch.rises;
    if (risen < fight_form_zombie_telly.ticks_of(
        land,
    )) return fight_form_zombie_telly.same(land, risen);
    const gain = level_of(player) - 1;
    const home = fight_form_zombie_telly.homeward(player.zombie.left, gain, player.mode_ticks);
    if (home) |pose| return pose;
    if (player.tired) return looped(.tired, player.mode_ticks);
    return looped(if (hangs) .idle1 else .idle2, player.mode_ticks);
}

fn looped(move: Body.Move, ticks: u32) Pose {
    // floats: the release lib takes no runtime integer divide, exact for every u32 of ticks
    const length: f64 = @floatFromInt(fight_form_zombie_telly.ticks_of(move));
    const all: f64 = @floatFromInt(ticks);
    const tick: u32 = @intFromFloat(all - @floor(all / length) * length);
    return fight_form_zombie_telly.same(move, tick);
}

/// null: a blow met him where he stood, he shows it as he does without it
pub fn shown(player: *const Player) ?Shown {
    const calm = switch (player.mode) {
        .idle, .swap, .morph => player.zombie.left == .carried,
        .walk, .run, .roll, .attack => false,
    };
    const lies = @as(u32, player.since_roll) + fight_form_zombie.lurch.rises <
        fight_form_zombie_telly.ticks_of(.land1);
    const hurts = player.zombie.since_struck < player_form_zombie.hurt_ticks(player);
    if (calm and hurts and !lies) return null;
    const pose = pose_of(player);
    const own = player_form_zombie.body_level(player);
    const side = side_of(player, pose);
    const strip = Body.strip(pose.move, own, side);
    return .{
        .move = null,
        .sheet = .telly,
        .level = own,
        .facing = side,
        .strip = strip,
        .at = Tables.frame_at(strip, pose.tick),
        .tick = pose.tick,
    };
}

/// the screen beside `shown`, on the same tick
pub fn held(player: *const Player) Held {
    const pose = pose_of(player);
    const own = level_of(player);
    const strip = Tube.strip(pose.tube, own, side_of(player, pose));
    return .{
        .level = own,
        .flip = flips(player),
        .move = pose.tube,
        .strip = strip,
        .at = Tables.frame_at(strip, pose.tick),
    };
}

fn side_of(player: *const Player, pose: Pose) form_pack.Facing {
    return if (pose.move == .round) .right else player_form_zombie.facing(player);
}
