//! page spec: a review page as plain text lines, parsed into chapters, steps, tabs and panes

// the format is page.zig's usage: a setting stands under the page, a chapter, a step or a tab, or
// after a | on the tab line, or behind a pane's source: the innermost wins
const std = @import("std");
const Report = @import("Report.zig");
const tool_shot = @import("../shot.zig");

const Spec = @This();

name: []const u8,
title: []const u8,
chapters: []const Chapter,
steps: []const Step,

/// the page's json as it is; rows: a slot and its text in each set, empty where a set has none
pub const Chapter = struct {
    name: []const u8,
    what: []const u8,
    notes: []const []const u8,
    sets: []const Set,
    rows: []const Row,

    pub const Set = struct { name: []const u8, rule: []const u8 };
    pub const Row = struct { slot: []const u8, cells: []const []const u8 };
};

/// id: as the user names it, 4.1 is the fourth chapter's first step, 2 the second of a page
/// without chapters
pub const Step = struct {
    line: u32,
    id: []const u8,
    chapter: ?usize,
    title: []const u8,
    look: []const u8,
    why: []const u8,
    tabs: []const Tab,
};

pub const Tab = struct {
    name: []const u8,
    line: u32,
    set: Settings,
    panes: []const Pane,
};

/// source: the path with the tab's src pattern applied
pub const Pane = struct {
    line: u32,
    label: []const u8,
    source: []const u8,
    text: []const u8,
    set: Settings,
};

/// every field a key of the spec
pub const Settings = struct {
    src: ?[]const u8 = null,
    // x, y, w, h
    crop: ?[4]u32 = null,
    cell: ?[2]u32 = null,
    frames: ?u32 = null,
    from: ?u32 = null,
    every: ?u32 = null,
    cols: ?u32 = null,
    ms: ?u32 = null,
    hold: ?u32 = null,
    zoom: ?u32 = null,
    // a native drawing past the screen's size (a map), no capture
    drawn: ?u32 = null,
    // a sound board: its panes are cells, <row> / <set> / <level>
    board: ?u32 = null,
    // the step whose strips stand on the overview
    cover: ?u32 = null,
    // the frame of a strip the overview shows, from 1 as the page counts
    still: ?u32 = null,
    sound: ?[]const u8 = null,

    const names = std.meta.fieldNames(Settings);

    fn over(outer: Settings, inner: Settings) Settings {
        var merged = outer;
        inline for (names) |name| {
            if (@field(inner, name)) |value| @field(merged, name) = value;
        }
        return merged;
    }

    fn put(self: *Settings, report: *Report, line: u32, key: []const u8, value: []const u8) !void {
        inline for (names) |name| if (std.mem.eql(u8, name, key)) {
            const Value = @typeInfo(@FieldType(Settings, name)).optional.child;
            @field(self, name) = parse_value(Value, name, value) orelse {
                const want = comptime wanted(Value, name);
                return report.fail(line, "{s} {s}: wants {s}", .{ key, value, want });
            };
            return;
        };
        try report.fail(line, "unknown word {s}", .{key});
    }

    fn may_be_zero(comptime name: []const u8) bool {
        return std.mem.eql(u8, name, "from") or std.mem.eql(u8, name, "hold");
    }

    fn is_sound(comptime name: []const u8) bool {
        return std.mem.eql(u8, name, "sound");
    }

    fn wanted(comptime Value: type, comptime name: []const u8) []const u8 {
        return switch (Value) {
            []const u8 => if (is_sound(name))
                "a .wav"
            else
                "a path with {} in it, where each pane's source goes",
            [4]u32 => "x,y,w,h",
            [2]u32 => "w,h",
            u32 => if (may_be_zero(name)) "a number" else "a number from 1",
            else => comptime unreachable,
        };
    }

    fn parse_value(comptime Value: type, comptime name: []const u8, text: []const u8) ?Value {
        switch (Value) {
            []const u8 => {
                const fits = if (is_sound(name))
                    std.mem.endsWith(u8, text, ".wav")
                else
                    std.mem.indexOf(u8, text, "{}") != null;
                return if (fits) text else null;
            },
            u32 => {
                const number = std.fmt.parseInt(u32, text, 10) catch return null;
                return if (number == 0 and !may_be_zero(name)) null else number;
            },
            else => {
                var value: Value = undefined;
                var parts = std.mem.splitScalar(u8, text, ',');
                for (&value) |*number| {
                    const part = std.mem.trim(u8, parts.next() orelse return null, " ");
                    number.* = std.fmt.parseInt(u32, part, 10) catch return null;
                }
                return if (parts.next() == null) value else null;
            },
        }
    }
};

const Heading = struct {
    line: u32,
    name: []const u8,
    set: Settings = .{},
    panes: std.ArrayList(Pane) = .empty,
};

const StepDraft = struct {
    head: Heading,
    chapter: ?usize,
    look: []const u8 = "",
    why: []const u8 = "",
    tabs: std.ArrayList(Heading) = .empty,
};

const SetDraft = struct {
    set: Chapter.Set,
    rows: std.ArrayList(Text) = .empty,

    const Text = struct { line: u32, slot: []const u8, text: []const u8 };
};

const ChapterDraft = struct {
    head: Heading,
    what: []const u8,
    notes: std.ArrayList([]const u8) = .empty,
    sets: std.ArrayList(SetDraft) = .empty,
    steps: u32 = 0,
};

/// where include finds its files
pub const Files = struct { io: std.Io, root: std.Io.Dir };

const Draft = struct {
    gpa: std.mem.Allocator,
    files: Files,
    report: *Report,
    name: []const u8 = "",
    title: []const u8 = "",
    set: Settings = .{},
    chapters: std.ArrayList(ChapterDraft) = .empty,
    steps: std.ArrayList(StepDraft) = .empty,
    // the last line read, counted over every file
    line: u32 = 0,
    // the files being read, each included by the one before
    open: std.ArrayList([]const u8) = .empty,

    const Error = std.mem.Allocator.Error;

    const Word = enum { page, title, include, chapter, note, set, row, step, look, why, tab, pane };

    fn take_file(self: *Draft, path: []const u8, text: []const u8) Error!void {
        try self.open.append(self.gpa, path);
        defer _ = self.open.pop();
        var whole: std.ArrayList(u8) = .empty;
        var whole_line: u32 = 0;
        var lines = std.mem.splitScalar(u8, text, '\n');
        var file_line: u32 = 0;
        try self.start_run(path, 1);
        while (lines.next()) |raw| {
            file_line += 1;
            const words = std.mem.trim(u8, raw, " \t\r");
            const is_text = words.len > 0 and raw[0] != '#';
            const goes_on = is_text and (raw[0] == ' ' or raw[0] == '\t') and whole_line != 0;
            // a word is whole once the next one starts: an include counts its lines in between
            if (is_text and !goes_on and whole_line != 0) {
                const before = self.line;
                try self.take(whole_line, try whole.toOwnedSlice(self.gpa));
                if (self.line != before) try self.start_run(path, file_line);
            }
            self.line += 1;
            if (!is_text) continue;
            if (goes_on) {
                try whole.print(self.gpa, " {s}", .{words});
                continue;
            }
            try whole.appendSlice(self.gpa, words);
            whole_line = self.line;
        }
        if (whole_line != 0) try self.take(whole_line, whole.items);
    }

    fn start_run(self: *Draft, path: []const u8, file_line: u32) !void {
        const run_start = self.line + 1;
        try self.report.runs.append(self.gpa, .{
            .first = run_start,
            .path = path,
            .line = file_line,
        });
    }

    fn take(self: *Draft, line: u32, text: []const u8) Error!void {
        const key, const rest = cut_word(text);
        const word = std.meta.stringToEnum(Word, key) orelse
            return self.innermost().put(self.report, line, key, rest);
        if (rest.len == 0) return self.report.fail(line, "{s} says nothing", .{key});
        switch (word) {
            .page => self.name = rest,
            .title => self.title = rest,
            .include => try self.take_include(line, rest),
            .chapter => try self.take_chapter(line, rest),
            .note, .set, .row => {
                const under = last(ChapterDraft, self.chapters) orelse
                    return self.report.fail(line, "{s} stands before the first chapter", .{key});
                switch (word) {
                    .note => try under.notes.append(self.gpa, rest),
                    .set => try self.take_set(under, line, rest),
                    .row => try self.take_row(under, line, rest),
                    .page, .title, .include, .chapter => unreachable,
                    .step, .look, .why, .tab, .pane => unreachable,
                }
            },
            .step => {
                const chapter = last(ChapterDraft, self.chapters);
                if (chapter) |under| under.steps += 1;
                try self.steps.append(self.gpa, .{
                    .head = .{ .line = line, .name = rest },
                    .chapter = if (chapter == null) null else self.chapters.items.len - 1,
                });
            },
            .look, .why, .tab, .pane => {
                const under = self.open_step() orelse {
                    const outer = if (self.chapters.items.len == 0) "" else "chapter's ";
                    const say = "{s} stands before the {s}first step";
                    return self.report.fail(line, say, .{ key, outer });
                };
                switch (word) {
                    .look => under.look = rest,
                    .why => under.why = rest,
                    .tab => try self.take_tab(under, line, rest),
                    .pane => try self.take_pane(under, line, rest),
                    .page, .title, .include, .chapter => unreachable,
                    .note, .set, .row, .step => unreachable,
                }
            },
        }
    }

    fn take_include(self: *Draft, line: u32, rest: []const u8) Error!void {
        const from = try self.report.path_of(line, rest);
        const path = try std.fs.path.resolveAlloc(self.gpa, &.{from});
        for (self.open.items) |open| if (std.mem.eql(u8, open, path))
            return self.report.fail(line, "include {s}: that file is being read", .{rest});
        const read = self.files.root.readFileAlloc(self.files.io, path, self.gpa, .unlimited);
        const text = read catch |err|
            return self.report.fail(line, "include {s}: {t}", .{ path, err });
        try self.take_file(path, text);
    }

    fn take_chapter(self: *Draft, line: u32, rest: []const u8) !void {
        const name, const what = halves(rest) orelse
            return self.report.fail(line, "chapter wants name | what it is, in a sentence", .{});
        if (self.chapters.items.len == 0 and self.steps.items.len > 0) {
            const first = self.steps.items[0].head;
            try self.report.fail(first.line, "step {s}: it stands before the first chapter", .{
                first.name,
            });
        }
        try self.chapters.append(self.gpa, .{
            .head = .{ .line = line, .name = name },
            .what = what,
        });
    }

    fn take_set(self: *Draft, chapter: *ChapterDraft, line: u32, rest: []const u8) !void {
        const letter, const named = cut_word(rest);
        const name, const rule = halves(named) orelse .{ named, "" };
        if (letter.len != 1 or name.len == 0 or rule.len == 0)
            return self.report.fail(line, "set wants a letter, its name | its rule", .{});
        const next = letter_of(chapter.sets.items.len);
        if (letter[0] != next) {
            const say = "set {s}: the chapter's next letter is {c}, as its panes are lettered";
            try self.report.fail(line, say, .{ letter, next });
        }
        try chapter.sets.append(self.gpa, .{ .set = .{ .name = name, .rule = rule } });
    }

    fn take_row(self: *Draft, chapter: *ChapterDraft, line: u32, rest: []const u8) !void {
        const set = last(SetDraft, chapter.sets) orelse
            return self.report.fail(line, "row stands before the chapter's first set", .{});
        const slot, const text = halves(rest) orelse
            return self.report.fail(line, "row wants slot | text", .{});
        for (set.rows.items) |row| if (std.mem.eql(u8, row.slot, slot))
            return self.report.fail(line, "row {s}: the set has one", .{slot});
        try set.rows.append(self.gpa, .{ .line = line, .slot = slot, .text = text });
    }

    // the step that look, tab and pane go under: none yet in a new chapter
    fn open_step(self: *Draft) ?*StepDraft {
        if (last(ChapterDraft, self.chapters)) |chapter| if (chapter.steps == 0) return null;
        return last(StepDraft, self.steps);
    }

    fn innermost(self: *Draft) *Settings {
        if (self.open_step()) |step| return &heading_of(step).set;
        const chapter = last(ChapterDraft, self.chapters) orelse return &self.set;
        return &chapter.head.set;
    }

    fn heading_of(step: *StepDraft) *Heading {
        return last(Heading, step.tabs) orelse &step.head;
    }

    fn take_tab(self: *Draft, step: *StepDraft, line: u32, rest: []const u8) !void {
        var parts = std.mem.splitScalar(u8, rest, '|');
        var tab: Heading = .{ .line = line, .name = trim(parts.first()) };
        while (parts.next()) |part| {
            const key, const value = cut_word(trim(part));
            try tab.set.put(self.report, line, key, value);
        }
        try step.tabs.append(self.gpa, tab);
    }

    fn take_pane(self: *Draft, step: *StepDraft, line: u32, rest: []const u8) !void {
        var parts = std.mem.splitScalar(u8, rest, '|');
        const label = trim(parts.first());
        const source, var settings = cut_word(trim(parts.next() orelse ""));
        if (source.len == 0) return self.report.fail(line, "pane wants label | source | text", .{});
        var pane: Pane = .{
            .line = line,
            .label = label,
            .source = source,
            .text = trim(parts.rest()),
            .set = .{},
        };
        while (settings.len > 0) {
            const key, const after = cut_word(settings);
            const value, settings = cut_word(after);
            try pane.set.put(self.report, line, key, value);
        }
        try heading_of(step).panes.append(self.gpa, pane);
    }

    fn finish(self: *Draft) !Spec {
        const report = self.report;
        if (self.title.len == 0) try report.fail(1, "no title line", .{});
        if (!is_page_name(self.name)) {
            const say = "page {s}: name the spec <yyyy-mm-dd>-<topic>.txt or give that a page line";
            try report.fail(1, say, .{self.name});
        }
        if (self.steps.items.len == 0) try report.fail(1, "no step", .{});
        const chapters = try self.gpa.alloc(Chapter, self.chapters.items.len);
        for (self.chapters.items, chapters) |draft, *chapter| {
            if (draft.steps == 0)
                try report.fail(draft.head.line, "chapter {s}: no step", .{draft.head.name});
            const sets = try self.gpa.alloc(Chapter.Set, draft.sets.items.len);
            for (draft.sets.items, sets) |set, *out| out.* = set.set;
            chapter.* = .{
                .name = draft.head.name,
                .what = draft.what,
                .notes = draft.notes.items,
                .sets = sets,
                .rows = try self.rows_of(draft.sets.items),
            };
        }
        const steps = try self.gpa.alloc(Step, self.steps.items.len);
        var number: usize = 0;
        for (self.steps.items, steps, 0..) |*draft, *step, i| {
            const chapter_starts = i > 0 and draft.chapter != self.steps.items[i - 1].chapter;
            number = if (chapter_starts) 1 else number + 1;
            if (draft.look.len == 0) {
                const say = "step {s}: no look line (what to look at, in plain words)";
                try report.fail(draft.head.line, say, .{draft.head.name});
            }
            const sets: []const Chapter.Set = if (draft.chapter) |at| chapters[at].sets else &.{};
            try self.check_labels(draft.head.panes.items, sets);
            for (draft.tabs.items) |tab| try self.check_labels(tab.panes.items, sets);
            step.* = .{
                .line = draft.head.line,
                .id = if (draft.chapter) |at|
                    try std.fmt.allocPrint(self.gpa, "{d}.{d}", .{ at + 1, number })
                else
                    try std.fmt.allocPrint(self.gpa, "{d}", .{number}),
                .chapter = draft.chapter,
                .title = draft.head.name,
                .look = draft.look,
                .why = draft.why,
                .tabs = try self.tabs_of(draft),
            };
        }
        return .{ .name = self.name, .title = self.title, .chapters = chapters, .steps = steps };
    }

    // the sets' rows by slot; a slot only a later set has goes in after the one it follows there
    fn rows_of(self: *Draft, sets: []const SetDraft) ![]const Chapter.Row {
        const Merged = struct { slot: []const u8, cells: [][]const u8 };
        var merged: std.ArrayList(Merged) = .empty;
        for (sets, 0..) |set, column| {
            var next: usize = 0;
            for (set.rows.items) |row| {
                const at = for (merged.items, 0..) |other, i| {
                    if (std.mem.eql(u8, other.slot, row.slot)) break i;
                } else blk: {
                    const cells = try self.gpa.alloc([]const u8, sets.len);
                    @memset(cells, "");
                    try merged.insert(self.gpa, next, .{ .slot = row.slot, .cells = cells });
                    break :blk next;
                };
                merged.items[at].cells[column] = row.text;
                next = at + 1;
            }
        }
        const rows = try self.gpa.alloc(Chapter.Row, merged.items.len);
        for (merged.items, rows) |from, *row| row.* = .{ .slot = from.slot, .cells = from.cells };
        return rows;
    }

    fn check_labels(self: *Draft, panes: []const Pane, sets: []const Chapter.Set) !void {
        for (panes, 0..) |pane, i| {
            if (starts_with_own_letter(pane.label, i, panes.len)) {
                const say = "pane {s}: the page letters its panes, drop the letter";
                try self.report.fail(pane.line, say, .{pane.label});
            }
            for (sets, 0..) |set, at| {
                if (at == i or !std.mem.eql(u8, unmarked(set.name), unmarked(pane.label))) continue;
                const say = "pane {s}: it is lettered {c}, the set of that name {c}";
                try self.report.warn(pane.line, say, .{ pane.label, letter_of(i), letter_of(at) });
            }
        }
    }

    // a step without a tab line is one tab; a tab without panes shows the step's
    fn tabs_of(self: *Draft, step: *const StepDraft) ![]const Tab {
        const alone = [_]Heading{.{ .line = step.head.line, .name = "" }};
        const headings = if (step.tabs.items.len == 0) &alone else step.tabs.items;
        const tabs = try self.gpa.alloc(Tab, headings.len);
        const chapter_set: Settings =
            if (step.chapter) |at| self.chapters.items[at].head.set else .{};
        const outer = self.set.over(chapter_set);
        for (headings, tabs) |heading, *tab| {
            const set = outer.over(step.head.set).over(heading.set);
            const own = heading.panes.items.len > 0;
            const drafts = if (own) heading.panes.items else step.head.panes.items;
            if (drafts.len == 0) try self.report.fail(heading.line, "no pane to show", .{});
            const panes = try self.gpa.dupe(Pane, drafts);
            for (panes) |*pane| {
                pane.set = set.over(pane.set);
                const pattern = pane.set.src orelse continue;
                pane.source = try std.mem.replaceOwned(u8, self.gpa, pattern, "{}", pane.source);
            }
            tab.* = .{ .name = heading.name, .line = heading.line, .set = set, .panes = panes };
        }
        return tabs;
    }
};

pub fn parse(
    gpa: std.mem.Allocator,
    files: Files,
    report: *Report,
    default_name: []const u8,
    text: []const u8,
) !Spec {
    var draft: Draft = .{ .gpa = gpa, .files = files, .report = report, .name = default_name };
    try draft.take_file(try std.fs.path.resolveAlloc(gpa, &.{report.spec_path}), text);
    return draft.finish();
}

fn last(comptime T: type, list: std.ArrayList(T)) ?*T {
    return if (list.items.len == 0) null else &list.items[list.items.len - 1];
}

fn trim(text: []const u8) []const u8 {
    return std.mem.trim(u8, text, " ");
}

fn cut_word(text: []const u8) struct { []const u8, []const u8 } {
    const end = std.mem.indexOfScalar(u8, text, ' ') orelse return .{ text, "" };
    return .{ text[0..end], trim(text[end..]) };
}

// both sides of the first |, null when one is empty
fn halves(text: []const u8) ?struct { []const u8, []const u8 } {
    var parts = std.mem.splitScalar(u8, text, '|');
    const left = trim(parts.first());
    const right = trim(parts.rest());
    return if (left.len == 0 or right.len == 0) null else .{ left, right };
}

// a set's or pane's name without the mark of the pick, which review.js draws
fn unmarked(name: []const u8) []const u8 {
    const mark = "(my pick)";
    return if (std.mem.endsWith(u8, name, mark)) trim(name[0 .. name.len - mark.len]) else name;
}

fn letter_of(index: usize) u8 {
    return 'a' + @as(u8, @intCast(@min(index, 25)));
}

// yyyy-mm-dd-topic, no folder in it
fn is_page_name(name: []const u8) bool {
    const shape = "0000-00-00-";
    if (name.len <= shape.len) return false;
    for (name[0..shape.len], shape) |c, want| {
        if (if (want == '0') !std.ascii.isDigit(c) else c != want) return false;
    }
    for (name) |c| if (!std.ascii.isAlphanumeric(c) and c != '-' and c != '_') return false;
    return true;
}

// review.js names two panes left and right, more a b c; the user answers with either
fn starts_with_own_letter(label: []const u8, index: usize, count: usize) bool {
    if (starts_with_word(label, &.{letter_of(index)})) return true;
    return count == 2 and starts_with_word(label, if (index == 0) "left" else "right");
}

fn starts_with_word(label: []const u8, word: []const u8) bool {
    if (!std.ascii.startsWithIgnoreCase(label, word)) return false;
    return label.len == word.len or !std.ascii.isAlphanumeric(label[word.len]);
}

const testing = std.testing;

fn test_parse(arena: *std.heap.ArenaAllocator, text: []const u8) !struct { Spec, Report } {
    const gpa = arena.allocator();
    var report: Report = .{ .gpa = gpa, .spec_path = "spec" };
    const files: Files = .{ .io = testing.io, .root = std.Io.Dir.cwd() };
    const spec = try parse(gpa, files, &report, "2026-12-22-test", text);
    return .{ spec, report };
}

test "the innermost setting wins, a step's panes repeat over its tabs" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const spec, const report = try test_parse(&arena,
        \\# a note
        \\title The round
        \\ms 50
        \\step The bats
        \\look Left by day,
        \\  right by night.
        \\crop 1,2,30,40
        \\pane day | 12 | full of blood
        \\pane night | 23 from 4 every 2 | moonlit | or so
        \\tab level 3 | src cap/a3{} | frames 9
        \\tab level 2 | src cap/a2{}
        \\ms 33
        \\step Alone
        \\look here
        \\pane one | cap/x
        \\
    );
    try testing.expectEqualStrings("", report.text.items);
    try testing.expectEqualStrings("2026-12-22-test", spec.name);
    const bats = spec.steps[0];
    try testing.expectEqualStrings("Left by day, right by night.", bats.look);
    try testing.expectEqual(4, bats.line);
    const night = bats.tabs[0].panes[1];
    try testing.expectEqualStrings("cap/a323", night.source);
    try testing.expectEqualStrings("moonlit | or so", night.text);
    try testing.expectEqual([4]u32{ 1, 2, 30, 40 }, night.set.crop.?);
    try testing.expectEqual(.{ 9, 4, 2, 50 }, .{
        night.set.frames.?, night.set.from.?, night.set.every.?, night.set.ms.?,
    });
    try testing.expectEqualStrings("cap/a212", bats.tabs[1].panes[0].source);
    try testing.expectEqual(33, bats.tabs[1].set.ms.?);
    try testing.expectEqual(null, bats.tabs[1].set.frames);
    try testing.expectEqualStrings("cap/x", spec.steps[1].tabs[0].panes[0].source);
}

test "a bad line is named, all of them at once" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    _, const report = try test_parse(&arena,
        \\look too early
        \\step First
        \\crop 1,2,3
        \\src cap/x
        \\frames 0
        \\colour red
        \\pane a wet | w
        \\pane B: dry | d
        \\pane stick right | r
        \\pane lonely
        \\step Second
        \\look at it
        \\pane before | x
        \\pane right one | y
        \\tab empty | zoom
        \\step
        \\step Third
        \\look at it
    );
    const wanted = [_][]const u8{
        "spec:1: look stands before",
        "spec:3: crop 1,2,3: wants x,y,w,h",
        "spec:4: src cap/x: wants a path with {}",
        "spec:5: frames 0: wants a number from 1",
        "spec:6: unknown word colour",
        "spec:7: pane a wet: the page letters",
        "spec:8: pane B: dry: the page letters",
        "spec:10: pane wants label | source",
        "spec:2: step First: no look line",
        "spec:14: pane right one: the page letters",
        "spec:15: zoom : wants",
        "spec:16: step says nothing",
        "spec:17: no pane to show",
        "spec:1: no title line",
    };
    for (wanted) |part| {
        errdefer std.debug.print("no \"{s}\" in\n{s}", .{ part, report.text.items });
        try testing.expect(report.has(part));
    }
    try testing.expectEqual(wanted.len, report.errors);
}

test "a page name is a date and a topic" {
    try testing.expect(is_page_name("2026-12-22-vampire-form-5"));
    for ([_][]const u8{ "", "2026-12-22-", "vampire", "2026-1-2-vampire", "2026-12-22-a/b" }) |name|
        try testing.expect(!is_page_name(name));
}

test "chapters: their steps are numbered 4.1, the sets' rows merge by slot" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const spec, const report = try test_parse(&arena,
        \\title t
        \\ms 50
        \\chapter Fins | On his back.
        \\step only
        \\look here
        \\pane one | cap/x
        \\chapter Staff | A shaft | in three.
        \\ms 40
        \\note kept: the whirl
        \\note a question?
        \\set a the vaulter (my pick) | A landing
        \\  doubles.
        \\row light | stabs
        \\row heavy | vaults | twice
        \\set b the post | He picks the middle.
        \\row light | swings
        \\row light held | runs round
        \\row level 1 | one
        \\step light
        \\look at both
        \\pane the vaulter | cap/a sound cap/a.wav | seen
        \\pane the post | cap/b
        \\step heavy
        \\look again
        \\pane the post | cap/b
        \\pane the vaulter | cap/a
        \\
    );
    const ids = [_][]const u8{ "1.1", "2.1", "2.2" };
    for (spec.steps, ids, [_]usize{ 0, 1, 1 }) |step, id, chapter| {
        try testing.expectEqualStrings(id, step.id);
        try testing.expectEqual(chapter, step.chapter.?);
    }
    const staff = spec.chapters[1];
    try testing.expectEqualStrings("A shaft | in three.", staff.what);
    try testing.expectEqual(2, staff.notes.len);
    try testing.expectEqualStrings("the vaulter (my pick)", staff.sets[0].name);
    try testing.expectEqualStrings("A landing doubles.", staff.sets[0].rule);
    const rows = [_][3][]const u8{
        .{ "light", "stabs", "swings" },
        .{ "light held", "", "runs round" },
        .{ "level 1", "", "one" },
        .{ "heavy", "vaults | twice", "" },
    };
    try testing.expectEqual(rows.len, staff.rows.len);
    for (rows, staff.rows) |want, row| {
        try testing.expectEqualStrings(want[0], row.slot);
        for (want[1..], row.cells) |text, cell| try testing.expectEqualStrings(text, cell);
    }
    const panes = spec.steps[1].tabs[0].panes;
    try testing.expectEqualStrings("cap/a.wav", panes[0].set.sound.?);
    try testing.expectEqual(null, panes[1].set.sound);
    try testing.expectEqual(.{ 50, 40 }, .{ spec.steps[0].tabs[0].set.ms.?, panes[0].set.ms.? });
    // the panes of 2.2 stand the other way round than the sets
    try testing.expectEqual(0, report.errors);
    try testing.expect(report.has("spec:25: warning: pane the post: it is lettered a, the set"));
    try testing.expect(report.has("spec:26: warning: pane the vaulter: it is lettered b"));
}

test "a page without chapters numbers its steps through" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const step = "step s\nlook l\npane p | cap/x\n";
    const spec, _ = try test_parse(&arena, "title t\n" ++ step ++ step);
    try testing.expectEqual(0, spec.chapters.len);
    for (spec.steps, [_][]const u8{ "1", "2" }) |got, id| {
        try testing.expectEqualStrings(id, got.id);
        try testing.expectEqual(null, got.chapter);
    }
}

test "a bad chapter line is named" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    _, const report = try test_parse(&arena,
        \\title t
        \\note too early
        \\step First
        \\look l
        \\pane p | x
        \\chapter Bare
        \\chapter Fins | what
        \\row light | no set yet
        \\look no step yet
        \\set a named
        \\set b second | rule
        \\row light
        \\row light | one
        \\row light | two
        \\include gone.txt
        \\step s
        \\look l
        \\pane p | x sound y.ogg
        \\chapter Empty | nothing in it
    );
    const wanted = [_][]const u8{
        "spec:2: note stands before the first chapter",
        "spec:6: chapter wants name | what",
        "spec:3: step First: it stands before the first chapter",
        "spec:8: row stands before the chapter's first set",
        "spec:9: look stands before the chapter's first step",
        "spec:10: set wants a letter, its name | its rule",
        "spec:11: set b: the chapter's next letter is a",
        "spec:12: row wants slot | text",
        "spec:14: row light: the set has one",
        "spec:15: include gone.txt: FileNotFound",
        "spec:18: sound y.ogg: wants a .wav",
        "spec:19: chapter Empty: no step",
    };
    for (wanted) |part| {
        errdefer std.debug.print("no \"{s}\" in\n{s}", .{ part, report.text.items });
        try testing.expect(report.has(part));
    }
    try testing.expectEqual(wanted.len, report.errors);
}

test "an include is read in place, a fault names its file and line, its paths start there" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try tmp.dir.createDirPath(testing.io, "art/staff");
    const files = [_][2][]const u8{
        .{ "art/staff/page.txt", "# a\nchapter Staff | w\ninclude ../step.txt\ncolour red\n" },
        .{ "art/step.txt", "\nstep s\nlook l\npane p | cap/x\nzoom 0" },
        .{ "art/round.txt", "include staff/../round.txt\n" },
    };
    for (files) |file|
        try tmp.dir.writeFile(testing.io, .{ .sub_path = file[0], .data = file[1] });
    var report: Report = .{ .gpa = gpa, .spec_path = "art/main.txt" };
    const text =
        \\title t
        \\include staff/page.txt
        \\
        \\chapter Fins | w
        \\include step.txt
        \\include round.txt
        \\size 3
    ;
    const root: Files = .{ .io = testing.io, .root = tmp.dir };
    const spec = try parse(gpa, root, &report, "2026-12-22-t", text);
    const wanted = [_][]const u8{
        "art/step.txt:5: zoom 0: wants",
        "art/staff/page.txt:4: unknown word colour",
        "art/round.txt:1: include staff/../round.txt: that file is being read",
        "art/main.txt:7: unknown word size",
    };
    for (wanted) |part| {
        errdefer std.debug.print("no \"{s}\" in\n{s}", .{ part, report.text.items });
        try testing.expect(report.has(part));
    }
    // step.txt is read twice
    try testing.expectEqual(wanted.len + 1, report.errors);
    try testing.expectEqualStrings("Staff", spec.chapters[0].name);
    try testing.expectEqualStrings("2.1", spec.steps[1].id);
    const pane = spec.steps[1].tabs[0].panes[0];
    try testing.expectEqualStrings("art/cap/x", try report.path_of(pane.line, pane.source));
}
