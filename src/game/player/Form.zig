//! one player form as data: weapon, cells, speeds, gauge

const std = @import("std");
const combat = @import("../fight/combat.zig");
const fight_form = @import("../fight/form.zig");
const Kit = @import("../audio/Kit.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");

const Form = @This();

// what the form draws at one scariness level: the look, the change into it, and the strips
// that stand in for a motion's default body (the wolf's claws, pounce and howl)
pub const Cells = struct {
    look: SheetStrip.Look,
    morph: ?SheetStrip = null,
    // timed frames of the morph strip into the form and back out (none: even frames)
    change_in: ?[]const SheetStrip.Beat = null,
    change_out: ?[]const SheetStrip.Beat = null,
    bodies: std.enums.EnumArray(combat.Motion, ?SheetStrip.Strips) = .initFill(null),
};

// what a dash leaves behind: afterimages of the body (the landing ring: system/form/cyborg.zig)
const Trail = struct { images: u8 = 0 };

/// even: as fast from its first tick to its last. falls (the zombie's lurch): as its strip says,
/// nothing stops it and all that strikes meets it. glides (the dragon's): as its strip says, off
/// the ground. under (the pirate's): even, but beneath the turf, which stays whole
const DashGoes = enum { even, falls, glides, under };

/// whose sets: the vampire's (fight/form/vampire/weapon_set.zig), the pirate's hats, changed by the
/// bow (fight/form/pirate.zig), the werewolf's (fight/form/wolf.zig), the alien's
/// (fight/form/alien.zig), the zombie's (fight/form/zombie.zig)
pub const Sets = enum { none, vampire, pirate, wolf, alien, zombie };

weapon: ?combat.Weapon,
armed: bool = true,
// the swap key cycles the cyborg's own arms (fight/form/cyborg.zig), not the right hand's
arms: bool = false,
// the swap key cycles the form's own weapon sets, `weapon` the first
sets: Sets = .none,
look: SheetStrip.Look,
levels: []const Cells,
tiles_wide: u8,
// subpixels a tick
walk: i32,
run: i32,
dash: i32,
// null: as long as the human's roll
dash_ticks: ?u16 = null,
// whole stamina points
dash_cost: u16,
trail: Trail = .{},
// its dash is mist (the vampire's): nothing touches it from its first tick to its last
misty: bool = false,
dash_goes: DashGoes = .even,
idle_ticks: u32,
// form time parts a tick, refilling when below 0 (player/health.zig)
drain: i32,
can_parry: bool,
lantern: bool,
digs: bool,
kit: *const Kit,

pub fn cells(self: *const Form, scariness: u3) *const Cells {
    return &self.levels[@min(scariness -| 1, self.levels.len - 1)];
}

// the file of each form: its `row` (the cells, speeds, gauge and sound kit of the body)
pub const files = std.EnumArray(fight_form.Id, type).init(.{
    .human = @import("form/human.zig"),
    .wolf = @import("form/wolf.zig"),
    .cyborg = @import("form/cyborg.zig"),
    .vampire = @import("form/vampire.zig"),
    .pirate = @import("form/pirate.zig"),
    .alien = @import("form/alien.zig"),
    .zombie = @import("form/zombie.zig"),
    .dragon = @import("form/dragon.zig"),
});

pub const forms = blk: {
    var out: std.EnumArray(fight_form.Id, Form) = undefined;
    for (std.enums.values(fight_form.Id)) |id| out.set(id, files.get(id).row);
    break :blk out;
};

comptime {
    for (std.enums.values(fight_form.Id)) |id| {
        const f = forms.get(id);
        if (f.levels.len == 0) @compileError(@tagName(id) ++ " has no level");
        // the cyborg's is drawn pose by pose (form/cyborg/change.zig)
        if (id != .human and id != .cyborg) for (f.levels) |level| {
            if (level.morph == null) @compileError(@tagName(id) ++ " has no morph strip");
        };
    }
}
