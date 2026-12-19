//! tests: the player's E in the world: talk, pick ups, signs, chests, the vending machine

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../overworld.zig");
const dialogue = @import("../../ui/dialogue.zig");
const speaker = @import("../../ui/speaker.zig");
const motion = @import("../../ui/motion.zig");
const Game = @import("../../Game.zig");
const interact = @import("interact.zig");
const test_util = @import("../test_util.zig");
const layout = @import("engine:shader/layout.zig");
const game_item = @import("../../item.zig");
const interactable = @import("../../entity/interactable.zig");
const Talk = @import("../../ui/dialogue/Talk.zig");

test "talk to the princess: E opens, finishes the typing, pages on, closes" {
    const t = std.testing;
    var game = Game.init_plain();
    game.step(test_util.press(.interact));
    try t.expect(game.talk == null);
    game.step(.empty);
    const princess = game_overworld.built.princess;
    game.player.place(fixed.from_floats(.{ princess[0] - 13, princess[1] }));
    game.player.dir = .right;
    try t.expect(interact.can_talk(&game.player));
    game.step(test_util.press(.interact));
    try t.expectEqual(@as(u8, 0), game.talk.?.page);
    for (0..motion.open_ticks + 4) |_| game.step(test_util.press(.interact));
    const greeting = game.talk.?.speech();
    try t.expect(!game.talk.?.done(greeting) and game.talk.?.text(greeting).len > 0);
    const before = game.player.pos;
    game.step(test_util.press(.left));
    try t.expectEqual(before, game.player.pos);
    for (1..dialogue.princess.pages.len) |page| {
        game.step(test_util.press(.interact));
        try t.expect(game.talk.?.done(greeting));
        game.step(.empty);
        game.step(test_util.press(.interact));
        try t.expectEqual(@as(u8, @intCast(page)), game.talk.?.page);
        game.step(.empty);
    }
    game.step(test_util.press(.interact));
    game.step(.empty);
    game.step(test_util.press(.interact));
    try t.expect(game.talk == null);
    game.player.dir = .left;
    try t.expect(!interact.can_talk(&game.player));
}

test "talk: a voice blips on the tick its letter types, rests on spaces and pauses" {
    const t = std.testing;
    const all = [_]Talk.Said{
        .{ .reply = .{ .who = .princess, .form = .human } },
        .{ .sign = .east_road },
        .{ .sign = .live_cable },
        .{ .sign = .dish },
        .{ .sign = .well },
        .{ .reply = .{ .who = .vending, .form = .human } },
    };
    for (all) |handle| {
        var game = Game.init_plain();
        game.talk = .{ .said = handle, .wait = 0 };
        const line = game.talk.?.speech();
        const every = line.speaker.on == .letter;
        var blips: usize = 0;
        while (!game.talk.?.done(line)) {
            const before = game.talk.?.text(line).len;
            game.step(.empty);
            const now = game.talk.?.text(line);
            const said = game.sounds.as_set().intersectWith(speaker.sounds).count();
            try t.expect(said <= 1);
            const typed = now.len > before;
            const letter = typed and std.ascii.isAlphabetic(now[before]);
            if (said == 1) try t.expect(letter);
            if (every and letter) try t.expect(said == 1);
            blips += said;
        }
        try t.expect(blips > 0);
    }
    var game = Game.init_plain();
    game.talk = .{ .said = .{ .sign = .east_road }, .wait = 0 };
    for (0..10) |_| game.step(.empty);
    game.step(test_util.press(.interact));
    try t.expect(game.talk.?.done(game.talk.?.speech()));
    for (0..30) |_| {
        game.step(.empty);
        const spoken = game.sounds.as_set().intersectWith(speaker.sounds);
        try t.expectEqual(@as(usize, 0), spoken.count());
    }
}

test "pick up the lantern: E takes it into the hand, Left cycles it away and back" {
    const t = std.testing;
    var game = Game.init_plain();
    const i = std.mem.indexOfScalar(game_item.Id, game_overworld.built.pickup_item, .lantern).?;
    const at = game_overworld.built.pickup_pos[i];
    game.player.place(fixed.from_floats(.{ at[0] - 2, at[1] - 16 }));
    try t.expectEqual(@as(?usize, i), interact.pickup_in_reach(&game.player, &game.progress));
    game.step(test_util.press(.interact));
    try t.expect(game.progress.taken.isSet(i) and game.inventory.held() == .lantern);
    try t.expectEqual(@as(?usize, null), interact.pickup_in_reach(&game.player, &game.progress));
    game.step(test_util.press(.left_hand));
    try t.expectEqual(@as(?game_item.Id, null), game.inventory.held());
    game.step(.empty);
    game.step(test_util.press(.left_hand));
    game.step(.empty);
    game.step(test_util.press(.left_hand));
    try t.expectEqual(@as(?game_item.Id, .lantern), game.inventory.held());
}

test "interactables: a sign talks, a chest gives apples once, the vending machine one soda" {
    const t = std.testing;
    var game = Game.init_plain();
    const kinds = game_overworld.built.interactable_kind;
    for ([_]interactable.Kind{ .sign, .chest, .vending }) |kind| {
        const i = std.mem.indexOfScalar(interactable.Kind, kinds, kind).?;
        const spot = game_overworld.built.interactable_pos[i];
        const below: i32 = if (kind == .vending) layout.tile_px else 0;
        const foot_y = spot[1] + below;
        game.talk = null;
        const top = foot_y + layout.tile_px - 24;
        game.player.place(fixed.from_px(.{ spot[0], top }));
        game.player.dir = .up;
        try t.expectEqual(@as(?usize, i), interact.interactable_in_reach(&game.player));
        game.step(.empty);
        game.step(test_util.press(.interact));
        switch (kind) {
            .sign => try t.expect(game.talk != null),
            .chest => {
                try t.expect(game.progress.used.isSet(i) and game.inventory.has(.apple));
                const apples = game.inventory.count[0];
                game.step(.empty);
                game.step(test_util.press(.interact));
                try t.expectEqual(apples, game.inventory.count[0]);
            },
            .vending => try t.expect(game.progress.used.isSet(i) and game.inventory.has(.soda)),
            .well, .dish, .door => unreachable,
        }
    }
}
