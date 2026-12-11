//! the card binder menu's state: cursor, slot pick, card lift and flight, refusal note

const std = @import("std");
const info_file = @import("../player/cards/info.zig");
const Cards = @import("../player/cards.zig");

const Menu = @This();
const Card = info_file.Card;

pub const per_page = 4;
pub const cols = 2;
pub const pages = (info_file.count + per_page - 1) / per_page;

pub const lift_ticks = 6;
pub const turn_ticks = 8;
pub const slide_ticks = 14;
pub const snap_ticks = 4;
pub const anim_ticks = lift_ticks + turn_ticks + slide_ticks + snap_ticks;
pub const pull_ticks = 4;
pub const beat_ticks = 2;
pub const fly_ticks = 6;
pub const flip_ticks = 2;
pub const off_ticks = pull_ticks + beat_ticks + fly_ticks + flip_ticks;
pub const note_ticks = 150;

pub const Phase = enum { lift, turn, slide, snap, pull, beat, fly, flip };

pub const Way = enum { wear, off };

pub const Anim = struct {
    card: Card,
    slot: u8,
    t: u8 = 0,
    way: Way = .wear,

    pub fn ticks(a: Anim) u8 {
        return if (a.way == .off) off_ticks else anim_ticks;
    }

    // FIXME: a phase from a run of durations, by a chain of sums: the same shape as
    // Carry.Grip.beat, Rewind.beat and Hedge.cell; art.beat_at already maps a tick into a
    // beat table: one durations table per animation and that lookup
    pub fn phase(a: Anim) Phase {
        if (a.way == .off) {
            if (a.t < pull_ticks) return .pull;
            if (a.t < pull_ticks + beat_ticks) return .beat;
            if (a.t < pull_ticks + beat_ticks + fly_ticks) return .fly;
            return .flip;
        }
        if (a.t < lift_ticks) return .lift;
        if (a.t < lift_ticks + turn_ticks) return .turn;
        if (a.t < lift_ticks + turn_ticks + slide_ticks) return .slide;
        return .snap;
    }
};

pub const Note = enum { not_here, gold_taken, pick_slot };

pocket: u8 = 0,
picking: ?Card = null,
slot: u8 = 0,
anim: ?Anim = null,
note: ?Note = null,
note_t: u8 = 0,
ticks: u32 = 0,

pub const Input = struct {
    dir: [2]i8 = .{ 0, 0 },
    confirm: bool = false,
    back: bool = false,
};

pub const Events = struct {
    moved: bool = false,
    lifted: bool = false,
    snapped: bool = false,
    took_off: bool = false,
    refused: bool = false,
    page_turned: bool = false,
    left_pick: bool = false,
};

pub fn page(self: *const Menu) u8 {
    return self.pocket / per_page;
}

pub fn card_at(pocket: u8) ?Card {
    if (pocket >= info_file.count) return null;
    return @fromBackingInt(@intCast(pocket));
}

pub fn open(self: *Menu) void {
    self.picking = null;
    self.note = null;
    self.anim = null;
}

fn move_pocket(from: u8, dir: [2]i8) u8 {
    const last: i16 = info_file.count - 1;
    const delta: i16 = dir[0] + dir[1] * cols;
    return @intCast(std.math.clamp(@as(i16, from) + delta, 0, last));
}

fn refuse(self: *Menu, note: Note, ev: *Events) void {
    self.note = note;
    self.note_t = 0;
    ev.refused = true;
}

pub fn step(self: *Menu, cards: *Cards, may_swap: bool, in: Input) Events {
    var ev: Events = .{};
    self.ticks +%= 1;
    self.note_t +|= 1;
    const timed = self.note != null and self.note != .pick_slot;
    if (timed and self.note_t >= note_ticks) {
        self.note = if (self.picking != null) .pick_slot else null;
    }
    if (self.anim) |*a| {
        a.t += 1;
        if (a.way == .wear and a.t == lift_ticks + turn_ticks + slide_ticks) {
            _ = cards.wear(a.card, a.slot, true);
            ev.snapped = true;
        }
        if (a.way == .off and a.t == off_ticks) ev.snapped = true;
        if (a.t >= a.ticks()) self.anim = null;
        return ev;
    }
    if (self.picking) |card| {
        self.step_pick(cards, may_swap, card, in, &ev);
        return ev;
    }
    if (in.dir[0] != 0 or in.dir[1] != 0) {
        const before = self.pocket;
        self.pocket = move_pocket(self.pocket, in.dir);
        ev.moved = self.pocket != before;
        ev.page_turned = ev.moved and self.pocket / per_page != before / per_page;
        self.note = null;
        return ev;
    }
    if (!in.confirm) return ev;
    const card = card_at(self.pocket) orelse return ev;
    if (!cards.owned.contains(card)) return ev;
    if (cards.slot_of(card)) |worn_at| {
        switch (cards.take_off(worn_at, may_swap)) {
            .worn => {
                self.anim = .{ .card = card, .slot = worn_at, .way = .off };
                ev.took_off = true;
            },
            else => self.refuse(.not_here, &ev),
        }
        return ev;
    }
    if (!may_swap) {
        self.refuse(.not_here, &ev);
        return ev;
    }
    if (cards.free_slot()) |free| {
        switch (cards.can_wear(card, free, may_swap)) {
            .worn => self.begin(card, free, &ev),
            .gold_taken => self.begin_pick(card, cards.gold_slot().?),
            else => self.refuse(.not_here, &ev),
        }
        return ev;
    }
    self.begin_pick(card, 0);
    return ev;
}

fn begin_pick(self: *Menu, card: Card, slot: u8) void {
    self.picking = card;
    self.slot = slot;
    self.note = .pick_slot;
}

fn step_pick(self: *Menu, cards: *Cards, may_swap: bool, card: Card, in: Input, ev: *Events) void {
    if (in.back) {
        self.picking = null;
        self.note = null;
        ev.left_pick = true;
        return;
    }
    if (in.dir[0] != 0) {
        const next = std.math.clamp(@as(i16, self.slot) + in.dir[0], 0, Cards.slots - 1);
        ev.moved = next != self.slot;
        self.slot = @intCast(next);
        return;
    }
    if (!in.confirm) return;
    switch (cards.can_wear(card, self.slot, may_swap)) {
        .worn => {
            self.picking = null;
            self.note = null;
            self.begin(card, self.slot, ev);
        },
        .gold_taken => self.refuse(.gold_taken, ev),
        else => self.refuse(.not_here, ev),
    }
}

fn begin(self: *Menu, card: Card, slot: u8, ev: *Events) void {
    self.anim = .{ .card = card, .slot = slot };
    ev.lifted = true;
}

fn press(m: *Menu, cards: *Cards, may_swap: bool, in: Input) Events {
    return m.step(cards, may_swap, in);
}

fn settle(m: *Menu, cards: *Cards) void {
    for (0..anim_ticks) |_| _ = m.step(cards, true, .{});
}

test "the cursor walks the pockets, 2 across, a page of 4, and stops at the ends" {
    const t = std.testing;
    var cards: Cards = .{};
    var m: Menu = .{};
    try t.expectEqual(@as(u8, 0), m.page());
    _ = press(&m, &cards, true, .{ .dir = .{ 0, -1 } });
    try t.expectEqual(@as(u8, 0), m.pocket);
    const ev = press(&m, &cards, true, .{ .dir = .{ 1, 0 } });
    try t.expect(ev.moved and !ev.page_turned);
    try t.expectEqual(@as(u8, 1), m.pocket);
    _ = press(&m, &cards, true, .{ .dir = .{ 0, 1 } });
    try t.expectEqual(@as(u8, 3), m.pocket);
    const turn = press(&m, &cards, true, .{ .dir = .{ 1, 0 } });
    try t.expect(turn.page_turned);
    try t.expectEqual(@as(u8, 1), m.page());
    for (0..40) |_| _ = press(&m, &cards, true, .{ .dir = .{ 1, 0 } });
    try t.expectEqual(@as(u8, info_file.count - 1), m.pocket);
    try t.expectEqual(@as(u8, pages - 1), m.page());
}

test "every pocket is reachable and every page number is in range" {
    const t = std.testing;
    var cards: Cards = .{};
    var m: Menu = .{};
    var seen: [info_file.count]bool = @splat(false);
    for (0..info_file.count) |_| {
        seen[m.pocket] = true;
        try t.expect(m.page() < pages);
        _ = press(&m, &cards, true, .{ .dir = .{ 1, 0 } });
    }
    for (seen) |s| try t.expect(s);
}

test "an empty pocket does nothing and shows no hint" {
    const t = std.testing;
    var cards: Cards = .{};
    var m: Menu = .{};
    const ev = press(&m, &cards, true, .{ .confirm = true });
    try t.expect(!ev.lifted and !ev.refused);
    try t.expect(m.anim == null and m.note == null);
}

test "wearing: lift, turn and slide, the card sits in the slot when it lands, not before" {
    const t = std.testing;
    var cards: Cards = .{ .owned = .initOne(.slow_soul) };
    var m: Menu = .{};
    const ev = press(&m, &cards, true, .{ .confirm = true });
    try t.expect(ev.lifted);
    try t.expectEqual(Phase.lift, m.anim.?.phase());
    var landed = false;
    var snaps: u8 = 0;
    var last: Phase = .lift;
    while (m.anim != null) {
        const e = m.step(&cards, true, .{ .confirm = true });
        if (e.snapped) {
            snaps += 1;
            landed = true;
            try t.expectEqual(@as(?Card, .slow_soul), cards.worn[0]);
        } else if (m.anim) |a| {
            try t.expect(@backingInt(a.phase()) >= @backingInt(last));
            last = a.phase();
            if (!landed) try t.expectEqual(@as(?Card, null), cards.worn[0]);
        }
    }
    try t.expectEqual(@as(u8, 1), snaps);
    try t.expectEqual(@as(?u8, 0), cards.slot_of(.slow_soul));
}

test "away from a well the card stays in its pocket and the note says why" {
    const t = std.testing;
    var cards: Cards = .{ .owned = .initOne(.haki) };
    var m: Menu = .{ .pocket = @backingInt(Card.haki) };
    const ev = press(&m, &cards, false, .{ .confirm = true });
    try t.expect(ev.refused and !ev.lifted);
    try t.expectEqual(@as(?Note, .not_here), m.note);
    try t.expectEqual(@as(u8, 0), cards.worn_count());
    _ = press(&m, &cards, false, .{ .dir = .{ -1, 0 } });
    try t.expectEqual(@as(?Note, null), m.note);
}

test "a worn card's pocket takes it off at a well only" {
    const t = std.testing;
    var cards: Cards = .{ .owned = .initOne(.slow_soul) };
    var m: Menu = .{};
    _ = press(&m, &cards, true, .{ .confirm = true });
    settle(&m, &cards);
    try t.expect(cards.slot_of(.slow_soul) != null);
    const away = press(&m, &cards, false, .{ .confirm = true });
    try t.expect(away.refused and !away.took_off);
    try t.expect(cards.slot_of(.slow_soul) != null);
    const ev = press(&m, &cards, true, .{ .confirm = true });
    try t.expect(ev.took_off);
    try t.expectEqual(@as(u8, 0), cards.worn_count());
}

test "taking off: pull, beat, fly, flip in 14 ticks, one landing, input ignored meanwhile" {
    const t = std.testing;
    var cards: Cards = .{ .owned = .initOne(.slow_soul) };
    var m: Menu = .{};
    _ = press(&m, &cards, true, .{ .confirm = true });
    settle(&m, &cards);
    const ev = press(&m, &cards, true, .{ .confirm = true });
    try t.expect(ev.took_off and !ev.snapped);
    try t.expectEqual(Phase.pull, m.anim.?.phase());
    var landed: u8 = 0;
    var ticks: u8 = 0;
    var last: Phase = .pull;
    while (m.anim != null) : (ticks += 1) {
        try t.expect(@backingInt(m.anim.?.phase()) >= @backingInt(last));
        last = m.anim.?.phase();
        try t.expectEqual(@as(?Card, null), cards.worn[0]);
        const e = m.step(&cards, true, .{ .confirm = true, .dir = .{ 1, 0 } });
        landed += @intFromBool(e.snapped);
        try t.expectEqual(@as(u8, 0), m.pocket);
    }
    try t.expectEqual(@as(u8, 1), landed);
    try t.expectEqual(@as(u8, off_ticks), ticks);
    try t.expectEqual(Phase.flip, last);
}

test "three worn: the next card asks which slot, back cancels, a gold clash is refused" {
    const t = std.testing;
    var cards: Cards = .{ .owned = Cards.full() };
    var m: Menu = .{};
    for ([_]Card{ .slow_soul, .still_frame, .hush_before }) |c| {
        m.pocket = @backingInt(c);
        _ = press(&m, &cards, true, .{ .confirm = true });
        settle(&m, &cards);
    }
    try t.expectEqual(@as(u8, 3), cards.worn_count());
    m.pocket = @backingInt(Card.haki);
    _ = press(&m, &cards, true, .{ .confirm = true });
    try t.expectEqual(@as(?Card, .haki), m.picking);
    try t.expectEqual(@as(?Note, .pick_slot), m.note);
    const gone = press(&m, &cards, true, .{ .back = true });
    try t.expect(gone.left_pick and m.picking == null and m.note == null);
    _ = press(&m, &cards, true, .{ .confirm = true });
    _ = press(&m, &cards, true, .{ .dir = .{ 1, 0 } });
    try t.expectEqual(@as(u8, 1), m.slot);
    _ = press(&m, &cards, true, .{ .confirm = true });
    settle(&m, &cards);
    try t.expectEqual(@as(?Card, .haki), cards.worn[1]);
    try t.expectEqual(@as(?u8, null), cards.slot_of(.still_frame));
    m.pocket = @backingInt(Card.homesick);
    _ = press(&m, &cards, true, .{ .confirm = true });
    _ = press(&m, &cards, true, .{ .confirm = true });
    settle(&m, &cards);
    try t.expectEqual(@as(?Card, .homesick), cards.worn[0]);
    m.pocket = @backingInt(Card.short_fuse);
    _ = press(&m, &cards, true, .{ .confirm = true });
    _ = press(&m, &cards, true, .{ .dir = .{ 1, 0 } });
    const clash = press(&m, &cards, true, .{ .confirm = true });
    try t.expect(clash.refused);
    try t.expectEqual(@as(?Note, .gold_taken), m.note);
    try t.expect(m.anim == null and m.picking != null);
}

test "a gold card on a free slot with another gold worn opens the pick on the gold's slot" {
    const t = std.testing;
    var cards: Cards = .{ .owned = .initMany(&.{ .homesick, .short_fuse, .haki }) };
    cards.worn[1] = .homesick;
    var m: Menu = .{ .pocket = @backingInt(Card.short_fuse) };
    const ev = press(&m, &cards, true, .{ .confirm = true });
    try t.expect(!ev.refused and !ev.lifted);
    try t.expectEqual(@as(?Card, .short_fuse), m.picking);
    try t.expectEqual(@as(u8, 1), m.slot);
    try t.expectEqual(@as(?Note, .pick_slot), m.note);
    try t.expect(m.anim == null and cards.worn[0] == null and cards.worn[2] == null);
    _ = press(&m, &cards, true, .{ .dir = .{ 1, 0 } });
    const clash = press(&m, &cards, true, .{ .confirm = true });
    try t.expect(clash.refused and m.picking != null and m.anim == null);
    try t.expectEqual(@as(?Note, .gold_taken), m.note);
    for (0..note_ticks) |_| _ = press(&m, &cards, true, .{});
    try t.expectEqual(@as(?Note, .pick_slot), m.note);
    _ = press(&m, &cards, true, .{ .dir = .{ -1, 0 } });
    const go = press(&m, &cards, true, .{ .confirm = true });
    try t.expect(go.lifted and m.picking == null);
    settle(&m, &cards);
    try t.expectEqual(@as(?Card, .short_fuse), cards.worn[1]);
    try t.expectEqual(@as(?u8, null), cards.slot_of(.homesick));
    try t.expectEqual(@as(u8, 1), cards.worn_count());
}

test "a gold card away from a well still says not here, the pick never opens" {
    const t = std.testing;
    var cards: Cards = .{ .owned = .initMany(&.{ .homesick, .short_fuse }) };
    cards.worn[0] = .homesick;
    var m: Menu = .{ .pocket = @backingInt(Card.short_fuse) };
    const ev = press(&m, &cards, false, .{ .confirm = true });
    try t.expect(ev.refused and m.picking == null);
    try t.expectEqual(@as(?Note, .not_here), m.note);
}

test "input is ignored while a card is in flight" {
    const t = std.testing;
    var cards: Cards = .{ .owned = Cards.full() };
    var m: Menu = .{};
    _ = press(&m, &cards, true, .{ .confirm = true });
    const at = m.pocket;
    _ = press(&m, &cards, true, .{ .dir = .{ 1, 0 } });
    try t.expectEqual(at, m.pocket);
    try t.expect(m.anim != null);
}
