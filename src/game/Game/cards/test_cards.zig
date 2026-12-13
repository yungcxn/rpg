//! tests: the worn cards in play, each through the game's own step

const std = @import("std");
const player_health = @import("../../player/health.zig");
const cards = @import("../../cards.zig");
const overworld = @import("../../world/overworld.zig");
const Game = @import("../../Game.zig");
const Player = @import("../../Player.zig");
const Skilltree = @import("../../Skilltree.zig");
const controls = @import("../../input/controls.zig");
const test_util = @import("../test_util.zig");
const Worn = @import("Worn.zig");
const Mobs = @import("../../entities/Mobs.zig");
const Binder = @import("../../cards/Binder.zig");
const SlowSoul = @import("../../cards/SlowSoul.zig");
const mob_types = @import("../../entities/mobs/types.zig");
const engine = @import("engine");
const cards_Homesick = @import("../../cards/Homesick.zig");
const Homesick_Rewind = @import("../../cards/Homesick/Rewind.zig");
const player_look = @import("../../player/look.zig");
const CardsMenu = @import("../../ui/CardsMenu.zig");
const lighting = @import("../../world/lighting.zig");
const grid = @import("../../world/overworld/grid.zig");

fn wearing(card: cards.Id) Game {
    var g = Game.init_plain();
    g.cards.owned = Binder.full();
    _ = g.cards.wear(card, 0, true);
    return g;
}

fn held(a: controls.Action, b: controls.Action) controls.Actions {
    var acts = test_util.press(a);
    acts.insert(b);
    return acts;
}

test "Slow Soul: a roll leaves the image where it began; it takes one hit, then lies down" {
    const t = std.testing;
    var g = wearing(.slow_soul);
    g.step(.empty);
    const start = player_look.drawn(&g.player, player_look.sprite(&g.player));
    g.step(test_util.press(.roll));
    try t.expect(g.player.mode == .roll);
    const image = g.worn.soul.image.?;
    try t.expectEqual(start.x, image.x);
    try t.expectEqual(engine.cull.bottom(start), engine.cull.bottom(image));
    try t.expectEqual(start.cell, image.cell);
    for (0..Player.roll_ticks + SlowSoul.stays_ticks - 2) |_| g.step(.empty);
    try t.expect(g.worn.soul.image != null and g.player.mode != .roll);
    g.mob_hit(player_health.heart, .{ 0, 0 });
    try t.expectEqual(@as(u16, Skilltree.start_health), g.vitals.health);
    try t.expect(g.sounds.contains(.soul_break));
    try t.expect(g.cards.is_down(.slow_soul) and g.worn.soul.image == null);
    try t.expectEqual(Binder.Mini.down, g.cards.mini_of(0, g.card_context()));
    g.mob_hit(player_health.heart, .{ 0, 0 });
    try t.expectEqual(@as(u16, Skilltree.start_health), g.vitals.health);
    for (0..SlowSoul.spared_ticks) |_| g.step(.empty);
    g.mob_hit(player_health.heart, .{ 0, 0 });
    try t.expectEqual(@as(u16, Skilltree.start_health - player_health.heart), g.vitals.health);
    for (0..Game.hurt_ticks) |_| g.step(.empty);
    g.step(test_util.press(.roll));
    try t.expect(g.player.mode == .roll and g.worn.soul.image == null);
    for (0..Worn.face_down_ticks) |_| g.step(.empty);
    try t.expect(!g.cards.is_down(.slow_soul));
    try t.expectEqual(Binder.Mini.lit, g.cards.mini_of(0, g.card_context()));
}

test "Slow Soul: the image fades 40 ticks after the roll; unworn, a roll leaves none" {
    const t = std.testing;
    var g = wearing(.slow_soul);
    g.step(test_util.press(.roll));
    for (0..Player.roll_ticks + SlowSoul.stays_ticks) |_| {
        try t.expect(g.worn.soul.image != null);
        g.step(.empty);
    }
    try t.expect(g.worn.soul.image == null);
    g.mob_hit(player_health.heart, .{ 0, 0 });
    try t.expectEqual(@as(u16, Skilltree.start_health - player_health.heart), g.vitals.health);
    var bare = Game.init_plain();
    bare.step(test_util.press(.roll));
    try t.expect(bare.player.mode == .roll and bare.worn.soul.image == null);
    try t.expect(bare.worn.soul.shown() == null);
}

test "Slow Soul in a fight: a grazer's lunge just after a roll hits the image, not the player" {
    const t = std.testing;
    var g = wearing(.slow_soul);
    const h = overworld.baked.mob_homes[0];
    const spot = @Vector(2, f32){ h[0] + 24, h[1] - 14 };
    g.player.place(spot);
    var rolled = false;
    var back = false;
    for (0..300) |_| {
        if (!rolled and g.mobs.state[0] == .windup) {
            g.step(held(.roll, .up));
            rolled = true;
            continue;
        }
        if (rolled and !back and g.player.mode != .roll) {
            g.player.place(spot);
            back = true;
        }
        g.step(.empty);
        if (g.cards.is_down(.slow_soul) or g.vitals.health < Skilltree.start_health) break;
    }
    try t.expect(rolled and back);
    try t.expectEqual(@as(u16, Skilltree.start_health), g.vitals.health);
    try t.expect(g.cards.is_down(.slow_soul));
    try t.expect(g.sounds.contains(.soul_break));
}

fn walked_right(g: *Game, ticks: usize, trail: *[200]@Vector(2, f32)) void {
    for (0..ticks) |k| {
        g.step(test_util.press(.right));
        trail[k] = g.player.pos;
    }
}

test "Homesick: a roll within 20 ticks of a hit snaps back a second, a half heart back" {
    const t = std.testing;
    const Homesick = cards_Homesick;
    var g = wearing(.homesick);
    var trail: [200]@Vector(2, f32) = undefined;
    walked_right(&g, 80, &trail);
    g.hurt(player_health.heart, .{ g.player.pos[0] + 20, g.player.pos[1] });
    try t.expectEqual(@as(u16, Skilltree.start_health - player_health.heart), g.vitals.health);
    for (80..90) |k| {
        g.step(.empty);
        trail[k] = g.player.pos;
    }
    g.step(test_util.press(.roll));
    try t.expect(g.sounds.contains(.home_freeze) and g.worn.rewind.holding());
    for (0..Homesick_Rewind.held_ticks) |_| g.step(.empty);
    try t.expectEqual(trail[90 - (Homesick.back_ticks - 1)], g.player.pos);
    try t.expect(g.player.mode != .roll);
    try t.expectEqual(
        @as(u16, Skilltree.start_health - player_health.heart + Homesick.returns_hp),
        g.vitals.health,
    );
    try t.expectEqual(@as(f32, 0), g.vitals.stamina);
    try t.expect(g.sounds.contains(.home_snap) and g.cards.is_down(.homesick));
    for (0..Game.hurt_ticks) |_| g.step(.empty);
    g.hurt(player_health.half_heart, .{ 0, 0 });
    g.step(.empty);
    for (0..40) |_| g.step(.empty);
    g.step(test_util.press(.roll));
    try t.expect(g.player.mode == .roll);
}

test "Homesick's rewind: the world holds still, the player rides the bent trail home, it runs on" {
    const t = std.testing;
    const Rewind = Homesick_Rewind;
    var g = wearing(.homesick);
    var trail: [200]@Vector(2, f32) = undefined;
    walked_right(&g, 70, &trail);
    g.hurt(player_health.half_heart, .{ g.player.pos[0] + 20, g.player.pos[1] });
    for (70..80) |k| {
        g.step(test_util.press(.down));
        trail[k] = g.player.pos;
    }
    g.step(test_util.press(.roll));
    try t.expect(g.worn.rewind.holding());
    const stood = g.player.pos;
    const tick = g.tick;
    const day_tick = g.day_tick;
    const parts = g.parts;
    const mobs = g.mobs;
    try t.expect(parts.n > 0);
    for (0..Rewind.held_ticks) |k| {
        g.step(.empty);
        try t.expectEqual(tick, g.tick);
        try t.expectEqual(day_tick, g.day_tick);
        try t.expectEqual(@as(u8, 0), g.shake);
        for (g.beds.values) |bed| try t.expectEqual(@as(u8, 0), bed.gain);
        for (0..parts.n) |i| try t.expectEqual(parts.ground(i), g.parts.ground(i));
        for (0..mobs.n) |i| try t.expectEqual(mobs.pos[i], g.mobs.pos[i]);
        const traced = k + 1 -| Rewind.freeze_ticks;
        const want = if (traced == 0) stood else g.worn.rewind.head(@intCast(traced));
        try t.expectEqual(want, g.player.pos);
        if (traced == 1) try t.expect(g.sounds.contains(.home_rewind));
    }
    try t.expect(g.sounds.contains(.home_snap));
    try t.expectEqual(trail[80 - (cards_Homesick.back_ticks - 1)], g.player.pos);
    try t.expect(trail[79][1] > trail[69][1]);
    try t.expectEqual(@as(u16, Skilltree.start_health), g.vitals.health);
    g.step(.empty);
    try t.expectEqual(tick + 1, g.tick);
    try t.expect(!g.worn.rewind.holding() and g.worn.rewind.beat() == .fade);
}

test "Homesick: a roll past the 20 ticks, or with the card off, is a plain roll" {
    const t = std.testing;
    var g = wearing(.homesick);
    var trail: [200]@Vector(2, f32) = undefined;
    walked_right(&g, 80, &trail);
    g.hurt(player_health.heart, .{ 0, 0 });
    for (0..cards_Homesick.window_ticks + 1) |_| g.step(.empty);
    g.step(test_util.press(.roll));
    try t.expect(g.player.mode == .roll and !g.cards.is_down(.homesick));
    try t.expectEqual(@as(u16, Skilltree.start_health - player_health.heart), g.vitals.health);
    var bare = Game.init_plain();
    walked_right(&bare, 80, &trail);
    bare.hurt(player_health.heart, .{ 0, 0 });
    for (0..10) |_| bare.step(.empty);
    bare.step(test_util.press(.roll));
    try t.expect(bare.player.mode == .roll);
    try t.expectEqual(@as(u16, Skilltree.start_health - player_health.heart), bare.vitals.health);
}

test "Ring True: a landed parry staggers a mob beside the player, then the card lies down" {
    const t = std.testing;
    for ([_]?cards.Id{ .ring_true, null }) |card| {
        var g = if (card) |c| wearing(c) else Game.init_plain();
        const homes = overworld.baked.mob_homes;
        const far = [2]f32{ homes[0][0], homes[0][1] + 200 };
        test_util.arena(&g, &.{ homes[0], far }, &.{ .grazer, .crab });
        test_util.until_lunge(&g);
        try t.expectEqual(mob_types.State.lunge, g.mobs.state[0]);
        const me = g.player.feet_middle();
        const m = g.mobs.middle(1);
        g.mobs.pos[1][0] += me[0] + 12 - m[0];
        g.mobs.pos[1][1] += me[1] - m[1];
        g.mobs.state[1] = .chase;
        g.step(test_util.press(.parry));
        for (0..20) |_| {
            if (g.mobs.open(0)) break;
            g.step(.empty);
        }
        try t.expect(g.mobs.open(0));
        const staggered = g.mobs.state[1] == .stagger;
        try t.expectEqual(card != null, staggered);
        try t.expectEqual(card != null, g.cards.is_down(.ring_true));
    }
}

test "Ring True's stagger: plain kinds out of a free or attacking stance, chasing again after" {
    const t = std.testing;
    for (std.enums.values(mob_types.Kind)) |k| for (std.enums.values(mob_types.State)) |s| {
        var g = Game.init_plain();
        test_util.arena(&g, overworld.baked.mob_homes[0..1], &.{k});
        g.player.place(.{ 0, 0 });
        g.mobs.state[0] = s;
        g.mobs.timer[0] = 5;
        const row = g.mobs.row(0);
        const plain = row.blast == null and row.beam == null and row.decoy == null and
            !row.winding;
        const free = switch (s) {
            .patrol, .alert, .chase, .windup, .lunge, .recover => true,
            else => false,
        };
        const m = g.mobs.middle(0);
        try t.expectEqual(plain and free, g.mobs.stagger(0, .{ m[0] - 10, m[1] }));
        if (!(plain and free)) {
            try t.expectEqual(s, g.mobs.state[0]);
            continue;
        }
        try t.expect(g.mobs.middle(0)[0] == m[0]);
        for (0..Mobs.stagger_ticks + 1) |_| g.step(.empty);
        const after = g.mobs.state[0];
        try t.expect(after != .stagger and after != .down);
        try t.expect(g.mobs.middle(0)[0] > m[0]);
    };
}

test "Featherweight: knockback doubles, the flight stays inside the hit's untouchable ticks" {
    const t = std.testing;
    var g = wearing(.featherweight);
    var bare = Game.init_plain();
    g.step(.empty);
    bare.step(.empty);
    g.hurt(player_health.half_heart, .{ g.player.pos[0] - 20, g.player.feet_middle()[1] });
    bare.hurt(player_health.half_heart, .{ bare.player.pos[0] - 20, bare.player.feet_middle()[1] });
    try t.expectEqual(bare.player.knock[0] * Worn.feather_knock, g.player.knock[0]);
    var flew: usize = 0;
    while (g.player.flinching()) : (flew += 1) {
        try t.expect(g.vitals.hurt_cool > 0);
        g.step(.empty);
    }
    try t.expect(flew > 0 and flew < Game.hurt_ticks);
}

test "Featherweight: a roll pressed in flight starts at once; bare, the flight locks it out" {
    const t = std.testing;
    var g = wearing(.featherweight);
    var bare = Game.init_plain();
    for ([_]*Game{ &g, &bare }) |x| {
        x.step(.empty);
        x.hurt(player_health.half_heart, .{ x.player.pos[0] - 20, x.player.feet_middle()[1] });
        x.step(.empty);
        try t.expect(x.player.flinching());
        x.step(test_util.press(.roll));
    }
    try t.expect(g.player.mode == .roll and !g.player.flinching());
    try t.expect(bare.player.mode != .roll);
}

test "the binder opens from the world or the pause menu, wears a card at the well, hud shows it" {
    const t = std.testing;
    var g = Game.init_plain();
    g.cards = .dev();
    g.weather_forced = .{};
    test_util.tap(&g, .cards);
    try t.expect(g.open(.cards) and !g.open(.menu));
    test_util.tap(&g, .cards);
    try t.expect(!g.open(.cards) and !g.open(.menu));
    test_util.feet_at(&g, test_util.by_well());
    try t.expect(g.near_well());
    test_util.tap(&g, .menu);
    test_util.tap(&g, .cards);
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
    test_util.tap(&g, .menu);
    try t.expect(!g.open(.cards) and g.open(.menu));
    test_util.tap(&g, .menu);
    try t.expect(!g.open(.menu));
}

test "away from the well the binder refuses a swap" {
    const t = std.testing;
    var g = Game.init_plain();
    g.cards = .dev();
    test_util.feet_at(&g, test_util.by_well() + @Vector(2, f32){ 0, 200 });
    try t.expect(!g.near_well());
    test_util.tap(&g, .menu);
    test_util.tap(&g, .cards);
    g.step(.initOne(.interact));
    try t.expect(g.sounds.contains(.skilltree_knock));
    try t.expectEqual(@as(u8, 0), g.cards.worn_count());
    try t.expectEqual(@as(?CardsMenu.Note, .not_here), g.windows.cards.note);
}

test "two cards worn one after the other through the game" {
    const t = std.testing;
    var g = Game.init_plain();
    g.cards = .dev();
    test_util.feet_at(&g, test_util.by_well());
    test_util.tap(&g, .menu);
    test_util.tap(&g, .cards);
    test_util.tap(&g, .interact);
    for (0..CardsMenu.anim_ticks + 10) |_| g.step(.empty);
    try t.expectEqual(@as(?cards.Id, .slow_soul), g.cards.worn[0]);
    test_util.tap(&g, .right);
    try t.expectEqual(@as(u8, 1), g.windows.cards.pocket);
    test_util.tap(&g, .interact);
    try t.expect(g.windows.cards.anim != null);
    for (0..CardsMenu.anim_ticks + 10) |_| g.step(.empty);
    try t.expectEqual(@as(?cards.Id, .homesick), g.cards.worn[1]);
}

test "card context: night is the lighting's night, tall plants are the tile under the feet" {
    const t = std.testing;
    var g = Game.init_plain();

    g.day_tick = @intFromFloat(20.6 * lighting.ticks_per_hour);
    try t.expect(g.card_context().night);
    g.day_tick = @intFromFloat(5.5 * lighting.ticks_per_hour);
    try t.expect(!g.card_context().night);
    g.day_tick = 12 * lighting.ticks_per_hour;
    try t.expect(!g.card_context().night);

    var spot: ?usize = null;
    for (overworld.baked.tall, 0..) |plant, i| {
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
