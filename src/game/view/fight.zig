//! the weapon classes drawn: each roster file adds its world sprites, may claim the player's hand

const std = @import("std");
const Game = @import("../Game.zig");
const Sorted = @import("engine:Sorted.zig");
const FightSeen = @import("fight/Seen.zig");
const reach_ring = @import("fight/reach_ring.zig");
const fight_plain = @import("fight/plain.zig");
const combat = @import("../fight/combat.zig");
const layout = @import("engine:shader/layout.zig");

// the drawing file of each class: add (its world sprites, every class each frame) and hand (asked
// of the held class only: true when it drew the hand itself or left it bare)
const files = std.EnumArray(combat.Weapon, type).init(.{
    .hedgecutter = @import("fight/hedgecutter.zig"),
    .bridgebreaker = @import("fight/bridgebreaker.zig"),
    .glowy = @import("fight/glowy.zig"),
    .moon = @import("fight/moon.zig"),
    .fallow = @import("fight/fallow.zig"),
    .dreck = @import("fight/dreck.zig"),
    .reach = @import("fight/reach.zig"),
    .shears = fight_plain,
    .boulderhead = @import("fight/boulderhead.zig"),
    .wellchain = @import("fight/wellchain.zig"),
    .kittygun = @import("fight/kittygun.zig"),
    .ebur = @import("fight/ebur.zig"),
    .thunder = @import("fight/thunder.zig"),
    .fire = @import("fight/fire.zig"),
    .glove = @import("fight/glove.zig"),
    .claws = fight_plain,
    .night = fight_plain,
    .jaw = fight_plain,
    .tree = fight_plain,
    .bone = fight_plain,
    .howl = fight_plain,
    .ring = fight_plain,
    .talons = fight_plain,
    .bats = fight_plain,
    .vein = fight_plain,
    .shadow = fight_plain,
    .bloodslash = fight_plain,
    .saber = fight_plain,
    .buster = fight_plain,
    .punch = fight_plain,
    .staff = fight_plain,
    .fangs = fight_plain,
    .iron = fight_plain,
    .wheel = fight_plain,
    .umbrella = fight_plain,
    .thrower = fight_plain,
    .pipe = fight_plain,
    .drill = fight_plain,
    .fork = fight_plain,
    .flag = fight_plain,
    .gun = fight_plain,
    .anchor = fight_plain,
    .cutlass = fight_plain,
    .captain = fight_plain,
    .redarms = fight_plain,
    .mantis = fight_plain,
    .lure = fight_plain,
    .colony = fight_plain,
    .plumb = fight_plain,
    .shard = fight_plain,
    .nerve = fight_plain,
    .driven = fight_plain,
    .door = fight_plain,
    .shovel = fight_plain,
    .telly = fight_plain,
    .arm = fight_plain,
    .irons = fight_plain,
    .gallows = fight_plain,
    .candelabra = fight_plain,
    .plough = fight_plain,
    .casket = fight_plain,
});

/// what the class files read this frame
pub fn seen(game: *const Game, cam: [2]f32, view: [2]f32) FightSeen {
    return .{
        .runs = &game.runs,
        .player = &game.player,
        .shots = &game.shots,
        .mobs = &game.mobs,
        .statuses = &game.statuses,
        .skilltree = &game.skilltree,
        .carry = &game.carry,
        .blade_look = game.blade_look(),
        .sky = game.weather_now(),
        .wet = .of(&game.counters),
        .tick = game.tick,
        .cam = cam,
        .view = view,
    };
}

/// every class's world sprites, in roster order
pub fn add(sorted: *Sorted, fight_seen: FightSeen) void {
    reach_ring.add(sorted, fight_seen);
    inline for (comptime std.enums.values(combat.Weapon)) |weapon| {
        files.get(weapon).add(sorted, fight_seen);
    }
}

/// the held class draws the hand at `key` or leaves it bare (true), or leaves the blade (false)
pub fn hand(
    sorted: *Sorted,
    fight_seen: FightSeen,
    figure: layout.Sprite,
    key: f32,
) bool {
    return switch (fight_seen.player.fighter()) {
        inline else => |held| files.get(held).hand(sorted, fight_seen, figure, key),
    };
}

test {
    inline for (comptime std.enums.values(combat.Weapon)) |weapon| _ = files.get(weapon);
}
