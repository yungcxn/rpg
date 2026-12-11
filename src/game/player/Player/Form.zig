//! one player form (human, wolf, cyborg, vampire or leopard) as data: weapon, cells, speeds, gauge

const std = @import("std");
const art = @import("../../art/art.zig");
const combat = @import("../../fight/combat.zig");
const kits = @import("../../audio/kit.zig");
const leopard_kit = @import("../../audio/kit/leopard.zig").kit;
const Player = @import("../Player.zig");

const Form = @This();

// what the form draws at one scariness level: the look, the change into it, and the strips
// that stand in for a motion's default body (the wolf's claws, pounce and howl)
pub const Cells = struct {
    look: art.Look,
    morph: ?art.Strip = null,
    // timed frames of the morph strip into the form and back out (none: even frames)
    change_in: ?[]const art.Beat = null,
    change_out: ?[]const art.Beat = null,
    bodies: std.enums.EnumArray(combat.Motion, ?art.Strips) = .initFill(null),
};

// what a dash leaves behind: afterimages of the body, a line on the ground, a ring at landing
// FIXME: line is set by no form and ring only by the cyborg (Game/forms/DashFx.zig FIXME): cut
// line, and the ring goes with the cyborg's own dash code
pub const Trail = struct { images: u8 = 0, line: bool = false, ring: bool = false };

weapon: ?combat.Weapon,
armed: bool = true,
// the swap key cycles the cyborg's own arms (combat/cyborg.zig), not the right hand's
arms: bool = false,
look: art.Look,
levels: []const Cells,
tiles_wide: u8,
walk: f32,
run: f32,
dash: f32,
dash_cost: f32,
trail: Trail = .{},
// the roll is two bounds, the second turning toward the stick (player/Player/Bound.zig)
bounds: bool = false,
idle_ticks: u32,
drain: f32,
can_parry: bool,
lantern: bool,
digs: bool,
kit: *const kits.Kit,

pub const FormId = enum(u8) { human, wolf, cyborg, vampire, leopard };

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
const vampire_levels = [1]Cells{.{
    .look = art.vampire.look,
    .morph = art.vampire.morph,
    .change_in = &art.vampire.change_in,
    .change_out = &art.vampire.change_out,
}};

fn leopard_level() Cells {
    var level: Cells = .{ .look = art.leopard.look, .morph = art.leopard.morph };
    level.bodies.set(.thrust, art.leopard.jab);
    level.bodies.set(.sweep, art.leopard.kick);
    return level;
}
const leopard_levels = [1]Cells{leopard_level()};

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
    },
    .cyborg = .{
        .weapon = null,
        .arms = true,
        .look = art.cyborg.look,
        .levels = &cyborg_levels,
        .tiles_wide = 1,
        .walk = 1.1,
        .run = 2.0,
        .dash = 3.0,
        .dash_cost = 20,
        .trail = .{ .images = 3, .ring = true },
        .idle_ticks = Player.idle_frame_ticks,
        .drain = 1,
        .can_parry = false,
        .lantern = true,
        .digs = false,
        .kit = &kits.cyborg,
    },
    .vampire = .{
        .weapon = null,
        .armed = false,
        .look = art.vampire.look,
        .levels = &vampire_levels,
        .tiles_wide = 1,
        .walk = 1.1,
        .run = 2.0,
        .dash = 3.0,
        .dash_cost = 20,
        .idle_ticks = Player.idle_frame_ticks,
        .drain = 1,
        .can_parry = false,
        .lantern = false,
        .digs = false,
        .kit = &kits.human,
    },
    .leopard = .{
        .weapon = .strikes,
        .look = art.leopard.look,
        .levels = &leopard_levels,
        .tiles_wide = 1,
        .walk = 1.15,
        .run = 2.1,
        .dash = 2.6,
        .dash_cost = 15,
        .bounds = true,
        .idle_ticks = Player.idle_frame_ticks,
        .drain = 0.75,
        .can_parry = false,
        .lantern = false,
        .digs = false,
        .kit = &leopard_kit,
    },
});

comptime {
    for (std.enums.values(FormId)) |id| {
        const f = forms.get(id);
        if (f.levels.len == 0) @compileError(@tagName(id) ++ " has no level");
        if (id != .human) for (f.levels) |level| {
            if (level.morph == null) @compileError(@tagName(id) ++ " has no morph strip");
        };
    }
}
