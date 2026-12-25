//! tests: the vampire on the world: its change (timing, cues, mist, red, light), its blood stacks

const std = @import("std");
const t = std.testing;
const Game = @import("../../Game.zig");
const system_form_vampire = @import("vampire.zig");
const view_form_vampire = @import("../../view/form/vampire.zig");
const test_util = @import("../test_util.zig");
const art_form_vampire = @import("../../art/form/vampire.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const cull = @import("engine:cull.zig");
const lighting = @import("../../world/lighting.zig");
const recipe = @import("recipe");
const fight_form = @import("../../fight/form.zig");
const player_look = @import("../../player/look.zig");
const hp = @import("../../fight/hp.zig");

const Seen = struct {
    sounds: std.EnumSet(recipe.Id) = .empty,
    ticks: u32 = 0,
    flash_lit: bool = false,
    eyes_lit: bool = false,
    mist: usize = 0,
    blood: usize = 0,
    shook: bool = false,
    frames: std.bit_set.IntegerBitSet(16) = .empty,
};

fn watch(game: *Game) Seen {
    var seen: Seen = .{};
    while (game.player.mode == .morph) {
        seen.ticks += 1;
        for (game.sounds.entries[0..game.sounds.len]) |entry| seen.sounds.insert(entry.sound);
        seen.frames.set(player_look.frame(&game.player));
        if (view_form_vampire.light(
            &game.player,
            lighting.sun(game.hour()),
            player_look.sprite(&game.player),
        )) |lit| {
            if (lit.radius > 20) seen.flash_lit = true else seen.eyes_lit = true;
        }
        seen.mist = @max(seen.mist, game.parts.count(.mist));
        seen.blood = @max(seen.blood, game.parts.count(.blood));
        seen.shook = seen.shook or game.juice.shake > 0;
        game.step(.empty);
    }
    return seen;
}

fn ready() Game {
    var game = Game.init_plain();
    test_util.hold(&game, .blood_ring);
    return game;
}

test "the blood-ring changes into the vampire over the slow flash flare and sinks back" {
    var game = ready();
    game.step(test_util.press(.morph));
    try t.expectEqual(fight_form.Id.vampire, game.player.morph_to);
    const into = watch(&game);
    try t.expectEqual(fight_form.Id.vampire, game.player.form);
    try t.expectEqual(SheetStrip.ticks_of(&art_form_vampire.change_in) - 1, into.ticks);
    for (system_form_vampire.in_cues) |cue| try t.expect(into.sounds.contains(cue.sfx));
    try t.expect(!into.sounds.contains(.morph_in) and !into.sounds.contains(.vamp_out_heart));
    try t.expect(into.flash_lit);
    try t.expect(into.eyes_lit);
    try t.expect(into.mist > 0);
    try t.expect(into.blood > 0);
    try t.expect(into.shook);
    try t.expectEqual(@as(usize, art_form_vampire.morph().frames), into.frames.count());

    game.step(test_util.press(.morph));
    try t.expectEqual(fight_form.Id.human, game.player.morph_to);
    const out = watch(&game);
    try t.expectEqual(fight_form.Id.human, game.player.form);
    try t.expect(out.ticks < into.ticks);
    for (system_form_vampire.out_cues) |cue| try t.expect(out.sounds.contains(cue.sfx));
    try t.expect(!out.sounds.contains(.morph_out) and !out.sounds.contains(.vamp_in_flare));
    try t.expect(out.flash_lit);
    try t.expect(!out.eyes_lit);
    try t.expect(out.mist > 0);
    try t.expect(out.blood == 0);
    try t.expect(!out.frames.isSet(@backingInt(art_form_vampire.Frame.flare)));
}

test "the vampire's change is untouchable, the leopard's keeps the sound all share" {
    var game = ready();
    game.step(test_util.press(.morph));
    try t.expect(game.player.invulnerable());
    var with_ring = Game.init_plain();
    _ = with_ring.inventory.add(.animal_ring, 1);
    with_ring.step(test_util.press(.morph));
    try t.expect(
        with_ring.sounds.contains(.morph_in) and !system_form_vampire.own_change(&with_ring.player),
    );
    try t.expect(
        view_form_vampire.light(
            &with_ring.player,
            lighting.sun(with_ring.hour()),
            player_look.sprite(&with_ring.player),
        ) == null,
    );
}

test "the change's mist is drawn in front of the body, not behind its opaque coat" {
    var game = ready();
    game.step(test_util.press(.morph));
    var fresh: usize = 0;
    while (game.player.mode == .morph) {
        const key = cull.bottom(player_look.sprite(&game.player));
        for (0..game.parts.n) |i| {
            if (game.parts.kind[i] != .mist or game.parts.age[i] > 1) continue;
            fresh += 1;
            try t.expect(game.parts.ground(i)[1] > key);
        }
        game.step(.empty);
    }
    try t.expect(fresh > 0);
}

test "the blood stacks soak 10 % a stack off a hit and pop one; changed back they are gone" {
    var game = Game.init_plain();
    game.player.form = .vampire;
    game.player.blood.stacks = 3;
    const before = game.vitals.health;
    game.hurt_player(hp.heart, .{ 0, 0 });
    try t.expectEqual(before - hp.heart * 7 / 10, game.vitals.health);
    try t.expectEqual(@as(u3, 2), game.player.blood.stacks);
    game.player.form = .human;
    game.step(.empty);
    try t.expectEqual(@as(u3, 0), game.player.blood.stacks);
}
