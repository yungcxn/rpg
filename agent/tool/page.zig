//! page: a review page for the user built from a short spec and its captures, then looked at

const std = @import("std");
const shell = @import("shell.zig");
const tool_shot = @import("shot.zig");
const image = @import("image");
const Report = @import("page/Report.zig");
const Sound = @import("page/Sound.zig");
const Spec = @import("page/Spec.zig");
const Picture = @import("page/Picture.zig");

const usage =
    \\usage: zig build page -- <spec.txt> [--check [<step>[.<tab>[.<frame>]]..]]
    \\  builds or updates agent/pages/<yyyy-mm-dd>-<topic>/ (the spec's file name, or its page
    \\  line); nothing is written while the spec has an error. --check then shoots each step's
    \\  first tab at its middle frame (or what is named) headless into agent/scratch/page/ and
    \\  prints the pngs to look at.
    \\  A page with chapters is shot whole, its overview first; a step there is
    \\  <chapter>.<step>, as in 4.2.1.60, and overview names the overview.
    \\  The spec, a word a line, no quotes, an indented line goes on with the one above, # a note:
    \\    title <the page's>
    \\    include <path>        another spec file, read in place; its faults name its own lines
    \\    chapter <name> | <what it is, a sentence>   groups all up to the next one, optional
    \\    note <text>           under the chapter's head, several allowed
    \\    set <letter> <name> | <its rule>            an option of the chapter, a table's column
    \\    row <slot> | <text>   a row of the last set; the open step's and tab's own are marked
    \\    step <title>          a new step; under it:
    \\    look <what to look at, in plain words>, why <the grey text, optional>
    \\    tab <name> [| <setting>]..   optional; a step without one is a single tab
    \\    pane <label> | <source> [<setting>].. [| <text>]
    \\  panes before the step's first tab show in every tab that has none of its own.
    \\  (my pick) after a set's or pane's name marks it.
    \\  A source is a path from the folder of its file (agent/.. from the repo): a capture prefix
    \\  (cap/f_d reads cap/f_d_000.png and up), a .png (a strip by its cell, or one picture), a
    \\  .wav (its .typing.json and lufs.txt line beside it are taken along), or kept/<name>
    \\  for a picture or wav only this page dir still holds.
    \\  Settings, a line of their own (under the page, a chapter, step or tab) or as above, the
    \\  innermost wins: crop x,y,w,h | cell w,h (a .png strip's frame, else the crop's) |
    \\  frames n | from n | every n (all captures from 0 by 1) | src <path with {}> ({} is the
    \\  pane's source) | ms n (33) | hold n (500) | zoom n | cols n (frames a strip row) |
    \\  drawn 1 (a drawing past the screen's 320x180, a map; still one image px an art px) |
    \\  board 1 (a step of .wav panes named <event> / <set> / <level> as one table: a cell a sound,
    \\  a head plays its whole set) |
    \\  cover 1 (the step whose strips the overview shows, else the first with every set) |
    \\  still n (a strip's frame for the overview, from 1, else the one least like the first) |
    \\  sound <a .wav> (plays with the strip from its first frame once its pane is clicked)
    \\
;

const pages_dir = "agent/pages";
const kept_prefix = "kept/";
const check_dir = "agent/scratch/page";
const firefox_profile = "agent/scratch/ff-profile";
const web_files = [_][]const u8{ "review.css", "review.js" };
// the page's hash of the screen that lists the chapters
const overview = "overview";
const default_ms = 33;
const default_hold = 500;

/// still: the overview's picture of the strip; audio beside a src plays with it
const PaneJson = struct {
    label: []const u8,
    src: ?[]const u8 = null,
    still: ?[]const u8 = null,
    audio: ?[]const u8 = null,
    typing: ?[]const u8 = null,
    text: ?[]const u8 = null,
};

const TabJson = struct {
    name: []const u8,
    cell: ?[2]u32 = null,
    frames: ?u32 = null,
    cols: ?u32 = null,
    ms: ?u32 = null,
    hold: ?u32 = null,
    zoom: ?u32 = null,
    board: ?u32 = null,
    panes: []const PaneJson,
};

const StepJson = struct {
    id: []const u8,
    chapter: ?usize,
    title: []const u8,
    look: []const u8,
    why: ?[]const u8,
    tabs: []const TabJson,
};

const Folder = enum {
    strips,
    clips,

    fn of(source: []const u8) Folder {
        return if (std.mem.endsWith(u8, source, Sound.wav_end)) .clips else .strips;
    }
};

const Page = struct {
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    report: *Report,
    dir: []const u8,
    // every file of strips/ and clips/ by its path in the page dir; null: kept as it is there
    files: std.StringArrayHashMapUnmanaged(?[]const u8) = .empty,

    fn build(self: *Page, spec: Spec) ![]const StepJson {
        for (spec.steps) |step| for (step.tabs) |tab| for (tab.panes) |pane| {
            for ([_]?[]const u8{ pane.source, pane.set.sound }) |source| {
                const name = kept_name(source orelse continue) orelse continue;
                const path = try self.page_path(Folder.of(name), name);
                try self.files.put(self.gpa, path, null);
            }
        };
        const steps = try self.gpa.alloc(StepJson, spec.steps.len);
        for (spec.steps, steps, 0..) |step, *json, i| {
            const tabs = try self.gpa.alloc(TabJson, step.tabs.len);
            const folder = Folder.of(step.tabs[0].panes[0].source);
            const on_overview = if (step.chapter) |at| overview_step(spec, at) == i else false;
            for (step.tabs, tabs, 0..) |tab, *tab_json, at| {
                tab_json.* = switch (folder) {
                    .strips => try self.picture_tab(tab, on_overview and at == 0),
                    .clips => try self.sound_tab(tab),
                };
            }
            json.* = .{
                .id = step.id,
                .chapter = step.chapter,
                .title = step.title,
                .look = step.look,
                .why = given(step.why),
                .tabs = tabs,
            };
        }
        return steps;
    }

    // the chapter's cover, else its first step with a pane for each of its sets, else its first
    fn overview_step(spec: Spec, chapter: usize) usize {
        const sets = spec.chapters[chapter].sets.len;
        var first: ?usize = null;
        var whole: ?usize = null;
        for (spec.steps, 0..) |step, i| {
            if (step.chapter != chapter) continue;
            const tab = step.tabs[0];
            if (tab.set.cover != null) return i;
            // a board has no picture to show there
            if (tab.set.board == null and tab.panes.len >= sets) whole = whole orelse i;
            first = first orelse i;
        }
        return whole orelse first.?;
    }

    fn picture_tab(self: *Page, tab: Spec.Tab, stills: bool) !TabJson {
        const report = self.report;
        const one_row = for (tab.panes) |pane| {
            if (std.mem.endsWith(u8, pane.source, Picture.png_end)) break true;
        } else false;
        const reader: Picture.Reader = .{
            .io = self.io,
            .gpa = self.gpa,
            .root = self.root,
            .report = report,
            .one_row = one_row,
        };
        const panes = try self.gpa.alloc(PaneJson, tab.panes.len);
        const strips = try self.gpa.alloc(Picture, tab.panes.len);
        var sounds: std.ArrayList(Sound) = .empty;
        var read: usize = 0;
        for (tab.panes) |pane| {
            if (Folder.of(pane.source) != .strips) {
                try report.fail(pane.line, "a step shows pictures or sounds, not both", .{});
                continue;
            }
            const path = try self.path_of(pane.line, pane.source);
            const strip = try reader.read(pane, path) orelse continue;
            const src = if (kept_name(pane.source)) |name|
                try self.page_path(.strips, name)
            else blk: {
                const png = try tool_shot.encode(self.gpa, strip.img);
                break :blk try self.add(.strips, base_name(pane.source), Picture.png_end, png);
            };
            panes[read] = .{ .label = pane.label, .src = src, .text = given(pane.text) };
            if (stills) {
                const alone = if (pane.set.still) |frame|
                    try strip.frame_alone(self.gpa, std.math.clamp(frame, 1, strip.frames) - 1)
                else
                    try strip.fullest_frame(self.gpa);
                const png = try tool_shot.encode(self.gpa, alone);
                const name = std.fs.path.stem(src);
                const base = try std.mem.concat(self.gpa, u8, &.{ name, "-still" });
                panes[read].still = try self.add(.strips, base, Picture.png_end, png);
            }
            if (pane.set.sound) |wav| {
                const sound = try self.strip_sound(pane, wav, strip.frames) orelse continue;
                panes[read].audio = sound.path;
                try sounds.append(self.gpa, sound.clip);
            }
            strips[read] = strip;
            read += 1;
        }
        // a pane is missing: its fault is reported, the page is not written
        if (read < strips.len) return .{ .name = tab.name, .panes = &.{} };

        const first = strips[0];
        for (strips[1..], tab.panes[1..]) |strip, pane| {
            const same = std.meta.eql(strip.cell, first.cell) and strip.frames == first.frames and
                strip.cols == first.cols;
            if (same) continue;
            const say = "pane {s}: {d} frames of {d}x{d}, {d} a row; the tab's first pane has {s}";
            const other = try std.fmt.allocPrint(self.gpa, "{d} of {d}x{d}, {d} a row", .{
                first.frames, first.cell[0], first.cell[1], first.cols,
            });
            try report.fail(pane.line, say, .{
                pane.label, strip.frames, strip.cell[0], strip.cell[1], strip.cols, other,
            });
            return .{ .name = tab.name, .panes = &.{} };
        }
        for (strips, tab.panes, 0..) |strip, pane, i| {
            for (strips[i + 1 ..], tab.panes[i + 1 ..]) |other, other_pane| {
                const text = try Picture.faint_change(self.gpa, strip, other) orelse continue;
                const say = "tab {s}: {s} and {s} {s}";
                try report.warn(tab.line, say, .{ tab.name, pane.label, other_pane.label, text });
            }
        }
        try self.warn_loud_gap(tab, sounds.items);
        return .{
            .name = tab.name,
            .cell = first.cell,
            .frames = first.frames,
            .cols = first.cols,
            .ms = tab.set.ms orelse default_ms,
            .hold = tab.set.hold orelse default_hold,
            .zoom = tab.set.zoom,
            .panes = panes,
        };
    }

    fn sound_tab(self: *Page, tab: Spec.Tab) !TabJson {
        const panes = try self.gpa.alloc(PaneJson, tab.panes.len);
        var sounds: std.ArrayList(Sound) = .empty;
        var texts = false;
        for (tab.panes, panes) |pane, *json| {
            json.* = .{ .label = pane.label };
            if (Folder.of(pane.source) != .clips) {
                try self.report.fail(pane.line, "a step shows pictures or sounds, not both", .{});
                continue;
            }
            const path = try self.path_of(pane.line, pane.source);
            const found = try Sound.read(self.io, self.gpa, self.root, self.report, pane, path);
            const sound = found orelse continue;
            try sounds.append(self.gpa, sound);
            texts = texts or pane.text.len > 0;
            json.text = try sound_text(self.gpa, sound.lufs, pane.text);
            const kept = if (kept_name(pane.source)) |name|
                try self.page_path(.clips, name)
            else
                null;
            json.audio = kept orelse
                try self.add(.clips, base_name(pane.source), Sound.wav_end, sound.wav);
            const typing = sound.typing orelse continue;
            const name = std.fs.path.stem(json.audio.?);
            const typing_file = try std.mem.concat(self.gpa, u8, &.{ name, Sound.typing_end });
            json.typing = try self.page_path(.clips, typing_file);
            try self.files.put(self.gpa, json.typing.?, typing);
        }
        // a board's sounds stand as loud as in the game: a step is quieter than the last blow
        const is_board = tab.set.board != null;
        if (!texts and !is_board) try self.warn_loud_gap(tab, sounds.items);
        return .{ .name = tab.name, .board = tab.set.board, .panes = panes };
    }

    // null when its fault is reported
    fn strip_sound(
        self: *Page,
        pane: Spec.Pane,
        wav: []const u8,
        frames: u32,
    ) !?struct { path: []const u8, clip: Sound } {
        const path = try self.path_of(pane.line, wav);
        const clip = try Sound.read(self.io, self.gpa, self.root, self.report, pane, path) orelse
            return null;
        const hold = pane.set.hold orelse default_hold;
        const loop_ms = frames * (pane.set.ms orelse default_ms) + hold;
        const clip_ms = clip.length_ms();
        if (clip_ms > loop_ms) {
            const say = "pane {s}: its clip is {d} ms, the strip's loop {d}: the end is cut";
            try self.report.warn(pane.line, say, .{ pane.label, clip_ms, loop_ms });
        }
        const there = if (kept_name(wav)) |name|
            try self.page_path(.clips, name)
        else
            try self.add(.clips, base_name(wav), Sound.wav_end, clip.wav);
        return .{ .path = there, .clip = clip };
    }

    fn warn_loud_gap(self: *Page, tab: Spec.Tab, sounds: []const Sound) !void {
        const gap = Sound.loud_gap(sounds) orelse return;
        const say = "tab {s}: {d:.1} lu between its clips: match them or say it in the text";
        try self.report.warn(tab.line, say, .{ tab.name, gap });
    }

    fn page_path(self: Page, folder: Folder, name: []const u8) ![]const u8 {
        return std.fmt.allocPrint(self.gpa, "{t}/{s}", .{ folder, name });
    }

    fn path_of(self: Page, line: u32, source: []const u8) ![]const u8 {
        if (kept_name(source)) |name| {
            const path = try self.page_path(Folder.of(name), name);
            return std.fs.path.join(self.gpa, &.{ self.dir, path });
        }
        return self.report.path_of(line, source);
    }

    // the same bytes under one name once, other bytes under the next free name
    fn add(
        self: *Page,
        folder: Folder,
        base: []const u8,
        end: []const u8,
        data: []const u8,
    ) ![]const u8 {
        var number: u32 = 1;
        while (true) : (number += 1) {
            const path = if (number == 1)
                try std.fmt.allocPrint(self.gpa, "{t}/{s}{s}", .{ folder, base, end })
            else
                try std.fmt.allocPrint(self.gpa, "{t}/{s}-{d}{s}", .{ folder, base, number, end });
            const slot = try self.files.getOrPut(self.gpa, path);
            if (!slot.found_existing) {
                slot.value_ptr.* = data;
                return path;
            }
            const there = slot.value_ptr.* orelse continue;
            if (std.mem.eql(u8, there, data)) return path;
        }
    }

    fn write(self: *Page, spec: Spec, steps: []const StepJson) !void {
        for (std.enums.values(Folder)) |folder| {
            const path = try std.fs.path.join(self.gpa, &.{ self.dir, @tagName(folder) });
            try self.root.createDirPath(self.io, path);
        }
        var dir = try self.root.openDir(self.io, self.dir, .{});
        defer dir.close(self.io);
        for (self.files.keys(), self.files.values()) |path, data| {
            try dir.writeFile(self.io, .{ .sub_path = path, .data = data orelse continue });
        }
        for (web_files) |file| {
            const source = try std.fs.path.join(self.gpa, &.{ "agent/web", file });
            try self.root.copyFile(source, dir, file, self.io, .{});
        }
        const html = try html_of(self.gpa, spec, steps);
        try dir.writeFile(self.io, .{ .sub_path = "index.html", .data = html });
        try self.trash_stale(dir);
    }

    // strips and clips the spec no longer names
    fn trash_stale(self: *Page, dir: std.Io.Dir) !void {
        var argv: std.ArrayList([]const u8) = .empty;
        try argv.appendSlice(self.gpa, &.{ "gio", "trash" });
        const fixed = argv.items.len;
        for (std.enums.values(Folder)) |folder| {
            var sub = try dir.openDir(self.io, @tagName(folder), .{ .iterate = true });
            defer sub.close(self.io);
            var entries = sub.iterate();
            while (try entries.next(self.io)) |entry| {
                const path = try self.page_path(folder, entry.name);
                if (self.files.contains(path)) continue;
                try argv.append(self.gpa, try std.fs.path.join(self.gpa, &.{ self.dir, path }));
            }
        }
        if (argv.items.len == fixed) return;
        const ran = try std.process.run(self.gpa, self.io, .{ .argv = argv.items });
        const trashed = ran.term == .exited and ran.term.exited == 0;
        std.debug.print("{s} {d} files no pane names any more\n", .{
            if (trashed) "trashed" else "gio trash failed on", argv.items.len - fixed,
        });
    }
};

pub fn main(init: std.process.Init) !void {
    run(init) catch |err| return shell.end(err, usage);
}

fn run(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.arena.allocator();
    const args = try init.minimal.args.toSlice(gpa);
    if (shell.asks_help(args)) return error.Help;
    if (args.len < 2) return error.Usage;
    const checks = args.len > 2 and std.mem.eql(u8, args[2], "--check");
    if (args.len > 2 and !checks) return error.Usage;
    const root = std.Io.Dir.cwd();
    const spec_path = args[1];
    const text = root.readFileAlloc(io, spec_path, gpa, .unlimited) catch |err| {
        std.debug.print("{s}: {t}\n", .{ spec_path, err });
        return error.Failed;
    };

    var report: Report = .{ .gpa = gpa, .spec_path = spec_path };
    const name = std.fs.path.stem(spec_path);
    const spec = try Spec.parse(gpa, .{ .io = io, .root = root }, &report, name, text);
    if (report.errors > 0) return end_red(report);
    var page: Page = .{
        .io = io,
        .gpa = gpa,
        .root = root,
        .report = &report,
        .dir = try std.fs.path.join(gpa, &.{ pages_dir, spec.name }),
    };
    const steps = try page.build(spec);
    if (report.errors > 0) return end_red(report);
    try page.write(spec, steps);

    var buf: [1024]u8 = undefined;
    var stdout = std.Io.File.stdout().writerStreaming(io, &buf);
    const out = &stdout.interface;
    try out.writeAll(report.text.items);
    var bytes: usize = 0;
    for (page.files.values()) |data| bytes += if (data) |d| d.len else 0;
    try out.print("{s}/index.html: ", .{page.dir});
    if (spec.chapters.len > 0) try out.print("{d} chapters, ", .{spec.chapters.len});
    try out.print("{d} steps, {d} files, {d} KB\n", .{
        steps.len, page.files.count(), (bytes + 1023) / 1024,
    });
    try out.flush();
    if (!checks) return;
    const shots = if (args.len > 3) args[3..] else try middle_frames(gpa, steps);
    try root.createDirPath(io, check_dir);
    // a chapter's table goes on under the first screen: the whole page is shot
    const window = if (spec.chapters.len > 0) "1920" else "1920,1080";
    for (shots) |shot| {
        const png = try shoot(init, page.dir, spec.name, shot, window);
        try out.print("{s}\n", .{png});
        try out.flush();
    }
}

fn end_red(report: Report) error{Failed} {
    std.debug.print("{s}{d} errors, no page written\n", .{ report.text.items, report.errors });
    return error.Failed;
}

// at the first frame the panes look alike
fn middle_frames(gpa: std.mem.Allocator, steps: []const StepJson) ![]const []const u8 {
    var names: std.ArrayList([]const u8) = .empty;
    if (steps[0].chapter != null) try names.append(gpa, overview);
    for (steps) |step| {
        const frames = step.tabs[0].frames orelse 1;
        const name = try std.fmt.allocPrint(gpa, "{s}.1.{d}", .{ step.id, frames / 2 + 1 });
        try names.append(gpa, name);
    }
    return names.items;
}

// a step as firefox draws it: its crash reporter and core dumps stay off, one profile is kept:
// a fresh one crashes at shutdown; firefox.real as the wrapper leaves it hung under a timeout
fn shoot(
    init: std.process.Init,
    page_dir: []const u8,
    page_name: []const u8,
    step: []const u8,
    window: []const u8,
) ![]const u8 {
    const gpa = init.arena.allocator();
    const repo = try std.Io.Dir.cwd().realPathFileAlloc(init.io, ".", gpa);
    const file = try std.fmt.allocPrint(gpa, "{s}-{s}.png", .{ page_name, step });
    const png = try std.fs.path.join(gpa, &.{ repo, check_dir, file });
    const profile = try std.fs.path.join(gpa, &.{ repo, firefox_profile });
    const url = try std.fmt.allocPrint(gpa, "file://{s}/{s}/index.html#{s}", .{
        repo, page_dir, step,
    });
    std.Io.Dir.cwd().deleteFile(init.io, png) catch |err| switch (err) {
        error.FileNotFound => {},
        else => return err,
    };
    if (@import("builtin").os.tag != .windows) {
        try std.posix.setrlimit(.CORE, .{ .cur = 0, .max = 0 });
    }
    var environ = try init.environ_map.clone(gpa);
    try environ.put("MOZ_CRASHREPORTER_DISABLE", "1");
    const ran = try std.process.run(gpa, init.io, .{
        .argv = &.{
            "timeout",    "-k",           "5",         "45",    "/usr/bin/firefox.real",
            "--headless", "--no-remote",  "--profile", profile, "--window-size",
            window,       "--screenshot", png,         url,
        },
        .environ_map = &environ,
    });
    const img = image.file.read_png(init.io, gpa, png) catch |err| {
        std.debug.print("step {s}: no screenshot ({t}), firefox {any}: {s}\n", .{
            step, err, ran.term, shell.tail(ran.stderr, 3),
        });
        return error.Failed;
    };
    if (blank(img)) {
        std.debug.print("step {s}: the page stays empty, a script error: {s}\n", .{ step, png });
        return error.Failed;
    }
    return png;
}

// one color all over: review.js stopped before it drew
fn blank(img: image.Rgba) bool {
    for (std.mem.bytesAsSlice([4]u8, img.px)) |px| {
        if (!std.mem.eql(u8, &px, img.px[0..4])) return false;
    }
    return true;
}

fn kept_name(source: []const u8) ?[]const u8 {
    return if (std.mem.startsWith(u8, source, kept_prefix)) source[kept_prefix.len..] else null;
}

// a strip's or clip's file name: the source's, a folder of numbers by the folder's
fn base_name(source: []const u8) []const u8 {
    const name = std.fs.path.basename(source);
    for ([_][]const u8{ Picture.png_end, Sound.wav_end }) |end| {
        if (std.mem.endsWith(u8, name, end)) return name[0 .. name.len - end.len];
    }
    return name;
}

fn given(text: []const u8) ?[]const u8 {
    return if (text.len == 0) null else text;
}

fn sound_text(gpa: std.mem.Allocator, lufs: ?f32, text: []const u8) !?[]const u8 {
    const loudness = lufs orelse return given(text);
    if (text.len == 0) return try std.fmt.allocPrint(gpa, "{d:.1} lufs", .{loudness});
    return try std.fmt.allocPrint(gpa, "{s} · {d:.1} lufs", .{ text, loudness });
}

fn html_of(gpa: std.mem.Allocator, spec: Spec, steps: []const StepJson) ![]const u8 {
    const options: std.json.Stringify.Options = .{ .emit_null_optional_fields = false };
    const says = "const title = {s};\nconst chapters = {s};\nconst questions = {s};\n";
    const script = try std.fmt.allocPrint(gpa, says, .{
        try std.json.Stringify.valueAlloc(gpa, spec.title, options),
        try std.json.Stringify.valueAlloc(gpa, spec.chapters, options),
        try std.json.Stringify.valueAlloc(gpa, steps, options),
    });
    return std.mem.concat(gpa, u8, &.{
        "<!doctype html><html><head><meta charset=\"utf-8\"><link rel=\"stylesheet\" ",
        "href=\"review.css\"></head><body><script>\n",
        // a text that holds </script> would end the script
        try std.mem.replaceOwned(u8, gpa, script, "</", "<\\/"),
        "</script><script src=\"review.js\"></script></body></html>\n",
    });
}

const testing = std.testing;

const TestPage = struct {
    arena: std.heap.ArenaAllocator,
    tmp: testing.TmpDir,
    report: Report,

    fn init(self: *TestPage) !void {
        self.arena = .init(testing.allocator);
        self.tmp = testing.tmpDir(.{});
        self.report = .{ .gpa = self.arena.allocator(), .spec_path = "spec" };
        try self.tmp.dir.createDirPath(testing.io, "cap");
        try self.tmp.dir.createDirPath(testing.io, "page/strips");
    }

    fn deinit(self: *TestPage) void {
        self.tmp.cleanup();
        self.arena.deinit();
    }

    // a 12x10 frame, each px its own color
    fn write_frame(self: *TestPage, path: []const u8, blue: u8) !void {
        const gpa = self.arena.allocator();
        const img: image.Rgba = .{ .w = 12, .h = 10, .px = try gpa.alloc(u8, 12 * 10 * 4) };
        for (0..120) |i| img.px[i * 4 ..][0..4].* = .{ @intCast(i), 0, blue, 255 };
        const data = try tool_shot.encode(gpa, img);
        try self.tmp.dir.writeFile(testing.io, .{ .sub_path = path, .data = data });
    }

    fn build(self: *TestPage, text: []const u8) !struct { Page, []const StepJson } {
        const gpa = self.arena.allocator();
        self.report.errors = 0;
        self.report.text.clearRetainingCapacity();
        self.report.runs.clearRetainingCapacity();
        const files: Spec.Files = .{ .io = testing.io, .root = self.tmp.dir };
        const spec = try Spec.parse(gpa, files, &self.report, "2026-12-22-test", text);
        try testing.expectEqualStrings("", self.report.text.items);
        var page: Page = .{
            .io = testing.io,
            .gpa = gpa,
            .root = self.tmp.dir,
            .report = &self.report,
            .dir = "page",
        };
        const steps = try page.build(spec);
        return .{ page, steps };
    }
};

test "a page from its spec: series, a kept picture, sounds, one file for the same bytes" {
    var dir: TestPage = undefined;
    try dir.init();
    defer dir.deinit();
    for ([_][]const u8{ "cap/a_0.png", "cap/a_1.png", "page/strips/a.png" }, 1..) |path, blue|
        try dir.write_frame(path, @intCast(blue));
    const wav = "RIFF....WAVE" ++ @as([40]u8, @splat('.'));
    for ([_][]const u8{ "cap/x.wav", "cap/y.wav" }) |path|
        try dir.tmp.dir.writeFile(testing.io, .{ .sub_path = path, .data = wav });
    try dir.tmp.dir.writeFile(testing.io, .{ .sub_path = "cap/x.typing.json", .data = "{}" });
    const lufs = "x.wav lufs=-20.0\ny.wav lufs=-17.5\n";
    try dir.tmp.dir.writeFile(testing.io, .{ .sub_path = "cap/lufs.txt", .data = lufs });
    const page, const steps = try dir.build(
        \\title t
        \\step one
        \\look here
        \\pane before | kept/a.png
        \\pane now | cap/a from 1 | new
        \\tab still | frames 1
        \\tab again | frames 1 | ms 50 | zoom 2
        \\step two
        \\look listen
        \\pane old | cap/x.wav
        \\pane new | cap/y.wav
        \\
    );
    try testing.expectEqual(0, dir.report.errors);
    try testing.expect(dir.report.has("spec:8: warning: tab : 2.5 lu between"));
    const again = steps[0].tabs[1];
    try testing.expectEqualStrings("strips/a.png", again.panes[0].src.?);
    try testing.expectEqualStrings("strips/a-2.png", again.panes[1].src.?);
    try testing.expectEqualStrings("new", again.panes[1].text.?);
    try testing.expectEqual(.{ [2]u32{ 12, 10 }, 1, 50, 500, 2 }, .{
        again.cell.?, again.frames.?, again.ms.?, again.hold.?, again.zoom.?,
    });
    const sound = steps[1].tabs[0].panes[0];
    try testing.expectEqualStrings("clips/x.wav", sound.audio.?);
    try testing.expectEqualStrings("clips/x.typing.json", sound.typing.?);
    try testing.expectEqualStrings("-20.0 lufs", sound.text.?);
    try testing.expectEqual(5, page.files.count());
}

test "a chapter's first strips get a still, a strip its clip, the check starts at the overview" {
    var dir: TestPage = undefined;
    try dir.init();
    defer dir.deinit();
    const gpa = dir.arena.allocator();
    const captures = [_][]const u8{ "cap/a_0.png", "cap/a_1.png", "cap/b_0.png", "cap/b_1.png" };
    for (captures, 1..) |path, blue| try dir.write_frame(path, @intCast(blue * 50));
    // 1000 bytes a second, 600 ms
    var wav = ("RIFF....WAVE" ++ @as([632]u8, @splat('.'))).*;
    std.mem.writeInt(u32, wav[28..32], 1000, .little);
    try dir.tmp.dir.writeFile(testing.io, .{ .sub_path = "cap/hit.wav", .data = &wav });
    const page, const steps = try dir.build(
        \\title t
        \\chapter one | what
        \\step light
        \\look here
        \\pane one | cap/a
        \\pane two | cap/b sound cap/hit.wav | loud
        \\step heavy
        \\look here
        \\hold 0
        \\pane first | cap/a sound cap/hit.wav
        \\pane two | cap/b
        \\
    );
    try testing.expectEqual(0, dir.report.errors);
    const light = steps[0].tabs[0].panes;
    try testing.expectEqualStrings("strips/a-still.png", light[0].still.?);
    try testing.expectEqual(null, light[0].audio);
    try testing.expectEqualStrings("clips/hit.wav", light[1].audio.?);
    try testing.expectEqualStrings("strips/b.png", light[1].src.?);
    const heavy = steps[1].tabs[0].panes;
    try testing.expectEqual(null, heavy[0].still);
    try testing.expect(dir.report.has("its clip is 600 ms, the strip's loop 566"));
    try testing.expect(dir.report.has("spec:10: warning: pane first: its clip is 600 ms"));
    try testing.expectEqual(5, page.files.count());
    const names = try middle_frames(gpa, steps);
    for ([_][]const u8{ "overview", "1.1.1.2", "1.2.1.2" }, names) |want, name|
        try testing.expectEqualStrings(want, name);
}

test "the overview's pictures come from the first step that shows every set" {
    var dir: TestPage = undefined;
    try dir.init();
    defer dir.deinit();
    for ([_][]const u8{ "cap/a_0.png", "cap/b_0.png" }, 1..) |path, blue|
        try dir.write_frame(path, @intCast(blue * 100));
    _, const steps = try dir.build(
        \\title t
        \\chapter one | what
        \\set a one | rule
        \\set b two | rule
        \\step lesson
        \\look here
        \\pane one | cap/a
        \\step both
        \\look here
        \\pane one | cap/a
        \\pane two | cap/b
        \\
    );
    try testing.expectEqual(0, dir.report.errors);
    try testing.expectEqual(null, steps[0].tabs[0].panes[0].still);
    for (steps[1].tabs[0].panes) |pane| try testing.expect(pane.still != null);
}

test "a cover step gives the overview's pictures before an earlier step that shows every set" {
    var dir: TestPage = undefined;
    try dir.init();
    defer dir.deinit();
    try dir.write_frame("cap/a_0.png", 100);
    _, const steps = try dir.build(
        \\title t
        \\chapter one | what
        \\set a one | rule
        \\step lesson
        \\look here
        \\pane one | cap/a
        \\step fight
        \\cover 1
        \\look here
        \\pane one | cap/a
        \\
    );
    try testing.expectEqual(0, dir.report.errors);
    try testing.expectEqual(null, steps[0].tabs[0].panes[0].still);
    try testing.expect(steps[1].tabs[0].panes[0].still != null);
}

test "a board: sounds of any loudness in one step, never the overview's picture" {
    var dir: TestPage = undefined;
    try dir.init();
    defer dir.deinit();
    try dir.write_frame("cap/a_0.png", 100);
    const page, const steps = try dir.build(
        \\title t
        \\chapter one | what
        \\set a one | rule
        \\step every sound
        \\board 1
        \\look here
        \\pane swing / one / 1 | snd/x.wav
        \\pane hit / one / 1 | snd/x.wav
        \\step fight
        \\look here
        \\pane one | cap/a
    );
    _ = page;
    try testing.expectEqual(1, steps[0].tabs[0].board.?);
    try testing.expectEqualStrings("hit / one / 1", steps[0].tabs[0].panes[1].label);
    try testing.expectEqual(null, steps[1].tabs[0].board);
    try testing.expect(steps[1].tabs[0].panes[0].still != null);
}

test "a tab's panes share their frames, a faint change is a warning" {
    var dir: TestPage = undefined;
    try dir.init();
    defer dir.deinit();
    for ([_][]const u8{ "cap/a_0.png", "cap/a_1.png", "cap/b_0.png" }) |path|
        try dir.write_frame(path, 1);
    const head = "title t\nstep s\nlook l\npane before | cap/a\npane now | cap/b\n";
    _ = try dir.build(head);
    try testing.expect(dir.report.has("spec:5: pane now: 1 frames of 12x10, 1 a row"));
    _ = try dir.build(head ++ "frames 1\n");
    try testing.expectEqual(0, dir.report.errors);
    try testing.expect(dir.report.has("spec:2: warning: tab : before and now are pixel identical"));
    _ = try dir.build("title t\nstep s\nlook l\npane before | cap/a\npane now | cap/b.wav\n");
    try testing.expect(dir.report.has("spec:5: a step shows pictures or sounds"));
}

test "a text cannot end the page's script" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const spec: Spec = .{
        .name = "",
        .title = "a \"b\" </script>",
        .chapters = &.{},
        .steps = &.{},
    };
    const html = try html_of(arena.allocator(), spec, &.{});
    try testing.expect(std.mem.indexOf(u8, html, "\"a \\\"b\\\" <\\/script>\"") != null);
}

test {
    testing.refAllDecls(@This());
}
