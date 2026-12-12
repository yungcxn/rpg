//! how each speaker takes the player in every form: knows them in it, or takes them for another

const std = @import("std");
const dialogue = @import("../dialogue.zig");
const speakers = @import("../../audio/speakers.zig");
const items = @import("../../items.zig");
const Form = @import("../../player/Form.zig");

pub const Person = enum { princess, vending };

// a machine says its piece but has no body to step back or turn with
pub const has_body = std.enums.EnumArray(Person, bool).init(.{
    .princess = true,
    .vending = false,
});

// what a body does while the player stands near in the form
pub const Stance = struct {
    back_px: u8 = 0,
    turns: bool = false,
    flinch: bool = false,
};

pub const Reaction = struct {
    says: dialogue.Speech,
    stance: Stance = .{},
    // handed over once, at the first talk in the form
    gift: ?items.Id = null,
};

pub const Mistake = struct {
    as: []const u8,
    reaction: Reaction,
};

pub const Take = union(enum) {
    // deliberately as in human form
    same,
    knows: Reaction,
    mistakes: Mistake,
};

pub const Row = std.enums.EnumArray(Form.FormId, Take);

pub const table = std.enums.EnumArray(Person, Row).init(.{
    .princess = .init(.{
        .human = .{ .knows = .{ .says = dialogue.princess } },
        .wolf = .{ .knows = .{
            .says = dialogue.speech("Princess", .person, &speakers.person, .{
                "I'd know those eyes anywhere. Stay right there, please. You smell like a " ++
                    "_wet dog._",
            }),
            .stance = .{ .back_px = 5 },
        } },
        .cyborg = .{ .mistakes = .{
            .as = "the peddler's robot, come round to sell again",
            .reaction = .{ .says = dialogue.speech("Princess", .person, &speakers.person, .{
                "Not today, thank you. And tell the peddler that kettle _leaked._",
            }) },
        } },
        .vampire = .{ .mistakes = .{
            .as = "a night thing at her window",
            .reaction = .{
                .says = dialogue.speech("Princess", .person, &speakers.person, .{
                    "Whoever you are, _go away._ Honest folk don't come calling with eyes " ++
                        "like that.",
                }),
                .stance = .{ .back_px = 3, .turns = true, .flinch = true },
            },
        } },
        .leopard = .{ .mistakes = .{
            .as = "a big cat run off from the fair",
            .reaction = .{
                .says = dialogue.speech("Princess", .person, &speakers.person, .{
                    "Oh! You ran off from the fair, didn't you? I have no meat. Here, an " ++
                        "apple. Now _shoo!_",
                }),
                .stance = .{ .back_px = 8, .flinch = true },
                .gift = .apple,
            },
        } },
    }),
    .vending = .init(.{
        .human = .{ .knows = .{ .says = dialogue.vending_empty } },
        .wolf = .same,
        .cyborg = .{ .mistakes = .{
            .as = "its restock unit, back at last",
            .reaction = .{ .says = dialogue.speech("Machine", .machine, &speakers.machine, .{
                "*Beep.* Restock unit, at last. Every column is _empty._",
            }) },
        } },
        .vampire = .same,
        .leopard = .same,
    }),
});

pub fn reaction(who: Person, form: Form.FormId) *const Reaction {
    return switch (table.getPtrConst(who).getPtrConst(form).*) {
        .same => &table.getPtrConst(who).getPtrConst(.human).knows,
        .knows => |*r| r,
        .mistakes => |*m| &m.reaction,
    };
}

pub fn stance(who: Person, form: Form.FormId) Stance {
    return reaction(who, form).stance;
}

// the farthest any form makes the person step back
pub fn most_back(who: Person) u8 {
    var most: u8 = 0;
    for (std.enums.values(Form.FormId)) |form| most = @max(most, stance(who, form).back_px);
    return most;
}

fn same_words(a: dialogue.Speech, b: dialogue.Speech) bool {
    if (a.pages.len != b.pages.len) return false;
    for (a.pages, b.pages) |x, y| if (!std.mem.eql(u8, x, y)) return false;
    return true;
}

fn changes_nothing(r: Reaction, human: Reaction) bool {
    return same_words(r.says, human.says) and std.meta.eql(r.stance, human.stance) and
        r.gift == human.gift;
}

// the walk over every person and form: the human column knows the player, every other cell
// is a deliberate same or a reaction that changes something, a mistake says what it takes the
// player for, a bodiless speaker never moves, and a speaker keeps its own name and voice
fn check(comptime who: Person) void {
    const row = table.get(who);
    const human = switch (row.get(.human)) {
        .knows => |r| r,
        else => @compileError(@tagName(who) ++ " must know the player in human form"),
    };
    for (std.enums.values(Form.FormId)) |form| {
        const where = @tagName(who) ++ " as " ++ @tagName(form);
        const r = switch (row.get(form)) {
            .same => continue,
            .knows => |r| r,
            .mistakes => |m| blk: {
                if (m.as.len == 0) @compileError(where ++ ": a mistake names what they see");
                break :blk m.reaction;
            },
        };
        if (form != .human and changes_nothing(r, human)) {
            @compileError(where ++ ": changes nothing, write .same");
        }
        if (!has_body.get(who) and !std.meta.eql(r.stance, Stance{})) {
            @compileError(where ++ ": has no body to move");
        }
        if (!std.mem.eql(u8, r.says.who, human.says.who) or r.says.speaker != human.says.speaker) {
            @compileError(where ++ ": speaks with another name or voice");
        }
    }
}

comptime {
    for (std.enums.values(Person)) |who| check(who);
}

test "every person and form has a reaction, the same ones fall back to the human one" {
    var cells: usize = 0;
    for (std.enums.values(Person)) |who| {
        const human = reaction(who, .human);
        for (std.enums.values(Form.FormId)) |form| {
            const r = reaction(who, form);
            try std.testing.expect(r.says.pages.len > 0);
            const same = table.get(who).get(form) == .same;
            try std.testing.expectEqual(same or form == .human, r == human);
            cells += 1;
        }
    }
    try std.testing.expectEqual(
        std.enums.values(Person).len * std.enums.values(Form.FormId).len,
        cells,
    );
}

test "the princess knows the human and the wolf, takes the others for someone else" {
    const row = table.get(.princess);
    try std.testing.expect(row.get(.human) == .knows);
    try std.testing.expect(row.get(.wolf) == .knows);
    try std.testing.expect(row.get(.cyborg) == .mistakes);
    try std.testing.expect(row.get(.vampire) == .mistakes);
    try std.testing.expect(row.get(.leopard) == .mistakes);
    try std.testing.expectEqual(@as(u8, 8), most_back(.princess));
    try std.testing.expectEqual(@as(u8, 0), most_back(.vending));
}
