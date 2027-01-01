//! tests: the zombie's change: what is heard on which tick, the turf, the jolts, his chains

const std = @import("std");
const Dir = @import("engine:sheet/Strip.zig").Dir;
const Game = @import("../../../Game.zig");
const player_form_zombie_old_wound = @import("../../../player/form/zombie/old_wound.zig");
const test_util = @import("../../test_util.zig");
const OldWound = @import("OldWound.zig");
const Chains = @import("Chains.zig");

const t = std.testing;
const frame_ticks = player_form_zombie_old_wound.frame_ticks;
const morph = test_util.press(.morph);

fn man(level: u2, dir: Dir) Game {
    var game = Game.init_plain();
    test_util.arena(&game, &.{}, &.{});
    _ = game.inventory.add(.thorn_ring, 1);
    game.skilltree.put_track(.thorn, level);
    game.skilltree.set_blade_level(.driven, level);
    game.step(.empty);
    game.player.dir = dir;
    return game;
}

// every sound of his change on the tick after the press the clip has it, none else of it
fn hears(game: *Game, cues: []const OldWound.Cue, level: u2) !void {
    const start = game.player.mode_ticks;
    var heard: usize = 0;
    var shaken: u8 = 0;
    for (start..300) |_| {
        if (game.player.mode != .morph) break;
        const now = game.player.mode_ticks -| 1;
        for (cues) |cue| {
            if (game.player.mode_ticks == 0 or cue.frame * frame_ticks != now) continue;
            try t.expect(game.sounds.contains(cue.sounds[level - 1]));
            heard += 1;
        }
        try t.expect(!game.sounds.contains(.morph_in) and !game.sounds.contains(.morph_out));
        shaken = @max(shaken, game.juice.shake);
        game.step(.empty);
    }
    try t.expectEqual(cues.len, heard);
    try t.expectEqual(3, shaken);
}

test "he becomes the zombie and lives again: each sound on its frame, chains from his knees on" {
    for (1..4) |n| for ([_]Dir{ .down, .up, .right, .left }) |dir| {
        const level: u2 = @intCast(n);
        var game = man(level, dir);
        game.step(morph);
        try t.expectEqual(.morph, game.player.mode);
        try t.expectEqual(.zombie, game.player.morph_to);
        try t.expectEqual(0, game.zombie_chains.count);
        try hears(&game, &OldWound.into_cues, level);
        try t.expectEqual(.zombie, game.player.form);
        try t.expectEqual(level - 1, game.zombie_chains.count);

        for (0..30) |_| game.step(.empty);
        game.step(morph);
        try t.expectEqual(.human, game.player.morph_to);
        try t.expectEqual(level - 1, game.zombie_chains.count);
        try hears(&game, &OldWound.back_cues, level);
        try t.expectEqual(.human, game.player.form);
        try t.expectEqual(0, game.zombie_chains.count);
    };
}

test "his chains rust away where they fell, stage by stage" {
    var game = man(3, .right);
    game.player.form = .zombie;
    for (0..60) |_| game.step(.empty);
    game.step(morph);
    var last: usize = 0;
    var stages: usize = 0;
    while (game.player.mode == .morph) : (game.step(.empty)) {
        const stage = game.zombie_chains.stage();
        if (stage == last) continue;
        if (stage > 0) try t.expectEqual(last + 1, stage);
        stages += @intFromBool(stage > 0);
        last = stage;
    }
    try t.expectEqual(Chains.stages, stages);
}

test "what flies off stays where he changed as he walks away, and is over in the end" {
    var game = man(1, .right);
    game.step(morph);
    while (game.player.mode == .morph) game.step(.empty);
    const stood = game.old_wound.into.stood.at;
    try t.expect(game.old_wound.into.frame(.into) != null);
    for (0..240) |_| game.step(test_util.press(.right));
    try t.expectEqual(stood, game.old_wound.into.stood.at);
    try t.expectEqual(null, game.old_wound.into.frame(.into));
    try t.expectEqual(null, game.old_wound.back.frame(.back));
}
