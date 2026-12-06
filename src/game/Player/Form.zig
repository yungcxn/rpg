//! one player form (human, wolf or cyborg) as data: weapon, cells, speeds, gauge and morph key

const std = @import("std");
const art = @import("../art.zig");
const combat = @import("../combat.zig");
const kits = @import("../kit.zig");
const Player = @import("../Player.zig");

const Form = @This();

// what the form draws at one scariness level: the look, the change into it, and the strips
// that stand in for a motion's default body (the wolf's claws, pounce and howl)
pub const Cells = struct {
    look: art.Look,
    morph: ?art.Strip = null,
    bodies: std.enums.EnumArray(combat.Motion, ?art.Strips) = .initFill(null),
};

// what a dash leaves behind: afterimages of the body, a line on the ground, a ring at landing
pub const Trail = struct { images: u8 = 0, line: bool = false, ring: bool = false };

weapon: ?combat.Weapon,
armed: bool = true,
look: art.Look,
levels: []const Cells,
tiles_wide: u8,
walk: f32,
run: f32,
dash: f32,
dash_cost: f32,
trail: Trail = .{},
idle_ticks: u32,
drain: f32,
can_parry: bool,
lantern: bool,
digs: bool,
kit: *const kits.Kit,
// holding the morph key and pushing this way picks the form
pick: art.Dir,

pub const FormId = enum(u8) { human, wolf, cyborg };

pub fn cells(self: *const Form, scariness: u3) *const Cells {
    return &self.levels[@min(scariness -| 1, self.levels.len - 1)];
}

fn wolf_levels() [art.wolf.level_count]Cells {
    var out: [art.wolf.level_count]Cells = undefined;
    for (&out, art.wolf.levels) |*level, wolf| {
        level.* = .{ .look = wolf.look, .morph = wolf.morph };
        level.bodies.set(.claw, wolf.look.swing);
        level.bodies.set(.pounce, wolf.pounce);
        level.bodies.set(.howl, wolf.howl);
    }
    return out;
}

const human_levels = [1]Cells{.{ .look = art.player.look }};
const wolf_cells = wolf_levels();
const cyborg_levels = [1]Cells{.{ .look = art.cyborg.look, .morph = art.cyborg.morph }};

pub const forms = std.enums.EnumArray(FormId, Form).init(.{
    .human = .{
        .weapon = null,
        .look = art.player.look,
        .levels = &human_levels,
        .tiles_wide = 1,
        .walk = Player.walk_speed,
        .run = Player.run_speed,
        .dash = Player.roll_speed,
        .dash_cost = 25,
        .idle_ticks = Player.idle_frame_ticks,
        .drain = -1.0 / 3.0,
        .can_parry = true,
        .lantern = true,
        .digs = false,
        .kit = &kits.human,
        .pick = .down,
    },
    .wolf = .{
        .weapon = .claws,
        .look = art.wolf.level_1.look,
        .levels = &wolf_cells,
        .tiles_wide = 2,
        .walk = 1.4,
        .run = 2.4,
        .dash = 3.2,
        .dash_cost = 15,
        .idle_ticks = 60,
        .drain = 1,
        .can_parry = false,
        .lantern = false,
        .digs = true,
        .kit = &kits.wolf,
        .pick = .left,
    },
    .cyborg = .{
        .weapon = null,
        .armed = false,
        .look = art.cyborg.look,
        .levels = &cyborg_levels,
        .tiles_wide = 1,
        .walk = 1.1,
        .run = 2.0,
        .dash = 3.0,
        .dash_cost = 20,
        .trail = .{ .images = 5, .line = true, .ring = true },
        .idle_ticks = Player.idle_frame_ticks,
        .drain = 1,
        .can_parry = false,
        .lantern = true,
        .digs = false,
        .kit = &kits.human,
        .pick = .right,
    },
});

// the form a morph key held with a push toward `dir` picks, none when no form sits there
pub fn picked(dir: art.Dir) ?FormId {
    for (std.enums.values(FormId)) |id| if (forms.get(id).pick == dir) return id;
    return null;
}

comptime {
    var seen = std.enums.EnumSet(art.Dir).empty;
    for (std.enums.values(FormId)) |id| {
        const f = forms.get(id);
        if (f.levels.len == 0) @compileError(@tagName(id) ++ " has no level");
        if (seen.contains(f.pick)) @compileError(@tagName(id) ++ " shares a pick direction");
        seen.insert(f.pick);
        if (picked(f.pick).? != id) @compileError(@tagName(id) ++ " is not picked by its pick");
        if (id != .human) for (f.levels) |level| {
            if (level.morph == null) @compileError(@tagName(id) ++ " has no morph strip");
        };
    }
}

test "no form sits where nothing picks" {
    try std.testing.expectEqual(@as(?FormId, null), picked(.up));
}
