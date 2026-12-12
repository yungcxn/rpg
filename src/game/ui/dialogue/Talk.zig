//! the talk state: one speech, typed out page by page

const dialogue = @import("../dialogue.zig");
const motion = @import("../motion.zig");
const reactions = @import("reactions.zig");
const interactables = @import("../../entities/interactables.zig");
const Form = @import("../../player/Form.zig");
const speakers = @import("../../audio/speakers.zig");

const Talk = @This();

said: Said,
page: u8 = 0,
ticks: u16 = 0,
wait: u8 = motion.open_ticks,

/// which speech is said: a handle, so the talk state holds no pointer; only speech() reads it,
/// the rest takes the speech, so a test or tool can type out one the game has not
pub const Said = union(enum) {
    sign: interactables.Text,
    reply: struct { who: reactions.Person, form: Form.FormId },
};

pub fn speech(t: Talk) *const dialogue.Speech {
    return switch (t.said) {
        .sign => |text_id| dialogue.signs.getPtrConst(text_id),
        .reply => |r| &reactions.reaction(r.who, r.form).says,
    };
}

pub fn full_text(t: Talk, sp: *const dialogue.Speech) []const u8 {
    return sp.pages[t.page];
}

pub fn text(t: Talk, sp: *const dialogue.Speech) []const u8 {
    const all = t.full_text(sp);
    return all[0..dialogue.shown(all, t.ticks, sp.pace())];
}

pub fn done(t: Talk, sp: *const dialogue.Speech) bool {
    return t.text(sp).len == t.full_text(sp).len;
}

pub fn last_page(t: Talk, sp: *const dialogue.Speech) bool {
    return t.page + 1 == sp.pages.len;
}

pub fn turning(t: Talk) ?u8 {
    if (t.page == 0 or t.wait == 0) return null;
    return motion.turn_ticks - t.wait;
}

/// one tick of typing: the blip of the letter typed now, when it sounds
pub fn step(t: *Talk, sp: *const dialogue.Speech) ?speakers.Blip {
    if (t.wait > 0) {
        t.wait -= 1;
        return null;
    }
    const before = t.text(sp).len;
    t.ticks +|= 1;
    if (t.text(sp).len == before) return null;
    return speakers.blip(sp.speaker, t.full_text(sp), before);
}

pub fn press(t: *Talk, sp: *const dialogue.Speech) bool {
    if (!t.done(sp)) {
        t.wait = 0;
        t.ticks = dialogue.type_ticks(t.full_text(sp), sp.pace());
        return true;
    }
    if (t.last_page(sp)) return false;
    t.page += 1;
    t.ticks = 0;
    t.wait = motion.turn_ticks;
    return true;
}
