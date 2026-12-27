//! the dragon as drawn: how the stars turn him white, and never more sprites than there is room for

const std = @import("std");
const Sorted = @import("engine:Sorted.zig");
const form_pack = @import("form_pack");
const Game = @import("../../Game.zig");
const dragon_pack = @import("../../art/form/dragon/pack.zig");
const player_look = @import("../../player/look.zig");
const view_form_dragon = @import("dragon.zig");
const stars = @import("dragon/stars.zig");

const t = std.testing;
const Tables = dragon_pack.Tables;
const sides = std.enums.values(form_pack.Facing);

fn overlaid(frame: *const Tables.Frame, share: f32, base: dragon_pack.Coat) usize {
    var room: Sorted.Buffers(stars.max_sprites + 1, 1) = .{};
    var sorted = room.sorted();
    var pairs: [dragon_pack.most_pairs]dragon_pack.Pair = undefined;
    var fields: stars.Fields = undefined;
    fields.draw(frame, share, 7);
    const place: stars.Place = .{ .feet = .{ 0, 0 }, .lift = 0, .flip = false, .key = 0 };
    stars.add(&sorted, dragon_pack.pairs(frame, &pairs), &fields, base, place);
    return sorted.n;
}

test "before dusk no star is on him, at its end no black px is left on any frame" {
    for (Tables.frames) |*frame| {
        try t.expectEqual(0, overlaid(frame, 0, .day));
        try t.expectEqual(0, overlaid(frame, 0.999, .night));
    }
}

test "at every share of the dusk the biggest of him keeps within the room there is" {
    const Him = Tables.Of(.him);
    var most: usize = 0;
    for ([_]Him.Move{ .idle, .run, .skim, .halt }) |move| for (sides) |side| {
        const strip = Him.strip(move, 3, side);
        for (Tables.frames[strip.first..][0..strip.count]) |*frame| {
            for (1..10) |tenth| {
                const share = @as(f32, @floatFromInt(tenth)) / 10;
                const base: dragon_pack.Coat = if (share < 0.6) .day else .night;
                most = @max(most, overlaid(frame, share, base));
            }
        }
    };
    try t.expect(most > 100 and most < stars.max_sprites * 3 / 4);
}

test "drawn only as the dragon, his wing's other half and the stars beside him" {
    var game = Game.init_plain();
    var room: Sorted.Buffers(view_form_dragon.max_sprites + 1, 1) = .{};
    var sorted = room.sorted();
    const figure = player_look.sprite(&game.player);
    view_form_dragon.add(&sorted, &game, 0, figure, 0);
    try t.expectEqual(0, sorted.n);
    game.player.form = .dragon;
    game.player.scariness = 3;
    view_form_dragon.add(&sorted, &game, 0, figure, 0);
    try t.expect(sorted.n <= view_form_dragon.max_sprites);
}
