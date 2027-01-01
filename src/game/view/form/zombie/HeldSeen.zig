//! what the zombie holds as drawn, whichever it is: its pictures, then what the pen draws of it

const fixed = @import("engine:fixed.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const Player = @import("../../../Player.zig");
const fight_form_zombie = @import("../../../fight/form/zombie.zig");
const door_drawn = @import("door_drawn.zig");
const shovel_drawn = @import("shovel_drawn.zig");
const telly_drawn = @import("telly_drawn.zig");
const arm_drawn = @import("arm_drawn.zig");
const irons_drawn = @import("irons_drawn.zig");
const gallows_drawn = @import("gallows_drawn.zig");
const candelabra_drawn = @import("candelabra_drawn.zig");
const plough_drawn = @import("plough_drawn.zig");
const casket_drawn = @import("casket_drawn.zig");
const TellySeen = @import("TellySeen.zig");

const Seen = @This();

game: *const Game,
player: *const Player,
set: fight_form_zombie.Set,
/// his feet as its run has them
stood: [2]f32,
/// where his picture stands on this frame, its row
feet: [2]f32,
key: f32,

/// what he has in hand, his picture at `feet`
pub fn of(game: *const Game, player: *const Player, feet: [2]f32, key: f32) Seen {
    return .{
        .game = game,
        .player = player,
        .set = fight_form_zombie.set_of(player.zombie.held.weapon()) orelse .sword,
        .stood = fixed.to_float(player.feet_middle()),
        .feet = feet,
        .key = key,
    };
}

pub fn add_pictures(seen: Seen, sorted: *Sorted) void {
    const player = seen.player;
    const runs = &seen.game.runs;
    const tick = seen.game.tick;
    switch (seen.set) {
        .door => door_drawn.add(sorted, player, seen.feet, seen.key, tick),
        .shovel => shovel_drawn.add(sorted, player, seen.feet, seen.key, tick),
        .telly => telly_drawn.add(sorted, player, &runs.telly, seen.feet, seen.key),
        .arm => arm_drawn.add(sorted, player, seen.feet, seen.key),
        .sword, .irons, .gallows, .candelabra, .plough, .casket => {},
    }
}

/// it is where he is: on the first tick he has it nothing says yet how it lies
pub fn is_there(seen: Seen) bool {
    const runs = &seen.game.runs;
    return switch (seen.set) {
        .irons => runs.irons.hung.laid,
        .gallows => runs.gallows.hung,
        .candelabra => runs.candelabra.held,
        .plough => runs.plough.held,
        .casket => runs.casket.held,
        .arm => runs.arm.bones.known,
        .sword, .door, .shovel, .telly => true,
    };
}

/// what stands, hangs and lies beside him: no blow at him blinks it
pub fn add_beside(seen: Seen, sorted: *Sorted, cam: [2]f32) void {
    const runs = &seen.game.runs;
    switch (seen.set) {
        .irons => irons_drawn.add_irons(sorted, seen.irons(cam)),
        .gallows => gallows_drawn.add_all(sorted, .{
            .game = seen.game,
            .player = seen.player,
            .run = &runs.gallows,
            .stood = seen.stood,
            .feet = seen.feet,
            .key = seen.key,
            .cam = cam,
            .tick = seen.game.tick,
        }),
        .candelabra => candelabra_drawn.add(sorted, .{
            .game = seen.game,
            .run = &runs.candelabra,
            .stood = seen.stood,
            .feet = seen.feet,
            .key = seen.key,
            .cam = cam,
        }),
        .plough => plough_drawn.add(sorted, seen.plough(cam)),
        .casket => casket_drawn.add(sorted, .{
            .game = seen.game,
            .player = seen.player,
            .run = &runs.casket,
            .feet = seen.feet,
            .cam = cam,
        }),
        .sword, .door, .shovel, .telly, .arm => {},
    }
}

/// what goes with his picture
pub fn add_in_hand(seen: Seen, sorted: *Sorted, cam: [2]f32) void {
    const player = seen.player;
    const runs = &seen.game.runs;
    switch (seen.set) {
        .telly => telly_drawn.add_held(sorted, TellySeen{
            .player = player,
            .run = &runs.telly,
            .mobs = &seen.game.mobs,
            .feet = seen.feet,
            .key = seen.key,
            .cam = cam,
            .tick = seen.game.tick,
        }),
        .arm => arm_drawn.add_arm(sorted, .{
            .player = player,
            .run = &runs.arm,
            .stood = seen.stood,
            .feet = seen.feet,
            .key = seen.key,
            .cam = cam,
            .tick = seen.game.tick,
        }),
        .door => door_drawn.add_dents(sorted, player, seen.feet, seen.key, cam),
        .sword, .shovel, .irons, .gallows, .candelabra, .plough, .casket => {},
    }
}

/// what he wears of it: on him as soon as it has come down
pub fn add_worn(seen: Seen, sorted: *Sorted, cam: [2]f32) void {
    switch (seen.set) {
        .plough => plough_drawn.add_strap(sorted, seen.plough(cam)),
        .irons => irons_drawn.add_cuffs(sorted, seen.irons(cam)),
        .sword, .door, .shovel, .telly, .arm, .gallows, .candelabra, .casket => {},
    }
}

fn irons(seen: Seen, cam: [2]f32) irons_drawn.Seen {
    return .{
        .player = seen.player,
        .run = &seen.game.runs.irons,
        .stood = seen.stood,
        .feet = seen.feet,
        .key = seen.key,
        .cam = cam,
        .tick = seen.game.tick,
    };
}

fn plough(seen: Seen, cam: [2]f32) plough_drawn.Seen {
    return .{
        .game = seen.game,
        .player = seen.player,
        .run = &seen.game.runs.plough,
        .stood = seen.stood,
        .feet = seen.feet,
        .key = seen.key,
        .cam = cam,
    };
}
