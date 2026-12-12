//! tests: the player fights with swings, stamina, spells and juice
// FIXME: a grab bag of 22 tests (swing timing, stamina, thorns, dummy, bushes, rocks, thunder,
// mana, blade levels, juice, poison, gunk, hit stop) beside weapon tests that live in their
// weapon files; seven imports unused (dialogue, speakers, items, ambience ...): split by topic

const std = @import("std");
const overworld = @import("../../world/overworld.zig");
const Player = @import("../../Player.zig");
const controls = @import("../../input/controls.zig");
const dialogue = @import("../../ui/dialogue.zig");
const speakers = @import("../../audio/speakers.zig");
const sfx = @import("../../audio/sfx.zig");
const ambience = @import("../../audio/ambience.zig");
const combat = @import("../../fight/combat.zig");
const Game = @import("../../Game.zig");
const Skilltree = @import("../../Skilltree.zig");
const fight_hits = @import("hits.zig");
const max_stamina: f32 = Skilltree.start_stamina;
const test_util = @import("../test_util.zig");
const art_player = @import("../../art/player.zig");
const engine = @import("engine");
const recipes = @import("recipes");
const Form = @import("../../player/Form.zig");
const objects = @import("../../entities/objects.zig");
const Status = @import("Status.zig");
const grid = @import("../../world/overworld/grid.zig");

test "a sword swing: wind up, the blade out for its middle ticks, then back to idle" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.step(test_util.press(.attack));
    try t.expectEqual(Player.Mode.attack, g.player.mode);
    try t.expect(g.sounds.contains(.swing));
    var out: u32 = 0;
    for (0..test_util.light1.total()) |_| {
        if (g.player.sword_box() != null) out += 1;
        g.step(.empty);
    }
    try t.expectEqual(@as(u32, test_util.light1.active), out);
    try t.expectEqual(Player.Mode.idle, g.player.mode);
    g.player.dir = .right;
    g.step(.empty);
    g.step(test_util.press(.attack));
    for (0..test_util.light1.windup) |_| g.step(.empty);
    const box = g.player.sword_box().?;
    const f = g.player.feet();
    try t.expect(box[0] >= f[0] + f[2] - 0.01);
}

test "stamina: swings and rolls spend it, an empty bar starts nothing, rest refills it" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.step(test_util.press(.attack));
    try t.expectEqual(@as(f32, max_stamina - test_util.light1.stamina), g.vitals.stamina);
    for (0..test_util.light1.total()) |_| g.step(.empty);
    g.vitals.stamina = 10;
    g.step(test_util.press(.attack));
    try t.expectEqual(@as(f32, 0), g.vitals.stamina);
    for (0..test_util.light1.total()) |_| g.step(.empty);
    g.step(test_util.press(.attack));
    try t.expect(g.player.mode != .attack);
    try t.expect(g.sounds.contains(.tired));
    g.step(.empty);
    g.step(test_util.press(.roll));
    try t.expect(g.player.mode != .roll);
    for (0..Game.stamina_rest_ticks + 100) |_| g.step(.empty);
    try t.expectEqual(@as(f32, max_stamina), g.vitals.stamina);
    g.step(test_util.press(.roll));
    try t.expectEqual(@as(f32, max_stamina - Form.forms.get(.human).dash_cost), g.vitals.stamina);
}

test "rolling through thorns: the middle of the roll takes no harm" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    const r = g.overworld.hazards[0];
    g.player.place(.{ r[0] + r[2] / 2 - 8, r[1] + r[3] - 24 - 3 });
    g.player.mode = .roll;
    g.player.mode_ticks = 5;
    g.player.roll_vel = .{ 0, 0 };
    g.step(.empty);
    try t.expectEqual(@as(u8, Skilltree.start_health), g.vitals.health);
}

test "the sword hits the dummy once a swing: it leans, sheds straw, the world holds a moment" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    const d = g.overworld.dummy;
    g.player.place(.{ d[0] - 18, d[1] });
    g.player.dir = .right;
    g.step(test_util.press(.attack));
    var stops: u32 = 0;
    var heard_hit = false;
    for (0..test_util.light1.total() + fight_hits.hit_stop_ticks + 2) |_| {
        if (g.hit_stop > 0) stops += 1;
        g.step(.empty);
        heard_hit = heard_hit or g.sounds.contains(.thwack);
    }
    try t.expectEqual(@as(u32, 1), g.dummy.hits);
    try t.expect(heard_hit);
    try t.expectEqual(@as(i8, 1), g.dummy.side);
    try t.expectEqual(@as(u32, fight_hits.hit_stop_ticks), stops);
    var straw: u32 = 0;
    straw += @intCast(g.parts.count(.straw));
    try t.expect(straw > 0);
    g.player.place(.{ d[0] - 80, d[1] });
    g.step(test_util.press(.attack));
    for (0..test_util.light1.total() + 2) |_| g.step(.empty);
    try t.expectEqual(@as(u32, 1), g.dummy.hits);
}

test "the sword cuts bushes and breaks pots in its sweep" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    for ([_]objects.Object{ .bush, .pot }) |kind| {
        const i = std.mem.indexOfScalar(objects.Object, g.overworld.obj_kind, kind).?;
        const p = g.overworld.obj_pos[i];
        g.player.place(.{ p[0] - 16, p[1] - 24 + 4 });
        g.player.dir = .right;
        g.step(.empty);
        g.step(test_util.press(.attack));
        for (0..test_util.light1.total() + fight_hits.hit_stop_ticks) |_| g.step(.empty);
        try t.expect(g.progress.gone.isSet(i));
    }
}

test "the sword rings off a rock: sparks, a clink and the look's hit, once a swing" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    const i = std.mem.indexOfScalar(objects.Object, g.overworld.obj_kind, .rock).?;
    const p = g.overworld.obj_pos[i];
    g.player.place(.{ p[0] - 16, p[1] - 24 + 4 });
    g.player.dir = .right;
    g.step(test_util.press(.attack));
    var sparks: usize = 0;
    var clinks: u32 = 0;
    var looks: u32 = 0;
    for (0..test_util.light1.total() + 4) |_| {
        g.step(.empty);
        clinks += @intFromBool(g.sounds.contains(.clink));
        looks += @intFromBool(g.parts.count(.blade_hit) > 0 and looks == 0);
        sparks = @max(sparks, g.parts.count(.spark));
    }
    try t.expectEqual(@as(u32, 1), clinks);
    try t.expectEqual(@as(u32, 1), looks);
    try t.expect(!g.progress.gone.isSet(i));
    try t.expect(sparks > 0);
}

test "a bush is cut with no look's hit: soft things keep their own" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    const i = std.mem.indexOfScalar(objects.Object, g.overworld.obj_kind, .bush).?;
    const p = g.overworld.obj_pos[i];
    g.player.place(.{ p[0] - 16, p[1] - 24 + 4 });
    g.player.dir = .right;
    g.step(test_util.press(.attack));
    for (0..test_util.light1.total() + 4) |_| {
        g.step(.empty);
        try t.expectEqual(@as(usize, 0), g.parts.count(.blade_hit));
    }
    try t.expect(g.progress.gone.isSet(i));
}

test "the light chain spends stamina per hit; the heavy key swings heavy" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.step(test_util.press(.attack));
    for (0..test_util.light1.chain_from - 1) |_| g.step(.empty);
    g.step(test_util.press(.attack));
    g.step(.empty);
    try t.expectEqual(combat.Move.light2, g.player.move);
    try t.expect(g.sounds.contains(.swing));
    const l2 = combat.spec(.hedgecutter, .light2).stamina;
    try t.expectEqual(@as(f32, max_stamina - test_util.light1.stamina - l2), g.vitals.stamina);
    var h = Game.init_plain(&overworld.baked);
    h.step(test_util.press(.heavy));
    try t.expectEqual(combat.Move.heavy, h.player.move);
    const heavy = combat.spec(.hedgecutter, .heavy).stamina;
    try t.expectEqual(@as(f32, max_stamina - heavy), h.vitals.stamina);
}

// FIXME: the arc and the hp half of this test is Thunder.zig's fork test again: keep the key's
// cast and the mana here, the fork's reach there
test "a fork leaps from the thunder scroll to a mob ahead at once; it costs mana" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    _ = test_util.mob_target(&g, 40);
    g.player.weapon = .thunder;
    g.step(test_util.press(.attack));
    try t.expectEqual(combat.Cast.fork, g.player.spec().cast);
    const cast = combat.spec(.thunder, .light1).mana;
    try t.expectEqual(@as(f32, combat.max_mana - cast), g.vitals.mana);
    var arced = false;
    for (0..30) |_| {
        g.step(.empty);
        for (g.zaps.arcs.items) |a| arced = arced or a.live();
        if (g.mobs.hp[0] < test_util.grazer.hp) break;
    }
    try t.expect(arced);
    try t.expectEqual(@as(u8, test_util.grazer.hp - 1), g.mobs.hp[0]);
    try t.expectEqual(@as(usize, 0), g.shots.n);
}

test "blade hits fill mana; Wren takes more from mobs" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    _ = test_util.mob_target(&g, 26);
    g.vitals.mana = 0;
    g.player.weapon = .wren;
    g.step(test_util.press(.attack));
    for (0..30) |_| g.step(.empty);
    const dealt = combat.spec(.wren, .light1).damage + combat.classes.get(.wren).mob_bonus;
    try t.expectEqual(@as(u8, test_util.grazer.hp - dealt), g.mobs.hp[0]);
    const dealt_f: f32 = @floatFromInt(dealt);
    try t.expectEqual(dealt_f * combat.mana_per_damage, g.vitals.mana);
}

test "a blade level deals +1 and shows its next look, on its own class only" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    _ = test_util.mob_target(&g, 26);
    g.skilltree.owned.insert(.blade_root);
    g.skilltree.owned.insert(.wren_rule);
    g.skilltree.owned.insert(.wren_art);
    g.player.weapon = .wren;
    try t.expectEqual(@as(art_player.sword.BladeLook, 2), g.blade_look());
    g.player.weapon = .hedgecutter;
    try t.expectEqual(@as(art_player.sword.BladeLook, 0), g.blade_look());
    g.player.weapon = .wren;
    g.step(test_util.press(.attack));
    for (0..30) |_| g.step(.empty);
    const dealt = combat.spec(.wren, .light1).damage + combat.classes.get(.wren).mob_bonus + 2;
    try t.expectEqual(@as(u8, test_util.grazer.hp - dealt), g.mobs.hp[0]);
}

test "a level's damage is taken, not felt: a light stays a light in stop, shake and flash" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    _ = test_util.mob_target(&g, 20);
    g.mobs.hp[0] = 100;
    _ = fight_hits.hit_mob(&g, 0, 1, 0, .{ 0, 0 }, .clank);
    const light = .{ g.hit_stop, g.shake };
    g.hit_stop = 0;
    g.shake = 0;
    const taken = fight_hits.hit_mob_plain(&g, 0, .push, 3, 2, 0, .{ 0, 0 }, .clank);
    try t.expectEqual(@as(u8, 3), taken);
    try t.expectEqual(light, .{ g.hit_stop, g.shake });
    try t.expectEqual(@as(u8, 0), g.impact);
    fight_hits.hit_dummy(&g, 1, 3, 2);
    try t.expectEqual(light, .{ g.hit_stop, g.shake });
    try t.expectEqual(@as(u8, 0), g.impact);
}

test "hit during a Bridgebreaker swing: hearts lost, the swing goes on; swaps keep on respawn" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.step(test_util.press(.swap));
    try t.expect(g.sounds.contains(.switch_item) and g.player.weapon == .bridgebreaker);
    g.step(.empty);
    g.step(test_util.press(.attack));
    g.hurt(1, .{ g.player.pos[0] + 8, g.player.pos[1] + 40 });
    try t.expectEqual(@as(u8, Skilltree.start_health - 1), g.vitals.health);
    try t.expect(g.player.mode == .attack and !g.player.flinching());
    g.hurt(Skilltree.start_health, .{ 0, 0 });
    try t.expectEqual(combat.Weapon.bridgebreaker, g.player.weapon);
}

test "juice: harder hits hold longer and flash; a mob going down bursts into scrap" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    _ = test_util.mob_target(&g, 20);
    g.mobs.hp[0] = 100;
    _ = fight_hits.hit_mob(&g, 0, 1, 0, .{ 0, 0 }, .clank);
    const light_stop = g.hit_stop;
    try t.expect(g.impact == 0 and g.sounds.contains(.clank));
    _ = fight_hits.hit_mob(&g, 0, 3, 0, .{ 0, 0 }, .clank_heavy);
    try t.expect(g.hit_stop > light_stop and g.impact == fight_hits.impact_ticks);
    try t.expect(g.sounds.contains(.clank_heavy));
    var oil: usize = 0;
    oil += g.parts.count(.oil);
    try t.expect(oil > 0);
    g.mobs.hp[0] = 1;
    g.impact = 0;
    _ = fight_hits.hit_mob(&g, 0, 1, 0, .{ 0, 0 }, .clank);
    try t.expect(!g.mobs.alive(0) and g.impact == fight_hits.impact_ticks);
    try t.expect(g.sounds.contains(.mob_down) and g.sounds.contains(.scrap));
    var scrap: usize = 0;
    scrap += g.parts.count(.scrap);
    try t.expect(scrap >= 6);
}

test "juice: each weapon swings and hits mobs with its own sound" {
    const t = std.testing;
    const want = [_][3]recipes.Id{
        .{ .swing, .clank, .clank },
        .{ .swing_bridgebreaker, .clank_heavy, .clank_heavy },
        .{ .swing_wren, .sizzle_hit, .sizzle_hit },
        .{ .moon_swing, .moon_hit, .moon_hit },
        .{ .fallow_reap, .fallow_hit, .fallow_hit },
        .{ .dreck_shiv, .dreck_hit, .dreck_hit },
    };
    for (std.enums.values(combat.Weapon)[0..combat.blades], want) |w, snd| {
        var g = Game.init_plain(&overworld.baked);
        _ = test_util.mob_target(&g, 22);
        g.mobs.hp[0] = 100;
        g.player.weapon = w;
        g.step(test_util.press(.attack));
        try t.expect(g.sounds.contains(snd[0]));
        var heard = false;
        for (0..40) |_| {
            g.step(.empty);
            heard = heard or g.sounds.contains(snd[1]);
        }
        try t.expect(heard);
    }
}

test "juice: the old blades' branch moves start with their own swings" {
    const t = std.testing;
    const Case = struct {
        w: combat.Weapon,
        key: controls.Action = .attack,
        stick: ?controls.Action = null,
        late: u16 = 0,
        want: recipes.Id,
    };
    const cases = [_]Case{
        .{ .w = .hedgecutter, .stick = .up, .want = .swing_flick },
        .{ .w = .hedgecutter, .stick = .right, .want = .swing_whirl },
        .{ .w = .hedgecutter, .late = 4, .want = .swing_late },
        .{ .w = .wren, .stick = .up, .want = .wren_flick },
        .{ .w = .wren, .stick = .left, .want = .wren_whirl },
        .{ .w = .wren, .late = 4, .want = .wren_late },
        .{ .w = .bridgebreaker, .key = .heavy, .stick = .down, .want = .lunge_bridgebreaker },
        .{ .w = .moon, .key = .heavy, .stick = .down, .want = .moon_lunge },
    };
    for (cases) |c| {
        var g = Game.init_plain(&overworld.baked);
        g.player.weapon = c.w;
        g.player.dir = .down;
        g.step(test_util.press(.attack));
        while (g.player.mode_ticks < g.player.spec().chain_from + c.late) g.step(.empty);
        var acts = test_util.press(c.key);
        if (c.stick) |s| acts.insert(s);
        g.step(acts);
        try t.expect(g.sounds.contains(c.want));
    }
}

test "juice: a parry clangs and flashes, a fork with nobody ahead crackles into the ground" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    test_util.until_lunge(&g);
    g.step(test_util.press(.parry));
    var flashed = false;
    var clang = false;
    for (0..20) |_| {
        g.step(.empty);
        flashed = flashed or g.impact > 0;
        clang = clang or g.sounds.contains(.parry);
        if (g.mobs.open(0)) break;
    }
    try t.expect(flashed and clang);
    var b = Game.init_plain(&overworld.baked);
    b.player.weapon = .thunder;
    b.step(test_util.press(.attack));
    var crackled = false;
    for (0..80) |_| {
        b.step(.empty);
        crackled = crackled or b.sounds.contains(.fork_crackle);
    }
    try t.expect(crackled and b.shots.n == 0);
}

test "a tap's roll lands when its release falls in the longest hit stop" {
    const pad = @import("../../input/pad.zig");
    var g = Game.init(&overworld.baked);
    var r = pad.plugged(.world);
    const c = engine.input.Pad.of(&.{.circle});
    for (0..3) |_| g.step(r.sample(c, .world, .empty));
    g.hit_stop = 14;
    for (0..pad.roll_ticks) |_| g.step(r.sample(.{}, .world, .empty));
    try std.testing.expectEqual(Player.Mode.roll, g.player.mode);
}

// FIXME: the still and per px half restates Status.zig's poison drain test (and its fuzz):
// keep what the game adds (the mob falls, mob_down), cut the rest
test "poison: a mob standing still keeps its hp, one moved loses it by the px and falls" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    _ = test_util.mob_target(&g, 60);
    const c = Status.Carrier.mob(0);
    for (0..3) |_| g.statuses.add(c, .poison, 60_000, 3);
    const hp = g.mobs.hp[0];
    for (0..30) |_| g.step(.empty);
    try t.expectEqual(hp, g.mobs.hp[0]);

    for (0..16) |_| {
        g.mobs.pos[0][0] += 2;
        g.step(.empty);
    }
    try t.expectEqual(hp - 2, g.mobs.hp[0]);

    var fell = false;
    while (g.mobs.alive(0)) {
        g.mobs.pos[0][0] += 2;
        g.step(.empty);
        fell = g.sounds.contains(.mob_down);
    }
    try t.expect(fell and g.mobs.state[0] == .down);
}

test "poison: a mob left behind rests at home fresh, its stacks gone, the trip not drained" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    _ = test_util.mob_target(&g, 60);
    const c = Status.Carrier.mob(0);
    for (0..3) |_| g.statuses.add(c, .poison, 60_000, 3);
    g.step(.empty);
    g.mobs.pos[0][0] += 120;
    const far = engine.layout.tile_px * @as(f32, @floatFromInt(grid.w - 8));
    g.player.place(.{ far, far / 2 });
    g.step(.empty);
    try t.expect(g.mobs.alive(0));
    try t.expectEqual(g.mobs.row(0).hp, g.mobs.hp[0]);
    try t.expectEqual(0, g.statuses.stacks(c, .poison));
}

test "gunk: a gunked mob's lunge misfires, stalls and hurts itself by the stacks it held" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    const c = Status.Carrier.mob(0);
    for (0..2) |_| g.statuses.add(c, .gunk, 1, 3);
    const hp = g.mobs.hp[0];
    const health = g.vitals.health;
    const h = g.overworld.mob_homes[0];
    g.player.place(.{ h[0] + 24, h[1] - 14 });
    g.player.dir = .left;
    for (0..200) |_| {
        try t.expect(g.mobs.state[0] != .lunge);
        if (g.statuses.stacks(c, .gunk) < 2) break;
        g.step(.empty);
    }
    try t.expectEqual(.recover, g.mobs.state[0]);
    try t.expectEqual(1, g.statuses.stacks(c, .gunk));
    const harm: f32 = @floatFromInt(test_util.grazer.attack(0).harm);
    try t.expectEqual(hp - @as(u8, @intFromFloat(@round(harm * 0.75))), g.mobs.hp[0]);
    try t.expect(g.sounds.contains(.gunk_misfire));
    for (0..60) |_| g.step(.empty);
    try t.expectEqual(health, g.vitals.health);
}

test "a press tapped in the hit stop starts its move as the stop ends" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.hit_stop = 4;
    g.step(test_util.press(.attack));
    g.step(.empty);
    try t.expect(g.player.mode != .attack);
    for (0..4) |_| g.step(.empty);
    try t.expectEqual(Player.Mode.attack, g.player.mode);
    try t.expectEqual(combat.Move.light1, g.player.move);
}
