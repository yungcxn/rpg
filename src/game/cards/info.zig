// the 21 cards of the deck (kb/cards.txt): name, kind, gold or not, what it says, when it is live
const std = @import("std");
const text = @import("../text.zig");

pub const Card = enum(u8) {
    slow_soul,
    homesick,
    still_frame,
    hush_before,
    field_mouse,
    billardo,
    running_on_fumes,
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

pub const text_px = 104;
pub const max_rows = 8;
pub const name_px = 36;
pub const gold_name_px = 38;
pub const max_name_rows = 2;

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
    .{ .running_on_fumes, .{
        .name = "Running on Fumes",
        .kind = .constant,
        .gold = true,
        .rule = .always,
        .about = "An empty stamina bar still starts a move.",
        .catch_line = "It is paid with a quarter heart.",
    } },
    .{ .featherweight, .{
        .name = "Featherweight",
        .name_break = "Feather-\nweight",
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

pub fn wrap(comptime words: []const u8, comptime width: u16) []const u8 {
    return wrap_with(words, width, false);
}

fn wrap_with(comptime words: []const u8, comptime width: u16, comptime bold: bool) []const u8 {
    comptime {
        @setEvalBranchQuota(1_000_000);
        var laid: []const u8 = "";
        var row_px: u16 = 0;
        var any = false;
        var it = std.mem.tokenizeScalar(u8, words, ' ');
        while (it.next()) |word| {
            const w = name_width(word, bold);
            if (w > width) {
                const msg = "word {s} is {d} px, row {d}";
                @compileError(std.fmt.comptimePrint(msg, .{ word, w, width }));
            }
            if (!any) {
                row_px = w;
                any = true;
            } else if (row_px + text.space + w <= width) {
                row_px += text.space + w;
                laid = laid ++ " ";
            } else {
                row_px = w;
                laid = laid ++ "\n";
            }
            laid = laid ++ word;
        }
        return laid;
    }
}

fn words_fit(comptime name: []const u8, comptime bold: bool) bool {
    comptime {
        var it = std.mem.tokenizeScalar(u8, name, ' ');
        while (it.next()) |word| if (name_width(word, bold) > gold_name_px) return false;
        return true;
    }
}

fn rows_fit(comptime name: []const u8, comptime bold: bool) bool {
    comptime {
        const laid = wrap_with(name, gold_name_px, bold);
        return std.mem.count(u8, laid, "\n") + 1 <= max_name_rows;
    }
}

pub const name_gild = blk: {
    @setEvalBranchQuota(1_000_000);
    var t: std.EnumArray(Card, bool) = .initUndefined();
    for (std.enums.values(Card)) |card| {
        const i = info(card);
        t.set(card, i.gold and i.name_break.len == 0 and words_fit(i.name, true) and
            rows_fit(i.name, true));
    }
    break :blk t;
};

pub const name_lines = blk: {
    @setEvalBranchQuota(1_000_000);
    var bad: []const u8 = "";
    for (std.enums.values(Card)) |card| {
        const i = info(card);
        if (i.name_break.len > 0 or std.mem.indexOfScalar(u8, i.name, '-') != null) continue;
        var it = std.mem.tokenizeScalar(u8, i.name, ' ');
        while (it.next()) |word| {
            const gild = name_gild.get(card);
            if (word.len > 0 and name_width(word, gild) > name_limit(i.gold)) {
                const px = std.fmt.comptimePrint("{s} {d}, ", .{ word, name_width(word, gild) });
                bad = bad ++ px;
            }
        }
    }
    if (bad.len > 0) @compileError("names too wide: " ++ bad);
    var t: std.EnumArray(Card, []const u8) = .initUndefined();
    for (std.enums.values(Card)) |card| {
        const name = info(card).name;
        const i = info(card);
        t.set(card, if (i.name_break.len > 0)
            i.name_break
        else
            break_name(name, name_gild.get(card), i.gold));
    }
    break :blk t;
};

fn name_limit(comptime gold: bool) u16 {
    return if (gold) gold_name_px else name_px;
}

fn name_width(comptime name: []const u8, comptime gold: bool) u16 {
    return if (gold) text.bold_px(name) else text.line_px(name);
}

fn break_name(comptime name: []const u8, comptime gold: bool, comptime wide: bool) []const u8 {
    comptime {
        if (name_width(name, gold) <= name_limit(wide)) return name;
        if (std.mem.indexOfScalar(u8, name, '-')) |dash| {
            const head = name[0 .. dash + 1];
            const tail = name[dash + 1 ..];
            if (name_width(head, gold) <= name_limit(wide) and
                name_width(tail, gold) <= name_limit(wide))
            {
                return head ++ "\n" ++ tail;
            }
        }
        const laid = wrap_with(name, name_limit(wide), gold);
        if (std.mem.count(u8, laid, "\n") + 1 > max_name_rows) {
            @compileError("name over two lines: " ++ name);
        }
        return laid;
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
    @setEvalBranchQuota(1_000_000);
    var t: std.EnumArray(Card, []const u8) = .initUndefined();
    for (std.enums.values(Card)) |card| {
        const i = info(card);
        text.check(i.name);
        text.check(i.about);
        text.check(i.catch_line);
        const body = wrap(i.about, text_px);
        const full = if (i.gold) body ++ "\n" ++ wrap(i.catch_line, text_px) else body;
        if (std.mem.count(u8, full, "\n") + 1 > max_rows) {
            @compileError("text too long: " ++ i.name);
        }
        if (i.gold != (i.catch_line.len > 0)) @compileError("a catch for gold only: " ++ i.name);
        t.set(card, full);
    }
    break :blk t;
};

test "every card has its name, kind, text and a catch if gold" {
    for (std.enums.values(Card)) |card| {
        const i = info(card);
        try std.testing.expect(i.name.len > 0 and i.about.len > 0);
        try std.testing.expectEqual(i.gold, i.catch_line.len > 0);
        try std.testing.expect(text.line_px(name_lines.get(card)) > 0);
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
