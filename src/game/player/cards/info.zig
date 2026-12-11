//! the 21 cards of the deck: name, kind, gold or not, text and when it is live

const std = @import("std");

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
