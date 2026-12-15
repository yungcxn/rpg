//! the talk state: one speech, typed out page by page

const dialogue = @import("../dialogue.zig");
const motion = @import("../motion.zig");
const reactions = @import("reactions.zig");
const EntitiesOnlooker = @import("../../entities/Onlooker.zig");
const entities_interactables = @import("../../entities/interactables.zig");
const fight_forms = @import("../../fight/forms.zig");
const speakers = @import("../speakers.zig");

const Talk = @This();

said: Said,
page: u8 = 0,
ticks: u16 = 0,
wait: u8 = motion.open_ticks,

/// which speech is said: a handle, so the talk state holds no pointer; only speech() reads it,
/// the rest takes the speech, so a test or tool can type out one the game has not
pub const Said = union(enum) {
    sign: entities_interactables.Text,
    reply: struct { who: EntitiesOnlooker.Person, form: fight_forms.Id },
};

pub fn speech(self: Talk) *const dialogue.Speech {
    return switch (self.said) {
        .sign => |text_id| dialogue.signs.getPtrConst(text_id),
        .reply => |reply| &reactions.reaction(reply.who, reply.form).says,
    };
}

pub fn full_text(self: Talk, spoken: *const dialogue.Speech) []const u8 {
    return spoken.pages[self.page];
}

pub fn text(self: Talk, spoken: *const dialogue.Speech) []const u8 {
    const all = self.full_text(spoken);
    return all[0..dialogue.shown(all, self.ticks, spoken.pace())];
}

pub fn done(self: Talk, spoken: *const dialogue.Speech) bool {
    return self.text(spoken).len == self.full_text(spoken).len;
}

pub fn last_page(self: Talk, spoken: *const dialogue.Speech) bool {
    return self.page + 1 == spoken.pages.len;
}

pub fn turning(self: Talk) ?u8 {
    if (self.page == 0 or self.wait == 0) return null;
    return motion.turn_ticks - self.wait;
}

/// one tick of typing: the blip of the letter typed now, when it sounds
pub fn step(self: *Talk, spoken: *const dialogue.Speech) ?speakers.Blip {
    if (self.wait > 0) {
        self.wait -= 1;
        return null;
    }
    const before = self.text(spoken).len;
    self.ticks +|= 1;
    if (self.text(spoken).len == before) return null;
    return speakers.blip(spoken.speaker, self.full_text(spoken), before);
}

pub fn press(self: *Talk, spoken: *const dialogue.Speech) bool {
    if (!self.done(spoken)) {
        self.wait = 0;
        self.ticks = dialogue.type_ticks(self.full_text(spoken), spoken.pace());
        return true;
    }
    if (self.last_page(spoken)) return false;
    self.page += 1;
    self.ticks = 0;
    self.wait = motion.turn_ticks;
    return true;
}
