//! tests: the world around the player: interactables, items, ledges, water, rain, menus, health
// FIXME: the catch all test file: 31 tests over talk, the bag, steps, thorns, interactables,
// carrying, ledges, water, the well, menus, the skill tree, the cards and health caps. Split by
// topic beside their code (Carry, Reach/interact, the menu and bag ones with ui), so a reader finds
// a rule's test where the rule lives

const std = @import("std");
const cards = @import("../../cards.zig");
const Binder = @import("../../cards/Binder.zig");
const CardsMenu = @import("../../ui/CardsMenu.zig");
const SkilltreeMenu = @import("../../ui/SkilltreeMenu.zig");
const menus = @import("../menus.zig");
const overworld = @import("../../world/overworld.zig");
const Player = @import("../../Player.zig");
const controls = @import("../../input/controls.zig");
const lighting = @import("../../world/lighting.zig");
const dialogue = @import("../../ui/dialogue.zig");
const speakers = @import("../../audio/speakers.zig");
const sfx = @import("../../audio/sfx.zig");
const particles = @import("../../fx/particles.zig");
const motion = @import("../../ui/motion.zig");
const Game = @import("../../Game.zig");
const Skilltree = @import("../../Skilltree.zig");
const interact = @import("interact.zig");
const test_util = @import("../test_util.zig");
const engine = @import("engine");
const items = @import("../../items.zig");
const listener = @import("listener.zig");
const Bag = @import("../../ui/Bag.zig");
const interactables = @import("../../entities/interactables.zig");
const objects = @import("../../entities/objects.zig");
const grid = @import("../../world/overworld/grid.zig");

test "roll needs a fresh press" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    var roll: controls.Actions = .empty;
    roll.insert(.roll);
    g.step(roll);
    try t.expectEqual(Player.Mode.roll, g.player.mode);
    for (0..Player.roll_ticks + 5) |_| g.step(roll);
    try t.expectEqual(Player.Mode.idle, g.player.mode);
}

test "talk to the princess: E opens, finishes the typing, pages on, closes" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.step(test_util.press(.interact));
    try t.expect(g.talk == null);
    g.step(.empty);
    const pr = g.overworld.princess;
    g.player.pos = .{ pr[0] - 13, pr[1] };
    g.player.dir = .right;
    try t.expect(interact.can_talk(&g));
    g.step(test_util.press(.interact));
    try t.expectEqual(@as(u8, 0), g.talk.?.page);
    for (0..motion.open_ticks + 4) |_| g.step(test_util.press(.interact));
    try t.expect(!g.talk.?.done() and g.talk.?.text().len > 0);
    const before = g.player.pos;
    g.step(test_util.press(.left));
    try t.expectEqual(before, g.player.pos);
    for (1..dialogue.princess.pages.len) |page| {
        g.step(test_util.press(.interact));
        try t.expect(g.talk.?.done());
        g.step(.empty);
        g.step(test_util.press(.interact));
        try t.expectEqual(@as(u8, @intCast(page)), g.talk.?.page);
        g.step(.empty);
    }
    g.step(test_util.press(.interact));
    g.step(.empty);
    g.step(test_util.press(.interact));
    try t.expect(g.talk == null);
    g.player.dir = .left;
    try t.expect(!interact.can_talk(&g));
}

test "talk: a voice blips on the tick its letter types, rests on spaces and pauses" {
    const t = std.testing;
    const all = [_]*const dialogue.Speech{
        &dialogue.princess,        &dialogue.signs.values[0], &dialogue.signs.values[1],
        &dialogue.signs.values[3], &dialogue.signs.values[5], &dialogue.vending_empty,
    };
    for (all) |line| {
        var g = Game.init_plain(&overworld.baked);
        g.talk = .{ .speech = line, .wait = 0 };
        const every = line.speaker.on == .letter;
        var blips: usize = 0;
        while (!g.talk.?.done()) {
            const before = g.talk.?.text().len;
            g.step(.empty);
            const now = g.talk.?.text();
            const said = g.sounds.as_set().intersectWith(speakers.sounds).count();
            try t.expect(said <= 1);
            const typed = now.len > before;
            const letter = typed and std.ascii.isAlphabetic(now[before]);
            if (said == 1) try t.expect(letter);
            if (every and letter) try t.expect(said == 1);
            blips += said;
        }
        try t.expect(blips > 0);
    }
    var g = Game.init_plain(&overworld.baked);
    g.talk = .{ .speech = &dialogue.signs.values[0], .wait = 0 };
    for (0..10) |_| g.step(.empty);
    g.step(test_util.press(.interact));
    try t.expect(g.talk.?.done());
    for (0..30) |_| {
        g.step(.empty);
        try t.expectEqual(@as(usize, 0), g.sounds.as_set().intersectWith(speakers.sounds).count());
    }
}

test "pick up the lantern: E takes it into the hand, Left cycles it away and back" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    const i = std.mem.indexOfScalar(items.Id, g.overworld.pickup_item, .lantern).?;
    g.player.place(.{ g.overworld.pickup_pos[i][0] - 2, g.overworld.pickup_pos[i][1] - 16 });
    try t.expectEqual(@as(?usize, i), interact.pickup_in_reach(&g));
    g.step(test_util.press(.interact));
    try t.expect(g.progress.taken.isSet(i) and g.inventory.held() == .lantern);
    try t.expectEqual(@as(?usize, null), interact.pickup_in_reach(&g));
    g.step(test_util.press(.left_hand));
    try t.expectEqual(@as(?items.Id, null), g.inventory.held());
    g.step(.empty);
    g.step(test_util.press(.left_hand));
    g.step(.empty);
    g.step(test_util.press(.left_hand));
    try t.expectEqual(@as(?items.Id, .lantern), g.inventory.held());
}

test "the bag opens and closes with I, the world waits meanwhile" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.step(test_util.press(.bag));
    try t.expect(g.open(.bag));
    const before = g.player.pos;
    var walk = test_util.press(.right);
    walk.insert(.bag);
    for (0..5) |_| g.step(walk);
    try t.expectEqual(before, g.player.pos);
    g.step(.empty);
    g.step(test_util.press(.bag));
    try t.expect(!g.open(.bag));
}

test "the bag: opens on the first grid thing, E lifts it onto a slot, food is eaten, Esc closes" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    _ = g.inventory.add(.lantern, 1);
    _ = g.inventory.add(.apple, 2);
    g.inventory.left = @splat(null);
    g.vitals.health = 1;
    g.step(test_util.press(.bag));
    try t.expectEqual(@as(u8, Bag.first_grid), g.windows.bag.at);
    try t.expectEqual(@as(u8, 2), g.ui.hud.toast_n);
    g.step(.empty);
    g.step(test_util.press(.interact));
    try t.expectEqual(@as(?u8, Bag.first_grid), g.windows.bag.lift);
    g.step(.empty);
    g.step(test_util.press(.up));
    try t.expect(g.ui.cursor.dy != 0);
    g.step(.empty);
    g.step(test_util.press(.interact));
    try t.expectEqual([3]?items.Id{ .lantern, null, null }, g.inventory.left);
    g.step(.empty);
    g.step(test_util.press(.down));
    try t.expectEqual(@as(u8, Bag.first_grid), g.windows.bag.at);
    g.step(.empty);
    g.step(test_util.press(.interact));
    try t.expect(g.sounds.contains(.eat) and g.ui.cursor.used == 1);
    try t.expectEqual(@as(u8, 3), g.vitals.health);
    try t.expectEqual(@as(u8, 1), g.inventory.count_of(.apple));
    g.step(test_util.press(.right));
    g.step(.empty);
    g.step(test_util.press(.interact));
    try t.expect(!g.sounds.contains(.eat) and g.inventory.count_of(.apple) == 1);
    g.step(.empty);
    g.step(test_util.press(.menu));
    try t.expect(!g.open(.bag) and !g.open(.menu) and g.sounds.contains(.bag_close));
}

test "sounds: steps while walking, roll, pickup, bag, item switch" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    var heard: sfx.Set = .empty;
    for (0..60) |_| {
        g.step(test_util.press(.right));
        heard = heard.unionWith(g.sounds.as_set());
    }
    try t.expect(heard.contains(.step) and heard.contains(.step_b) and !heard.contains(.roll));
    g.step(test_util.press(.roll));
    try t.expect(g.sounds.contains(.roll));
    g.step(.empty);
    g.step(test_util.press(.bag));
    try t.expect(g.sounds.contains(.bag_open));
    g.step(.empty);
    g.step(test_util.press(.bag));
    try t.expect(g.sounds.contains(.bag_close));
    _ = g.inventory.add(.lantern, 1);
    g.step(test_util.press(.left_hand));
    try t.expect(g.sounds.contains(.switch_item));
    const i = std.mem.indexOfScalar(items.Id, g.overworld.pickup_item, .apple).?;
    g.player.place(.{ g.overworld.pickup_pos[i][0] - 2, g.overworld.pickup_pos[i][1] - 16 });
    g.step(test_util.press(.interact));
    try t.expect(g.sounds.contains(.pickup));
}

test "thorns hurt: half a heart, knockback, blink, then hurt again; apples heal" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    const r = g.overworld.hazards[0];
    g.player.place(.{ r[0] + r[2] / 2 - 8, r[1] + r[3] - 24 - 3 });
    g.step(.empty);
    try t.expectEqual(@as(u8, Skilltree.start_health - 1), g.vitals.health);
    try t.expect(g.sounds.contains(.hurt) and g.vitals.hurt_cool > 0);
    const before = g.player.pos;
    g.step(.empty);
    try t.expect(g.player.pos[1] > before[1]);
    _ = g.inventory.add(.apple, 1);
    g.step(test_util.press(.bag));
    g.step(.empty);
    g.step(test_util.press(.interact));
    try t.expectEqual(@as(u8, Skilltree.start_health), g.vitals.health);
    try t.expect(g.sounds.contains(.eat));
}

test "a hit breaks a swing and the player flinches, then stands again" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.step(test_util.press(.attack));
    try t.expectEqual(Player.Mode.attack, g.player.mode);
    g.hurt(1, .{ g.player.pos[0] + 8, g.player.pos[1] + 40 });
    try t.expect(g.player.mode != .attack and g.player.flinching());
    for (0..20) |_| g.step(.empty);
    try t.expect(!g.player.flinching());
}

test "falling to 0 hearts: back at the start, full health" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    const r = g.overworld.hazards[0];
    g.vitals.health = 1;
    g.player.place(.{ r[0] + r[2] / 2 - 8, r[1] + r[3] - 24 - 3 });
    g.step(.empty);
    try t.expectEqual(@as(u8, Skilltree.start_health), g.vitals.health);
    try t.expectEqual(g.overworld.spawn, g.player.pos);
    try t.expect(g.sounds.contains(.respawn));
}

test "interactables: a sign talks, a chest gives apples once, the vending machine one soda" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    const kinds = g.overworld.interactable_kind;
    for ([_]interactables.Interactable{ .sign, .chest, .vending }) |kind| {
        const i = std.mem.indexOfScalar(interactables.Interactable, kinds, kind).?;
        const p = g.overworld.interactable_pos[i];
        const below: f32 = if (kind == .vending) engine.layout.tile_px else 0;
        const foot_y = p[1] + below;
        g.talk = null;
        g.player.place(.{ p[0], foot_y + engine.layout.tile_px - 24 });
        g.player.dir = .up;
        try t.expectEqual(@as(?usize, i), interact.interactable_in_reach(&g));
        g.step(.empty);
        g.step(test_util.press(.interact));
        switch (kind) {
            .sign => try t.expect(g.talk != null),
            .chest => {
                try t.expect(g.progress.used.isSet(i) and g.inventory.has(.apple));
                const apples = g.inventory.count[0];
                g.step(.empty);
                g.step(test_util.press(.interact));
                try t.expectEqual(apples, g.inventory.count[0]);
            },
            .vending => try t.expect(g.progress.used.isSet(i) and g.inventory.has(.soda)),
            else => unreachable,
        }
    }
}

fn first_object(g: *const Game, kind: objects.Object) usize {
    return std.mem.indexOfScalar(objects.Object, g.overworld.obj_kind, kind).?;
}

fn face_from_below(g: *Game, p: @Vector(2, f32)) void {
    g.player.place(.{ p[0], p[1] + engine.layout.tile_px - 24 + 1 });
    g.player.dir = .up;
}

test "lift a pot: its tile opens; throw it: it flies, shatters, the sound plays" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    const i = first_object(&g, .pot);
    const p = g.overworld.obj_pos[i];
    try t.expect(g.solid[overworld.tile_index(p)]);
    face_from_below(&g, p);
    g.step(test_util.press(.interact));
    try t.expectEqual(@as(?usize, i), g.carry.held);
    try t.expect(!g.solid[overworld.tile_index(p)] and g.sounds.contains(.lift));
    g.step(.empty);
    g.step(test_util.press(.roll));
    try t.expect(g.player.mode != .roll);
    g.step(.empty);
    g.step(test_util.press(.interact));
    try t.expect(g.carry.held == null and g.carry.shot != null);
    var broke = false;
    for (0..60) |_| {
        g.step(.empty);
        if (g.sounds.contains(.shatter)) broke = true;
    }
    try t.expect(broke and g.carry.shot == null);
}

test "a throw leaves the hands at mouth height and lands as far out as the head height throw" {
    const t = std.testing;
    const Carry = @import("../fight/carry.zig");
    var g = Game.init_plain(&overworld.baked);
    const p = g.overworld.obj_pos[first_object(&g, .pot)];
    face_from_below(&g, p);
    g.step(test_util.press(.interact));
    g.step(.empty);
    g.player.dir = .right;
    g.step(test_util.press(.interact));
    const flown_its_first_tick = Carry.release_height + Carry.throw_lift;
    try t.expectApproxEqAbs(flown_its_first_tick, g.carry.shot.?.z, 0.001);
    const mouth_below_sprite_top = 18.5;
    const ink_middle_in_cell = 10.5;
    const release = g.player.feet_middle()[1] - engine.layout.tile_px - Carry.release_height;
    const pot_middle = release + ink_middle_in_cell;
    try t.expectApproxEqAbs(g.player.pos[1] + mouth_below_sprite_top, pot_middle, 1);
    const head_height_throw = airborne_ticks(18, 0.7, Carry.throw_gravity);
    const g_ = Carry.throw_gravity;
    const mouth = airborne_ticks(Carry.release_height, Carry.throw_lift, g_);
    try t.expectEqual(head_height_throw, mouth);
}

fn airborne_ticks(z0: f32, vz0: f32, gravity: f32) u32 {
    var ticks: u32 = 0;
    var z = z0;
    var vz = vz0;
    while (z > 0) : (ticks += 1) {
        z += vz;
        vz -= gravity;
    }
    return ticks;
}

test "a lift holds the player still, then the carry walks; a throw plays its frames out" {
    const t = std.testing;
    const Carry = @import("../fight/carry.zig");
    var g = Game.init_plain(&overworld.baked);
    const p = g.overworld.obj_pos[first_object(&g, .pot)];
    face_from_below(&g, p);
    g.step(test_util.press(.interact));
    try t.expectEqual(Carry.lift_ticks - 1, g.carry.hold.lift);
    var walk: controls.Actions = .empty;
    walk.insert(.down);
    const still = g.player.pos;
    for (0..Carry.lift_ticks - 1) |_| g.step(walk);
    try t.expect(g.carry.hold.lift == 0 and g.player.pos[1] == still[1]);
    for (0..4) |_| g.step(walk);
    try t.expect(g.player.pos[1] > still[1] and g.carry.held != null);
    g.step(.empty);
    g.step(test_util.press(.interact));
    try t.expect(g.carry.held == null and g.carry.hold.throw == Carry.throw_ticks - 1);
    for (0..Carry.throw_ticks) |_| g.step(.empty);
    try t.expectEqual(0, g.carry.hold.throw);
}

test "rolling into a bush cuts it, leaves fly, the way opens" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    const i = first_object(&g, .bush);
    const p = g.overworld.obj_pos[i];
    face_from_below(&g, p);
    g.step(test_util.press(.roll));
    var cut = false;
    for (0..10) |_| {
        g.step(.empty);
        if (g.sounds.contains(.rustle)) cut = true;
    }
    try t.expect(cut and g.progress.gone.isSet(i) and !g.solid[overworld.tile_index(p)]);
}

test "a ledge: walking south hops down it, from below it is a wall" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    const li = std.mem.indexOfScalar(bool, &g.overworld.ledge, true).?;
    const lx: f32 = @floatFromInt(li % grid.w * engine.layout.tile_px);
    const ly: f32 = @floatFromInt(li / grid.w * engine.layout.tile_px);
    g.player.place(.{ lx + 16, ly - 32 });
    var hopped = false;
    for (0..40) |_| {
        g.step(test_util.press(.down));
        if (g.sounds.contains(.hop)) hopped = true;
    }
    try t.expect(hopped and g.player.pos[1] > ly);
    for (0..80) |_| g.step(test_util.press(.up));
    try t.expect(g.player.feet()[1] >= ly + engine.layout.tile_px - 0.01);
}

test "shallow water slows the player down" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    const si = std.mem.indexOfScalar(bool, &g.overworld.shallow, true).?;
    const sx: f32 = @floatFromInt(si % grid.w * engine.layout.tile_px);
    const sy: f32 = @floatFromInt(si / grid.w * engine.layout.tile_px);
    g.player.place(.{ sx + 16, sy + 16 - 28 });
    const x0 = g.player.pos[0];
    for (0..10) |_| g.step(test_util.press(.right));
    const in_water = g.player.pos[0] - x0;
    g.player.place(g.overworld.spawn);
    const x1 = g.player.pos[0];
    for (0..10) |_| g.step(test_util.press(.right));
    try t.expect(in_water < g.player.pos[0] - x1);
}

test "the well heals fully" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    const i = std.mem.indexOfScalar(
        interactables.Interactable,
        g.overworld.interactable_kind,
        .well,
    ).?;
    const p = g.overworld.interactable_pos[i];
    g.vitals.health = 1;
    face_from_below(&g, .{ p[0], p[1] + engine.layout.tile_px });
    g.step(test_util.press(.interact));
    try t.expectEqual(@as(u8, Skilltree.start_health), g.vitals.health);
    try t.expect(g.sounds.contains(.bucket));
}

// FIXME: compares only pos and tick, and test_particles.zig keeps a second determinism test for
// the particles: one test comparing the whole Game state (std.meta.eql, or the coming state
// dump) replaces both and covers every system
test "same controls, same result" {
    var a = Game.init_plain(&overworld.baked);
    var b = Game.init_plain(&overworld.baked);
    var acts: controls.Actions = .empty;
    for (0..300) |i| {
        acts = .empty;
        if (i % 7 < 4) acts.insert(.right);
        if (i % 11 < 3) acts.insert(.up);
        if (i % 50 == 0) acts.insert(.roll);
        if (i % 3 == 0) acts.insert(.run);
        a.step(acts);
        b.step(acts);
    }
    try std.testing.expectEqual(a.player.pos, b.player.pos);
    try std.testing.expectEqual(a.tick, b.tick);
}

test "the pond is heard from its nearest water tile, nothing without sources" {
    const t = std.testing;
    try t.expect(overworld.baked.water.len > 0);
    const w0 = overworld.baked.water[0];
    const d = listener.nearest(overworld.baked.water, .{ w0[0] - 30, w0[1] }).?;
    try t.expect(d[0] <= 30 and d[0] > 0);
    try t.expectEqual(@as(?@Vector(2, f32), null), listener.nearest(&.{}, .{ 0, 0 }));
}

test "the ground soaks up in rain and dries slowly after" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.weather_forced = .{ .kind = .rain, .strength = 1 };
    for (0..700) |_| g.step(.empty);
    try t.expect(g.vitals.wetness > 0.95);
    g.weather_forced = .{};
    for (0..lighting.ticks_per_hour) |_| g.step(.empty);
    try t.expect(g.vitals.wetness > 0.3 and g.vitals.wetness < 0.7);
    for (0..2 * lighting.ticks_per_hour) |_| g.step(.empty);
    try t.expectEqual(@as(f32, 0), g.vitals.wetness);
}

fn tap(g: *Game, a: controls.Action) void {
    g.step(.initOne(a));
    g.step(.empty);
}

test "the controls menu lists a Tree row bound to the skilltree action" {
    var found = false;
    for (controls.menu_groups) |g| for (g.entries) |e| {
        found = found or e.act == .skilltree;
    };
    try std.testing.expect(found);
}

test "the skill tree opens from the world and the controls menu, walks, refuses, buys and closes" {
    const t = std.testing;
    var g = Game.init(&overworld.baked);
    tap(&g, .skilltree);
    try t.expect(g.open(.skilltree) and !g.open(.menu));
    try t.expectEqual(Player.Mode.idle, g.player.mode);
    tap(&g, .skilltree);
    try t.expect(!g.open(.skilltree) and !g.open(.menu));
    tap(&g, .menu);
    try t.expect(g.open(.menu) and !g.open(.skilltree));
    const tick = g.tick;
    g.step(.initOne(.skilltree));
    try t.expect(g.open(.skilltree) and g.open(.menu) and g.windows.skilltree.rising());
    try t.expect(g.sounds.contains(.skilltree_rise) and g.sounds.contains(.skilltree_breath));
    g.step(.empty);
    tap(&g, .right);
    try t.expect(!g.windows.skilltree.rising());
    try t.expect(g.windows.skilltree.node != .blade_root);
    g.windows.skilltree.node = .hedgecutter_rule;
    g.step(.initOne(.interact));
    try t.expect(g.sounds.contains(.skilltree_knock));
    try t.expectEqual(@as(?SkilltreeMenu.Status, .locked), g.windows.skilltree.note);
    g.step(.empty);
    g.windows.skilltree.node = .blade_root;
    const before = g.skilltree.enhancers;
    for (0..SkilltreeMenu.hold_ticks - 1) |_| g.step(.initOne(.interact));
    try t.expectEqual(before, g.skilltree.enhancers);
    g.step(.initOne(.interact));
    try t.expect(g.sounds.contains(.level_up));
    try t.expectEqual(before - 1, g.skilltree.enhancers);
    try t.expect(g.skilltree.owned.contains(.blade_root));
    g.step(.empty);
    tap(&g, .menu);
    try t.expect(!g.open(.skilltree) and g.open(.menu));
    tap(&g, .menu);
    try t.expect(!g.open(.menu));
    try t.expectEqual(tick + 1, g.tick);
}

test "the controls menu holds the world, closes on its key, quits on the item key" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    const esc = controls.Actions.initOne(.menu);
    const right = controls.Actions.initOne(.right);
    g.step(esc);
    try t.expect(g.open(.menu) and g.sounds.contains(.bag_open));
    const tick = g.tick;
    const at = g.player.pos;
    for (0..30) |_| g.step(right);
    try t.expectEqual(tick, g.tick);
    try t.expectEqual(at, g.player.pos);
    g.step(.empty);
    g.step(esc);
    try t.expect(!g.open(.menu));
    for (0..30) |_| g.step(right);
    try t.expect(g.tick > tick and g.player.pos[0] > at[0]);
    try t.expect(!g.windows.quit);
    g.step(esc);
    g.step(.empty);
    g.step(controls.Actions.initOne(.quit));
    try t.expect(g.windows.quit);
    var h = Game.init_plain(&overworld.baked);
    h.step(controls.Actions.initOne(.quit));
    try t.expect(!h.windows.quit);
}

test "the controls menu lists a Cards row bound to the cards action" {
    var found = false;
    for (controls.menu_groups) |g| for (g.entries) |e| {
        found = found or e.act == .cards;
    };
    try std.testing.expect(found);
}

test "the binder opens from the world or the pause menu, wears a card at the well, hud shows it" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.weather_forced = .{};
    tap(&g, .cards);
    try t.expect(g.open(.cards) and !g.open(.menu));
    tap(&g, .cards);
    try t.expect(!g.open(.cards) and !g.open(.menu));
    g.teleport(20, 21);
    try t.expect(g.near_well());
    tap(&g, .menu);
    tap(&g, .cards);
    try t.expect(g.open(.cards) and g.open(.menu));
    try t.expectEqual(@as(u8, 0), g.cards.worn_count());
    g.step(.initOne(.interact));
    try t.expect(g.sounds.contains(.sleeve_crinkle));
    g.step(.empty);
    var snapped = false;
    for (0..CardsMenu.anim_ticks) |_| {
        g.step(.empty);
        snapped = snapped or g.sounds.contains(.card_snap);
    }
    try t.expect(snapped);
    try t.expectEqual(@as(?cards.Id, .slow_soul), g.cards.worn[0]);
    try t.expectEqual(Binder.Mini.lit, g.cards.mini_of(0, g.card_context()));
    tap(&g, .menu);
    try t.expect(!g.open(.cards) and g.open(.menu));
    tap(&g, .menu);
    try t.expect(!g.open(.menu));
}

test "away from the well the binder refuses a swap" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.teleport(40, 30);
    try t.expect(!g.near_well());
    tap(&g, .menu);
    tap(&g, .cards);
    g.step(.initOne(.interact));
    try t.expect(g.sounds.contains(.skilltree_knock));
    try t.expectEqual(@as(u8, 0), g.cards.worn_count());
    try t.expectEqual(@as(?CardsMenu.Note, .not_here), g.windows.cards.note);
}

test "two cards worn one after the other through the game" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.teleport(20, 21);
    tap(&g, .menu);
    tap(&g, .cards);
    tap(&g, .interact);
    for (0..CardsMenu.anim_ticks + 10) |_| g.step(.empty);
    try t.expectEqual(@as(?cards.Id, .slow_soul), g.cards.worn[0]);
    tap(&g, .right);
    try t.expectEqual(@as(u8, 1), g.windows.cards.pocket);
    tap(&g, .interact);
    try t.expect(g.windows.cards.anim != null);
    for (0..CardsMenu.anim_ticks + 10) |_| g.step(.empty);
    try t.expectEqual(@as(?cards.Id, .homesick), g.cards.worn[1]);
}

test "card context: night is the lighting's night, tall plants are the tile under the feet" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);

    g.day_tick = @intFromFloat(20.6 * lighting.ticks_per_hour);
    try t.expect(g.card_context().night);
    g.day_tick = @intFromFloat(5.5 * lighting.ticks_per_hour);
    try t.expect(!g.card_context().night);
    g.day_tick = 12 * lighting.ticks_per_hour;
    try t.expect(!g.card_context().night);

    var spot: ?usize = null;
    for (g.overworld.tall, 0..) |plant, i| {
        if (plant != .none) {
            spot = i;
            break;
        }
    }
    const index = spot orelse return error.NoTallPlantInWorld;
    const centre = @Vector(2, f32){
        (@as(f32, @floatFromInt(index % grid.w)) + 0.5) * engine.layout.tile_px,
        (@as(f32, @floatFromInt(index / grid.w)) + 0.5) * engine.layout.tile_px,
    };
    const offset = g.player.feet_middle();
    g.player.place(.{
        centre[0] - (offset[0] - g.player.pos[0]),
        centre[1] - (offset[1] - g.player.pos[1]),
    });
    try t.expect(g.card_context().tall_plants);
    g.teleport(0, 0);
    try t.expect(!g.card_context().tall_plants);
}

test "a whole new heart or vessel refills to the new max; a lone piece does not" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.vitals.health = 1;
    g.vitals.stamina = 10;
    for (0..Skilltree.pieces_per - 1) |_| {
        g.add_heart_piece();
        g.add_stamina_piece();
    }
    try t.expectEqual(@as(u8, 1), g.vitals.health);
    try t.expectEqual(@as(f32, 10), g.vitals.stamina);
    g.add_heart_piece();
    try t.expectEqual(g.skilltree.max_health, g.vitals.health);
    try t.expectEqual(@as(f32, 10), g.vitals.stamina);
    g.add_stamina_piece();
    try t.expectEqual(@as(f32, @floatFromInt(g.skilltree.stamina_max)), g.vitals.stamina);
    try t.expect(g.skilltree.max_health > Skilltree.start_health);

    g.skilltree.max_health = Skilltree.heart_cap;
    g.vitals.health = 1;
    for (0..Skilltree.pieces_per) |_| g.add_heart_piece();
    try t.expectEqual(@as(u8, 1), g.vitals.health);
}

test "health and stamina cap at the skill tree: pieces bought, hurt, heal, well, apple, regen" {
    const t = std.testing;
    const kinds = overworld.baked.interactable_kind;
    const well = for (kinds, 0..) |kind, i| {
        if (kind == .well) break i;
    } else unreachable;
    for (0..21) |pieces| {
        var g = Game.init_plain(&overworld.baked);
        for (0..pieces) |_| {
            g.add_heart_piece();
            g.add_stamina_piece();
        }
        const full = g.skilltree.max_health;
        const vessel: f32 = @floatFromInt(g.skilltree.stamina_max);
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
