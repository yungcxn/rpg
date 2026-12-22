//! page spec: a review page as plain text lines, parsed into steps, tabs and panes

// the format is page.zig's usage: a setting stands under the page, a step or a tab, or after a |
// on the tab line, or behind a pane's source: the innermost wins
const std = @import("std");
const Report = @import("Report.zig");
const tool_shot = @import("../shot.zig");

const Spec = @This();

name: []const u8,
title: []const u8,
steps: []const Step,

pub const Step = struct {
    line: u32,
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

    fn wanted(comptime Value: type, comptime name: []const u8) []const u8 {
        return switch (Value) {
            []const u8 => "a path with {} in it, where each pane's source goes",
            [4]u32 => "x,y,w,h",
            [2]u32 => "w,h",
            u32 => if (may_be_zero(name)) "a number" else "a number from 1",
            else => comptime unreachable,
        };
    }

    fn parse_value(comptime Value: type, comptime name: []const u8, text: []const u8) ?Value {
        switch (Value) {
            []const u8 => return if (std.mem.indexOf(u8, text, "{}") == null) null else text,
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
    look: []const u8 = "",
    why: []const u8 = "",
    tabs: std.ArrayList(Heading) = .empty,
};

const Draft = struct {
    gpa: std.mem.Allocator,
    report: *Report,
    name: []const u8 = "",
    title: []const u8 = "",
    set: Settings = .{},
    steps: std.ArrayList(StepDraft) = .empty,

    const Word = enum { page, title, step, look, why, tab, pane };

    fn take(self: *Draft, line: u32, text: []const u8) !void {
        const key, const rest = cut_word(text);
        const word = std.meta.stringToEnum(Word, key) orelse
            return self.innermost().put(self.report, line, key, rest);
        if (rest.len == 0) return self.report.fail(line, "{s} says nothing", .{key});
        const step = if (self.steps.items.len == 0) null else &self.steps.items[
            self.steps.items.len - 1
        ];
        switch (word) {
            .page => self.name = rest,
            .title => self.title = rest,
            .step => try self.steps.append(self.gpa, .{ .head = .{ .line = line, .name = rest } }),
            .look, .why, .tab, .pane => {
                const under = step orelse
                    return self.report.fail(line, "{s} stands before the first step", .{key});
                switch (word) {
                    .look => under.look = rest,
                    .why => under.why = rest,
                    .tab => try self.take_tab(under, line, rest),
                    .pane => try self.take_pane(under, line, rest),
                    .page, .title, .step => unreachable,
                }
            },
        }
    }

    fn innermost(self: *Draft) *Settings {
        if (self.steps.items.len == 0) return &self.set;
        return &heading_of(&self.steps.items[self.steps.items.len - 1]).set;
    }

    fn heading_of(step: *StepDraft) *Heading {
        if (step.tabs.items.len == 0) return &step.head;
        return &step.tabs.items[step.tabs.items.len - 1];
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
        const steps = try self.gpa.alloc(Step, self.steps.items.len);
        for (self.steps.items, steps) |*draft, *step| {
            if (draft.look.len == 0) {
                const say = "step {s}: no look line (what to look at, in plain words)";
                try report.fail(draft.head.line, say, .{draft.head.name});
            }
            try self.check_labels(draft.head.panes.items);
            for (draft.tabs.items) |tab| try self.check_labels(tab.panes.items);
            step.* = .{
                .line = draft.head.line,
                .title = draft.head.name,
                .look = draft.look,
                .why = draft.why,
                .tabs = try self.tabs_of(draft),
            };
        }
        return .{ .name = self.name, .title = self.title, .steps = steps };
    }

    fn check_labels(self: *Draft, panes: []const Pane) !void {
        for (panes, 0..) |pane, i| if (starts_with_own_letter(pane.label, i, panes.len)) {
            const say = "pane {s}: the page letters its panes, drop the letter";
            try self.report.fail(pane.line, say, .{pane.label});
        };
    }

    // a step without a tab line is one tab; a tab without panes shows the step's
    fn tabs_of(self: *Draft, step: *const StepDraft) ![]const Tab {
        const alone = [_]Heading{.{ .line = step.head.line, .name = "" }};
        const headings = if (step.tabs.items.len == 0) &alone else step.tabs.items;
        const tabs = try self.gpa.alloc(Tab, headings.len);
        for (headings, tabs) |heading, *tab| {
            const set = self.set.over(step.head.set).over(heading.set);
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
    report: *Report,
    default_name: []const u8,
    text: []const u8,
) !Spec {
    var draft: Draft = .{ .gpa = gpa, .report = report, .name = default_name };
    var whole: std.ArrayList(u8) = .empty;
    var whole_line: u32 = 0;
    var lines = std.mem.splitScalar(u8, text, '\n');
    var line: u32 = 0;
    while (lines.next()) |raw| {
        line += 1;
        const words = std.mem.trim(u8, raw, " \t\r");
        if (words.len == 0 or raw[0] == '#') continue;
        // an indented line goes on with the one above
        if ((raw[0] == ' ' or raw[0] == '\t') and whole_line != 0) {
            try whole.print(gpa, " {s}", .{words});
            continue;
        }
        if (whole_line != 0) try draft.take(whole_line, try whole.toOwnedSlice(gpa));
        try whole.appendSlice(gpa, words);
        whole_line = line;
    }
    if (whole_line != 0) try draft.take(whole_line, whole.items);
    return draft.finish();
}

fn trim(text: []const u8) []const u8 {
    return std.mem.trim(u8, text, " ");
}

fn cut_word(text: []const u8) struct { []const u8, []const u8 } {
    const end = std.mem.indexOfScalar(u8, text, ' ') orelse return .{ text, "" };
    return .{ text[0..end], trim(text[end..]) };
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
    const letter = [1]u8{'a' + @as(u8, @intCast(@min(index, 25)))};
    if (starts_with_word(label, &letter)) return true;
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
    const spec = try parse(gpa, &report, "2026-12-22-test", text);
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
