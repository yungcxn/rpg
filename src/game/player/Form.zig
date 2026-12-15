//! one player form (human, wolf, cyborg, vampire or leopard) as data: weapon, cells, speeds, gauge

const std = @import("std");
const fight_combat = @import("../fight/combat.zig");
const fight_forms = @import("../fight/forms.zig");
const audio_kit = @import("../audio/kit.zig");
const pace = @import("pace.zig");
const art_forms_cyborg = @import("../art/forms/cyborg.zig");
const art_forms_leopard = @import("../art/forms/leopard.zig");
const art_player = @import("../art/player.zig");
const art_forms_vampire = @import("../art/forms/vampire.zig");
const art_forms_wolf = @import("../art/forms/wolf.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");

const Form = @This();

// what the form draws at one scariness level: the look, the change into it, and the strips
// that stand in for a motion's default body (the wolf's claws, pounce and howl)
pub const Cells = struct {
    look: EngineSheetStrip.Look,
    morph: ?EngineSheetStrip = null,
    // timed frames of the morph strip into the form and back out (none: even frames)
    change_in: ?[]const EngineSheetStrip.Beat = null,
    change_out: ?[]const EngineSheetStrip.Beat = null,
    bodies: std.enums.EnumArray(fight_combat.Motion, ?EngineSheetStrip.Strips) = .initFill(null),
};

// what a dash leaves behind: afterimages of the body (the landing ring: systems/forms/cyborg.zig)
pub const Trail = struct { images: u8 = 0 };

weapon: ?fight_combat.Weapon,
armed: bool = true,
// the swap key cycles the cyborg's own arms (fight/forms/cyborg.zig), not the right hand's
arms: bool = false,
look: EngineSheetStrip.Look,
levels: []const Cells,
tiles_wide: u8,
walk: f32,
run: f32,
dash: f32,
dash_cost: f32,
trail: Trail = .{},
// the roll is two bounds, the second turning toward the stick (player/bound.zig)
bounds: bool = false,
idle_ticks: u32,
drain: f32,
can_parry: bool,
lantern: bool,
digs: bool,
kit: *const audio_kit.Kit,

pub fn cells(self: *const Form, scariness: u3) *const Cells {
    return &self.levels[@min(scariness -| 1, self.levels.len - 1)];
}

fn wolf_levels() [art_forms_wolf.level_count]Cells {
    var out: [art_forms_wolf.level_count]Cells = undefined;
    for (&out, art_forms_wolf.levels) |*level, wolf| {
        level.* = .{ .look = wolf.look, .morph = wolf.morph };
        level.bodies.set(.claw, wolf.look.swing);
        level.bodies.set(.pounce, wolf.pounce);
        level.bodies.set(.howl, wolf.howl);
    }
    return out;
}

const human_levels = [1]Cells{.{ .look = art_player.look }};
const wolf_cells = wolf_levels();
const cyborg_levels = [1]Cells{.{ .look = art_forms_cyborg.look, .morph = art_forms_cyborg.morph }};
const vampire_levels = [1]Cells{.{
    .look = art_forms_vampire.look,
    .morph = art_forms_vampire.morph,
    .change_in = &art_forms_vampire.change_in,
    .change_out = &art_forms_vampire.change_out,
}};

fn leopard_level() Cells {
    var level: Cells = .{ .look = art_forms_leopard.look, .morph = art_forms_leopard.morph };
    level.bodies.set(.thrust, art_forms_leopard.jab);
    level.bodies.set(.sweep, art_forms_leopard.kick);
    return level;
}
const leopard_levels = [1]Cells{leopard_level()};

pub const forms = std.enums.EnumArray(fight_forms.Id, Form).init(.{
    .human = .{
        .weapon = null,
        .look = art_player.look,
        .levels = &human_levels,
        .tiles_wide = 1,
        .walk = pace.walk_speed,
        .run = pace.run_speed,
        .dash = pace.roll_speed,
        .dash_cost = 5,
        .idle_ticks = pace.idle_frame_ticks,
        .drain = -1.0 / 3.0,
        .can_parry = true,
        .lantern = true,
        .digs = false,
        .kit = &audio_kit.human,
    },
    .wolf = .{
        .weapon = .claws,
        .look = art_forms_wolf.level_1.look,
        .levels = &wolf_cells,
        .tiles_wide = 2,
        .walk = 1.4,
        .run = 2.4,
        .dash = 3.2,
        .dash_cost = 3,
        .idle_ticks = 60,
        .drain = 1,
        .can_parry = false,
        .lantern = false,
        .digs = true,
        .kit = &audio_kit.wolf,
    },
    .cyborg = .{
        .weapon = null,
        .arms = true,
        .look = art_forms_cyborg.look,
        .levels = &cyborg_levels,
        .tiles_wide = 1,
        .walk = 1.1,
        .run = 2.0,
        .dash = 3.0,
        .dash_cost = 4,
        .trail = .{ .images = 3 },
        .idle_ticks = pace.idle_frame_ticks,
        .drain = 1,
        .can_parry = false,
        .lantern = true,
        .digs = false,
        .kit = &audio_kit.cyborg,
    },
    .vampire = .{
        .weapon = null,
        .armed = false,
        .look = art_forms_vampire.look,
        .levels = &vampire_levels,
        .tiles_wide = 1,
        .walk = 1.1,
        .run = 2.0,
        .dash = 3.0,
        .dash_cost = 4,
        .idle_ticks = pace.idle_frame_ticks,
        .drain = 1,
        .can_parry = false,
        .lantern = false,
        .digs = false,
        .kit = &audio_kit.human,
    },
    .leopard = .{
        .weapon = .strikes,
        .look = art_forms_leopard.look,
        .levels = &leopard_levels,
        .tiles_wide = 1,
        .walk = 1.15,
        .run = 2.1,
        .dash = 2.6,
        .dash_cost = 3,
        .bounds = true,
        .idle_ticks = pace.idle_frame_ticks,
        .drain = 0.75,
        .can_parry = false,
        .lantern = false,
        .digs = false,
        .kit = &audio_kit.leopard,
    },
});

comptime {
    for (std.enums.values(fight_forms.Id)) |id| {
        const f = forms.get(id);
        if (f.levels.len == 0) @compileError(@tagName(id) ++ " has no level");
        if (id != .human) for (f.levels) |level| {
            if (level.morph == null) @compileError(@tagName(id) ++ " has no morph strip");
        };
    }
}
