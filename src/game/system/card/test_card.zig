//! tests: the worn cards in play, each through the game's own step

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const world_interact = @import("../world/interact.zig");
const player_health = @import("../../player/health.zig");
const fight_hp = @import("../../fight/hp.zig");
const card = @import("../../card.zig");
const overworld = @import("../../overworld.zig");
const Game = @import("../../Game.zig");
const Player = @import("../../Player.zig");
const input_control = @import("../../input/control.zig");
const test_util = @import("../test_util.zig");
const CardWorn = @import("../../card/Worn.zig");
const worn = @import("worn.zig");
const EntityMobs = @import("../../entity/Mobs.zig");
const CardBinder = @import("../../card/Binder.zig");
const CardSlowSoul = @import("../../card/SlowSoul.zig");
const entity_mob = @import("../../entity/mob.zig");
const engine_cull = @import("engine:cull.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const CardHomesick = @import("../../card/Homesick.zig");
const CardHomesickRewind = @import("../../card/Homesick/Rewind.zig");
const player_look = @import("../../player/look.zig");
const UiCardsMenu = @import("../../ui/CardsMenu.zig");
const world_lighting = @import("../../world/lighting.zig");
const world_grid = @import("../../world/grid.zig");
const Skilltree = @import("../../Skilltree.zig");

fn wearing(id: card.Id) Game {
    var game = Game.init_plain();
    game.cards.owned = CardBinder.full();
    _ = game.cards.wear(id, 0, true);
    return game;
}

fn held(first: input_control.Action, second: input_control.Action) input_control.Actions {
    var acts = test_util.press(first);
    acts.insert(second);
    return acts;
}

const one_heart_down = Skilltree.start_health - fight_hp.heart;

test "Slow Soul: a roll leaves the image where it began; it takes one hit, then lies down" {
    const t = std.testing;
    var game = wearing(.slow_soul);
    game.step(.empty);
    const start = player_look.drawn(&game.player, player_look.sprite(&game.player));
    game.step(test_util.press(.roll));
    try t.expect(game.player.mode == .roll);
    const image = game.worn.soul.image.?;
    try t.expectEqual(start.x, image.x);
    try t.expectEqual(engine_cull.bottom(start), engine_cull.bottom(image));
    try t.expectEqual(start.cell, image.cell);
    for (0..Player.roll_ticks + CardSlowSoul.stays_ticks - 2) |_| game.step(.empty);
    try t.expect(game.worn.soul.image != null and game.player.mode != .roll);
    game.mob_hit(fight_hp.heart, .{ 0, 0 });
    try t.expectEqual(@as(u16, Skilltree.start_health), game.vitals.health);
    try t.expect(game.sounds.contains(.soul_break));
    try t.expect(game.cards.is_down(.slow_soul) and game.worn.soul.image == null);
    try t.expectEqual(CardBinder.Mini.down, game.cards.mini_of(0, game.card_context()));
    game.mob_hit(fight_hp.heart, .{ 0, 0 });
    try t.expectEqual(@as(u16, Skilltree.start_health), game.vitals.health);
    for (0..CardSlowSoul.spared_ticks) |_| game.step(.empty);
    game.mob_hit(fight_hp.heart, .{ 0, 0 });
    try t.expectEqual(@as(u16, one_heart_down), game.vitals.health);
    for (0..player_health.hurt_ticks) |_| game.step(.empty);
    game.step(test_util.press(.roll));
    try t.expect(game.player.mode == .roll and game.worn.soul.image == null);
    for (0..CardWorn.face_down_ticks) |_| game.step(.empty);
    try t.expect(!game.cards.is_down(.slow_soul));
    try t.expectEqual(CardBinder.Mini.lit, game.cards.mini_of(0, game.card_context()));
}

test "Slow Soul: the image fades 40 ticks after the roll; unworn, a roll leaves none" {
    const t = std.testing;
    var game = wearing(.slow_soul);
    game.step(test_util.press(.roll));
    for (0..Player.roll_ticks + CardSlowSoul.stays_ticks) |_| {
        try t.expect(game.worn.soul.image != null);
        game.step(.empty);
    }
    try t.expect(game.worn.soul.image == null);
    game.mob_hit(fight_hp.heart, .{ 0, 0 });
    try t.expectEqual(@as(u16, one_heart_down), game.vitals.health);
    var bare = Game.init_plain();
    bare.step(test_util.press(.roll));
    try t.expect(bare.player.mode == .roll and bare.worn.soul.image == null);
    try t.expect(bare.worn.soul.shown() == null);
}

test "Slow Soul in a fight: a grazer's lunge just after a roll hits the image, not the player" {
    const t = std.testing;
    var game = wearing(.slow_soul);
    const home = overworld.baked.mob_homes[0];
    const spot = @Vector(2, f32){ home[0] + 24, home[1] - 14 };
    game.player.place(engine_fixed.from_floats(spot));
    var rolled = false;
    var back = false;
    for (0..300) |_| {
        if (!rolled and game.mobs.state[0] == .windup) {
            game.step(held(.roll, .up));
            rolled = true;
            continue;
        }
        const rolled_out = rolled and !back and game.player.mode != .roll;
        if (rolled_out) {
            game.player.place(engine_fixed.from_floats(spot));
            back = true;
        }
        game.step(.empty);
        const hurt = game.vitals.health < Skilltree.start_health;
        if (game.cards.is_down(.slow_soul) or hurt) break;
    }
    try t.expect(rolled and back);
    try t.expectEqual(@as(u16, Skilltree.start_health), game.vitals.health);
    try t.expect(game.cards.is_down(.slow_soul));
    try t.expect(game.sounds.contains(.soul_break));
}

fn walked_right(game: *Game, ticks: usize, trail: *[200]@Vector(2, f32)) void {
    for (0..ticks) |k| {
        game.step(test_util.press(.right));
        trail[k] = engine_fixed.to_float(game.player.pos);
    }
}

test "Homesick: a roll within 20 ticks of a hit snaps back a second, a half heart back" {
    const t = std.testing;
    const Homesick = CardHomesick;
    var game = wearing(.homesick);
    var trail: [200]@Vector(2, f32) = undefined;
    walked_right(&game, 80, &trail);
    game.hurt(fight_hp.heart, engine_fixed.from_floats(trail[79] + @Vector(2, f32){ 20, 0 }));
    try t.expectEqual(@as(u16, one_heart_down), game.vitals.health);
    for (80..90) |k| {
        game.step(.empty);
        trail[k] = engine_fixed.to_float(game.player.pos);
    }
    game.step(test_util.press(.roll));
    try t.expect(game.sounds.contains(.home_freeze) and game.worn.rewind.holding());
    for (0..CardHomesickRewind.held_ticks) |_| game.step(.empty);
    const home = trail[90 - (Homesick.back_ticks - 1)];
    try t.expectEqual(home, engine_fixed.to_float(game.player.pos));
    try t.expect(game.player.mode != .roll);
    try t.expectEqual(
        @as(u16, one_heart_down + Homesick.returns_hp),
        game.vitals.health,
    );
    try t.expectEqual(@as(f32, 0), game.vitals.stamina);
    try t.expect(game.sounds.contains(.home_snap) and game.cards.is_down(.homesick));
    for (0..player_health.hurt_ticks) |_| game.step(.empty);
    game.hurt(fight_hp.half_heart, .{ 0, 0 });
    game.step(.empty);
    for (0..40) |_| game.step(.empty);
    game.step(test_util.press(.roll));
    try t.expect(game.player.mode == .roll);
}

test "Homesick's rewind: the world holds still, the player rides the bent trail home, it runs on" {
    const t = std.testing;
    const Rewind = CardHomesickRewind;
    var game = wearing(.homesick);
    var trail: [200]@Vector(2, f32) = undefined;
    walked_right(&game, 70, &trail);
    game.hurt(fight_hp.half_heart, engine_fixed.from_floats(trail[69] + @Vector(2, f32){ 20, 0 }));
    for (70..80) |k| {
        game.step(test_util.press(.down));
        trail[k] = engine_fixed.to_float(game.player.pos);
    }
    game.step(test_util.press(.roll));
    try t.expect(game.worn.rewind.holding());
    const stood = game.player.pos;
    const tick = game.tick;
    const day_tick = game.day_tick;
    const parts = game.parts;
    const mobs = game.mobs;
    try t.expect(parts.n > 0);
    for (0..Rewind.held_ticks) |k| {
        game.step(.empty);
        try t.expectEqual(tick, game.tick);
        try t.expectEqual(day_tick, game.day_tick);
        try t.expectEqual(@as(u8, 0), game.juice.shake);
        for (game.beds.values) |bed| try t.expectEqual(@as(u8, 0), bed.gain);
        for (0..parts.n) |i| try t.expectEqual(parts.ground(i), game.parts.ground(i));
        for (0..mobs.n) |i| try t.expectEqual(mobs.pos[i], game.mobs.pos[i]);
        const traced = k + 1 -| Rewind.freeze_ticks;
        const head = engine_fixed.from_floats(game.worn.rewind.head(@intCast(traced)));
        const want = if (traced == 0) stood else head;
        try t.expectEqual(want, game.player.pos);
        if (traced == 1) try t.expect(game.sounds.contains(.home_rewind));
    }
    try t.expect(game.sounds.contains(.home_snap));
    const home = trail[80 - (CardHomesick.back_ticks - 1)];
    try t.expectEqual(home, engine_fixed.to_float(game.player.pos));
    try t.expect(trail[79][1] > trail[69][1]);
    try t.expectEqual(@as(u16, Skilltree.start_health), game.vitals.health);
    game.step(.empty);
    try t.expectEqual(tick + 1, game.tick);
    try t.expect(!game.worn.rewind.holding() and game.worn.rewind.beat() == .fade);
}

test "Homesick: a roll past the 20 ticks, or with the card off, is a plain roll" {
    const t = std.testing;
    var game = wearing(.homesick);
    var trail: [200]@Vector(2, f32) = undefined;
    walked_right(&game, 80, &trail);
    game.hurt(fight_hp.heart, .{ 0, 0 });
    for (0..CardHomesick.window_ticks + 1) |_| game.step(.empty);
    game.step(test_util.press(.roll));
    try t.expect(game.player.mode == .roll and !game.cards.is_down(.homesick));
    try t.expectEqual(@as(u16, one_heart_down), game.vitals.health);
    var bare = Game.init_plain();
    walked_right(&bare, 80, &trail);
    bare.hurt(fight_hp.heart, .{ 0, 0 });
    for (0..10) |_| bare.step(.empty);
    bare.step(test_util.press(.roll));
    try t.expect(bare.player.mode == .roll);
    try t.expectEqual(@as(u16, one_heart_down), bare.vitals.health);
}

test "Ring True: a landed parry staggers a mob beside the player, then the card lies down" {
    const t = std.testing;
    for ([_]?card.Id{ .ring_true, null }) |id| {
        var game = if (id) |worn_card| wearing(worn_card) else Game.init_plain();
        const homes = overworld.baked.mob_homes;
        const far = [2]i32{ homes[0][0], homes[0][1] + 200 };
        test_util.arena(&game, &.{ homes[0], far }, &.{ .grazer, .crab });
        test_util.until_lunge(&game);
        try t.expectEqual(entity_mob.State.lunge, game.mobs.state[0]);
        const player_at = engine_fixed.to_float(game.player.feet_middle());
        const middle = engine_fixed.to_float(game.mobs.middle(1));
        game.mobs.pos[1] += engine_fixed.from_floats(.{
            player_at[0] + 12 - middle[0],
            player_at[1] - middle[1],
        });
        game.mobs.state[1] = .chase;
        game.step(test_util.press(.parry));
        for (0..20) |_| {
            if (game.mobs.open(0)) break;
            game.step(.empty);
        }
        try t.expect(game.mobs.open(0));
        const staggered = game.mobs.state[1] == .stagger;
        try t.expectEqual(id != null, staggered);
        try t.expectEqual(id != null, game.cards.is_down(.ring_true));
    }
}

test "Ring True's stagger: plain kinds out of a free or attacking stance, chasing again after" {
    const t = std.testing;
    const states = std.enums.values(entity_mob.State);
    for (std.enums.values(entity_mob.Kind)) |kind| for (states) |state| {
        var game = Game.init_plain();
        test_util.arena(&game, overworld.baked.mob_homes[0..1], &.{kind});
        game.player.place(engine_fixed.from_floats(.{ 0, 0 }));
        game.mobs.state[0] = state;
        game.mobs.timer[0] = 5;
        const row = game.mobs.row(0);
        const plain = row.blast == null and row.beam == null and row.decoy == null and
            !row.winding;
        const free = switch (state) {
            .patrol, .alert, .chase, .windup, .lunge, .recover => true,
            else => false,
        };
        const middle = engine_fixed.to_float(game.mobs.middle(0));
        const left = engine_fixed.from_floats(.{ middle[0] - 10, middle[1] });
        try t.expectEqual(plain and free, game.mobs.stagger(0, left));
        if (!(plain and free)) {
            try t.expectEqual(state, game.mobs.state[0]);
            continue;
        }
        try t.expect(engine_fixed.to_float(game.mobs.middle(0))[0] == middle[0]);
        for (0..EntityMobs.stagger_ticks + 1) |_| game.step(.empty);
        const after = game.mobs.state[0];
        try t.expect(after != .stagger and after != .down);
        try t.expect(engine_fixed.to_float(game.mobs.middle(0))[0] > middle[0]);
    };
}

test "Featherweight: knockback doubles, the flight stays inside the hit's untouchable ticks" {
    const t = std.testing;
    var game = wearing(.featherweight);
    var bare = Game.init_plain();
    game.step(.empty);
    bare.step(.empty);
    game.hurt(fight_hp.half_heart, game.player.feet_middle() - engine_fixed.from_px(.{ 28, 0 }));
    bare.hurt(fight_hp.half_heart, bare.player.feet_middle() - engine_fixed.from_px(.{ 28, 0 }));
    try t.expectEqual(bare.player.knock[0] * worn.feather_knock, game.player.knock[0]);
    var flew: usize = 0;
    while (game.player.flinching()) : (flew += 1) {
        try t.expect(game.vitals.hurt_cool > 0);
        game.step(.empty);
    }
    try t.expect(flew > 0 and flew < player_health.hurt_ticks);
}

test "Featherweight: a roll pressed in flight starts at once; bare, the flight locks it out" {
    const t = std.testing;
    var game = wearing(.featherweight);
    var bare = Game.init_plain();
    for ([_]*Game{ &game, &bare }) |x| {
        x.step(.empty);
        x.hurt(fight_hp.half_heart, x.player.feet_middle() - engine_fixed.from_px(.{ 28, 0 }));
        x.step(.empty);
        try t.expect(x.player.flinching());
        x.step(test_util.press(.roll));
    }
    try t.expect(game.player.mode == .roll and !game.player.flinching());
    try t.expect(bare.player.mode != .roll);
}

test "the binder opens from the world or the pause menu, wears a card at the well, hud shows it" {
    const t = std.testing;
    var game = Game.init_plain();
    game.cards = .dev();
    game.weather_forced = .{};
    test_util.tap(&game, .cards);
    try t.expect(game.windows.open(.cards) and !game.windows.open(.menu));
    test_util.tap(&game, .cards);
    try t.expect(!game.windows.open(.cards) and !game.windows.open(.menu));
    test_util.feet_at(&game, test_util.by_well());
    try t.expect(world_interact.near_well(&game.player));
    test_util.tap(&game, .menu);
    test_util.tap(&game, .cards);
    try t.expect(game.windows.open(.cards) and game.windows.open(.menu));
    try t.expectEqual(@as(u8, 0), game.cards.worn_count());
    game.step(.initOne(.interact));
    try t.expect(game.sounds.contains(.sleeve_crinkle));
    game.step(.empty);
    var snapped = false;
    for (0..UiCardsMenu.anim_ticks) |_| {
        game.step(.empty);
        snapped = snapped or game.sounds.contains(.card_snap);
    }
    try t.expect(snapped);
    try t.expectEqual(@as(?card.Id, .slow_soul), game.cards.worn[0]);
    try t.expectEqual(CardBinder.Mini.lit, game.cards.mini_of(0, game.card_context()));
    test_util.tap(&game, .menu);
    try t.expect(!game.windows.open(.cards) and game.windows.open(.menu));
    test_util.tap(&game, .menu);
    try t.expect(!game.windows.open(.menu));
}

test "away from the well the binder refuses a swap" {
    const t = std.testing;
    var game = Game.init_plain();
    game.cards = .dev();
    test_util.feet_at(&game, test_util.by_well() + @Vector(2, f32){ 0, 200 });
    try t.expect(!world_interact.near_well(&game.player));
    test_util.tap(&game, .menu);
    test_util.tap(&game, .cards);
    game.step(.initOne(.interact));
    try t.expect(game.sounds.contains(.skilltree_knock));
    try t.expectEqual(@as(u8, 0), game.cards.worn_count());
    try t.expectEqual(@as(?UiCardsMenu.Note, .not_here), game.windows.cards.note);
}

test "two cards worn one after the other through the game" {
    const t = std.testing;
    var game = Game.init_plain();
    game.cards = .dev();
    test_util.feet_at(&game, test_util.by_well());
    test_util.tap(&game, .menu);
    test_util.tap(&game, .cards);
    test_util.tap(&game, .interact);
    for (0..UiCardsMenu.anim_ticks + 10) |_| game.step(.empty);
    try t.expectEqual(@as(?card.Id, .slow_soul), game.cards.worn[0]);
    test_util.tap(&game, .right);
    try t.expectEqual(@as(u8, 1), game.windows.cards.pocket);
    test_util.tap(&game, .interact);
    try t.expect(game.windows.cards.anim != null);
    for (0..UiCardsMenu.anim_ticks + 10) |_| game.step(.empty);
    try t.expectEqual(@as(?card.Id, .homesick), game.cards.worn[1]);
}

test "card context: night is the lighting's night, tall plants are the tile under the feet" {
    const t = std.testing;
    var game = Game.init_plain();

    game.day_tick = @intFromFloat(20.6 * world_lighting.ticks_per_hour);
    try t.expect(game.card_context().night);
    game.day_tick = @intFromFloat(5.5 * world_lighting.ticks_per_hour);
    try t.expect(!game.card_context().night);
    game.day_tick = 12 * world_lighting.ticks_per_hour;
    try t.expect(!game.card_context().night);

    var spot: ?usize = null;
    for (overworld.baked.tall, 0..) |plant, i| {
        if (plant != .none) {
            spot = i;
            break;
        }
    }
    const index = spot orelse return error.NoTallPlantInWorld;
    const centre = @Vector(2, f32){
        (@as(f32, @floatFromInt(index % world_grid.w)) + 0.5) * engine_shader_layout.tile_px,
        (@as(f32, @floatFromInt(index / world_grid.w)) + 0.5) * engine_shader_layout.tile_px,
    };
    test_util.feet_at(&game, centre);
    try t.expect(game.card_context().tall_plants);
    game.teleport(0, 0);
    try t.expect(!game.card_context().tall_plants);
}
