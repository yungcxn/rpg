//! tests: his change on the world: each cue once, the held roar, water, what stays where he stood

const std = @import("std");
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const Held = @import("engine:audio/Held.zig");
const Game = @import("../../../Game.zig");
const CyborgChange = @import("Change.zig");
const cyborg_change_called = @import("../../../art/form/cyborg/change/called.zig");
const player_form_cyborg_change = @import("../../../player/form/cyborg/change.zig");
const test_util = @import("../../test_util.zig");

fn ready() Game {
    var game = Game.init_plain();
    _ = game.inventory.add(.plated_ring, 1);
    game.mobs.n = 0;
    game.step(.empty);
    return game;
}

const Heard = struct { cues: usize = 0, held: usize = 0, shake: u8 = 0, louder: bool = true };

// steps his change to its end, no key held
fn watch(game: *Game, own: *std.EnumSet(recipe.Id)) Heard {
    var out: Heard = .{};
    var before: u8 = 0;
    while (game.player.mode == .morph) : (game.step(.empty)) {
        for (std.enums.values(recipe.Id)) |sound| {
            const his = std.mem.startsWith(u8, @tagName(sound), "cyborg_change_");
            if (!his or !game.sounds.contains(sound)) continue;
            out.cues += 1;
            own.insert(sound);
        }
        const held = game.sounds.held[0];
        if (held.loop != Held.none) {
            out.held += 1;
            own.insert(@fromBackingInt(held.loop));
            out.louder = out.louder and held.gain >= before;
            before = held.gain;
        }
        out.shake = @max(out.shake, game.juice.shake);
    }
    return out;
}

test "cyborg change: each cue once in and back, the roar held between, every sound of it heard" {
    const t = std.testing;
    var game = ready();
    const stood = game.player.pos;
    var said: std.EnumSet(recipe.Id) = .empty;
    game.step(test_util.press(.morph));
    try t.expect(!game.sounds.contains(.morph_in));
    const into = watch(&game, &said);
    const ticks = player_form_cyborg_change.frame_ticks;
    const falls = CyborgChange.falls;
    try t.expectEqual(CyborgChange.into_cues.len, into.cues);
    try t.expectEqual((falls.to - falls.from) * ticks, into.held);
    try t.expect(into.louder and into.shake > 4);
    try t.expectEqual(Held.silent, game.sounds.held);
    try t.expect(game.player.form == .cyborg);

    game.step(test_util.press(.morph));
    try t.expect(!game.sounds.contains(.morph_out));
    const back = watch(&game, &said);
    const flies = CyborgChange.flies;
    try t.expectEqual(CyborgChange.back_cues.len, back.cues);
    try t.expectEqual((flies.to - flies.from) * ticks, back.held);
    try t.expect(!back.louder and back.shake > 0 and back.shake < into.shake);
    try t.expect(game.player.form == .human);
    try t.expectEqual(fixed.px(stood), fixed.px(game.player.pos));
    for (std.enums.values(recipe.Id)) |sound| {
        const his = std.mem.startsWith(u8, @tagName(sound), "cyborg_change_");
        errdefer std.debug.print("{t}\n", .{sound});
        try t.expectEqual(his, said.contains(sound));
    }
}

test "cyborg change: what it leaves stays where he stood, goes on when he walks off, and ends" {
    const t = std.testing;
    var game = ready();
    game.step(test_util.press(.morph));
    const spot = game.cyborg_change.into.stood.at;
    while (game.player.mode == .morph) game.step(.empty);
    const age = game.cyborg_change.into.age;
    try t.expect(game.cyborg_change.into.frame() < cyborg_change_called.into_gone);
    for (0..20) |_| game.step(test_util.press(.right));
    try t.expectEqual(spot, game.cyborg_change.into.stood.at);
    try t.expectEqual(age + 20, game.cyborg_change.into.age);
    for (0..200) |_| game.step(.empty);
    try t.expect(game.cyborg_change.into.frame() >= cyborg_change_called.into_gone);
}

test "cyborg change: the wolf's and the vampire's leave his alone" {
    const t = std.testing;
    var game = Game.init_plain();
    _ = game.inventory.add(.moon_ring, 1);
    game.step(.empty);
    game.step(test_util.press(.morph));
    while (game.player.mode == .morph) game.step(.empty);
    try t.expect(game.player.form == .wolf);
    try t.expect(game.cyborg_change.into.frame() >= cyborg_change_called.into_gone);
    try t.expect(game.cyborg_change.back.frame() >= cyborg_change_called.back_gone);
}
