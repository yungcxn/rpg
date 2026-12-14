//! tests: the player's E in the world: talk, pick ups, signs, chests, the vending machine

const std = @import("std");
const overworld = @import("../../world/overworld.zig");
const dialogue = @import("../../ui/dialogue.zig");
const speakers = @import("../../audio/speakers.zig");
const motion = @import("../../ui/motion.zig");
const Game = @import("../../Game.zig");
const interact = @import("interact.zig");
const test_util = @import("../test_util.zig");
const engine = @import("engine");
const items = @import("../../items.zig");
const interactables = @import("../../entities/interactables.zig");
const Talk = @import("../../ui/dialogue/Talk.zig");

test "talk to the princess: E opens, finishes the typing, pages on, closes" {
    const t = std.testing;
    var g = Game.init_plain();
    g.step(test_util.press(.interact));
    try t.expect(g.talk == null);
    g.step(.empty);
    const pr = overworld.baked.princess;
    g.player.pos = .{ pr[0] - 13, pr[1] };
    g.player.dir = .right;
    try t.expect(interact.can_talk(&g));
    g.step(test_util.press(.interact));
    try t.expectEqual(@as(u8, 0), g.talk.?.page);
    for (0..motion.open_ticks + 4) |_| g.step(test_util.press(.interact));
    const hi = g.talk.?.speech();
    try t.expect(!g.talk.?.done(hi) and g.talk.?.text(hi).len > 0);
    const before = g.player.pos;
    g.step(test_util.press(.left));
    try t.expectEqual(before, g.player.pos);
    for (1..dialogue.princess.pages.len) |page| {
        g.step(test_util.press(.interact));
        try t.expect(g.talk.?.done(hi));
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
    const all = [_]Talk.Said{
        .{ .reply = .{ .who = .princess, .form = .human } },
        .{ .sign = .east_road },
        .{ .sign = .live_cable },
        .{ .sign = .dish },
        .{ .sign = .well },
        .{ .reply = .{ .who = .vending, .form = .human } },
    };
    for (all) |handle| {
        var g = Game.init_plain();
        g.talk = .{ .said = handle, .wait = 0 };
        const line = g.talk.?.speech();
        const every = line.speaker.on == .letter;
        var blips: usize = 0;
        while (!g.talk.?.done(line)) {
            const before = g.talk.?.text(line).len;
            g.step(.empty);
            const now = g.talk.?.text(line);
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
    var g = Game.init_plain();
    g.talk = .{ .said = .{ .sign = .east_road }, .wait = 0 };
    for (0..10) |_| g.step(.empty);
    g.step(test_util.press(.interact));
    try t.expect(g.talk.?.done(g.talk.?.speech()));
    for (0..30) |_| {
        g.step(.empty);
        try t.expectEqual(@as(usize, 0), g.sounds.as_set().intersectWith(speakers.sounds).count());
    }
}

test "pick up the lantern: E takes it into the hand, Left cycles it away and back" {
    const t = std.testing;
    var g = Game.init_plain();
    const i = std.mem.indexOfScalar(items.Id, overworld.baked.pickup_item, .lantern).?;
    const at = overworld.baked.pickup_pos[i];
    g.player.place(.{ at[0] - 2, at[1] - 16 });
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

test "interactables: a sign talks, a chest gives apples once, the vending machine one soda" {
    const t = std.testing;
    var g = Game.init_plain();
    const kinds = overworld.baked.interactable_kind;
    for ([_]interactables.Interactable{ .sign, .chest, .vending }) |kind| {
        const i = std.mem.indexOfScalar(interactables.Interactable, kinds, kind).?;
        const p = overworld.baked.interactable_pos[i];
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
