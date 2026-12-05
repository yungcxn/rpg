// the 21 cards of the deck (kb/cards.txt): name, kind, gold or not, what it says, when it is live
const std = @import("std");
const art = @import("../art.zig");
const fit = @import("../fit.zig");

const parts = art.card_parts;

pub const Card = enum(u8) {
    slow_soul,
    homesick,
    still_frame,
    hush_before,
    field_mouse,
    billardo,
    dont_stop,
    featherweight,
    lights_out,
    pitcher,
    grain_against,
    hand_me_down,
    ring_true,
    hackles,
    nose_for_trouble,
    parasol,
    bank_shot,
    short_fuse,
    tinder,
    haki,
    afterclap,
};

pub const count = std.enums.values(Card).len;

pub const Kind = enum(u8) { trigger, constant, field, bound, gold };
pub const kinds = std.enums.values(Kind).len;

pub const Field = enum { tall_plants, night };
pub const Bound = enum { blades, wolf, vampire, cyborg, lantern };

pub const Rule = union(enum) {
    always,
    fires,
    field: Field,
    bound: Bound,
};

pub const Info = struct {
    name: []const u8,
    kind: Kind,
    gold: bool = false,
    rule: Rule,
    about: []const u8,
    catch_line: []const u8 = "",
    face_down: bool = false,
    name_break: []const u8 = "",

    pub fn frame(self: Info) Kind {
        return if (self.gold) .gold else self.kind;
    }
};

pub fn info(card: Card) Info {
    return table.get(card);
}

pub const kind_names = std.enums.EnumArray(Kind, []const u8).init(.{
    .trigger = "Trigger",
    .constant = "Constant",
    .field = "Field",
    .bound = "Bound",
    .gold = "Gold",
});

pub const max_name_rows = 2;
pub const about_rows = 8;
pub const about_pad = 4;
pub const gold_name_line = art.font.cap + 2;
pub const name_line = art.font.cap + 4;

const folio_seed = [2]u16{ 60, 100 };
const plate_seed = [2]u16{ 24, 44 };
const card_in_sprite = 2;

pub const about_box = fit.flat_rect(.menu, parts.folio(0, 0).cell, folio_seed[0], folio_seed[1]);
pub const about_space: fit.Space = .{ .w = about_box.w, .h = about_box.h };
pub const about_at = [2]u16{ about_box.x + about_pad, about_box.y + 1 };

pub const plates = blk: {
    var t: std.EnumArray(Card, fit.Rect) = .initUndefined();
    for (std.enums.values(Card)) |card| {
        const cell = parts.face(@backingInt(card), 0, 0).cell;
        var rect = fit.flat_rect(.menu, cell, plate_seed[0], plate_seed[1]);
        rect.x -= card_in_sprite;
        rect.y -= card_in_sprite;
        t.set(card, rect);
    }
    break :blk t;
};

pub fn name_look(gold: bool) fit.Look {
    return .{
        .plain = if (gold) .gild else .dark,
        .line = if (gold) gold_name_line else name_line,
    };
}

const rows = [_]struct { Card, Info }{
    .{ .slow_soul, .{
        .name = "Slow Soul",
        .kind = .trigger,
        .rule = .fires,
        .face_down = true,
        .about = "After a roll the afterimage stays 40 ticks and takes the next hit aimed " ++
            "at you. After a finisher it repeats the finisher.",
    } },
    .{ .homesick, .{
        .name = "Homesick",
        .name_break = "Home-\nsick",
        .kind = .trigger,
        .gold = true,
        .rule = .fires,
        .face_down = true,
        .about = "Within 20 ticks of a hit, a roll snaps you back to where you stood " ++
            "1 s ago and returns the half heart.",
        .catch_line = "You arrive with an empty stamina bar.",
    } },
    .{ .still_frame, .{
        .name = "Still Frame",
        .kind = .constant,
        .rule = .always,
        .about = "In your own hits' hit stop only you move.",
    } },
    .{ .hush_before, .{
        .name = "Hush Before",
        .kind = .constant,
        .rule = .always,
        .about = "Cicadas and crickets fall silent a beat before an attack from off " ++
            "screen or behind.",
    } },
    .{ .field_mouse, .{
        .name = "Field Mouse",
        .kind = .field,
        .rule = .{ .field = .tall_plants },
        .about = "1 s in wheat or reeds and machines lose your track. The first hit out " ++
            "counts as from behind.",
    } },
    .{ .billardo, .{
        .name = "Billardo",
        .kind = .constant,
        .rule = .always,
        .about = "A body knocked into another passes the knockback on, up to 3 bodies, " ++
            "each taking the collision hit.",
    } },
    .{ .dont_stop, .{
        .name = "Don't Stop",
        .kind = .constant,
        .gold = true,
        .rule = .always,
        .about = "An empty stamina bar still starts a move.",
        .catch_line = "It is paid with a quarter heart.",
    } },
    .{ .featherweight, .{
        .name = "Featherweight",
        .name_break = "Feather\nweight",
        .kind = .constant,
        .rule = .always,
        .about = "Knockback taken doubles, but you are untouchable in flight and can roll " ++
            "out at once.",
    } },
    .{ .lights_out, .{
        .name = "Lights Out",
        .kind = .field,
        .rule = .{ .field = .night },
        .face_down = true,
        .about = "At night a riposte puts out machine lamps within 48 px for 3 s.",
    } },
    .{ .pitcher, .{
        .name = "Pitcher",
        .kind = .constant,
        .rule = .always,
        .about = "Thrown pots, rocks and scrap break a poise bar in one hit and fly on.",
    } },
    .{ .grain_against, .{
        .name = "Grain Against",
        .kind = .constant,
        .rule = .always,
        .about = "A heavy on a hardened face cracks it and removes the hardening.",
    } },
    .{ .hand_me_down, .{
        .name = "Hand-me-down",
        .kind = .bound,
        .rule = .{ .bound = .blades },
        .about = "After a weapon swap the first hit carries the old class's specialty.",
    } },
    .{ .ring_true, .{
        .name = "Ring True",
        .kind = .trigger,
        .rule = .fires,
        .face_down = true,
        .about = "A clean parry's clang staggers machines within 24 px.",
    } },
    .{ .hackles, .{
        .name = "Hackles",
        .kind = .bound,
        .rule = .{ .bound = .wolf },
        .about = "No hit cancels the maul. Each hit taken during it adds 1 to it.",
    } },
    .{ .nose_for_trouble, .{
        .name = "Nose for Trouble",
        .kind = .bound,
        .rule = .{ .bound = .wolf },
        .about = "Near an unfound enhancer or piece the wolf sniffs and turns its head " ++
            "toward it. A direction only.",
    } },
    .{ .parasol, .{
        .name = "Parasol",
        .kind = .bound,
        .rule = .{ .bound = .vampire },
        .about = "Cloud shadows and tree shade count as night for the vampire.",
    } },
    .{ .bank_shot, .{
        .name = "Bank Shot",
        .kind = .bound,
        .rule = .{ .bound = .cyborg },
        .about = "A cannon shot bounces once off rock and walls, hitting the far face.",
    } },
    .{ .short_fuse, .{
        .name = "Short Fuse",
        .kind = .bound,
        .gold = true,
        .rule = .{ .bound = .cyborg },
        .about = "Charge levels come 1.5x faster.",
        .catch_line = "A level 5 release costs 0.75 heart.",
    } },
    .{ .tinder, .{
        .name = "Tinder",
        .kind = .bound,
        .rule = .{ .bound = .lantern },
        .about = "A lantern bash lights the oil a machine bleeds, 2 s of fire.",
    } },
    .{ .haki, .{
        .name = "Haki",
        .kind = .constant,
        .rule = .always,
        .about = "Your attack's hitbox grows by 1 to 2 px.",
    } },
    .{ .afterclap, .{
        .name = "Afterclap",
        .name_break = "After-\nclap",
        .kind = .constant,
        .rule = .always,
        .about = "Your hits register late, so several land at once, delayed.",
    } },
};

pub const table = blk: {
    var t: std.EnumArray(Card, Info) = .initUndefined();
    var seen: std.EnumSet(Card) = .empty;
    for (rows) |row| {
        if (seen.contains(row[0])) @compileError("a card twice: " ++ row[1].name);
        seen.insert(row[0]);
        t.set(row[0], row[1]);
    }
    if (seen.count() != count) @compileError("a card without a row");
    break :blk t;
};

pub const name_gild = blk: {
    @setEvalBranchQuota(1_000_000);
    var t: std.EnumArray(Card, bool) = .initUndefined();
    for (std.enums.values(Card)) |card| {
        const i = info(card);
        t.set(card, i.gold);
    }
    break :blk t;
};

const margin_waivers = [_]Card{ .hand_me_down, .nose_for_trouble };

pub const name_lines = blk: {
    @setEvalBranchQuota(10_000_000);
    var t: std.EnumArray(Card, []const u8) = .initUndefined();
    var bad: []const u8 = "";
    for (std.enums.values(Card)) |card| {
        const i = info(card);
        const plate = plates.get(card);
        const look = name_look(i.gold);
        const strict: fit.Space = .{ .w = plate.w, .h = plate.h };
        const loose: fit.Space = .{ .w = plate.w, .h = plate.h, .edge = 0 };
        const waived = std.mem.indexOfScalar(Card, &margin_waivers, card) != null;
        const kept = break_name(i.name, i.name_break, strict, look);
        if (kept) |laid| {
            if (waived) bad = bad ++ i.name ++ " (waiver not needed), ";
            t.set(card, laid);
        } else if (break_name(i.name, i.name_break, loose, look)) |laid| {
            if (!waived) bad = bad ++ i.name ++ " (no margin), ";
            t.set(card, laid);
        } else {
            bad = bad ++ i.name ++ " (does not fit edge to edge), ";
            t.set(card, i.name);
        }
    }
    if (bad.len > 0) @compileError("card names against their plates: " ++ bad);
    break :blk t;
};

fn break_name(
    comptime name: []const u8,
    comptime forced: []const u8,
    comptime space: fit.Space,
    comptime look: fit.Look,
) ?[]const u8 {
    comptime {
        if (forced.len > 0) return if (space.fits(forced, look, .center)) forced else null;
        if (space.fits(name, look, .center)) return name;

        var best: ?[]const u8 = null;
        var best_px: i32 = std.math.maxInt(i32);
        for (name, 0..) |ch, at| {
            if (ch != '-') continue;
            const split = name[0 .. at + 1] ++ "\n" ++ name[at + 1 ..];
            const px = fit.extent(split, look).width();
            if (space.fits(split, look, .center) and px < best_px) {
                best = split;
                best_px = px;
            }
        }
        if (best != null) return best;

        const laid = space.try_wrap(name, look, null, max_name_rows) catch return null;
        return if (space.fits(laid, look, .center)) laid else null;
    }
}

pub const kind_lines = blk: {
    @setEvalBranchQuota(1_000_000);
    var t: std.EnumArray(Card, []const u8) = .initUndefined();
    for (std.enums.values(Card)) |card| {
        const i = info(card);
        const head = switch (i.kind) {
            .trigger => [2][]const u8{ "Trigger", "trigger" },
            .constant => [2][]const u8{ "Constant", "constant" },
            .field => [2][]const u8{ "Field", "field" },
            .bound => [2][]const u8{ "Bound", "bound" },
            .gold => unreachable,
        };
        const rule: []const u8 = switch (i.rule) {
            .field => |f| switch (f) {
                .tall_plants => ", tall plants",
                .night => ", night",
            },
            .bound => |b| ", " ++ @tagName(b),
            else => "",
        };
        const first = if (i.gold) "Gold " ++ head[1] else head[0];
        t.set(card, first ++ rule);
    }
    break :blk t;
};

pub const about_lines = blk: {
    @setEvalBranchQuota(10_000_000);
    var t: std.EnumArray(Card, []const u8) = .initUndefined();
    const from: u16 = about_pad;
    const about_y = about_at[1] - about_box.y + 2 * art.font.line;
    for (std.enums.values(Card)) |card| {
        const i = info(card);
        const body = about_space.wrap(i.about, .{}, from, about_rows);
        const full = if (i.gold)
            body ++ "\n" ++ about_space.wrap(i.catch_line, .{}, from, about_rows)
        else
            body;
        about_space.require_at(from, about_y, full, .{}, "card about " ++ i.name);
        if (i.gold != (i.catch_line.len > 0)) @compileError("a catch for gold only: " ++ i.name);
        t.set(card, full);
    }
    break :blk t;
};

test "a hyphen stopgap goes once the plate holds the hyphenated name with its margin" {
    const look = name_look(false);
    const plate = plates.get(.featherweight);
    const space: fit.Space = .{ .w = plate.w, .h = plate.h };
    const hyphen = "Feather-\nweight";
    const needs = fit.extent(hyphen, look).width() + 2 * fit.margin;
    errdefer std.debug.print("featherweight with its hyphen needs a plate {d} px wide\n", .{needs});
    try std.testing.expect(!space.fits(hyphen, look, .center));
    try std.testing.expect(space.fits(info(.featherweight).name_break, look, .center));
}

test "waived names really need it: the margin does not fit, the edge does" {
    for (margin_waivers) |card| {
        const plate = plates.get(card);
        const look = name_look(info(card).gold);
        const strict: fit.Space = .{ .w = plate.w, .h = plate.h };
        const loose: fit.Space = .{ .w = plate.w, .h = plate.h, .edge = 0 };
        try std.testing.expect(!strict.fits(name_lines.get(card), look, .center));
        try std.testing.expect(loose.fits(name_lines.get(card), look, .center));
    }
}

test "every card has its name, kind, text and a catch if gold" {
    for (std.enums.values(Card)) |card| {
        const i = info(card);
        try std.testing.expect(i.name.len > 0 and i.about.len > 0);
        try std.testing.expectEqual(i.gold, i.catch_line.len > 0);
        try std.testing.expect(name_lines.get(card).len > 0);
    }
}

test "the deck: 21 cards, 3 gold, kinds and bounds as the kb says" {
    var gold: usize = 0;
    var per_kind: [kinds]usize = @splat(0);
    for (std.enums.values(Card)) |card| {
        const i = info(card);
        gold += @intFromBool(i.gold);
        per_kind[@backingInt(i.kind)] += 1;
        switch (i.rule) {
            .bound => try std.testing.expectEqual(Kind.bound, i.kind),
            .field => try std.testing.expectEqual(Kind.field, i.kind),
            .fires => try std.testing.expectEqual(Kind.trigger, i.kind),
            .always => try std.testing.expectEqual(Kind.constant, i.kind),
        }
    }
    try std.testing.expectEqual(@as(usize, 21), count);
    try std.testing.expectEqual(@as(usize, 3), gold);
}
