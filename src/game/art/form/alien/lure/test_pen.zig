//! tests: the Lure's coat, comets, sun, waves and lit grass px for px against the kit's

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const form_pack = @import("form_pack");
const alien_pack = @import("../pack.zig");
const AlienShape = @import("../Shape.zig");
const Mask = @import("../Mask.zig");
const Coat = @import("Coat.zig");
const Comet = @import("Comet.zig");
const lamplight = @import("lamplight.zig");
const great_lamp = @import("great_lamp.zig");

const t = std.testing;
const Tables = alien_pack.Tables;
const Lure = Tables.Of(.lure);
const Fx = Tables.Of(.lurefx);

/// a line a call: <what> <name value> .. out <x,y,letter> .., written by
/// agent/workfiles/art/alien/game/lure_pen.py
const calls = @embedFile("test_pen.txt");
const letters = ".kwnrugolspbiyeW";

const side = 512;
const Page = struct {
    px: [side][side]u8,

    fn put_letter(page: *Page, x: i32, y: i32, letter: u8) void {
        page.px[@intCast(y + side / 2)][@intCast(x + side / 2)] = letter;
    }

    pub fn put(page: *Page, x: f64, y: f64, color: palette.Color) void {
        page.put_letter(@intFromFloat(x), @intFromFloat(y), letters[@backingInt(color)]);
    }

    fn lay(page: *Page, shape: *const AlienShape) void {
        var each = shape.drawn();
        while (each.next()) |own| page.put_letter(own.x, own.y, letters[@backingInt(own.color)]);
    }
};
var got: Page = undefined;
var wanted: Page = undefined;

const Words = struct {
    text: []const u8,

    fn word(words: Words, name: []const u8) []const u8 {
        var each = std.mem.tokenizeScalar(u8, words.text, ' ');
        _ = each.next();
        while (each.next()) |own| {
            const value = each.next().?;
            if (std.mem.eql(u8, own, name)) return value;
        }
        unreachable;
    }

    fn real(words: Words, name: []const u8) f64 {
        return std.fmt.parseFloat(f64, words.word(name)) catch unreachable;
    }

    fn whole(words: Words, name: []const u8) i32 {
        return std.fmt.parseInt(i32, words.word(name), 10) catch unreachable;
    }

    fn places(words: Words, comptime n: usize) [n][2]f64 {
        var out: [n][2]f64 = undefined;
        var each = std.mem.splitScalar(u8, words.word("way"), ';');
        for (&out) |*place| {
            var pair = std.mem.splitScalar(u8, each.next().?, ',');
            for (place) |*own| own.* = std.fmt.parseFloat(f64, pair.next().?) catch unreachable;
        }
        return out;
    }
};

// he with his lamps in their places: <move>/<facing>/<tick>+lamps
fn figure(name: []const u8, level: u2, mask: *Mask) !void {
    var parts = std.mem.tokenizeAny(u8, name, "/+");
    const move = std.meta.stringToEnum(Lure.Move, parts.next().?).?;
    const facing = std.meta.stringToEnum(form_pack.Facing, parts.next().?).?;
    const tick = try std.fmt.parseInt(u16, parts.next().?, 10);
    const strip = Lure.strip(move, level, facing);
    const frame = &Tables.frames[strip.first + Tables.frame_at(strip, tick)];
    mask.begin();
    for (Tables.pieces(frame)) |piece| mask.take(piece, .{ 0, 0 });
    const lamps = [_]struct { Fx.Move, Lure.Mark }{
        .{ .lamp1, .lamp1 }, .{ .lamp2, .lamp2 }, .{ .lamp3, .lamp3 },
    };
    for (lamps[0..level]) |lamp| {
        const hangs = Lure.mark(frame, lamp[1]).?;
        const own = &Tables.frames[Fx.strip(lamp[0], level, facing).first];
        for (Tables.pieces(own)) |piece| mask.take(piece, .{ hangs[0], hangs[1] });
    }
}

fn arc(words: Words, room: *[Comet.most][2]f64) ![]const [2]f64 {
    // way arc a <a> v <v> n <n> most <px>
    var each = std.mem.tokenizeScalar(u8, words.text, ' ');
    while (!std.mem.eql(u8, each.next().?, "arc")) {}
    var values: [4]f64 = undefined;
    for (&values) |*value| {
        _ = each.next();
        value.* = try std.fmt.parseFloat(f64, each.next().?);
    }
    var places: [16][2]f64 = undefined;
    const n: usize = @intFromFloat(values[2]);
    for (places[0..n], 0..) |*place, i| {
        const back: f64 = @floatFromInt(i);
        const way = std.math.degreesToRadians(values[0] + back * 1.5);
        place.* = .{ -trig.cos(way) * values[1] * back, -trig.sin(way) * values[1] * back };
    }
    return Comet.resampled(places[0..n], values[3], room);
}

const What = enum { grass, coat, climb, ripple, smear, suntail, fry, flecks };

fn call(what: What, words: Words) !void {
    const level: u2 = switch (what) {
        .ripple, .fry, .flecks => 1,
        .grass, .coat, .climb, .smear, .suntail => @intCast(words.whole("level")),
    };
    var shape: AlienShape = undefined;
    shape.clear();
    switch (what) {
        .grass => lamplight.grass(
            level,
            .{ words.whole("x"), words.whole("y") },
            words.whole("r"),
            words.real("beat"),
            &got,
        ),
        .coat, .climb => {
            var mask: Mask = undefined;
            try figure(words.word("mask"), level, &mask);
            var coat: Coat = undefined;
            var skins: Coat.Skins = .{
                .level = level,
                .worn = words.real("skins"),
                .clock = words.whole("t"),
            };
            if (what == .coat) {
                skins.hot = words.whole("hot") == 1;
                coat.draw(skins, &mask, &shape);
            } else {
                const gone = (words.real("frame") + 1) / words.real("of");
                coat.climb(skins, gone, &mask, &shape);
            }
        },
        .ripple => {
            const wave: lamplight.Wave = .{
                .from = words.real("r0"),
                .to = words.real("r1"),
                .high = words.real("high"),
                .seed = 7,
            };
            wave.draw(words.real("k"), &got);
        },
        .smear => {
            var room: [Comet.most][2]f64 = undefined;
            const comet: Comet = .{
                .way = try arc(words, &room),
                .level = level,
                .clock = words.whole("t"),
                .thin = words.whole("thin") == 1,
                .led = words.whole("led") == 1,
            };
            comet.draw(&shape);
        },
        .suntail => {
            var flown = words.places(great_lamp.places);
            for (&flown) |*place| place[1] = -place[1];
            const up = words.real("up");
            great_lamp.tail(level, words.real("r"), &flown, up, words.whole("t"), &shape);
        },
        .fry => {
            const swum = words.places(8);
            great_lamp.fry(&swum, words.real("q"), &got);
        },
        .flecks => {
            const way = [2]f64{ words.real("vx"), words.real("vy") };
            great_lamp.flecks(way, words.whole("t"), &shape);
        },
    }
    got.lay(&shape);
}

test "the Lure's light is drawn as the picked preview draws it" {
    var lines = std.mem.tokenizeScalar(u8, calls, '\n');
    var bad: usize = 0;
    var seen: std.EnumSet(What) = .empty;
    while (lines.next()) |line| {
        const cut = std.mem.indexOf(u8, line, " out ").?;
        const words: Words = .{ .text = line[0..cut] };
        const what = std.meta.stringToEnum(What, line[0..std.mem.indexOfScalar(u8, line, ' ').?]).?;
        seen.insert(what);
        got.px = @splat(@splat('.'));
        wanted.px = @splat(@splat('.'));
        try call(what, words);
        var total: usize = 0;
        var px = std.mem.tokenizeScalar(u8, line[cut + 5 ..], ' ');
        while (px.next()) |one| : (total += 1) {
            var parts = std.mem.splitScalar(u8, one, ',');
            const x = try std.fmt.parseInt(i32, parts.next().?, 10);
            const y = try std.fmt.parseInt(i32, parts.next().?, 10);
            wanted.put_letter(x, y, parts.next().?[0]);
        }
        var off: usize = 0;
        for (&wanted.px, &got.px) |*a, *b| for (a, b) |own, other| {
            off += @intFromBool(own != other);
        };
        // a sine, a root or a half a hair from the edge may fall the other way
        if (off <= total / 50) continue;
        bad += 1;
        std.debug.print("{d} of {d} px off: {s}\n", .{ off, total, words.text });
    }
    try t.expect(seen.eql(.full));
    try t.expectEqual(0, bad);
}
