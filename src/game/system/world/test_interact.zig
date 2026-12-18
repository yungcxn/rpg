//! tests: the player's E in the world: talk, pick ups, signs, chests, the vending machine

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const overworld = @import("../../overworld.zig");
const ui_dialogue = @import("../../ui/dialogue.zig");
const ui_speaker = @import("../../ui/speaker.zig");
const ui_motion = @import("../../ui/motion.zig");
const Game = @import("../../Game.zig");
const interact = @import("interact.zig");
const test_util = @import("../test_util.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const item = @import("../../item.zig");
const entity_interactable = @import("../../entity/interactable.zig");
const UiDialogueTalk = @import("../../ui/dialogue/Talk.zig");

test "talk to the princess: E opens, finishes the typing, pages on, closes" {
    const t = std.testing;
    var game = Game.init_plain();
    game.step(test_util.press(.interact));
    try t.expect(game.talk == null);
    game.step(.empty);
    const princess = overworld.baked.princess;
    game.player.place(engine_fixed.from_floats(.{ princess[0] - 13, princess[1] }));
    game.player.dir = .right;
    try t.expect(interact.can_talk(&game.player));
    game.step(test_util.press(.interact));
    try t.expectEqual(@as(u8, 0), game.talk.?.page);
    for (0..ui_motion.open_ticks + 4) |_| game.step(test_util.press(.interact));
    const greeting = game.talk.?.speech();
    try t.expect(!game.talk.?.done(greeting) and game.talk.?.text(greeting).len > 0);
    const before = game.player.pos;
    game.step(test_util.press(.left));
    try t.expectEqual(before, game.player.pos);
    for (1..ui_dialogue.princess.pages.len) |page| {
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
    const all = [_]UiDialogueTalk.Said{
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
            const said = game.sounds.as_set().intersectWith(ui_speaker.sounds).count();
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
        const spoken = game.sounds.as_set().intersectWith(ui_speaker.sounds);
        try t.expectEqual(@as(usize, 0), spoken.count());
    }
}

test "pick up the lantern: E takes it into the hand, Left cycles it away and back" {
    const t = std.testing;
    var game = Game.init_plain();
    const i = std.mem.indexOfScalar(item.Id, overworld.baked.pickup_item, .lantern).?;
    const at = overworld.baked.pickup_pos[i];
    game.player.place(engine_fixed.from_floats(.{ at[0] - 2, at[1] - 16 }));
    try t.expectEqual(@as(?usize, i), interact.pickup_in_reach(&game.player, &game.progress));
    game.step(test_util.press(.interact));
    try t.expect(game.progress.taken.isSet(i) and game.inventory.held() == .lantern);
    try t.expectEqual(@as(?usize, null), interact.pickup_in_reach(&game.player, &game.progress));
    game.step(test_util.press(.left_hand));
    try t.expectEqual(@as(?item.Id, null), game.inventory.held());
    game.step(.empty);
    game.step(test_util.press(.left_hand));
    game.step(.empty);
    game.step(test_util.press(.left_hand));
    try t.expectEqual(@as(?item.Id, .lantern), game.inventory.held());
}

test "interactables: a sign talks, a chest gives apples once, the vending machine one soda" {
    const t = std.testing;
    var game = Game.init_plain();
    const kinds = overworld.baked.interactable_kind;
    for ([_]entity_interactable.Interactable{ .sign, .chest, .vending }) |kind| {
        const i = std.mem.indexOfScalar(entity_interactable.Interactable, kinds, kind).?;
        const spot = overworld.baked.interactable_pos[i];
        const below: f32 = if (kind == .vending) engine_shader_layout.tile_px else 0;
        const foot_y = spot[1] + below;
        game.talk = null;
        const top = foot_y + engine_shader_layout.tile_px - 24;
        game.player.place(engine_fixed.from_floats(.{ spot[0], top }));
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
