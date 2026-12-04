const std = @import("std");
const art = @import("../art.zig");
const combat = @import("../combat.zig");
const kits = @import("../kit.zig");
const Player = @import("../Player.zig");

const Form = @This();

weapon: ?combat.Weapon,
look: art.Look,
tiles_wide: u8,
walk: f32,
run: f32,
dash: f32,
dash_cost: f32,
idle_ticks: u32,
drain: f32,
can_parry: bool,
lantern: bool,
digs: bool,
morph: ?art.Strip,
kit: *const kits.Kit,

pub const FormId = enum(u8) { human, wolf };

pub const forms = std.enums.EnumArray(FormId, Form).init(.{
    .human = .{
        .weapon = null,
        .look = art.player.look,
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
        .morph = null,
        .kit = &kits.human,
    },
    .wolf = .{
        .weapon = .claws,
        .look = art.wolf.look,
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
        .morph = art.wolf.morph,
        .kit = &kits.wolf,
    },
});
