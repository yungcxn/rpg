//! his crows as they bring a big weapon or carry one off: it in the air, they on top of it

const cell = @import("engine:sheet/cell.zig");
const daylight = @import("engine:daylight.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const Player = @import("../../../Player.zig");
const stored = @import("../../../art/base/stored.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const crow_ways = @import("../../../art/form/zombie/crow_ways.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const bearing = @import("../../../player/form/zombie/bearing.zig");
const Bearers = @import("../../../system/form/zombie/Bearers.zig");
const HeldSeen = @import("HeldSeen.zig");
const candelabra_drawn = @import("candelabra_drawn.zig");
const door_light = @import("door_light.zig");
const plough_drawn = @import("plough_drawn.zig");
const TellySeen = @import("TellySeen.zig");

const Tables = zombie_pack.Tables;
const Birds = Tables.Of(.crows);

pub const max_sprites = 2 * 2 * bearing.birds;

/// what was on the list before a weapon was: all after it is the weapon
pub const Mark = struct {
    n: usize,
    n_ground: usize,

    pub fn of(sorted: *const Sorted) Mark {
        return .{ .n = sorted.n, .n_ground = sorted.n_ground };
    }
};

// lower than this it throws its shade on the ground
const shades_under = 16;

/// takes all that came on the list since `from` up into the air
pub fn raise(sorted: *Sorted, from: Mark, off: bearing.Off, left: bool) void {
    if (off.up == 0 and off.back == 0) return;
    const across = @round(if (left) off.back else -off.back);
    const up = @round(off.up);
    const shades = off.up < shades_under;
    if (!shades) sorted.n_ground = from.n_ground;
    var kept = from.n;
    for (sorted.items[from.n..sorted.n]) |item| {
        var own = item;
        if (item.key == TellySeen.on_ground) {
            if (!shades) continue;
        } else {
            own.s.x += across;
            own.s.y -= up;
            // the sun has no place on the ground to put its shadow
            if (is_body(own.s)) own.s = cell.flat(own.s);
        }
        sorted.items[kept] = own;
        kept += 1;
    }
    sorted.n = kept;
}

fn is_body(sprite: layout.Sprite) bool {
    return layout.body_of(sprite) != null;
}

/// what they carry off, all of it
pub fn add_fetched(sorted: *Sorted, game: *const Game, cam: [2]f32) void {
    const fetched = game.bearers.carried_off() orelse return;
    const from: Mark = .of(sorted);
    const seen = seen_of(game, fetched);
    // the arm's picture is only the streaks of a blow
    if (fetched.set != .arm) seen.add_pictures(sorted);
    seen.add_beside(sorted, cam);
    seen.add_in_hand(sorted, cam);
    const off = fetched.off();
    raise(sorted, from, off, fetched.left);

    const player = &game.player;
    const held = held_as(player, fetched);
    const at = if (fetched.apart) wrist_of(game) else seen.feet;
    for (0..bearing.birds) |nth| {
        const spot = bearing.spot(held.grip, nth);
        const ahead = if (held.left) -spot[0] else spot[0];
        add_bird(sorted, player, .{
            .at = .{ at[0] + ahead + if (fetched.left) off.back else -off.back, at[1] },
            .up = spot[1] + off.up,
            .left = !fetched.left,
            .tick = game.tick,
            .nth = nth,
        });
    }
}

const HeldAs = struct { grip: bearing.Grip, left: bool };

// what is a picture beside his turns as he does, the rest stays as he let go of it
fn held_as(player: *const Player, fetched: *const Bearers.Fetched) HeldAs {
    const turns = switch (fetched.set) {
        .door, .shovel, .telly, .casket => true,
        .sword, .arm, .irons, .gallows, .candelabra, .plough => false,
    };
    const facing = if (turns) player_form_zombie.facing(player) else fetched.facing;
    const level = @max(1, player.zombie.held.levels.get(fetched.set));
    return .{
        .grip = if (fetched.apart) bearing.small else bearing.grip_of(fetched.set, facing, level),
        .left = if (turns) player.dir == .left else fetched.left,
    };
}

fn wrist_of(game: *const Game) [2]f32 {
    const wrist = game.runs.arm.bones.joints.wrist();
    return .{ @floatCast(wrist[0]), @floatCast(wrist[1]) };
}

fn seen_of(game: *const Game, fetched: *const Bearers.Fetched) HeldSeen {
    return .{
        .game = game,
        .player = &game.player,
        .set = fetched.set,
        .stood = fetched.stood,
        .feet = fetched.feet,
        .key = fetched.feet[1],
    };
}

/// by night what they carry off shines on, till it is too high up
pub fn light(game: *const Game, sun: [3]f32) ?layout.Light {
    const fetched = game.bearers.carried_off() orelse return null;
    const feet = fetched.feet;
    const own = switch (fetched.set) {
        .candelabra => shines: {
            const color = daylight.by_night(candelabra_drawn.light_color, sun);
            if (color == 0) return null;
            break :shines candelabra_drawn.held_light(game, fetched.stood, feet, color);
        },
        .door => shines: {
            const color = daylight.by_night(door_light.color_by_night, sun);
            if (color == 0) return null;
            break :shines door_light.held_light(game, &game.player, feet, color);
        },
        .plough => plough_drawn.held_light(game, sun),
        .sword, .shovel, .telly, .arm, .irons, .gallows, .casket => null,
    } orelse return null;
    const shown = bearing.lit(own, fetched.off(), fetched.left);
    return if (shown.radius > 0) shown else null;
}

fn grip_of(player: *const Player) bearing.Grip {
    const held = &player.zombie.held;
    const level = @max(1, held.levels.get(held.set));
    return bearing.grip_of(held.set, player_form_zombie.facing(player), level);
}

/// they who bring it, and fly off once it is his; `feet`: where he is drawn
pub fn add_bringers(sorted: *Sorted, game: *const Game, feet: [2]f32) void {
    const comes = &game.bearers.comes;
    const player = &game.player;
    if (!comes.holds() and comes.since >= bearing.parts_ticks) return;
    const held = comes.holds();
    const off = bearing.coming(if (held) comes.age else comes.freed);
    const at = if (held) feet else comes.at;
    const grip = grip_of(player);
    for (0..bearing.birds) |nth| {
        const spot = bearing.spot(grip, nth);
        const gone: [2]f32 = if (held) .{ 0, 0 } else bearing.parted(nth, comes.since);
        const ahead = spot[0] - off.back + gone[0];
        add_bird(sorted, player, .{
            .at = .{ at[0] + if (comes.left) -ahead else ahead, at[1] },
            .up = spot[1] + off.up + gone[1],
            .left = comes.left != (gone[0] < 0),
            .tick = game.tick,
            .nth = nth,
        });
    }
}

const Bird = struct { at: [2]f32, up: f32, left: bool, tick: u64, nth: usize };

fn add_bird(sorted: *Sorted, player: *const Player, bird: Bird) void {
    const poses = [_]u8{ 0, 1, 2, 1 };
    const level = player_form_zombie.body_level(player);
    const frame = bird.tick / crow_ways.frame_ticks;
    const pose = poses[(frame + 3 * bird.nth) / 2 % poses.len];
    const strip = Birds.strip(.side, level, .right);
    const up = @round(bird.up);
    const at = [2]f32{ @round(bird.at[0]), @round(bird.at[1]) - up };
    // over all it carries
    const over = 40;
    for (Tables.pieces(&Tables.frames[strip.first + pose])) |piece| {
        const drawn = player_form_zombie.placed_piece(piece, at, bird.left);
        // higher up a sprite can not say where its shadow falls: it has none
        const shadow_most = 31;
        const shown = if (up > shadow_most)
            cell.flat(drawn)
        else
            stored.aloft(drawn, @intFromFloat(@max(0, up)));
        sorted.add_keyed(shown, bird.at[1] + over);
    }
}

test {
    _ = @import("test_bearers_drawn.zig");
}
