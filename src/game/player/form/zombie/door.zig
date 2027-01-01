//! the zombie with his door: the picture of him, and the door's own on the same tick

const form_pack = @import("form_pack");
const Player = @import("../../../Player.zig");
const ZombieDoor = @import("../../ZombieDoor.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const fight_form_zombie = @import("../../../fight/form/zombie.zig");
const fight_form_zombie_door = @import("../../../fight/form/zombie/door.zig");
const player_form_zombie = @import("../zombie.zig");

const Tables = zombie_pack.Tables;
pub const Body = fight_form_zombie_door.Strips;
pub const Slab = fight_form_zombie_door.Slab;
const Shown = player_form_zombie.Shown;

/// the door as it is drawn on a tick
pub const Leaf = struct {
    level: u2,
    facing: form_pack.Facing,
    flip: bool,
    strip: form_pack.Strip,
    at: u8,

    pub fn frame(self: Leaf) *const Tables.Frame {
        return &Tables.frames[self.strip.first + self.at];
    }

    /// which of its level's frames it is
    pub fn nth(self: Leaf) usize {
        return self.strip.first + self.at - player_form_zombie.first_of(Slab, self.level);
    }
};

/// the door's own level
pub fn level_of(player: *const Player) u2 {
    return @max(1, player.zombie.held.levels.get(.door));
}

/// null: he is as he is without it
pub fn shown(player: *const Player) ?Shown {
    const door = &player.zombie.door;
    if (player.mode == .attack) {
        const pose = fight_form_zombie_door.pose(player.move, player.mode_ticks);
        return posed(player, pose.move, pose.tick);
    }
    if (player.mode == .roll or rising(player) != null) return null;
    if (knocked(player)) |blow| return posed(player, blow, door.since_blow);
    // struck past it he is hurt as ever
    if (player.zombie.since_struck < player_form_zombie.Him.ticks(.hurt, 1, .right)) return null;
    const own = level_of(player);
    const before = 2 * @as(u32, door.stands) >= fight_form_zombie_door.takes;
    return switch (player.mode) {
        .walk => looped(player, if (before) .walk else carried(.walk1, own)),
        .run => looped(player, carried(.run1, own)),
        .idle, .swap, .morph => stands: {
            if (door.stands > 0 and !door.is_up()) {
                break :stands posed(player, carried(.take1, own), door.stands);
            }
            if (!before) break :stands looped(player, carried(.idle1, own));
            break :stands looped(player, if (player.tired) .tired else .idle);
        },
        .roll, .attack => unreachable,
    };
}

/// the door beside `shown`, on the same tick
pub fn leaf(player: *const Player) Leaf {
    const door = &player.zombie.door;
    const own = level_of(player);
    // his crows have it: it hangs as he carried it, whatever he does
    if (player.fighter() != .door) {
        const rests: Body.Move = if (door.is_up()) .idle else carried(.idle1, own);
        const tick = round(rests, player.mode_ticks);
        return laid(player, fight_form_zombie_door.slab_of(rests), tick);
    }
    if (player.mode == .roll) {
        const falls = fight_form_zombie.lurch.falls;
        if (player.mode_ticks >= falls) return laid(player, .land, player.mode_ticks - falls);
        return laid(player, if (door.from_carried) .cdash else .dash, player.mode_ticks);
    }
    if (rising(player)) |tick| return laid(player, .land, tick);
    if (door.stands > 0 and !door.is_up()) {
        return laid(player, fight_form_zombie_door.slab_of(carried(.take1, own)), door.stands);
    }
    if (door.turning(player.dir)) return .{
        .level = own,
        .facing = .right,
        .flip = false,
        .strip = Slab.strip(.round, own, .right),
        .at = door.place,
    };
    if (player.mode == .attack) {
        const pose = fight_form_zombie_door.pose(player.move, player.mode_ticks);
        return laid(player, fight_form_zombie_door.slab_of(pose.move), pose.tick);
    }
    if (knocked(player)) |blow| {
        return laid(player, fight_form_zombie_door.slab_of(blow), door.since_blow);
    }
    const before = door.is_up();
    const strip: Body.Move = switch (player.mode) {
        .walk => if (before) .walk else carried(.walk1, own),
        .run => if (before) .walk else carried(.run1, own),
        .idle, .swap, .morph => if (before) .idle else carried(.idle1, own),
        .roll, .attack => unreachable,
    };
    return laid(player, fight_form_zombie_door.slab_of(strip), round(strip, player.mode_ticks));
}

// the ticks into getting up after the lurch, null: he is up
fn rising(player: *const Player) ?u32 {
    if (player.mode != .idle) return null;
    const risen = @as(u32, player.since_roll) + fight_form_zombie.lurch.rises;
    return if (risen < Slab.ticks(.land, 1, .right)) risen else null;
}

// what the last blow on it does to him as he stands, null: that is over
fn knocked(player: *const Player) ?Body.Move {
    const door = &player.zombie.door;
    if (player.mode != .idle or door.deep == 0 or !door.is_up()) return null;
    const blow: Body.Move = if (door.deep == 1) .blow else .blow2;
    return if (door.since_blow < fight_form_zombie_door.ticks_of(blow)) blow else null;
}

/// how he carries the door of that level: `first` is the move with the first level's
fn carried(comptime first: Body.Move, own: u2) Body.Move {
    const name = @tagName(first);
    const all = comptime blk: {
        var out: [zombie_pack.levels]Body.Move = undefined;
        for (&out, "123") |*move, digit| {
            move.* = @field(Body.Move, name[0 .. name.len - 1] ++ [1]u8{digit});
        }
        break :blk out;
    };
    return all[own - 1];
}

fn round(strip: Body.Move, ticks: u32) u32 {
    // floats: the release lib takes no runtime integer divide, exact for every u32 of ticks
    const length: f64 = @floatFromInt(fight_form_zombie_door.ticks_of(strip));
    const all: f64 = @floatFromInt(ticks);
    return @intFromFloat(all - @floor(all / length) * length);
}

fn looped(player: *const Player, move: Body.Move) Shown {
    return posed(player, move, round(move, player.mode_ticks));
}

fn posed(player: *const Player, move: Body.Move, tick: u32) Shown {
    const own = player_form_zombie.body_level(player);
    const side = player_form_zombie.facing(player);
    const strip = Body.strip(move, own, side);
    return .{
        .move = null,
        .sheet = .door,
        .level = own,
        .facing = side,
        .strip = strip,
        .at = Tables.frame_at(strip, tick),
        .tick = tick,
    };
}

fn laid(player: *const Player, move: Slab.Move, tick: u32) Leaf {
    const own = level_of(player);
    const side = player_form_zombie.facing(player);
    const strip = Slab.strip(move, own, side);
    return .{
        .level = own,
        .facing = side,
        .flip = player.dir == .left,
        .strip = strip,
        .at = Tables.frame_at(strip, tick),
    };
}

/// it stands between him and what comes from ahead
pub fn shields(player: *const Player) bool {
    if (player.fighter() != .door or !player.zombie.door.is_up()) return false;
    return switch (player.mode) {
        .idle, .walk, .swap => rising(player) == null,
        .attack => !fight_form_zombie_door.is_down(player.move, player.mode_ticks),
        .run, .roll, .morph => false,
    };
}

pub const Met = struct { harm: u16, topples: bool = false };

/// what is left of a blow from `from` once it met the door; a harder one than it holds knocks it
/// over, onto him
pub fn meets(player: *Player, harm: u16, from: @Vector(2, i32)) Met {
    const off: @Vector(2, i64) = from - player.feet_middle();
    const toward = @reduce(.Add, off * @as(@Vector(2, i64), player.dir.way()));
    if (toward <= 0 or !shields(player)) return .{ .harm = harm };
    const part = @divTrunc(@as(u32, harm) * fight_form_zombie_door.share + 50, 100);
    const gain = level_of(player) - 1;
    const lies = player.mode == .attack and player.move == fight_form_zombie_door.topples;
    if (harm <= fight_form_zombie_door.holds_to or lies) {
        if (!lies) player.zombie.door.struck(1, gain);
        return .{ .harm = @intCast(@max(1, harm - part)) };
    }
    player.zombie.door.struck(2, gain);
    return .{ .harm = @intCast(harm + part), .topples = true };
}

/// the door goes over onto him: whatever he did ends
pub fn topple(player: *Player) void {
    player.set_mode(.attack);
    player.follow(fight_form_zombie_door.topples);
    player.buffered = .none;
}

test {
    _ = ZombieDoor;
    _ = @import("test_door.zig");
}
