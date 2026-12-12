//! tests: the vampire's change in and back on the world: timing, cues, mist, red, light

const std = @import("std");
const t = std.testing;
const overworld = @import("../../world/overworld.zig");
const Player = @import("../../Player.zig");
const Game = @import("../../Game.zig");
const vampire_change = @import("vampire_change.zig");
const test_util = @import("../test_util.zig");
const art_vampire = @import("../../art/forms/vampire.zig");
const engine = @import("engine");
const recipes = @import("recipes");
const Form = @import("../../player/Form.zig");
const terrain = @import("../../world/overworld/terrain.zig");
const player_look = @import("../../player/look.zig");

const Seen = struct {
    sounds: std.EnumSet(recipes.Id) = .empty,
    ticks: u32 = 0,
    flash_lit: bool = false,
    eyes_lit: bool = false,
    mist: usize = 0,
    blood: usize = 0,
    shook: bool = false,
    frames: std.bit_set.IntegerBitSet(16) = .empty,
};

fn watch(g: *Game) Seen {
    var seen: Seen = .{};
    while (g.player.mode == .morph) {
        seen.ticks += 1;
        for (g.sounds.entries[0..g.sounds.len]) |e| seen.sounds.insert(e.sound);
        seen.frames.set(player_look.frame(&g.player));
        if (vampire_change.light(g, player_look.sprite(&g.player))) |l| {
            if (l.radius > 20) seen.flash_lit = true else seen.eyes_lit = true;
        }
        seen.mist = @max(seen.mist, g.parts.count(.mist));
        seen.blood = @max(seen.blood, g.parts.count(.blood));
        seen.shook = seen.shook or g.shake > 0;
        g.step(.empty);
    }
    return seen;
}

fn ready() Game {
    var g = Game.init_plain(&overworld.baked);
    _ = g.inventory.add(.blood_ring, 1);
    for (0..4) |_| {
        if (g.inventory.held() == .blood_ring) break;
        g.step(test_util.press(.left_hand));
        g.step(.empty);
    }
    return g;
}

test "the blood-ring changes into the vampire over the slow flash flare and sinks back" {
    var g = ready();
    g.step(test_util.press(.morph));
    try t.expectEqual(Form.FormId.vampire, g.player.morph_to);
    const in = watch(&g);
    try t.expectEqual(Form.FormId.vampire, g.player.form);
    try t.expectEqual(engine.Strip.ticks_of(&art_vampire.change_in) - 1, in.ticks);
    for (vampire_change.in_cues) |c| try t.expect(in.sounds.contains(c.sfx));
    try t.expect(!in.sounds.contains(.morph_in) and !in.sounds.contains(.vamp_out_heart));
    try t.expect(in.flash_lit and in.eyes_lit and in.mist > 0 and in.blood > 0 and in.shook);
    try t.expectEqual(@as(usize, art_vampire.morph.frames), in.frames.count());

    g.step(test_util.press(.morph));
    try t.expectEqual(Form.FormId.human, g.player.morph_to);
    const out = watch(&g);
    try t.expectEqual(Form.FormId.human, g.player.form);
    try t.expect(out.ticks < in.ticks);
    for (vampire_change.out_cues) |c| try t.expect(out.sounds.contains(c.sfx));
    try t.expect(!out.sounds.contains(.morph_out) and !out.sounds.contains(.vamp_in_flare));
    try t.expect(out.flash_lit and !out.eyes_lit and out.mist > 0 and out.blood == 0);
    try t.expect(!out.frames.isSet(@backingInt(art_vampire.Frame.flare)));
}

test "the vampire's change is untouchable and the wolf's change keeps its own cues" {
    var g = ready();
    g.step(test_util.press(.morph));
    try t.expect(g.player.invulnerable());
    var w = Game.init_plain(&overworld.baked);
    _ = w.inventory.add(.moon_ring, 1);
    w.step(test_util.press(.morph));
    try t.expect(w.sounds.contains(.morph_in) and !vampire_change.active(&w));
    try t.expect(vampire_change.light(&w, player_look.sprite(&w.player)) == null);
}

test "the change's mist is drawn in front of the body, not behind its opaque coat" {
    var g = ready();
    g.step(test_util.press(.morph));
    var fresh: usize = 0;
    while (g.player.mode == .morph) {
        const key = engine.cull.bottom(player_look.sprite(&g.player));
        for (0..g.parts.n) |i| {
            if (g.parts.kind[i] != .mist or g.parts.age[i] > 1) continue;
            fresh += 1;
            try t.expect(g.parts.ground(i)[1] > key);
        }
        g.step(.empty);
    }
    try t.expect(fresh > 0);
}
