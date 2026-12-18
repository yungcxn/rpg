//! the talk state: one speech, typed out page by page

const dialogue = @import("../dialogue.zig");
const motion = @import("../motion.zig");
const reaction = @import("reaction.zig");
const EntityOnlooker = @import("../../entity/Onlooker.zig");
const entity_interactable = @import("../../entity/interactable.zig");
const fight_form = @import("../../fight/form.zig");
const speaker = @import("../speaker.zig");

const Talk = @This();

said: Said,
page: u8 = 0,
ticks: u16 = 0,
wait: u8 = motion.open_ticks,

/// which speech is said: a handle, so the talk state holds no pointer; only speech() reads it,
/// the rest takes the speech, so a test or tool can type out one the game has not
pub const Said = union(enum) {
    sign: entity_interactable.Text,
    reply: struct { who: EntityOnlooker.Person, form: fight_form.Id },
};

pub fn speech(self: Talk) *const dialogue.Speech {
    return switch (self.said) {
        .sign => |text_id| dialogue.signs.getPtrConst(text_id),
        .reply => |reply| &reaction.reaction(reply.who, reply.form).says,
    };
}

fn full_text(self: Talk, spoken: *const dialogue.Speech) []const u8 {
    return spoken.pages[self.page];
}

// FIXME perf: shown() walks the whole typed page (up to ~180 chars) on every call: text() twice a
//   tick here, view/ui/talk.zig `done` every frame, speaker.zig style_at per typed letter
//   fix: Talk keeps `typed: u8` and `due: u16` advanced in O(1); the cheapest first step: test
//   `!last_page` before `done` in view/ui/talk.zig
//   gain: ~0.2 us a frame and 0.3 us a tick release; ~4-5 us a frame and 9 us a tick debug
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
pub fn step(self: *Talk, spoken: *const dialogue.Speech) ?speaker.Blip {
    if (self.wait > 0) {
        self.wait -= 1;
        return null;
    }
    const before = self.text(spoken).len;
    self.ticks +|= 1;
    if (self.text(spoken).len == before) return null;
    return speaker.blip(spoken.speaker, self.full_text(spoken), before);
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
