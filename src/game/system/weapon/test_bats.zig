//! tests: the vampire's Batcall: flick, cloud, ward and rush by level, what they drink, cut short

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const Player = @import("../../Player.zig");
const Status = @import("../../entity/Status.zig");
const game_overworld = @import("../../overworld.zig");
const combat = @import("../../fight/combat.zig");
const health = @import("../../player/health.zig");
const input_control = @import("../../input/control.zig");
const fight_form_vampire_bats = @import("../../fight/form/vampire/bats.zig");
const Rush = @import("Bats/Rush.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;

fn wounds(game: *const Game, i: usize) u3 {
    return game.statuses.stacks(Status.Carrier.mob(i), .wound);
}

fn mana(game: *const Game) u32 {
    return game.vitals.mana / health.part;
}

// the vampire with his bats at `level` facing right, still mobs of 1000 hp at `aheads` px
fn hunting(level: u2, aheads: []const @Vector(2, i32)) Game {
    var game = Game.init_plain();
    game.player.form = .vampire;
    game.skilltree.set_blade_level(.bats, level);
    game.player.sets.levels = game.skilltree.vampire_sets();
    game.player.sets.set = .batcall;
    game.vitals.health = 40;
    const middle = test_util.mob_target(&game, 0);
    game.mobs.n = @intCast(@max(1, aheads.len));
    for (0..game.mobs.n) |i| {
        game.mobs.kind[i] = game.mobs.kind[0];
        game.mobs.hp[i] = 1000;
        const off: @Vector(2, i32) = if (aheads.len == 0) .{ -600, 0 } else aheads[i];
        game.mobs.pos[i] = game.mobs.pos[0];
        game.mobs.pos[i] += middle - game.mobs.middle(i) + fixed.from_px(off);
        test_util.still(&game, i);
    }
    return game;
}

const one = [_]@Vector(2, i32){.{ 60, 0 }};
const three = [_]@Vector(2, i32){ .{ 60, 0 }, .{ 84, 0 }, .{ 108, 0 } };

// a held key, then let go and `after` ticks more, the mobs kept still
fn held(game: *Game, key: input_control.Action, ticks: usize, after: usize) void {
    for (0..ticks) |_| game.step(test_util.press(key));
    for (0..after) |_| {
        for (0..game.mobs.n) |i| if (game.mobs.state[i] == .recover) test_util.still(game, i);
        game.step(.empty);
    }
}

fn lost(game: *const Game) u16 {
    var sum: u16 = 0;
    for (game.mobs.hp[0..game.mobs.n]) |hp| sum += 1000 - hp;
    return sum;
}

test "bats: a flick sends a bat a level, each nips and hops on, one to three times" {
    for ([_]u2{ 1, 2, 3 }, [_]u16{ 1, 4, 9 }) |level, nips| {
        var game = hunting(level, &three);
        held(&game, .attack, 1, 100);
        const damage = combat.leveled(5, level - 1);
        try t.expectEqual(nips * damage, lost(&game));
        try t.expect(!game.runs.bats.flick.flying());
        try t.expect(game.vitals.stamina < health.in_parts(100));
    }
}

test "bats: the first nip of a flick opens a wound, a wounded mob is drunk from" {
    var game = hunting(1, &one);
    const hurt = game.vitals.health;
    held(&game, .attack, 1, 100);
    try t.expectEqual(@as(u3, 1), wounds(&game, 0));
    try t.expectEqual(hurt, game.vitals.health);
    try t.expectEqual(@as(u3, 0), game.player.blood.stacks);
    for (0..3) |_| held(&game, .attack, 1, 60);
    try t.expectEqual(hurt + 3, game.vitals.health);
    try t.expectEqual(@as(u3, 1), game.player.blood.stacks);
}

// the middle of mob 0 so many px off his feet
fn from_feet(game: *Game, off: @Vector(2, i32)) void {
    const to = game.player.feet_middle() + fixed.from_px(off);
    game.mobs.pos[0] += to - game.mobs.middle(0);
}

test "bats: a flick finds a foe within its reach, behind him too, none past it" {
    for ([_][2]i32{ .{ -92, 0 }, .{ 68, 36 }, .{ 0, -52 } }) |off| {
        var game = hunting(1, &one);
        from_feet(&game, off);
        held(&game, .attack, 1, 100);
        try t.expect(lost(&game) > 0);
    }
    var game = hunting(3, &one);
    from_feet(&game, .{ -100, 0 });
    held(&game, .attack, 1, 30);
    try t.expect(game.runs.bats.flick.flying());
    held(&game, .attack, 1, 100);
    try t.expectEqual(@as(u16, 0), lost(&game));
    try t.expect(!game.runs.bats.busy());
}

test "bats: a mob felled midway lets its bats go on, never a ball thrown" {
    var game = hunting(3, &three);
    for (0..3) |i| game.mobs.shield[i].heat();
    game.step(test_util.press(.attack));
    for (0..140) |_| {
        game.step(.empty);
        try t.expectEqual(@as(usize, 0), game.parts.count(.oil));
        try t.expectEqual(@as(usize, 0), game.parts.count(.scrap));
    }
    for (0..3) |i| try t.expect(!game.mobs.alive(i));
    try t.expect(!game.runs.bats.busy());
}

test "bats: the light held sends the cloud for its mana, let go too soon it is a flick" {
    var game = hunting(1, &three);
    const before = mana(&game);
    held(&game, .attack, fight_form_vampire_bats.cloud_from + 2, 1);
    try t.expectEqual(combat.Move.channeled, game.player.move);
    try t.expect(before - mana(&game) >= 11);
    held(&game, .attack, 0, 90);
    for (0..3) |i| try t.expectEqual(@as(u16, 1000 - 14), game.mobs.hp[i]);

    var early = hunting(1, &three);
    held(&early, .attack, fight_form_vampire_bats.cloud_from - 6, 1);
    try t.expectEqual(combat.Move.light1, early.player.move);
    held(&early, .attack, 0, 80);
    try t.expectEqual(@as(u16, 5), lost(&early));
    try t.expect(!early.runs.bats.busy());
}

test "bats: level 2's cloud comes home and heals, level 3's throws, only the second stage does" {
    for ([_]u2{ 2, 3 }) |level| for ([_]bool{ false, true }) |whole| {
        var game = hunting(level, &one);
        _ = game.statuses.inflict(0, .wound, 3, 3);
        const at = game.mobs.pos[0][0];
        const first: usize = fight_form_vampire_bats.cloud_from;
        const stage = if (whole) fight_form_vampire_bats.cloud_whole_from else first;
        held(&game, .attack, stage + 2, 50);
        // before it walks back at him
        const pushed = game.mobs.pos[0][0] - at;
        if (level == 3 and whole) try t.expect(pushed > fixed.sub(12));
        held(&game, .attack, 0, 50);
        // three drops of 1 hp, or three bats home with 2 each, a tenth more a level of his coat
        const drunk: u16 = if (whole) 6 else 3;
        const healed = drunk * (9 + @as(u16, level)) / 10;
        try t.expectEqual(40 + healed, game.vitals.health);
        try t.expectEqual(@as(u3, 1), game.player.blood.stacks);
    };
}

test "bats: no mana, no cloud and no ward" {
    var game = hunting(1, &one);
    game.vitals.mana = 0;
    held(&game, .attack, 60, 60);
    try t.expect(!game.runs.bats.cloud.live);
    game.vitals.mana = 0;
    held(&game, .heavy, 1, 20);
    try t.expect(game.runs.bats.ward.ringed() <= 3);
}

test "bats: the ward rings him with ten, each strikes once and is spent" {
    var game = hunting(1, &.{.{ 70, 0 }});
    const before = mana(&game);
    held(&game, .heavy, 1, 24);
    try t.expectEqual(@as(usize, 10), game.runs.bats.ward.ringed());
    try t.expect(before - mana(&game) >= 8 and before - mana(&game) <= 10);
    held(&game, .heavy, 0, 200);
    const left = game.runs.bats.ward.ringed();
    try t.expect(left < 8);
    try t.expectEqual((10 - left) * 6, lost(&game));
}

test "bats: a mob walking into the ring is nipped and thrown back" {
    var game = hunting(1, &.{.{ 30, 0 }});
    const at = game.mobs.pos[0][0];
    held(&game, .heavy, 1, 60);
    try t.expect(game.mobs.hp[0] < 1000);
    try t.expect(game.mobs.pos[0][0] > at + fixed.sub(8));
}

test "bats: a shot at him is met by a bat and gone, he is not hurt" {
    var game = hunting(1, &.{});
    held(&game, .heavy, 1, 40);
    const from = game.player.feet_middle() + fixed.from_px(.{ 100, -10 });
    game.shots.spawn(.bullet, .mob, from, .{ -fixed.one, 0 }, 20);
    held(&game, .heavy, 0, 120);
    try t.expectEqual(@as(usize, 0), game.shots.n);
    try t.expectEqual(@as(u16, 40), game.vitals.health);
    try t.expectEqual(@as(usize, 9), game.runs.bats.ward.ringed());
}

test "bats: the ward follows him, fights beside his moves and runs out" {
    var game = hunting(1, &.{});
    held(&game, .heavy, 1, 40);
    for (0..60) |_| game.step(test_util.press(.left));
    held(&game, .attack, 1, 20);
    try t.expectEqual(@as(usize, 10), game.runs.bats.ward.ringed());
    held(&game, .heavy, 0, 460);
    try t.expectEqual(@as(usize, 0), game.runs.bats.ward.ringed());
    try t.expect(!game.runs.bats.busy());
}

test "bats: held short of full the ward keeps every bat that grew, none leaves before" {
    var game = hunting(1, &.{.{ 60, 0 }});
    const before = mana(&game);
    held(&game, .heavy, 56, 0);
    const grown = game.runs.bats.ward.ringed();
    try t.expect(grown > 15 and grown < 30);
    const cost = 10 + (grown - 10) / 2;
    try t.expect(before - mana(&game) <= cost and before - mana(&game) + 2 >= cost);
    try t.expectEqual(@as(u16, 0), lost(&game));
    held(&game, .heavy, 0, 2);
    try t.expectEqual(combat.Move.heavy, game.player.move);
    try t.expect(game.runs.bats.ward.ringed() + 1 >= grown);
}

// a full charge let go, the rush run to its end; how far he went, px
fn rush(game: *Game) i32 {
    const from = game.player.pos;
    held(game, .heavy, fight_form_vampire_bats.full + 4, 0);
    var gone = false;
    for (0..60) |_| {
        game.step(.empty);
        if (game.player.move != .charged or game.player.mode != .attack) break;
        gone = gone or game.player.niche.gone;
    }
    const went = fixed.px(game.player.pos - from);
    if (!gone) return 0;
    return @max(@as(i32, @intCast(@abs(went[0]))), @as(i32, @intCast(@abs(went[1]))));
}

test "bats: the full charge rushes 82, 106 and 160 px, each mob hit once, thrown and wounded" {
    for ([_]u2{ 1, 2, 3 }, [_]i32{ 82, 106, 160 }) |level, far| {
        var game = hunting(level, &.{ .{ 50, 0 }, .{ 70, 4 } });
        const at = game.mobs.pos[1][0];
        try t.expectEqual(far, rush(&game));
        try t.expect(game.runs.bats.ward.ringed() == 0);
        try t.expectEqual(@FieldType(Player, "dir").left, game.player.dir);
        const damage = combat.leveled(40, level - 1);
        for (0..2) |i| {
            try t.expect(game.mobs.hp[i] <= 1000 - damage);
            try t.expect(wounds(&game, i) == 1);
        }
        try t.expect(game.mobs.pos[1][0] > at);
        held(&game, .heavy, 0, 100);
        try t.expect(!game.runs.bats.busy() and !game.player.niche.gone);
    }
}

test "bats: nothing touches him in the rush, a wall stops it short" {
    var game = hunting(3, &.{.{ 60, 0 }});
    held(&game, .heavy, fight_form_vampire_bats.full + 4, Rush.dash_from + 2);
    try t.expect(game.player.invulnerable());

    var walled = hunting(3, &.{.{ 100, 0 }});
    for ([_]i32{ -1, 0, 1, 2 }) |row| {
        const by = fixed.px(walled.player.feet_middle()) + @Vector(2, i32){ 48, row * 16 };
        walled.solid.set(game_overworld.tile_index(by));
    }
    const went = rush(&walled);
    try t.expect(went > 16 and went < 48);
}

test "bats: a hold with too little mana for thirty bats ends in the ward it grew, never a rush" {
    var game = hunting(1, &.{});
    game.vitals.mana = health.in_parts(8);
    try t.expectEqual(@as(i32, 0), rush(&game));
    const ringed = game.runs.bats.ward.ringed();
    try t.expect(ringed >= 8 and ringed < 30);
}

const Cut = enum { hit, roll, change, respawn, swap };

fn cut_by(game: *Game, cut: Cut) void {
    switch (cut) {
        .hit => game.mob_hit(5, game.player.feet_middle() + fixed.from_px(.{ 20, 0 })),
        .roll => game.step(test_util.press(.roll)),
        .change => {
            game.player.mode = .morph;
            game.player.morph_to = .human;
            game.player.mode_ticks = 1;
        },
        .respawn => {
            game.vitals.health = 1;
            game.mob_hit(500, game.player.feet_middle());
        },
        .swap => {
            game.skilltree.set_blade_level(.shadow, 1);
            game.player.sets.levels = game.skilltree.vampire_sets();
            game.player.sets.set = .shadow;
        },
    }
}

test "bats: every move cut at any time leaves nothing hanging, a body always drawn after" {
    for (std.enums.values(Cut)) |cut| {
        for ([_]input_control.Action{ .attack, .heavy }) |key| {
            for ([_]usize{ 1, 30, 70, 94 }) |ticks| for ([_]usize{ 0, 4, 14, 26, 50 }) |after| {
                var game = hunting(3, &three);
                held(&game, key, ticks, after);
                cut_by(&game, cut);
                if (cut == .change or cut == .respawn) {
                    // the last blow's hit stop may hold the first ticks
                    for (0..10) |_| game.step(.empty);
                    try t.expect(!game.runs.bats.busy());
                }
                for (0..600) |_| game.step(.empty);
                try t.expect(!game.runs.bats.busy());
                try t.expect(!game.player.niche.gone);
            };
        }
    }
}

test "bats: at the map's edge every way the moves run to their end" {
    const aheads = [_]@FieldType(Player, "dir"){ .down, .up, .left, .right };
    for (aheads) |dir| for ([_]usize{ 1, 60, 96 }) |ticks| {
        for ([_]input_control.Action{ .attack, .heavy }) |key| {
            var game = hunting(3, &.{});
            game.teleport(1, 2);
            game.player.dir = dir;
            held(&game, key, ticks, 600);
            try t.expect(!game.runs.bats.busy());
        }
    };
}
