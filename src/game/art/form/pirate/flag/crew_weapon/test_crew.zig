//! tests: the crew's men and the skull, whole pictures out of the store and their weapons

const std = @import("std");
const palette = @import("palette");
const Scratch = @import("../../../cyborg/Scratch.zig");
const pirate_crew_pack = @import("../../crew_pack.zig");
const crew_weapon = @import("../crew_weapon.zig");
const crew_weapon_skull = @import("skull.zig");

const t = std.testing;
const side = 160;
const feet = [2]f64{ side / 2, 110 };

/// a page of px with the bit the hour's light falls on, as view/fight/Layer.zig keeps them
const Page = struct {
    px: [side][side]u8 = @splat(@splat(0)),

    const light: u8 = 16;
    const Pen = struct {
        page: *Page,
        lit: bool = false,
        burning: std.EnumSet(palette.Color) = .empty,

        pub fn put(pen: Pen, x: f64, y: f64, color: palette.Color) void {
            const lit = pen.lit and !pen.burning.contains(color);
            pen.page.px[@intFromFloat(y)][@intFromFloat(x)] = @as(u8, @backingInt(color)) |
                if (lit) light else 0;
        }

        pub fn in_light(pen: Pen, burning: []const palette.Color) Pen {
            return .{ .page = pen.page, .lit = true, .burning = .initMany(burning) };
        }
    };

    fn man(page: *Page, shown: crew_weapon.Man) void {
        var scratch: Scratch = undefined;
        page.* = .{};
        crew_weapon.draw(Pen{ .page = page }, &scratch, shown);
    }

    fn head(page: *Page, shown: crew_weapon_skull.Head) void {
        var scratch: Scratch = undefined;
        page.* = .{};
        crew_weapon_skull.draw(Pen{ .page = page }, &scratch, shown);
    }

    const Count = struct { all: usize = 0, burning: usize = 0, low: usize = 0 };

    // its px, those the light of the hour leaves alone, the lowest row
    fn count(page: *const Page) Count {
        var out: Count = .{};
        for (&page.px, 0..) |*row, y| for (row) |px| {
            if (px == 0) continue;
            out.all += 1;
            out.burning += @intFromBool(px & light == 0);
            out.low = y;
        };
        return out;
    }
};

test "every man and the skull in every frame are the pictures proven against the strips" {
    var page: Page = .{};
    var men = std.hash.Wyhash.init(0);
    // the one at the hedge of dead arms came later: a sum of his own
    var hails = std.hash.Wyhash.init(0);
    var turned: Page = .{};
    for (std.enums.values(pirate_crew_pack.Man)) |who| {
        for (who.from_level()..pirate_crew_pack.levels + 1) |level| {
            for (std.enums.values(pirate_crew_pack.Move)) |move| for (0..move.frames(who)) |frame| {
                var shown: crew_weapon.Man = .{
                    .who = who,
                    .level = @intCast(level),
                    .move = move,
                    .frame = @intCast(frame),
                    .feet = feet,
                    .t = 40 + frame,
                    .seed = 5,
                    .blow = if (frame > 0) frame - 1 else null,
                };
                page.man(shown);
                const sum = if (move == .hail) &hails else &men;
                sum.update(std.mem.asBytes(&page.px));
                shown.left = true;
                turned.man(shown);
                for (&page.px, &turned.px) |*right, *left| for (right, 0..) |px, x| {
                    try t.expectEqual(px, left[side - 1 - x]);
                };
            };
        }
    }
    var skulls = std.hash.Wyhash.init(0);
    const flights = std.enums.values(pirate_crew_pack.Flight);
    const facings = std.enums.values(pirate_crew_pack.Facing);
    for (1..pirate_crew_pack.levels + 1) |level| for (flights) |flight| {
        for (facings) |facing| for (0..flight.frames(level)) |frame| {
            page.head(at(@intCast(level), flight, facing, @intCast(frame), null));
            skulls.update(std.mem.asBytes(&page.px));
        };
    };
    try t.expectEqual(13521040088548117142, men.final());
    try t.expectEqual(12784989706978437801, hails.final());
    try t.expectEqual(2313970555312577246, skulls.final());
}

fn at(
    level: u2,
    flight: pirate_crew_pack.Flight,
    facing: pirate_crew_pack.Facing,
    frame: u8,
    ash: ?u8,
) crew_weapon_skull.Head {
    return .{
        .level = level,
        .flight = flight,
        .facing = facing,
        .frame = frame,
        .feet = feet,
        .up = 7,
        .ash = ash,
    };
}

test "a man climbs out of the ground's line, his light sinks, he goes from the head down" {
    var page: Page = .{};
    for (std.enums.values(pirate_crew_pack.Man)) |who| {
        var shown: crew_weapon.Man = .{ .who = who, .level = 3, .move = .hands, .feet = feet };
        page.man(shown);
        const whole = page.count();
        try t.expect(whole.burning > 0);

        var last: usize = 0;
        for ([_]f64{ 0.4, 0.6, 0.8 }) |climbed| {
            shown.climbed = climbed;
            page.man(shown);
            const now = page.count();
            try t.expect(now.low <= feet[1] and now.all > last and now.all < whole.all);
            last = now.all;
        }
        shown.climbed = 1;
        // a pike's lantern goes on burning
        shown.tone = 2;
        page.man(shown);
        try t.expectEqual(who == .pike, page.count().burning > 0);

        shown.tone = 4;
        page.man(shown);
        for ([_]f64{ 0.5, 0.7, 0.85, 1 }) |gone| {
            const before = page.count().all;
            shown.gone = gone;
            page.man(shown);
            try t.expect(page.count().all < before);
        }
    }
}

test "a deed's tick: its frame, the smear from the wind up's end on, the last frame stays" {
    const deed: crew_weapon.Man = .{ .who = .sabre, .level = 1, .move = .cut, .feet = feet };
    const ticks = [_]u32{ 0, 5, 6, 10, 12, 17, 900 };
    const frames = [_]u8{ 0, 0, 1, 3, 4, 4, 4 };
    const blows = [_]?usize{ null, null, 0, 2, 3, 5, 447 };
    for (ticks, frames, blows) |tick, frame, blow| {
        const shown = deed.at_tick(tick);
        try t.expectEqual(frame, shown.frame);
        try t.expectEqual(blow, shown.blow);
    }
    var stands = deed;
    stands.move = .rise;
    try t.expectEqual(null, stands.at_tick(20).blow);
}

test "the skull burns whole, the dark one not at all, both fall to a dark heap" {
    var page: Page = .{};
    const ends = [_]pirate_crew_pack.Flight{ .bite, .dark };
    for (1..pirate_crew_pack.levels + 1) |level| for (ends) |flight| {
        const frame: u8 = if (flight == .dark) 6 else 2;
        page.head(at(@intCast(level), flight, .right, frame, null));
        const shown = page.count();
        try t.expectEqual(if (flight == .dark) 0 else shown.all, shown.burning);
        var last = shown.all + 1;
        for (0..crew_weapon_skull.ash_frames) |age| {
            page.head(at(@intCast(level), flight, .right, frame, @intCast(age)));
            const now = page.count();
            try t.expect(now.all < last and now.burning == 0);
            last = now.all;
        }
        try t.expect(last * 2 < shown.all);
    };
}

test "a man's shade and the skull's lie on the ground under them, as high as they hop" {
    var page: Page = .{};
    for (std.enums.values(pirate_crew_pack.Man)) |who| for ([_]bool{ false, true }) |left| {
        var man: crew_weapon.Man = .{ .who = who, .level = 3, .move = .stand, .feet = feet };
        man.left = left;
        for ([_]f64{ 0, 4 }) |up| {
            man.up = up;
            page.px = @splat(@splat(0));
            crew_weapon.shade(Page.Pen{ .page = &page }, man);
            const lies = page.count();
            try t.expect(lies.all > 20 and lies.burning == 0);
            try t.expect(lies.low == feet[1] + 2);
        }
        man.gone = 1;
        page.px = @splat(@splat(0));
        crew_weapon.shade(Page.Pen{ .page = &page }, man);
        try t.expectEqual(0, page.count().all);
    };
    page.px = @splat(@splat(0));
    crew_weapon_skull.shade(Page.Pen{ .page = &page }, at(3, .fly, .right, 0, null));
    try t.expect(page.count().low == feet[1] + 1);
}
