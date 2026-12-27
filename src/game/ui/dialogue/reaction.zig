//! how each speaker takes the player in every form: knows them in it, or takes them for another

const std = @import("std");
const dialogue = @import("../dialogue.zig");
const speaker = @import("../speaker.zig");
const ui_text = @import("../text.zig");
const Strings = @import("../text/Strings.zig");
const fight_form = @import("../../fight/form.zig");
const Onlooker = @import("../../entity/Onlooker.zig");

// a machine says its piece but has no body to step back or turn with
const has_body = std.enums.EnumArray(Onlooker.Person, bool).init(.{
    .princess = true,
    .vending = false,
});

const Reaction = struct {
    says: dialogue.Speech,
    stance: Onlooker.Stance = .{},
};

const Mistake = struct {
    as: []const u8,
    reaction: Reaction,
};

pub const Take = union(enum) {
    // deliberately as in human form
    same,
    knows: Reaction,
    mistakes: Mistake,
};

pub const Row = std.enums.EnumArray(fight_form.Id, Take);

pub const table = table_of(ui_text.lang);

// how each person speaks: the ink of their words and the voice that blips them
const Voicing = struct { voice: dialogue.Voice, speaker: *const speaker.Row };
const voicing = std.enums.EnumArray(Onlooker.Person, Voicing).init(.{
    .princess = .{ .voice = .person, .speaker = &speaker.person },
    .vending = .{ .voice = .machine, .speaker = &speaker.machine },
});

fn said(
    comptime strings: *const Strings,
    comptime who: Onlooker.Person,
    comptime form: fight_form.Id,
) dialogue.Speech {
    const voiced = voicing.get(who);
    const words = strings.replies.get(who).get(form) orelse
        @compileError(@tagName(who) ++ " as " ++ @tagName(form) ++ " has no words");
    return dialogue.speech(words, voiced.voice, voiced.speaker);
}

/// every words cell of a language as a speech, for fit checks
pub fn replies_of(comptime strings: *const Strings) []const dialogue.Speech {
    var out: []const dialogue.Speech = &.{};
    const people = std.enums.values(Onlooker.Person);
    for (people) |who| for (std.enums.values(fight_form.Id)) |form| {
        if (strings.replies.get(who).get(form) != null) out = out ++ .{said(strings, who, form)};
    };
    return out;
}

/// the table in a language: who says what is the same in every one, only the words differ
fn table_of(
    comptime strings: *const Strings,
) std.enums.EnumArray(Onlooker.Person, Row) {
    return .init(.{
        .princess = .init(.{
            .human = .{ .knows = .{ .says = said(strings, .princess, .human) } },
            .wolf = .{ .knows = .{
                .says = said(strings, .princess, .wolf),
                .stance = .{ .back_px = 5 },
            } },
            .cyborg = .{ .mistakes = .{
                .as = "the peddler's robot, come round to sell again",
                .reaction = .{ .says = said(strings, .princess, .cyborg) },
            } },
            .vampire = .{ .mistakes = .{
                .as = "a night thing at her window",
                .reaction = .{
                    .says = said(strings, .princess, .vampire),
                    .stance = .{ .back_px = 3, .turns = true, .flinch = true },
                },
            } },
            .pirate = .{ .mistakes = .{
                .as = "a drowned captain out of her nurse's stories",
                .reaction = .{
                    .says = said(strings, .princess, .pirate),
                    .stance = .{ .back_px = 4, .turns = true },
                },
            } },
            .alien = .{ .mistakes = .{
                .as = "whoever the big dish was listening for",
                .reaction = .{
                    .says = said(strings, .princess, .alien),
                    .stance = .{ .back_px = 2 },
                },
            } },
            .zombie = .{ .mistakes = .{
                .as = "somebody she was told had died",
                .reaction = .{
                    .says = said(strings, .princess, .zombie),
                    .stance = .{ .back_px = 4, .flinch = true },
                },
            } },
            .dragon = .{ .mistakes = .{
                .as = "the dragon her stories promised to the tower",
                .reaction = .{
                    .says = said(strings, .princess, .dragon),
                    .stance = .{ .back_px = 3 },
                },
            } },
        }),
        .vending = .init(.{
            .human = .{ .knows = .{ .says = said(strings, .vending, .human) } },
            .wolf = .same,
            .cyborg = .{ .mistakes = .{
                .as = "its restock unit, back at last",
                .reaction = .{ .says = said(strings, .vending, .cyborg) },
            } },
            .vampire = .same,
            .pirate = .same,
            .alien = .same,
            .zombie = .same,
            .dragon = .same,
        }),
    });
}

pub fn of(who: Onlooker.Person, form: fight_form.Id) *const Reaction {
    return switch (table.getPtrConst(who).getPtrConst(form).*) {
        .same => &table.getPtrConst(who).getPtrConst(.human).knows,
        .knows => |*known| known,
        .mistakes => |*mistaken| &mistaken.reaction,
    };
}

pub fn stance(who: Onlooker.Person, form: fight_form.Id) Onlooker.Stance {
    return of(who, form).stance;
}

// the farthest any form makes the person step back
pub fn most_back(who: Onlooker.Person) u8 {
    var most: u8 = 0;
    for (std.enums.values(fight_form.Id)) |form| most = @max(most, stance(who, form).back_px);
    return most;
}

fn same_words(a: dialogue.Speech, b: dialogue.Speech) bool {
    if (a.pages.len != b.pages.len) return false;
    for (a.pages, b.pages) |page_a, page_b| if (!std.mem.eql(u8, page_a, page_b)) return false;
    return true;
}

fn changes_nothing(answer: Reaction, human: Reaction) bool {
    return same_words(answer.says, human.says) and std.meta.eql(answer.stance, human.stance);
}

// the walk over every person and form: the human column knows the player, every other cell
// is a deliberate same or a reaction that changes something, a mistake says what it takes the
// player for, a bodiless speaker never moves, and a speaker keeps its own name and voice
fn check(comptime strings: *const Strings, comptime who: Onlooker.Person) void {
    const row = table_of(strings).get(who);
    const human = switch (row.get(.human)) {
        .knows => |answer| answer,
        else => @compileError(@tagName(who) ++ " must know the player in human form"),
    };
    for (std.enums.values(fight_form.Id)) |form| {
        const where = @tagName(who) ++ " as " ++ @tagName(form);
        const worded = strings.replies.get(who).get(form) != null;
        if (worded == (row.get(form) == .same)) {
            @compileError(where ++ ": words for a .same cell, or none for a reaction");
        }
        const answer = switch (row.get(form)) {
            .same => continue,
            .knows => |answer| answer,
            .mistakes => |mistake| blk: {
                if (mistake.as.len == 0) @compileError(where ++ ": a mistake names what they see");
                break :blk mistake.reaction;
            },
        };
        if (form != .human and changes_nothing(answer, human)) {
            @compileError(where ++ ": changes nothing, write .same");
        }
        if (!has_body.get(who) and !std.meta.eql(answer.stance, Onlooker.Stance{})) {
            @compileError(where ++ ": has no body to move");
        }
        const same_name = std.mem.eql(u8, answer.says.who, human.says.who);
        if (!same_name or answer.says.speaker != human.says.speaker) {
            @compileError(where ++ ": speaks with another name or voice");
        }
    }
}

comptime {
    const people = std.enums.values(Onlooker.Person);
    for (ui_text.languages) |strings| for (people) |who| check(strings, who);
}

test "every person and form has a reaction, the same ones fall back to the human one" {
    var cells: usize = 0;
    for (std.enums.values(Onlooker.Person)) |who| {
        const human = of(who, .human);
        for (std.enums.values(fight_form.Id)) |form| {
            const answer = of(who, form);
            try std.testing.expect(answer.says.pages.len > 0);
            const same = table.get(who).get(form) == .same;
            try std.testing.expectEqual(same or form == .human, answer == human);
            cells += 1;
        }
    }
    try std.testing.expectEqual(
        std.enums.values(Onlooker.Person).len * std.enums.values(fight_form.Id).len,
        cells,
    );
}

test "the princess knows the human and the wolf, takes the others for someone else" {
    const row = table.get(.princess);
    try std.testing.expect(row.get(.human) == .knows);
    try std.testing.expect(row.get(.wolf) == .knows);
    try std.testing.expect(row.get(.cyborg) == .mistakes);
    try std.testing.expect(row.get(.vampire) == .mistakes);
    try std.testing.expect(row.get(.pirate) == .mistakes);
    try std.testing.expectEqual(@as(u8, 5), most_back(.princess));
    try std.testing.expectEqual(@as(u8, 0), most_back(.vending));
}
