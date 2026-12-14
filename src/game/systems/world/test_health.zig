//! tests: the player's health: thorns, hits, hearts, the well, caps, falling to 0

const std = @import("std");
const player_health = @import("../../player/health.zig");
const overworld = @import("../../world/overworld.zig");
const Game = @import("../../Game.zig");
const Skilltree = @import("../../Skilltree.zig");
const menus = @import("../menus.zig");
const Player = @import("../../Player.zig");
const interact = @import("interact.zig");
const test_util = @import("../test_util.zig");
const engine = @import("engine");
const interactables = @import("../../entities/interactables.zig");

test "rolling through thorns: the middle of the roll takes no harm" {
    const t = std.testing;
    var g = Game.init_plain();
    const r = overworld.baked.hazards[0];
    g.player.place(.{ r[0] + r[2] / 2 - 8, r[1] + r[3] - 24 - 3 });
    g.player.mode = .roll;
    g.player.mode_ticks = 5;
    g.player.roll_vel = .{ 0, 0 };
    g.step(.empty);
    try t.expectEqual(@as(u16, Skilltree.start_health), g.vitals.health);
}

test "thorns hurt: half a heart, knockback, blink, then hurt again; apples heal" {
    const t = std.testing;
    var g = Game.init_plain();
    const r = overworld.baked.hazards[0];
    g.player.place(.{ r[0] + r[2] / 2 - 8, r[1] + r[3] - 24 - 3 });
    g.step(.empty);
    try t.expectEqual(@as(u16, Skilltree.start_health - player_health.half_heart), g.vitals.health);
    try t.expect(g.sounds.contains(.hurt) and g.vitals.hurt_cool > 0);
    const before = g.player.pos;
    g.step(.empty);
    try t.expect(g.player.pos[1] > before[1]);
    g.inventory.owned = .initMany(&.{ .hedgecutter, .moon });
    _ = g.inventory.add(.apple, 1);
    g.step(test_util.press(.bag));
    g.step(.empty);
    g.step(test_util.press(.interact));
    try t.expectEqual(@as(u16, Skilltree.start_health), g.vitals.health);
    try t.expect(g.sounds.contains(.eat));
}

test "a hit breaks a swing and the player flinches, then stands again" {
    const t = std.testing;
    var g = Game.init_plain();
    g.step(test_util.press(.attack));
    try t.expectEqual(Player.Mode.attack, g.player.mode);
    g.hurt(player_health.half_heart, .{ g.player.pos[0] + 8, g.player.pos[1] + 40 });
    try t.expect(g.player.mode != .attack and g.player.flinching());
    for (0..20) |_| g.step(.empty);
    try t.expect(!g.player.flinching());
}

test "falling to 0 hearts: back at the start, full health" {
    const t = std.testing;
    var g = Game.init_plain();
    const r = overworld.baked.hazards[0];
    g.vitals.health = 1;
    g.player.place(.{ r[0] + r[2] / 2 - 8, r[1] + r[3] - 24 - 3 });
    g.step(.empty);
    try t.expectEqual(@as(u16, Skilltree.start_health), g.vitals.health);
    try t.expectEqual(overworld.baked.spawn, g.player.pos);
    try t.expect(g.sounds.contains(.respawn));
}

test "the well heals fully" {
    const t = std.testing;
    var g = Game.init_plain();
    const i = std.mem.indexOfScalar(
        interactables.Interactable,
        overworld.baked.interactable_kind,
        .well,
    ).?;
    const p = overworld.baked.interactable_pos[i];
    g.vitals.health = 1;
    test_util.face_from_below(&g, .{ p[0], p[1] + engine.layout.tile_px });
    g.step(test_util.press(.interact));
    try t.expectEqual(@as(u16, Skilltree.start_health), g.vitals.health);
    try t.expect(g.sounds.contains(.bucket));
}

test "a whole new heart or vessel refills to the new max, the vessel both bars; a piece not" {
    const t = std.testing;
    var g = Game.init_plain();
    g.vitals.health = 1;
    g.vitals.stamina = 10;
    g.vitals.mana = 10;
    for (0..Skilltree.pieces_per - 1) |_| {
        g.add_heart_piece();
        g.add_vessel_piece();
    }
    try t.expectEqual(@as(u16, 1), g.vitals.health);
    try t.expectEqual(@as(f32, 10), g.vitals.stamina);
    g.add_heart_piece();
    try t.expectEqual(g.skilltree.max_health, g.vitals.health);
    try t.expectEqual(@as(f32, 10), g.vitals.stamina);
    try t.expectEqual(@as(f32, 10), g.vitals.mana);
    g.add_vessel_piece();
    try t.expectEqual(@as(f32, @floatFromInt(g.skilltree.vessel)), g.vitals.stamina);
    try t.expectEqual(@as(f32, @floatFromInt(g.skilltree.vessel)), g.vitals.mana);
    try t.expect(g.skilltree.max_health > Skilltree.start_health);

    g.skilltree.max_health = Skilltree.heart_cap;
    g.vitals.health = 1;
    for (0..Skilltree.pieces_per) |_| g.add_heart_piece();
    try t.expectEqual(@as(u16, 1), g.vitals.health);
}

test "health and stamina cap at the skill tree: pieces bought, hurt, heal, well, apple, regen" {
    const t = std.testing;
    const kinds = overworld.baked.interactable_kind;
    const well = for (kinds, 0..) |kind, i| {
        if (kind == .well) break i;
    } else unreachable;
    for (0..21) |pieces| {
        var g = Game.init_plain();
        for (0..pieces) |_| {
            g.add_heart_piece();
            g.add_vessel_piece();
        }
        const full = g.skilltree.max_health;
        const vessel: f32 = @floatFromInt(g.skilltree.vessel);
        try t.expect(full >= Skilltree.start_health and full <= Skilltree.heart_cap);

        g.vitals.health = 1;
        interact.use_interactable(&g, well);
        try t.expectEqual(full, g.vitals.health);

        g.vitals.health = full - 1;
        _ = g.inventory.add(.apple, 2);
        menus.eat(&g, 0);
        try t.expectEqual(full, g.vitals.health);
        const left = g.inventory.count_of(.apple);
        menus.eat(&g, 0);
        try t.expectEqual(left, g.inventory.count_of(.apple));
        try t.expectEqual(full, g.vitals.health);

        g.hurt(full, .{ 0, 0 });
        try t.expectEqual(full, g.vitals.health);

        g.vitals.stamina = 0;
        g.vitals.stamina_rest = 0;
        for (0..400) |_| {
            g.step(.empty);
            try t.expect(g.vitals.stamina <= vessel);
        }
        try t.expectEqual(vessel, g.vitals.stamina);
    }
}
