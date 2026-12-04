// log: the worklog as one line per entry (agent/log.txt) plus one detail file per entry
// (agent/log/<id>.txt, id = <date>-<n>, n counts the entries of that day).
// usage (from the project root):
//   zig run agent/tools/log.zig -- add <title...> < body.txt
//   zig run agent/tools/log.zig -- migrate <old worklog.md>...
const std = @import("std");
const Io = std.Io;

pub const index_path = "agent/log.txt";
pub const detail_dir = "agent/log";

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    if (args.len < 3) usage();
    const root = Io.Dir.cwd();
    if (std.mem.eql(u8, args[1], "add")) {
        var buf: [4096]u8 = undefined;
        var in = Io.File.stdin().reader(io, &buf);
        const body = try in.interface.allocRemaining(arena, .unlimited);
        const title = try std.mem.join(arena, " ", args[2..]);
        const id = add(io, arena, root, &today(io), title, body) catch |e| switch (e) {
            error.TitleTooLong => {
                std.debug.print("title too long: the index line must fit {d} cols\n", .{max_cols});
                std.process.exit(1);
            },
            else => return e,
        };
        std.debug.print("{s}\n", .{id});
    } else if (std.mem.eql(u8, args[1], "migrate")) {
        for (args[2..]) |path| {
            const md = try root.readFileAlloc(io, path, arena, .unlimited);
            std.debug.print("{s}: {d} entries\n", .{ path, try migrate(io, arena, root, md) });
        }
    } else usage();
}

fn usage() noreturn {
    std.debug.print("usage: log add <title...> < body | log migrate <worklog.md>...\n", .{});
    std.process.exit(2);
}

pub fn today(io: Io) [10]u8 {
    const secs: u64 = @intCast(Io.Clock.real.now(io).toSeconds());
    const day = std.time.epoch.EpochSeconds{ .secs = secs };
    const yd = day.getEpochDay().calculateYearDay();
    const md = yd.calculateMonthDay();
    var out: [10]u8 = undefined;
    _ = std.fmt.bufPrint(&out, "{d:0>4}-{d:0>2}-{d:0>2}", .{
        yd.year, md.month.numeric(), @as(u8, md.day_index) + 1,
    }) catch unreachable;
    return out;
}

// the index line obeys the docs' column cap (linecap)
const max_cols = 100;

/// Writes the detail file and appends the index line; returns the entry id.
pub fn add(
    io: Io,
    gpa: std.mem.Allocator,
    root: Io.Dir,
    date: []const u8,
    title: []const u8,
    body: []const u8,
) ![]const u8 {
    const index = root.readFileAlloc(io, index_path, gpa, .unlimited) catch |e| switch (e) {
        error.FileNotFound => "",
        else => return e,
    };
    // one past the highest number of the day (an entry taken out leaves a gap, no clash)
    var n: usize = 1;
    var lines = std.mem.splitScalar(u8, index, '\n');
    while (lines.next()) |l| {
        if (!std.mem.startsWith(u8, l, date) or l.len <= date.len or l[date.len] != '-') continue;
        const rest = l[date.len + 1 ..];
        const end = std.mem.indexOfScalar(u8, rest, ' ') orelse rest.len;
        const k = std.fmt.parseInt(usize, rest[0..end], 10) catch continue;
        n = @max(n, k + 1);
    }
    const id = try std.fmt.allocPrint(gpa, "{s}-{d}", .{ date, n });
    if (id.len + 1 + title.len > max_cols) return error.TitleTooLong;
    const detail = try std.fmt.allocPrint(gpa, detail_dir ++ "/{s}.txt", .{id});
    try root.createDirPath(io, detail_dir);
    const text = std.mem.trim(u8, body, "\n");
    const with_nl = try std.fmt.allocPrint(gpa, "{s}\n", .{text});
    try root.writeFile(io, .{ .sub_path = detail, .data = with_nl });
    const sep = if (index.len == 0 or index[index.len - 1] == '\n') "" else "\n";
    const line = try std.fmt.allocPrint(gpa, "{s}{s}{s} {s}\n", .{ index, sep, id, title });
    try root.writeFile(io, .{ .sub_path = index_path, .data = line });
    return id;
}

/// Splits a markdown worklog at its `## [date] title` lines into entries; an entry without a
/// date takes the one before it. Backticks are dropped.
pub fn migrate(io: Io, gpa: std.mem.Allocator, root: Io.Dir, md: []const u8) !usize {
    var date: []const u8 = "0000-00-00";
    var title: ?[]const u8 = null;
    var body: std.ArrayList(u8) = .empty;
    var count: usize = 0;
    var lines = std.mem.splitScalar(u8, md, '\n');
    while (true) {
        const next = lines.next();
        const header = if (next) |l| std.mem.startsWith(u8, l, "## ") else true;
        if (header) {
            if (title) |t| {
                _ = try add(io, gpa, root, date, try plain(gpa, t), try plain(gpa, body.items));
                count += 1;
            }
            const l = next orelse break;
            var rest = l[3..];
            if (is_date(rest)) {
                date = rest[0..10];
                rest = std.mem.trimStart(u8, rest[10..], " ");
            }
            title = rest;
            body.clearRetainingCapacity();
        } else if (title != null) {
            try body.appendSlice(gpa, next.?);
            try body.append(gpa, '\n');
        }
    }
    return count;
}

fn is_date(s: []const u8) bool {
    if (s.len < 10) return false;
    for (s[0..10], 0..) |c, i| {
        const want_dash = i == 4 or i == 7;
        if (want_dash != (c == '-')) return false;
        if (!want_dash and !std.ascii.isDigit(c)) return false;
    }
    return true;
}

fn plain(gpa: std.mem.Allocator, s: []const u8) ![]const u8 {
    return std.mem.replaceOwned(u8, gpa, s, "`", "");
}

test "migrate splits entries, numbers them per day, dated ones keep the date before" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const io = std.testing.io;
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const md =
        \\# worklog
        \\
        \\## 2026-11-28 setup `a`
        \\done:
        \\- x
        \\
        \\## no date
        \\why: y
        \\## 2026-11-29 next
        \\done: z
    ;
    try std.testing.expectEqual(3, try migrate(io, gpa, tmp.dir, md));
    const index = try tmp.dir.readFileAlloc(io, index_path, gpa, .unlimited);
    try std.testing.expectEqualStrings(
        "2026-11-28-1 setup a\n2026-11-28-2 no date\n2026-11-29-1 next\n",
        index,
    );
    const d = try tmp.dir.readFileAlloc(io, detail_dir ++ "/2026-11-28-1.txt", gpa, .unlimited);
    try std.testing.expectEqualStrings("done:\n- x\n", d);
}

test "a title past the column cap is refused before anything is written" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const io = std.testing.io;
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const long: [88]u8 = @splat('x');
    const refused = add(io, gpa, tmp.dir, "2026-12-03", &long, "b");
    try std.testing.expectError(error.TitleTooLong, refused);
    try std.testing.expectError(error.FileNotFound, tmp.dir.access(io, index_path, .{}));
    _ = try add(io, gpa, tmp.dir, "2026-12-03", long[0..87], "b");
}

test "a gap in a day's numbers never gives a used id" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const io = std.testing.io;
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try tmp.dir.createDirPath(io, "agent");
    const index = "2026-12-02-1 a\n2026-12-02-3 c\n";
    try tmp.dir.writeFile(io, .{ .sub_path = index_path, .data = index });
    const id = try add(io, arena.allocator(), tmp.dir, "2026-12-02", "d", "x");
    try std.testing.expectEqualStrings("2026-12-02-4", id);
}

test "today is a date" {
    try std.testing.expect(is_date(&today(std.testing.io)));
}

test {
    std.testing.refAllDecls(@This());
}
