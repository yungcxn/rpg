//! the card binder menu's state: cursor, slot pick, card lift and flight, refusal note

const std = @import("std");
const game_card = @import("../card.zig");
const Binder = @import("../card/Binder.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");

const Menu = @This();

pub const per_page = 4;
pub const cols = 2;
pub const pages = (game_card.count + per_page - 1) / per_page;

pub const lift_ticks = 6;
pub const turn_ticks = 8;
pub const slide_ticks = 14;
const snap_ticks = 4;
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
    card: game_card.Id,
    slot: u8,
    t: u8 = 0,
    way: Way = .wear,

    pub fn ticks(self: Anim) u8 {
        return if (self.way == .off) off_ticks else anim_ticks;
    }

    pub fn phase(self: Anim) Phase {
        if (self.way == .off) return SheetStrip.step_at(
            Phase,
            &.{ .pull, .beat, .fly, .flip },
            &off,
            self.t,
        );
        return SheetStrip.step_at(Phase, &.{ .lift, .turn, .slide, .snap }, &on, self.t);
    }

    const on = [_]u32{ lift_ticks, turn_ticks, slide_ticks, snap_ticks };
    const off = [_]u32{ pull_ticks, beat_ticks, fly_ticks, flip_ticks };
};

pub const Note = enum { not_here, gold_taken, pick_slot };

pocket: u8 = 0,
picking: ?game_card.Id = null,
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

pub fn card_at(pocket: u8) ?game_card.Id {
    if (pocket >= game_card.count) return null;
    return @fromBackingInt(@intCast(pocket));
}

pub fn open(self: *Menu) void {
    self.picking = null;
    self.note = null;
    self.anim = null;
}

fn move_pocket(from: u8, dir: [2]i8) u8 {
    const last: i16 = game_card.count - 1;
    const delta: i16 = dir[0] + dir[1] * cols;
    return @intCast(std.math.clamp(@as(i16, from) + delta, 0, last));
}

fn refuse(self: *Menu, note: Note, events: *Events) void {
    self.note = note;
    self.note_t = 0;
    events.refused = true;
}

pub fn step(self: *Menu, binder: *Binder, may_swap: bool, input: Input) Events {
    var events: Events = .{};
    self.ticks +%= 1;
    self.note_t +|= 1;
    const timed = self.note != null and self.note != .pick_slot;
    if (timed and self.note_t >= note_ticks) {
        self.note = if (self.picking != null) .pick_slot else null;
    }
    if (self.anim) |*anim| {
        anim.t += 1;
        if (anim.way == .wear and anim.t == lift_ticks + turn_ticks + slide_ticks) {
            _ = binder.wear(anim.card, anim.slot, true);
            events.snapped = true;
        }
        if (anim.way == .off and anim.t == off_ticks) events.snapped = true;
        if (anim.t >= anim.ticks()) self.anim = null;
        return events;
    }
    if (self.picking) |id| {
        self.step_pick(binder, may_swap, id, input, &events);
        return events;
    }
    if (input.dir[0] != 0 or input.dir[1] != 0) {
        const before = self.pocket;
        self.pocket = move_pocket(self.pocket, input.dir);
        events.moved = self.pocket != before;
        events.page_turned = events.moved and self.pocket / per_page != before / per_page;
        self.note = null;
        return events;
    }
    if (!input.confirm) return events;
    const id = card_at(self.pocket) orelse return events;
    if (!binder.owned.contains(id)) return events;
    if (binder.slot_of(id)) |worn_at| {
        switch (binder.take_off(worn_at, may_swap)) {
            .worn => {
                self.anim = .{ .card = id, .slot = worn_at, .way = .off };
                events.took_off = true;
            },
            .not_owned,
            .not_here,
            .already,
            .gold_taken,
            .no_slot,
            => self.refuse(.not_here, &events),
        }
        return events;
    }
    if (!may_swap) {
        self.refuse(.not_here, &events);
        return events;
    }
    if (binder.free_slot()) |free| {
        switch (binder.can_wear(id, free, may_swap)) {
            .worn => self.begin(id, free, &events),
            .gold_taken => self.begin_pick(id, binder.gold_slot().?),
            .not_owned, .not_here, .already, .no_slot => self.refuse(.not_here, &events),
        }
        return events;
    }
    self.begin_pick(id, 0);
    return events;
}

fn begin_pick(self: *Menu, id: game_card.Id, slot: u8) void {
    self.picking = id;
    self.slot = slot;
    self.note = .pick_slot;
}

fn step_pick(
    self: *Menu,
    binder: *Binder,
    may_swap: bool,
    id: game_card.Id,
    input: Input,
    events: *Events,
) void {
    if (input.back) {
        self.picking = null;
        self.note = null;
        events.left_pick = true;
        return;
    }
    if (input.dir[0] != 0) {
        const next = std.math.clamp(@as(i16, self.slot) + input.dir[0], 0, Binder.slots - 1);
        events.moved = next != self.slot;
        self.slot = @intCast(next);
        return;
    }
    if (!input.confirm) return;
    switch (binder.can_wear(id, self.slot, may_swap)) {
        .worn => {
            self.picking = null;
            self.note = null;
            self.begin(id, self.slot, events);
        },
        .gold_taken => self.refuse(.gold_taken, events),
        .not_owned, .not_here, .already, .no_slot => self.refuse(.not_here, events),
    }
}

fn begin(self: *Menu, id: game_card.Id, slot: u8, events: *Events) void {
    self.anim = .{ .card = id, .slot = slot };
    events.lifted = true;
}

fn press(menu: *Menu, binder: *Binder, may_swap: bool, input: Input) Events {
    return menu.step(binder, may_swap, input);
}

fn settle(menu: *Menu, binder: *Binder) void {
    for (0..anim_ticks) |_| _ = menu.step(binder, true, .{});
}

test "the cursor walks the pockets, 2 across, a page of 4, and stops at the ends" {
    const t = std.testing;
    var binder: Binder = .{};
    var menu: Menu = .{};
    try t.expectEqual(@as(u8, 0), menu.page());
    _ = press(&menu, &binder, true, .{ .dir = .{ 0, -1 } });
    try t.expectEqual(@as(u8, 0), menu.pocket);
    const events = press(&menu, &binder, true, .{ .dir = .{ 1, 0 } });
    try t.expect(events.moved and !events.page_turned);
    try t.expectEqual(@as(u8, 1), menu.pocket);
    _ = press(&menu, &binder, true, .{ .dir = .{ 0, 1 } });
    try t.expectEqual(@as(u8, 3), menu.pocket);
    const turn = press(&menu, &binder, true, .{ .dir = .{ 1, 0 } });
    try t.expect(turn.page_turned);
    try t.expectEqual(@as(u8, 1), menu.page());
    for (0..40) |_| _ = press(&menu, &binder, true, .{ .dir = .{ 1, 0 } });
    try t.expectEqual(@as(u8, game_card.count - 1), menu.pocket);
    try t.expectEqual(@as(u8, pages - 1), menu.page());
}

test "every pocket is reachable and every page number is in range" {
    const t = std.testing;
    var binder: Binder = .{};
    var menu: Menu = .{};
    var seen: [game_card.count]bool = @splat(false);
    for (0..game_card.count) |_| {
        seen[menu.pocket] = true;
        try t.expect(menu.page() < pages);
        _ = press(&menu, &binder, true, .{ .dir = .{ 1, 0 } });
    }
    for (seen) |reached| try t.expect(reached);
}

test "an empty pocket does nothing and shows no hint" {
    const t = std.testing;
    var binder: Binder = .{};
    var menu: Menu = .{};
    const events = press(&menu, &binder, true, .{ .confirm = true });
    try t.expect(!events.lifted and !events.refused);
    try t.expect(menu.anim == null and menu.note == null);
}

test "wearing: lift, turn and slide, the card sits in the slot when it lands, not before" {
    const t = std.testing;
    var binder: Binder = .{ .owned = .initOne(.slow_soul) };
    var menu: Menu = .{};
    const events = press(&menu, &binder, true, .{ .confirm = true });
    try t.expect(events.lifted);
    try t.expectEqual(Phase.lift, menu.anim.?.phase());
    var landed = false;
    var snaps: u8 = 0;
    var last: Phase = .lift;
    while (menu.anim != null) {
        const got = menu.step(&binder, true, .{ .confirm = true });
        if (got.snapped) {
            snaps += 1;
            landed = true;
            try t.expectEqual(@as(?game_card.Id, .slow_soul), binder.worn[0]);
        } else if (menu.anim) |anim| {
            try t.expect(@backingInt(anim.phase()) >= @backingInt(last));
            last = anim.phase();
            if (!landed) try t.expectEqual(@as(?game_card.Id, null), binder.worn[0]);
        }
    }
    try t.expectEqual(@as(u8, 1), snaps);
    try t.expectEqual(@as(?u8, 0), binder.slot_of(.slow_soul));
}

test "away from a well the card stays in its pocket and the note says why" {
    const t = std.testing;
    var binder: Binder = .{ .owned = .initOne(.haki) };
    var menu: Menu = .{ .pocket = @backingInt(game_card.Id.haki) };
    const events = press(&menu, &binder, false, .{ .confirm = true });
    try t.expect(events.refused and !events.lifted);
    try t.expectEqual(@as(?Note, .not_here), menu.note);
    try t.expectEqual(@as(u8, 0), binder.worn_count());
    _ = press(&menu, &binder, false, .{ .dir = .{ -1, 0 } });
    try t.expectEqual(@as(?Note, null), menu.note);
}

test "a worn card's pocket takes it off at a well only" {
    const t = std.testing;
    var binder: Binder = .{ .owned = .initOne(.slow_soul) };
    var menu: Menu = .{};
    _ = press(&menu, &binder, true, .{ .confirm = true });
    settle(&menu, &binder);
    try t.expect(binder.slot_of(.slow_soul) != null);
    const away = press(&menu, &binder, false, .{ .confirm = true });
    try t.expect(away.refused and !away.took_off);
    try t.expect(binder.slot_of(.slow_soul) != null);
    const events = press(&menu, &binder, true, .{ .confirm = true });
    try t.expect(events.took_off);
    try t.expectEqual(@as(u8, 0), binder.worn_count());
}

test "taking off: pull, beat, fly, flip in 14 ticks, one landing, input ignored meanwhile" {
    const t = std.testing;
    var binder: Binder = .{ .owned = .initOne(.slow_soul) };
    var menu: Menu = .{};
    _ = press(&menu, &binder, true, .{ .confirm = true });
    settle(&menu, &binder);
    const events = press(&menu, &binder, true, .{ .confirm = true });
    try t.expect(events.took_off and !events.snapped);
    try t.expectEqual(Phase.pull, menu.anim.?.phase());
    var landed: u8 = 0;
    var ticks: u8 = 0;
    var last: Phase = .pull;
    while (menu.anim != null) : (ticks += 1) {
        try t.expect(@backingInt(menu.anim.?.phase()) >= @backingInt(last));
        last = menu.anim.?.phase();
        try t.expectEqual(@as(?game_card.Id, null), binder.worn[0]);
        const got = menu.step(&binder, true, .{ .confirm = true, .dir = .{ 1, 0 } });
        landed += @intFromBool(got.snapped);
        try t.expectEqual(@as(u8, 0), menu.pocket);
    }
    try t.expectEqual(@as(u8, 1), landed);
    try t.expectEqual(@as(u8, off_ticks), ticks);
    try t.expectEqual(Phase.flip, last);
}

test "three worn: the next card asks which slot, back cancels, a gold clash is refused" {
    const t = std.testing;
    var binder: Binder = .{ .owned = Binder.full() };
    var menu: Menu = .{};
    for ([_]game_card.Id{ .slow_soul, .still_frame, .hush_before }) |id| {
        menu.pocket = @backingInt(id);
        _ = press(&menu, &binder, true, .{ .confirm = true });
        settle(&menu, &binder);
    }
    try t.expectEqual(@as(u8, 3), binder.worn_count());
    menu.pocket = @backingInt(game_card.Id.haki);
    _ = press(&menu, &binder, true, .{ .confirm = true });
    try t.expectEqual(@as(?game_card.Id, .haki), menu.picking);
    try t.expectEqual(@as(?Note, .pick_slot), menu.note);
    const gone = press(&menu, &binder, true, .{ .back = true });
    try t.expect(gone.left_pick);
    try t.expect(menu.picking == null);
    try t.expect(menu.note == null);
    _ = press(&menu, &binder, true, .{ .confirm = true });
    _ = press(&menu, &binder, true, .{ .dir = .{ 1, 0 } });
    try t.expectEqual(@as(u8, 1), menu.slot);
    _ = press(&menu, &binder, true, .{ .confirm = true });
    settle(&menu, &binder);
    try t.expectEqual(@as(?game_card.Id, .haki), binder.worn[1]);
    try t.expectEqual(@as(?u8, null), binder.slot_of(.still_frame));
    menu.pocket = @backingInt(game_card.Id.homesick);
    _ = press(&menu, &binder, true, .{ .confirm = true });
    _ = press(&menu, &binder, true, .{ .confirm = true });
    settle(&menu, &binder);
    try t.expectEqual(@as(?game_card.Id, .homesick), binder.worn[0]);
    menu.pocket = @backingInt(game_card.Id.short_fuse);
    _ = press(&menu, &binder, true, .{ .confirm = true });
    _ = press(&menu, &binder, true, .{ .dir = .{ 1, 0 } });
    const clash = press(&menu, &binder, true, .{ .confirm = true });
    try t.expect(clash.refused);
    try t.expectEqual(@as(?Note, .gold_taken), menu.note);
    try t.expect(menu.anim == null and menu.picking != null);
}

test "a gold card on a free slot with another gold worn opens the pick on the gold's slot" {
    const t = std.testing;
    var binder: Binder = .{ .owned = .initMany(&.{ .homesick, .short_fuse, .haki }) };
    binder.worn[1] = .homesick;
    var menu: Menu = .{ .pocket = @backingInt(game_card.Id.short_fuse) };
    const events = press(&menu, &binder, true, .{ .confirm = true });
    try t.expect(!events.refused and !events.lifted);
    try t.expectEqual(@as(?game_card.Id, .short_fuse), menu.picking);
    try t.expectEqual(@as(u8, 1), menu.slot);
    try t.expectEqual(@as(?Note, .pick_slot), menu.note);
    try t.expect(menu.anim == null);
    try t.expect(binder.worn[0] == null);
    try t.expect(binder.worn[2] == null);
    _ = press(&menu, &binder, true, .{ .dir = .{ 1, 0 } });
    const clash = press(&menu, &binder, true, .{ .confirm = true });
    try t.expect(clash.refused);
    try t.expect(menu.picking != null);
    try t.expect(menu.anim == null);
    try t.expectEqual(@as(?Note, .gold_taken), menu.note);
    for (0..note_ticks) |_| _ = press(&menu, &binder, true, .{});
    try t.expectEqual(@as(?Note, .pick_slot), menu.note);
    _ = press(&menu, &binder, true, .{ .dir = .{ -1, 0 } });
    const go = press(&menu, &binder, true, .{ .confirm = true });
    try t.expect(go.lifted and menu.picking == null);
    settle(&menu, &binder);
    try t.expectEqual(@as(?game_card.Id, .short_fuse), binder.worn[1]);
    try t.expectEqual(@as(?u8, null), binder.slot_of(.homesick));
    try t.expectEqual(@as(u8, 1), binder.worn_count());
}

test "a gold card away from a well still says not here, the pick never opens" {
    const t = std.testing;
    var binder: Binder = .{ .owned = .initMany(&.{ .homesick, .short_fuse }) };
    binder.worn[0] = .homesick;
    var menu: Menu = .{ .pocket = @backingInt(game_card.Id.short_fuse) };
    const events = press(&menu, &binder, false, .{ .confirm = true });
    try t.expect(events.refused and menu.picking == null);
    try t.expectEqual(@as(?Note, .not_here), menu.note);
}

test "input is ignored while a card is in flight" {
    const t = std.testing;
    var binder: Binder = .{ .owned = Binder.full() };
    var menu: Menu = .{};
    _ = press(&menu, &binder, true, .{ .confirm = true });
    const at = menu.pocket;
    _ = press(&menu, &binder, true, .{ .dir = .{ 1, 0 } });
    try t.expectEqual(at, menu.pocket);
    try t.expect(menu.anim != null);
}
