//! tests: his change and his dash through black water: what is heard on which tick, what cuts it

const std = @import("std");
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const Dir = @import("engine:sheet/Strip.zig").Dir;
const fight_form_pirate = @import("../../../fight/form/pirate.zig");
const Actions = @import("../../../input/control.zig").Actions;
const pirate_change = @import("../../../art/form/pirate/change.zig");
const skim = @import("../../../art/form/pirate/skim.zig");
const Game = @import("../../../Game.zig");
const player_form_pirate_under = @import("../../../player/form/pirate/under.zig");
const test_util = @import("../../test_util.zig");
const Under = @import("Under.zig");

const t = std.testing;
const Hat = fight_form_pirate.Hat;
const frame_ticks = player_form_pirate_under.frame_ticks;
const morph = test_util.press(.morph);

fn man() Game {
    var game = Game.init_plain();
    _ = game.inventory.add(.salt_ring, 1);
    game.mobs.n = 0;
    game.step(.empty);
    return game;
}

pub fn pirate(hat: Hat, level: u2, dir: Dir) Game {
    var game = man();
    game.player.form = .pirate;
    game.player.hats.set = hat;
    game.player.hats.levels.set(hat, level);
    game.skilltree.set_blade_level(fight_form_pirate.weapon_of(hat), level);
    game.player.dir = dir;
    game.step(.empty);
    return game;
}

const Said = struct { u32, recipe.Id };

// all of his own that is heard, ticks counted from the press
const Log = struct {
    const most = 24;

    game: Game,
    tick: u32 = 0,
    said: [most]Said = undefined,
    n: usize = 0,
    turf: usize = 0,
    shake: u8 = 0,

    fn step(log: *Log, keys: Actions) !void {
        const game = &log.game;
        const before = game.parts.count(.tuft) + game.parts.count(.blade);
        game.step(keys);
        log.turf += game.parts.count(.tuft) + game.parts.count(.blade) -| before;
        log.shake = @max(log.shake, game.juice.shake);
        for (game.sounds.slice()) |entry| {
            for ([_]recipe.Id{ .morph_in, .morph_out, .roll }) |old| {
                try t.expect(entry.sound != old);
            }
            const name = @tagName(entry.sound);
            const walks = std.mem.startsWith(u8, name, "pirate_walk_");
            if (walks or !std.mem.startsWith(u8, name, "pirate_")) continue;
            try t.expectEqual(Under.set_gain, entry.gain);
            log.said[log.n] = .{ log.tick, entry.sound };
            log.n += 1;
        }
        log.tick += 1;
    }

    fn run(log: *Log, keys: Actions, ticks: usize) !void {
        for (0..ticks) |_| try log.step(keys);
    }

    fn is(log: *const Log, wanted: []const Said) !void {
        errdefer for (log.said[0..log.n]) |one| std.debug.print("{d} {t}\n", .{ one[0], one[1] });
        try t.expectEqual(wanted.len, log.n);
        for (wanted, log.said[0..log.n]) |one, heard| try t.expectEqual(one, heard);
    }

    fn cues(log: *const Log, wanted: []const Under.Cue) !void {
        try t.expectEqual(wanted.len, log.n);
        for (wanted, log.said[0..log.n]) |cue, heard| {
            try t.expectEqual(Said{ cue.frame * frame_ticks, cue.sound }, heard);
        }
    }
};

test "pirate's change: each cue once on its frame, in and back, as he walks off too" {
    var log: Log = .{ .game = man() };
    try log.step(morph);
    try log.run(.empty, 2 * pirate_change.into_frames - 1);
    try t.expect(log.game.player.mode != .morph and log.game.player.form == .pirate);
    const stood = log.game.under.into.stood.at;
    try log.run(test_util.press(.right), 60);
    try log.cues(&Under.into_cues);
    try t.expectEqual(stood, log.game.under.into.stood.at);
    try t.expectEqual(0, log.shake);

    var back: Log = .{ .game = log.game };
    try back.step(morph);
    try back.run(.empty, 80);
    try t.expectEqual(.human, back.game.player.form);
    try back.cues(&Under.back_cues);
    try t.expect(back.shake > 0);
    try t.expectEqual(0, back.turf);
}

test "pirate's change: what he holds comes up after him, a blow has it in hand at once" {
    var game = man();
    game.step(morph);
    while (game.player.mode == .morph) game.step(.empty);
    var last = game.under.held_dips(&game.player);
    try t.expect(last > 0);
    var struck = game.player;
    struck.mode = .attack;
    try t.expectEqual(0, game.under.held_dips(&struck));
    for (0..20) |_| {
        game.step(.empty);
        const dips = game.under.held_dips(&game.player);
        try t.expect(dips <= last);
        last = dips;
    }
    try t.expectEqual(0, last);
}

test "pirate's change: he goes down to nothing, the other comes up onto the grass, both ways" {
    for (std.enums.values(pirate_change.Way)) |way| {
        const frames: usize = switch (way) {
            .into => pirate_change.into_frames,
            .back => pirate_change.back_frames,
        };
        try t.expectEqual(0, pirate_change.shown(way, 0).depth);
        try t.expectEqual(0, pirate_change.shown(way, frames - 1).depth);
        var hidden = false;
        for (0..frames) |frame| {
            const shown = pirate_change.shown(way, frame);
            hidden = hidden or shown.body == .under or shown.depth > 15;
            try t.expect(shown.depth == 0 or shown.up == 0);
        }
        try t.expect(hidden);
    }
}

fn dashing(log: *Log, keys: Actions) !void {
    var roll = keys;
    roll.insert(.roll);
    try log.step(roll);
    try t.expectEqual(.roll, log.game.player.mode);
}

test "pirate's dash: he sinks, is under, comes up; the hop back has its own, the next takes turns" {
    var log: Log = .{ .game = pirate(.scarf, 1, .right) };
    try dashing(&log, test_util.press(.right));
    // the press is the first of its ticks
    const ends = log.game.player.rolling.ticks - 1;
    try log.run(.empty, 90);
    try log.is(&.{
        .{ 0, .pirate_sink },
        .{ Under.shut_after, .pirate_glide },
        .{ ends, .pirate_up_great },
    });
    try t.expectEqual(0, log.turf);
    try t.expect(!log.game.under.skims[0].is_seen());

    log.n = 0;
    log.tick = 0;
    // out of a blow he keeps looking where he struck
    const player = &log.game.player;
    player.dir = .right;
    player.mode = .attack;
    player.move = .light1;
    player.mode_ticks = player.spec().total() - 1;
    try dashing(&log, test_util.press(.left));
    try t.expectEqual(.right, player.dir);
    try log.run(.empty, 90);
    try log.is(&.{
        .{ 0, .pirate_sink2_b },
        .{ Under.shut_after, .pirate_glide2_b },
        .{ ends, .pirate_up2_b },
    });
}

test "pirate's dash cut short: he is on the grass at once, no way up is heard, the water dries" {
    var log: Log = .{ .game = pirate(.navy, 2, .down) };
    try dashing(&log, test_util.press(.down));
    try log.run(.empty, 9);
    try t.expect(player_form_pirate_under.seen(&log.game.player) != null);
    log.game.player.mode = .idle;
    log.game.player.knock = .{ fixed.sub(4), 0 };
    try t.expect(log.game.player.flinching());
    try t.expectEqual(null, player_form_pirate_under.seen(&log.game.player));
    try log.run(.empty, 2);
    try t.expect(log.game.under.skims[0].up != null);
    try log.run(.empty, 90);
    try log.is(&.{ .{ 0, .pirate_sink }, .{ Under.shut_after, .pirate_glide } });
    try t.expect(!log.game.under.skims[0].is_seen());
}

test "pirate's dash: in each frame of it he is under up to the brim, then up in three" {
    var game = pirate(.tricorn, 3, .up);
    var keys = test_util.press(.up);
    keys.insert(.roll);
    game.step(keys);
    var least: u8 = 255;
    var frames: u32 = 0;
    while (game.player.mode == .roll) : (game.step(.empty)) {
        const seen = player_form_pirate_under.seen(&game.player).?;
        const frame = player_form_pirate_under.skim_frame(&game.player).?;
        if (frame > 0) least = @min(least, seen.depth);
        frames += 1;
    }
    try t.expect(least >= 16 and frames > 2 * (skim.way_frames - 1));
    for (0..skim.up_frames * frame_ticks) |_| game.step(.empty);
    try t.expectEqual(null, player_form_pirate_under.seen(&game.player));
}
