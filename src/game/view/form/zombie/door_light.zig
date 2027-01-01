//! the last door by night: what burns on it and what it leaves burning light the grass and him

const std = @import("std");
const daylight = @import("engine:daylight.zig");
const layout = @import("engine:shader/layout.zig");
const trig = @import("engine:trig.zig");
const Game = @import("../../../Game.zig");
const Player = @import("../../../Player.zig");
const Door = @import("../../../system/weapon/Door.zig");
const Wet = @import("../../../overworld/Wet.zig");
const zombie_door_places = @import("../../../art/form/zombie/door_places.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const player_form_zombie_door = @import("../../../player/form/zombie/door.zig");
const bearing = @import("../../../player/form/zombie/bearing.zig");
const blink = @import("../../blink.zig");

pub const color_by_night = 0xff8030;
const radius_held = 34;
/// px the flicker adds or takes
const flickers_px = 2;
// the newest fires on the ground have a light each
const ground_most = 4;
pub const most = 1 + ground_most;

/// `feet`: px in the world he stands on
pub fn lights(game: *const Game, feet: [2]f32, sun: [3]f32, out: []layout.Light) usize {
    const color = daylight.by_night(color_by_night, sun);
    const run = &game.runs.door;
    if (!run.awake or color == 0) return 0;
    var n: usize = 0;
    if (out.len > 0) if (held(game, feet, color)) |light| {
        out[0] = light;
        n = 1;
    };
    const wet: Wet = .of(&game.counters);
    const room = @min(out.len, n + ground_most);
    for (1..Door.marks_most + 1) |back| {
        if (n >= room) break;
        const nth = (run.next_mark + Door.marks_most - back) % Door.marks_most;
        out[n] = on_ground(&run.marks[nth], wet, color, game.tick + nth * 23) orelse continue;
        n += 1;
    }
    return n;
}

fn held(game: *const Game, feet: [2]f32, color: u32) ?layout.Light {
    const player = &game.player;
    if (player.zombie.held.set != .door) return null;
    if (player.drawn_id() != .zombie or blink.under(game)) return null;
    const comes = &game.bearers.comes;
    const own = held_light(game, player, feet, color) orelse return null;
    return if (comes.is_up()) bearing.lit(own, comes.off(), comes.left) else own;
}

/// of what burns on it as `player` has it, null: nothing does
pub fn held_light(
    game: *const Game,
    player: *const Player,
    feet: [2]f32,
    color: u32,
) ?layout.Light {
    const leaf = player_form_zombie_door.leaf(player);
    var burns: Burns = .{};
    for (zombie_door_places.fires(leaf.level, leaf.nth())) |*fire| burns.add(fire, leaf.flip);
    const middle = burns.middle() orelse return null;
    return .{
        .x = feet[0] + middle[0],
        .y = feet[1],
        .radius = radius_held + flicker(game.tick),
        .color = color,
        .height = @max(5, -middle[1]),
    };
}

fn on_ground(mark: *const Door.Mark, wet: Wet, color: u32, tick: u64) ?layout.Light {
    if (mark.level != zombie_pack.levels or mark.at_frame() == null) return null;
    const nth = mark.strip().first - player_form_zombie.first_of(Door.Fx, zombie_pack.levels);
    const at = [2]f32{ @floatFromInt(mark.at[0]), @floatFromInt(mark.at[1]) };
    var burns: Burns = .{};
    for (zombie_door_places.left_fires(nth)) |*fire| {
        if (mark.age / 2 < fire.from or mark.age / 2 >= fire.to) continue;
        const off = Burns.place(fire, mark.flip);
        if (wet.is_seen_water(.{ @intFromFloat(at[0] + off[0]), @intFromFloat(at[1] + off[1]) })) {
            continue;
        }
        burns.add(fire, mark.flip);
    }
    const middle = burns.middle() orelse return null;
    return .{
        .x = at[0] + middle[0],
        .y = at[1] + middle[1],
        // one tongue a glimmer, all of them nearly the door's own
        .radius = 12 + 5 * @sqrt(burns.count) + flicker(tick),
        .color = color,
        .height = 5,
    };
}

const Burns = struct {
    sum: @Vector(2, f32) = .{ 0, 0 },
    count: f32 = 0,

    fn place(fire: *const zombie_door_places.Fire, flip: bool) [2]f32 {
        const off = zombie_door_places.of_tenths(fire.at);
        return .{ @floatCast(if (flip) -off[0] else off[0]), @floatCast(off[1]) };
    }

    fn add(self: *Burns, fire: *const zombie_door_places.Fire, flip: bool) void {
        self.sum += place(fire, flip);
        self.count += 1;
    }

    fn middle(self: *const Burns) ?[2]f32 {
        if (self.count == 0) return null;
        return self.sum / @as(@Vector(2, f32), @splat(self.count));
    }
};

fn flicker(tick: u64) f32 {
    const now: f64 = @floatFromInt(tick % 0x10000);
    return @floatCast(flickers_px * trig.sin(now * 0.23) * trig.sin(now * 0.61));
}

test "door by night: the last one lights the grass and what it leaves does, no other, none by day" {
    const t = std.testing;
    const lighting = @import("../../../world/lighting.zig");
    const test_util = @import("../../../system/test_util.zig");
    const feet = [2]f32{ 100, 100 };
    for (1..zombie_pack.levels + 1) |level| {
        var game = Game.init_plain();
        game.player.form = .zombie;
        game.skilltree.set_blade_level(.door, @intCast(level));
        game.player.zombie.held.set = .door;
        for (0..10) |_| game.step(.empty);
        var out: [most]layout.Light = undefined;
        const burns = level == zombie_pack.levels;
        try t.expectEqual(0, lights(&game, feet, lighting.sun(12), &out));
        try t.expectEqual(@intFromBool(burns), lights(&game, feet, lighting.sun(0), &out));
        try t.expectEqual(0, lights(&game, feet, lighting.sun(0), &.{}));
        var seen: usize = 0;
        for (0..400) |tick| {
            game.vitals.stamina = 200;
            game.step(if (tick % 100 == 0) test_util.press(.heavy) else .empty);
            seen = @max(seen, lights(&game, feet, lighting.sun(0), &out));
        }
        if (burns) try t.expect(seen > 1) else try t.expectEqual(0, seen);
        game.player.form = .human;
        for (&game.runs.door.marks) |*mark| mark.* = .{};
        try t.expectEqual(0, lights(&game, feet, lighting.sun(0), &out));
    }
}
