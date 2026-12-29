//! the zombie with his own arm in his hand: the picture of him, and the arm's joints on that tick

const std = @import("std");
const form_pack = @import("form_pack");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Player = @import("../../../Player.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const zombie_limb_places = @import("../../../art/form/zombie/limb_places.zig");
const loose_arm = @import("../../../art/form/zombie/loose_arm.zig");
const fight_form_zombie = @import("../../../fight/form/zombie.zig");
const fight_form_zombie_arm = @import("../../../fight/form/zombie/arm.zig");
const player_form_zombie = @import("../zombie.zig");

const Tables = zombie_pack.Tables;
pub const Body = fight_form_zombie_arm.Strips;
pub const Limb = fight_form_zombie_arm.Limb;
const Shown = player_form_zombie.Shown;
const Pose = fight_form_zombie_arm.Pose;

/// the arm as he holds it on a tick
pub const Held = struct {
    level: u2,
    flip: bool,
    move: Limb.Move,
    strip: form_pack.Strip,
    at: u8,

    /// the streaks its fingers leave
    pub fn frame(self: Held) *const Tables.Frame {
        return &Tables.frames[self.strip.first + self.at];
    }

    fn place(self: Held) *const zombie_limb_places.Held {
        const first = player_form_zombie.first_of(Limb, self.level);
        return zombie_limb_places.held(self.level, self.strip.first + self.at - first);
    }

    pub fn is_over(self: Held) bool {
        return self.place().over_him;
    }

    pub fn open(self: Held) f64 {
        return zombie_limb_places.open(self.place());
    }

    pub fn hand(self: Held) loose_arm.Pointing {
        const own = self.place();
        const degrees = zombie_limb_places.degrees(own);
        const right = own.to_right != self.flip;
        return .{
            .degrees = if (self.flip) 180 - degrees else degrees,
            .side = if (right) .right else .left,
        };
    }

    /// `root`: where his hand has it, px in the world and px up
    pub fn joints(self: Held, root: [3]f64) loose_arm.Joints {
        const own = self.place();
        const side: f64 = if (self.flip) -1 else 1;
        var out: loose_arm.Joints = .{
            .room = @splat(@splat(0)),
            .bones = @intCast(own.joints - 1),
        };
        for (out.room[0..own.joints], 0..) |*joint, nth| {
            const off = zombie_limb_places.place(own, nth);
            joint.* = .{
                root[0] + side * off[0],
                root[1] + off[1],
                @max(1, root[2] + off[2]),
            };
        }
        return out;
    }
};

/// the arm's own level
pub fn level_of(player: *const Player) u2 {
    return @max(1, player.zombie.held.levels.get(.arm));
}

fn state_of(player: *const Player) fight_form_zombie_arm.State {
    const its: fight_form_zombie_arm.Hand = if (level_of(player) == 1) .short else .long;
    return .{
        .gain = level_of(player) - 1,
        .hand = if (player.zombie.arm.where == .in_hand) its else .empty,
        .walks = player.niche.run_ticks,
    };
}

fn pose_of(player: *const Player) Pose {
    const state = state_of(player);
    const has = state.hand != .empty;
    if (player.grip != null) return named(player, .hurt, 0);
    return switch (player.mode) {
        .attack => fight_form_zombie_arm.pose(player.move, player.mode_ticks, state),
        .walk => named(player, .walk, wrapped(.walk0, player.mode_ticks)),
        .run => plain(.run, if (has) .run else null, wrapped(.run, player.mode_ticks)),
        .roll => falls(has, player.mode_ticks),
        .idle, .swap, .morph => stands(player, has),
    };
}

fn falls(has: bool, ticks: u32) Pose {
    const down = fight_form_zombie.lurch.falls;
    if (ticks < down) return plain(.dash, if (has) .dash else null, ticks);
    return plain(.land, if (has) .land else null, ticks - down);
}

// what brought him to a stand plays out as long as he then stands
fn stands(player: *const Player, has: bool) Pose {
    const ticks_of = fight_form_zombie_arm.ticks_of;
    const risen = @as(u32, player.since_roll) + fight_form_zombie.lurch.rises;
    if (risen < ticks_of(.land)) return plain(.land, if (has) .land else null, risen);
    const steadied = risen - ticks_of(.land);
    if (steadied < ticks_of(.land_end0)) return named(player, .land_end, steadied);
    const since_struck = player.zombie.since_struck;
    if (since_struck < ticks_of(.hurt0)) return named(player, .hurt, since_struck);
    const since_home = player.zombie.arm.since_home;
    if (has and since_home < ticks_of(.take1)) return named(player, .take, since_home);
    if (player.tired) {
        return plain(.tired, if (has) .tired else null, wrapped(.tired, player.mode_ticks));
    }
    return named(player, .idle, wrapped(.idle0, player.mode_ticks));
}

fn named(player: *const Player, what: fight_form_zombie_arm.Named, tick: u32) Pose {
    return fight_form_zombie_arm.named(what, state_of(player).hand, tick);
}

fn plain(move: Body.Move, limb: ?Limb.Move, tick: u32) Pose {
    return .{ .move = move, .limb = limb, .tick = tick };
}

fn wrapped(move: Body.Move, ticks: u32) u32 {
    // floats: the release lib takes no runtime integer divide, exact for every u32 of ticks
    const length: f64 = @floatFromInt(fight_form_zombie_arm.ticks_of(move));
    const all: f64 = @floatFromInt(ticks);
    return @intFromFloat(all - @floor(all / length) * length);
}

pub fn shown(player: *const Player) Shown {
    const pose = pose_of(player);
    const own = player_form_zombie.body_level(player);
    const side = player_form_zombie.facing(player);
    const strip = Body.strip(pose.move, own, side);
    const tick = if (pose.move == .turn) fight_form_zombie_arm.turn_tick(pose.tick) else pose.tick;
    return .{
        .move = null,
        .sheet = .arm,
        .level = own,
        .facing = side,
        .strip = strip,
        .at = Tables.frame_at(strip, tick),
        .tick = tick,
    };
}

/// the arm beside `shown`, on the same tick; null: his hand is empty
pub fn held(player: *const Player) ?Held {
    const pose = pose_of(player);
    const move = pose.limb orelse return null;
    const own = level_of(player);
    // going round it is drawn from where he began, he looks after it
    const dir = if (move == .turn) player.zombie.arm.swung_from else player.dir;
    const side: form_pack.Facing = switch (dir) {
        .down => .down,
        .up => .up,
        .right, .left => .right,
    };
    const strip = Limb.strip(move, own, side);
    return .{
        .level = own,
        .flip = dir == .left,
        .move = move,
        .strip = strip,
        .at = Tables.frame_at(strip, pose.tick),
    };
}

/// where its wrist is `tick` ticks into a strip: px from where his feet are as it begins, y
/// down the ground
fn wrist_at(player: *const Player, move: Body.Move, limb: Limb.Move, tick: u32) [2]f64 {
    const own = player_form_zombie.body_level(player);
    const side = player_form_zombie.facing(player);
    const body = Body.strip(move, own, side);
    const arm = Limb.strip(limb, level_of(player), side);
    const has: Held = .{
        .level = level_of(player),
        .flip = player.dir == .left,
        .move = limb,
        .strip = arm,
        .at = Tables.frame_at(arm, tick),
    };
    var goes: f64 = 0;
    for (Tables.frames[body.first..][0 .. @as(usize, Tables.frame_at(body, tick)) + 1]) |*frame| {
        goes += @as(f64, @floatFromInt(frame.go)) / 10;
    }
    const mark = Tables.frames[body.first + Tables.frame_at(body, tick)].mark(.hand);
    const wrist = has.joints(palm(.{ 0, 0 }, mark, has.flip)).wrist();
    const way = player.dir.way();
    return .{
        wrist[0] + goes * @as(f64, @floatFromInt(way[0])),
        wrist[1] + goes * @as(f64, @floatFromInt(way[1])),
    };
}

/// his hand with his feet at `feet`: where the arm's shoulder end is
pub fn palm(feet: [2]f64, mark: [2]i8, flip: bool) [3]f64 {
    const x: f64 = @floatFromInt(mark[0]);
    return .{
        feet[0] + if (flip) -x else x,
        feet[1] + 0.5,
        @max(1, @as(f64, @floatFromInt(-@as(i32, mark[1])))),
    };
}

/// where who it has comes down as he smashes
pub fn smashes_at(player: *const Player) [2]f64 {
    const in_hand = 6;
    const lands = fight_form_zombie_arm.smash_lands;
    var out = wrist_at(player, .down, .down, lands);
    out[0] += in_hand * @as(f64, @floatFromInt(player.dir.way()[0]));
    return out;
}

/// where it stands before him as he bends down for it
pub fn climbs_in_at(player: *const Player) [2]f64 {
    const long = level_of(player) > 1;
    return wrist_at(player, if (long) .take2 else .take1, .take, 0);
}

/// he stands on its ground and it moves him no step: the drag walks by the stick
pub fn stays(player: *const Player) bool {
    return player.mode == .attack and player.move == fight_form_zombie_arm.drags;
}

test "arm: his hand and its joints are there on every tick, to every side" {
    const t = std.testing;
    var player = @import("../../../Game.zig").init_plain().player;
    player.form = .zombie;
    player.zombie.held.set = .arm;
    for (1..zombie_pack.levels + 1) |level| for (std.enums.values(SheetStrip.Dir)) |dir| {
        player.zombie.held.levels.set(.arm, @intCast(level));
        player.dir = dir;
        for (std.enums.values(@FieldType(Player, "mode"))) |mode| for (0..80) |tick| {
            player.mode = mode;
            player.mode_ticks = @intCast(tick);
            player.move = fight_form_zombie_arm.smashes;
            try t.expect(shown(&player).frame().ticks > 0);
            const own = held(&player) orelse return error.HandIsEmpty;
            const joints = own.joints(.{ 100, 80, 9 });
            try t.expectEqual(100, joints.root()[0]);
            const across = joints.wrist()[0] - 100;
            const down = joints.wrist()[1] - 80;
            errdefer std.debug.print("M {t} {t} {d} {d}\n", .{ own.move, dir, across, down });
            try t.expect(@sqrt(across * across + down * down) < loose_arm.long(own.level) + 1);
        };
    };
}
