//! what the zombie carries from tick to tick: his weapon, how far out the sword is, the last blow

const std = @import("std");
const combat = @import("../fight/combat.zig");
const fight_form_zombie = @import("../fight/form/zombie.zig");
const driven = @import("../fight/form/zombie/driven.zig");
const fight_form_zombie_telly = @import("../fight/form/zombie/telly.zig");
const ZombieDoor = @import("ZombieDoor.zig");
const ZombieArm = @import("ZombieArm.zig");
const ZombieIrons = @import("ZombieIrons.zig");
const ZombieGallows = @import("ZombieGallows.zig");
const ZombieCandelabra = @import("ZombieCandelabra.zig");
const ZombiePlough = @import("ZombiePlough.zig");
const ZombieCasket = @import("ZombieCasket.zig");

held: fight_form_zombie.Held = .{},
/// his body's level, 1 to 3
body: u2 = 1,
/// how many steps blows have driven the sword out at his chest
steps: u8 = 0,
/// where it is on its way there
out: f32 = 0,
/// a barb was just set on its point: ticks it still gleams
gleams: u8 = 0,
/// ticks till it sinks back a step
rests: u16 = 0,
/// ticks since a blow met him
since_struck: u16 = std.math.maxInt(u16),
/// ticks since the hole in him whistled for want of strength
since_gasp: u16 = std.math.maxInt(u16),
/// he ran long enough to fall over his own feet as he stops
halts: bool = false,
/// he leans on one too heavy to take along: he pushes, slower
pushes: bool = false,
/// he lies on one who does not give way: the lurch takes him no further
stopped: bool = false,
/// his crows still have what he holds in the air: nothing falls off it where it is not yet
borne: bool = false,
door: ZombieDoor = .{},
/// what lies on the shovel: earth, bones, a skull on top
heap: u2 = 0,
/// it was dug where no grass grows
heap_bare: bool = false,
/// how much of the screen's cable he let out, a swing more each
cable: u2 = 1,
/// its last swing ended behind him
swung_back: bool = false,
/// where a blow left the screen as he stands again
left: fight_form_zombie_telly.Left = .carried,
arm: ZombieArm = .{},
irons: ZombieIrons = .{},
gallows: ZombieGallows = .{},
candelabra: ZombieCandelabra = .{},
plough: ZombiePlough = .{},
casket: ZombieCasket = .{},

const Zombie = @This();

const halts_from = 18;

/// a move of the sword that runs
pub const Runs = struct { move: combat.Move, ticks: u32, gain: u2 };

/// of the way there it goes each tick
const eases = 0.26;
const there = 0.03;

pub fn step(self: *Zombie, runs: ?Runs) void {
    self.since_struck +|= 1;
    self.since_gasp +|= 1;
    self.arm.step();
    self.gleams -|= 1;
    self.rests -|= 1;
    // left alone it sinks back into him, a step at a time
    if (self.rests == 0 and self.steps > 0) {
        self.steps -= 1;
        self.rests = driven.sinks_every;
    }
    if (runs) |his| if (his.move == .heavy and his.ticks == driven.hauls_at) {
        self.out = driven.hauled[his.gain];
        self.gleams = driven.gleams;
    };
    const goal: f32 = if (runs) |his|
        driven.out_goal(his.move, his.ticks, his.gain, self.steps)
    else
        @floatFromInt(self.steps);
    self.out += (goal - self.out) * eases;
    if (@abs(goal - self.out) < there) self.out = goal;
}

/// which move comes next his weapon says as it is, not the move before
pub fn chooses(self: *const Zombie) bool {
    return switch (self.held.set) {
        .sword, .door, .shovel, .telly, .plough, .casket => false,
        .arm, .irons, .gallows, .candelabra => true,
    };
}

/// the move a press starts as his weapon is now, out of the one that `runs`
pub fn pressed(self: *const Zombie, move: combat.Move, runs: ?combat.Move) combat.Move {
    return switch (self.held.set) {
        .sword, .door, .shovel, .telly, .plough, .casket => move,
        .arm => self.arm.pressed(move),
        .irons => self.irons.pressed(move),
        .gallows => self.gallows.pressed(move, runs),
        .candelabra => self.candelabra.pressed(move),
    };
}

pub fn struck(self: *Zombie) void {
    self.since_struck = 0;
    if (self.held.weapon() == .driven) self.drive();
}

/// a step further out, as far as its level lets it
pub fn drive(self: *Zombie) void {
    const most = driven.steps_most[self.held.levels.get(.sword) - 1];
    self.steps = @min(self.steps + 1, most);
    self.gleams = driven.gleams;
    self.rests = driven.sinks_after;
}

/// the fall broke off what was set on it, the ground drove it back
pub fn spent(self: *Zombie) void {
    self.steps = 0;
}

/// he runs no longer, he ran for `ticks`
pub fn ran(self: *Zombie, ticks: u16) void {
    self.halts = ticks >= halts_from;
}
