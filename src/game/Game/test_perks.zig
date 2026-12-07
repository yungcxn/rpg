//! tests: the worn cards' perks in play, each through the game's own step

const std = @import("std");
const world_mod = @import("../land/world.zig");
const Game = @import("../Game.zig");
const Player = @import("../player/Player.zig");
const Tree = @import("../player/tree.zig");
const input = @import("../player/input.zig");
const util = @import("test_util.zig");
const Perks = @import("Perks.zig");
const robots_mod = @import("../machines/robots.zig");
const SlowSoul = Perks.SlowSoul;
const Cards = Game.Cards;
const press = util.press;
const max_health = Tree.start_health;

fn wearing(card: Cards.Card) Game {
    var g = Game.init_plain(&world_mod.overworld);
    g.cards.owned = Cards.full();
    _ = g.cards.wear(card, 0, true);
    return g;
}

fn held(a: input.Action, b: input.Action) input.Actions {
    var acts = press(a);
    acts.insert(b);
    return acts;
}

test "Slow Soul: a roll leaves the image where it began; it takes one hit, then lies down" {
    const t = std.testing;
    var g = wearing(.slow_soul);
    g.step(.empty);
    const start = g.player.drawn(g.player.sprite());
    g.step(press(.roll));
    try t.expect(g.player.mode == .roll);
    const image = g.perks.soul.image.?;
    try t.expectEqual(start.x, image.x);
    try t.expectEqual(world_mod.bottom(start), world_mod.bottom(image));
    if (Perks.image_pose == .before) try t.expectEqual(start.cell, image.cell);
    if (Perks.image_pose == .roll) try t.expect(start.cell != image.cell);
    for (0..Player.roll_ticks + SlowSoul.stays_ticks - 2) |_| g.step(.empty);
    try t.expect(g.perks.soul.image != null and g.player.mode != .roll);
    g.machine_hit(2, .{ 0, 0 });
    try t.expectEqual(@as(u8, max_health), g.health);
    try t.expect(g.sounds.contains(.soul_break));
    try t.expect(g.cards.is_down(.slow_soul) and g.perks.soul.image == null);
    try t.expectEqual(Cards.Mini.down, g.cards.mini_of(0, g.card_context()));
    g.machine_hit(2, .{ 0, 0 });
    try t.expectEqual(@as(u8, max_health), g.health);
    for (0..SlowSoul.spared_ticks) |_| g.step(.empty);
    g.machine_hit(2, .{ 0, 0 });
    try t.expectEqual(@as(u8, max_health - 2), g.health);
    for (0..Game.hurt_ticks) |_| g.step(.empty);
    g.step(press(.roll));
    try t.expect(g.player.mode == .roll and g.perks.soul.image == null);
    for (0..Perks.face_down_ticks) |_| g.step(.empty);
    try t.expect(!g.cards.is_down(.slow_soul));
    try t.expectEqual(Cards.Mini.lit, g.cards.mini_of(0, g.card_context()));
}

test "Slow Soul: the image fades 40 ticks after the roll; unworn, a roll leaves none" {
    const t = std.testing;
    var g = wearing(.slow_soul);
    g.step(press(.roll));
    for (0..Player.roll_ticks + SlowSoul.stays_ticks) |_| {
        try t.expect(g.perks.soul.image != null);
        g.step(.empty);
    }
    try t.expect(g.perks.soul.image == null);
    g.machine_hit(2, .{ 0, 0 });
    try t.expectEqual(@as(u8, max_health - 2), g.health);
    var bare = Game.init_plain(&world_mod.overworld);
    bare.step(press(.roll));
    try t.expect(bare.player.mode == .roll and bare.perks.soul.image == null);
    try t.expect(bare.perks.soul.shown() == null);
}

test "Slow Soul in a fight: a grazer's lunge just after a roll hits the image, not the player" {
    const t = std.testing;
    var g = wearing(.slow_soul);
    const h = g.world.robot_homes[0];
    const spot = [2]f32{ h[0] + 24, h[1] - 14 };
    g.player.place(spot);
    var rolled = false;
    var back = false;
    for (0..300) |_| {
        if (!rolled and g.robots.state[0] == .windup) {
            g.step(held(.roll, .up));
            rolled = true;
            continue;
        }
        if (rolled and !back and g.player.mode != .roll) {
            g.player.place(spot);
            back = true;
        }
        g.step(.empty);
        if (g.cards.is_down(.slow_soul) or g.health < max_health) break;
    }
    try t.expect(rolled and back);
    try t.expectEqual(@as(u8, max_health), g.health);
    try t.expect(g.cards.is_down(.slow_soul));
    try t.expect(g.sounds.contains(.soul_break));
}

fn walked_right(g: *Game, ticks: usize, trail: *[200][2]f32) void {
    for (0..ticks) |k| {
        g.step(press(.right));
        trail[k] = g.player.pos;
    }
}

test "Homesick: a roll within 20 ticks of a hit snaps back a second, a half heart back" {
    const t = std.testing;
    const Homesick = Perks.Homesick;
    var g = wearing(.homesick);
    var trail: [200][2]f32 = undefined;
    walked_right(&g, 80, &trail);
    g.hurt(2, .{ g.player.pos[0] + 20, g.player.pos[1] });
    try t.expectEqual(@as(u8, max_health - 2), g.health);
    for (80..90) |k| {
        g.step(.empty);
        trail[k] = g.player.pos;
    }
    g.step(press(.roll));
    try t.expect(g.sounds.contains(.home_freeze) and g.perks.rewind.holding());
    for (0..Perks.Rewind.held_ticks) |_| g.step(.empty);
    try t.expectEqual(trail[90 - (Homesick.back_ticks - 1)], g.player.pos);
    try t.expect(g.player.mode != .roll);
    try t.expectEqual(@as(u8, max_health - 2 + Homesick.returns_half_hearts), g.health);
    try t.expectEqual(@as(f32, 0), g.stamina);
    try t.expect(g.sounds.contains(.home_snap) and g.cards.is_down(.homesick));
    for (0..Game.hurt_ticks) |_| g.step(.empty);
    g.hurt(1, .{ 0, 0 });
    g.step(.empty);
    for (0..40) |_| g.step(.empty);
    g.step(press(.roll));
    try t.expect(g.player.mode == .roll);
}

test "Homesick's rewind: the world holds still, the player rides the bent trail home, it runs on" {
    const t = std.testing;
    const Rewind = Perks.Rewind;
    var g = wearing(.homesick);
    var trail: [200][2]f32 = undefined;
    walked_right(&g, 70, &trail);
    g.hurt(1, .{ g.player.pos[0] + 20, g.player.pos[1] });
    for (70..80) |k| {
        g.step(press(.down));
        trail[k] = g.player.pos;
    }
    g.step(press(.roll));
    try t.expect(g.perks.rewind.holding());
    const stood = g.player.pos;
    const tick = g.tick;
    const day_tick = g.day_tick;
    const parts = g.parts;
    const robots = g.robots;
    try t.expect(parts.n > 0);
    for (0..Rewind.held_ticks) |k| {
        g.step(.empty);
        try t.expectEqual(tick, g.tick);
        try t.expectEqual(day_tick, g.day_tick);
        try t.expectEqual(@as(u8, 0), g.shake);
        for (g.beds.values) |bed| try t.expectEqual(@as(u8, 0), bed.gain);
        for (0..parts.n) |i| try t.expectEqual(parts.ground(i), g.parts.ground(i));
        for (0..robots.n) |i| try t.expectEqual(robots.pos[i], g.robots.pos[i]);
        const traced = k + 1 -| Rewind.freeze_ticks;
        const want = if (traced == 0) stood else g.perks.rewind.head(@intCast(traced));
        try t.expectEqual(want, g.player.pos);
        if (traced == 1) try t.expect(g.sounds.contains(.home_rewind));
    }
    try t.expect(g.sounds.contains(.home_snap));
    try t.expectEqual(trail[80 - (Perks.Homesick.back_ticks - 1)], g.player.pos);
    try t.expect(trail[79][1] > trail[69][1]);
    try t.expectEqual(@as(u8, max_health), g.health);
    g.step(.empty);
    try t.expectEqual(tick + 1, g.tick);
    try t.expect(!g.perks.rewind.holding() and g.perks.rewind.beat() == .fade);
}

test "Homesick: a roll past the 20 ticks, or with the card off, is a plain roll" {
    const t = std.testing;
    var g = wearing(.homesick);
    var trail: [200][2]f32 = undefined;
    walked_right(&g, 80, &trail);
    g.hurt(2, .{ 0, 0 });
    for (0..Perks.Homesick.window_ticks + 1) |_| g.step(.empty);
    g.step(press(.roll));
    try t.expect(g.player.mode == .roll and !g.cards.is_down(.homesick));
    try t.expectEqual(@as(u8, max_health - 2), g.health);
    var bare = Game.init_plain(&world_mod.overworld);
    walked_right(&bare, 80, &trail);
    bare.hurt(2, .{ 0, 0 });
    for (0..10) |_| bare.step(.empty);
    bare.step(press(.roll));
    try t.expect(bare.player.mode == .roll);
    try t.expectEqual(@as(u8, max_health - 2), bare.health);
}

test "Ring True: a landed parry staggers a machine beside the player, then the card lies down" {
    const t = std.testing;
    for ([_]?Cards.Card{ .ring_true, null }) |card| {
        var g = if (card) |c| wearing(c) else Game.init_plain(&world_mod.overworld);
        const homes = g.world.robot_homes;
        g.robots = .init(&.{ homes[0], .{ homes[0][0], homes[0][1] + 200 } }, &.{ .grazer, .crab });
        util.until_lunge(&g);
        try t.expectEqual(robots_mod.State.lunge, g.robots.state[0]);
        const me = g.player.feet_middle();
        const m = g.robots.middle(1);
        g.robots.pos[1][0] += me[0] + 12 - m[0];
        g.robots.pos[1][1] += me[1] - m[1];
        g.robots.state[1] = .chase;
        g.step(press(.parry));
        for (0..20) |_| {
            if (g.robots.open(0)) break;
            g.step(.empty);
        }
        try t.expect(g.robots.open(0));
        const staggered = g.robots.state[1] == .stagger;
        try t.expectEqual(card != null, staggered);
        try t.expectEqual(card != null, g.cards.is_down(.ring_true));
    }
}

test "Ring True's stagger: plain kinds out of a free or attacking stance, chasing again after" {
    const t = std.testing;
    for (std.enums.values(robots_mod.Kind)) |k| for (std.enums.values(robots_mod.State)) |s| {
        var g = Game.init_plain(&world_mod.overworld);
        g.robots = .init(g.world.robot_homes[0..1], &.{k});
        g.player.place(.{ 0, 0 });
        g.robots.state[0] = s;
        g.robots.timer[0] = 5;
        const row = g.robots.row(0);
        const plain = row.blast == null and row.beam == null and row.decoy == null and
            !row.winding;
        const free = switch (s) {
            .patrol, .alert, .chase, .windup, .lunge, .recover => true,
            else => false,
        };
        const m = g.robots.middle(0);
        try t.expectEqual(plain and free, g.robots.stagger(0, .{ m[0] - 10, m[1] }));
        if (!(plain and free)) {
            try t.expectEqual(s, g.robots.state[0]);
            continue;
        }
        try t.expect(g.robots.middle(0)[0] == m[0]);
        for (0..robots_mod.stagger_ticks + 1) |_| g.step(.empty);
        const after = g.robots.state[0];
        try t.expect(after != .stagger and after != .down);
        try t.expect(g.robots.middle(0)[0] > m[0]);
    };
}

test "Featherweight: knockback doubles, the flight stays inside the hit's untouchable ticks" {
    const t = std.testing;
    var g = wearing(.featherweight);
    var bare = Game.init_plain(&world_mod.overworld);
    g.step(.empty);
    bare.step(.empty);
    g.hurt(1, .{ g.player.pos[0] - 20, g.player.feet_middle()[1] });
    bare.hurt(1, .{ bare.player.pos[0] - 20, bare.player.feet_middle()[1] });
    try t.expectEqual(bare.player.knock[0] * Perks.feather_knock, g.player.knock[0]);
    var flew: usize = 0;
    while (g.player.flinching()) : (flew += 1) {
        try t.expect(g.hurt_cool > 0);
        g.step(.empty);
    }
    try t.expect(flew > 0 and flew < Game.hurt_ticks);
}

test "Featherweight: a roll pressed in flight starts at once; bare, the flight locks it out" {
    const t = std.testing;
    var g = wearing(.featherweight);
    var bare = Game.init_plain(&world_mod.overworld);
    for ([_]*Game{ &g, &bare }) |x| {
        x.step(.empty);
        x.hurt(1, .{ x.player.pos[0] - 20, x.player.feet_middle()[1] });
        x.step(.empty);
        try t.expect(x.player.flinching());
        x.step(press(.roll));
    }
    try t.expect(g.player.mode == .roll and !g.player.flinching());
    try t.expect(bare.player.mode != .roll);
}
