// debt: slow runtimes as tech debt. Budgets per command prefix in agent/budgets.txt; a run
// over its budget updates its line in agent/debt.txt in place, a new line also gets a log
// entry (agent/tools/log.zig). Used by gate.zig and hook.zig.
// usage: zig run agent/tools/debt.zig -- <seconds> <command...>
const std = @import("std");
const Io = std.Io;
const log = @import("log.zig");
const heavy = @import("heavy.zig");

pub const debt_path = "agent/debt.txt";
pub const budgets_path = "agent/budgets.txt";
const default_budget = 30.0;

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    if (args.len < 3) {
        std.debug.print("usage: debt <seconds> <command...>\n", .{});
        std.process.exit(2);
    }
    const secs = try std.fmt.parseFloat(f64, args[1]);
    const cmd = try std.mem.join(arena, " ", args[2..]);
    try check(init.io, arena, Io.Dir.cwd(), cmd, secs);
}

pub const Budget = struct {
    key: []const u8,
    secs: f64,
    named: bool = true,
    compound: bool = false,
};

/// The first budget line whose prefix starts the command; `*` matches all, its key is the
/// command's first three words.
pub fn budget_for(budgets: []const u8, cmd: []const u8) Budget {
    var lines = std.mem.splitScalar(u8, budgets, '\n');
    while (lines.next()) |line| {
        const sp = std.mem.indexOfScalar(u8, line, ' ') orelse continue;
        const secs = std.fmt.parseFloat(f64, line[0..sp]) catch continue;
        const prefix = line[sp + 1 ..];
        if (std.mem.eql(u8, prefix, "*"))
            return .{ .key = first_words(cmd, 3), .secs = secs, .named = false };
        if (std.mem.startsWith(u8, cmd, prefix)) return .{ .key = prefix, .secs = secs };
    }
    return .{ .key = first_words(cmd, 3), .secs = default_budget, .named = false };
}

/// A compound command (lines, &&, ;, |) is judged by its part with a named budget, the
/// largest if several match; with none it is no debt (check skips it: which part was slow?).
pub fn budget_for_compound(budgets: []const u8, cmd: []const u8) Budget {
    var best: ?Budget = null;
    var first: ?[]const u8 = null;
    var count: usize = 0;
    var lines = std.mem.splitScalar(u8, cmd, '\n');
    while (lines.next()) |line| {
        var parts = std.mem.tokenizeAny(u8, line, "&;|");
        while (parts.next()) |part| {
            const c = unwrap(part);
            if (c.len == 0 or std.mem.startsWith(u8, c, "cd ")) continue;
            if (first == null) first = c;
            count += 1;
            const b = budget_for(budgets, c);
            if (b.named and (best == null or b.secs > best.?.secs)) best = b;
        }
    }
    var b = best orelse budget_for(budgets, first orelse cmd);
    b.compound = count > 1;
    return b;
}

/// A shell loop runs its body many times on purpose, flock waits on the lanes' shared lock
/// (playbooks/lanes.txt): either total is no single runtime.
fn looped(cmd: []const u8) bool {
    for (heavy.lock_names ++ .{heavy.tool_path}) |slot|
        if (std.mem.indexOf(u8, cmd, slot) != null) return true;
    var lines = std.mem.splitScalar(u8, cmd, '\n');
    while (lines.next()) |line| {
        var parts = std.mem.tokenizeAny(u8, line, "&;|");
        while (parts.next()) |part| {
            const c = unwrap(part);
            for ([_][]const u8{ "for ", "while ", "until ", "flock " }) |kw|
                if (std.mem.startsWith(u8, c, kw)) return true;
        }
    }
    return false;
}

/// The command inside `time`, `timeout <n>`, `(` wrappers.
fn unwrap(part: []const u8) []const u8 {
    var c = std.mem.trim(u8, part, " \t()");
    while (true) {
        if (std.mem.startsWith(u8, c, "time ")) {
            c = std.mem.trimStart(u8, c[5..], " (");
        } else if (std.mem.startsWith(u8, c, "timeout ")) {
            const rest = std.mem.trimStart(u8, c[8..], " ");
            const end = std.mem.indexOfScalar(u8, rest, ' ') orelse return c;
            c = std.mem.trimStart(u8, rest[end..], " ");
        } else return c;
    }
}

fn first_words(s: []const u8, n: usize) []const u8 {
    var seen: usize = 0;
    for (s, 0..) |c, i| if (c == ' ') {
        seen += 1;
        if (seen == n) return s[0..i];
    };
    return s;
}

/// Drops leading `cd <dir> &&` parts so the command itself is matched.
pub fn core(cmd: []const u8) []const u8 {
    var c = std.mem.trim(u8, cmd, " \n");
    while (std.mem.startsWith(u8, c, "cd ")) {
        const amp = std.mem.indexOf(u8, c, "&&") orelse break;
        c = std.mem.trimStart(u8, c[amp + 2 ..], " ");
    }
    return c;
}

/// Notes the command as debt when it ran over its budget.
pub fn check(io: Io, gpa: std.mem.Allocator, root: Io.Dir, cmd: []const u8, secs: f64) !void {
    if (looped(cmd) or lane(io, root)) return;
    const budgets = root.readFileAlloc(io, budgets_path, gpa, .unlimited) catch "";
    const b = budget_for_compound(budgets, cmd);
    if (secs <= b.secs or (b.compound and !b.named)) return;
    try note(io, gpa, root, b.key, secs, b.secs);
}

// a lane worktree (playbooks/lanes.txt): .git is a file there; its timings wait on the
// shared lock and it takes no log ids
fn lane(io: Io, root: Io.Dir) bool {
    const st = root.statFile(io, ".git", .{}) catch return false;
    return st.kind == .file;
}

pub fn note(
    io: Io,
    gpa: std.mem.Allocator,
    root: Io.Dir,
    key: []const u8,
    secs: f64,
    budget: f64,
) !void {
    const date = log.today(io);
    const text = root.readFileAlloc(io, debt_path, gpa, .unlimited) catch "";
    const head = try std.fmt.allocPrint(gpa, "- slow {s}:", .{key});
    const line = try std.fmt.allocPrint(gpa, "{s} {d:.1}s, budget {d:.0}s ({s})", .{
        head, secs, budget, &date,
    });
    const updated, const fresh = try replace_line(gpa, text, head, line);
    try root.writeFile(io, .{ .sub_path = debt_path, .data = updated });
    if (!fresh) return;
    const body_format = "done:\n- noted as debt: slow {s}\n  {d:.1}s, budget {d:.0}s ({s})\n";
    const body = try std.fmt.allocPrint(gpa, body_format, .{ key, secs, budget, &date });
    const title = try std.fmt.allocPrint(gpa, "debt: slow {s}", .{key});
    _ = try log.add(io, gpa, root, &date, title, body);
}

/// The text with the line starting with `head` swapped for `line`, or `line` appended;
/// true when it was appended.
fn replace_line(
    gpa: std.mem.Allocator,
    text: []const u8,
    head: []const u8,
    line: []const u8,
) !struct { []const u8, bool } {
    var out: std.ArrayList(u8) = .empty;
    var found = false;
    var lines = std.mem.splitScalar(u8, std.mem.trimEnd(u8, text, "\n"), '\n');
    var first = true;
    while (lines.next()) |l| {
        if (!first) try out.append(gpa, '\n');
        first = false;
        if (!found and std.mem.startsWith(u8, l, head)) {
            try out.appendSlice(gpa, line);
            // a note after the date stays
            const close = std.mem.indexOfScalar(u8, l, ')');
            if (close) |c| try out.appendSlice(gpa, l[c + 1 ..]);
            found = true;
        } else try out.appendSlice(gpa, l);
    }
    if (!found) {
        if (out.items.len != 0) try out.append(gpa, '\n');
        try out.appendSlice(gpa, line);
    }
    try out.append(gpa, '\n');
    return .{ out.items, !found };
}

test "budget: first matching prefix, star keys on three words, cd stripped" {
    const b = "x\n20 zig build test\n10 zig build\n30 *\n";
    try std.testing.expectEqualStrings("zig build test", budget_for(b, "zig build test -Dx").key);
    try std.testing.expectEqual(10, budget_for(b, "zig build check").secs);
    const star = budget_for(b, core("cd /a b && cd c && blender -b -P x.py"));
    try std.testing.expectEqualStrings("blender -b -P", star.key);
    try std.testing.expectEqual(30, star.secs);
}

test "compound commands: the part with a named budget decides" {
    const b = "20 zig build test\n10 zig fmt\n30 *\n";
    const cmd = "python3 -I - <<'X'\nprint(1)\nX\nzig fmt x; zig build test 2>&1 | tail";
    const c = budget_for_compound(b, cmd);
    try std.testing.expectEqualStrings("zig build test", c.key);
    const python = budget_for_compound(b, "python3 -I - x");
    try std.testing.expectEqualStrings("python3 -I -", python.key);
    const wrapped = "sed -i x f && time (timeout 600 zig build test 2>&1 | head)";
    try std.testing.expectEqualStrings("zig build test", budget_for_compound(b, wrapped).key);
}

test "an unnamed compound command is no debt, a named part still is" {
    const b = "20 zig build test\n30 *\n";
    const unnamed = budget_for_compound(b, "make a && ls; sleep 99");
    try std.testing.expect(unnamed.compound and !unnamed.named);
    try std.testing.expect(!budget_for_compound(b, "sleep 99").compound);
    const named = budget_for_compound(b, "ls; zig build test");
    try std.testing.expect(named.compound and named.named);
}

test "a call under the shared lock is never timed" {
    try std.testing.expect(looped("nice -n5 sh -c 'flock -w 9 /tmp/rpg-heavy.lock zig build'"));
    try std.testing.expect(looped("cd /x && L=/tmp/rpg-heavy.lock; exec 9>$L"));
    try std.testing.expect(looped("L=/tmp/rpg-heavy-3.lock; exec 9>$L"));
    try std.testing.expect(looped("zig run agent/tools/heavy.zig -- --gpu zig build"));
    try std.testing.expect(looped("exec 9>/tmp/rpg-gpu.lock"));
}

test "loops are not judged as one command" {
    try std.testing.expect(looped("cd /x && for i in 1 2; do zig build; done"));
    try std.testing.expect(!looped("zig build test 2>&1 | grep for"));
    try std.testing.expect(looped("flock /tmp/rpg-heavy.lock zig build"));
}

test "a slow command updates its debt line in place and logs only the first time" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const io = std.testing.io;
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    try tmp.dir.createDirPath(io, "agent");
    try tmp.dir.writeFile(io, .{ .sub_path = budgets_path, .data = "5 zig build\n" });
    try tmp.dir.writeFile(io, .{ .sub_path = debt_path, .data = "debt:\n- other\n" });
    try check(io, gpa, tmp.dir, "zig build", 4);
    try check(io, gpa, tmp.dir, "cd /x && zig build", 9);
    const noted = try tmp.dir.readFileAlloc(io, debt_path, gpa, .unlimited);
    const with_note = try std.mem.replaceOwned(u8, gpa, noted, ")\n", "); why\n");
    try tmp.dir.writeFile(io, .{ .sub_path = debt_path, .data = with_note });
    try check(io, gpa, tmp.dir, "zig build", 7.2);
    const debt = try tmp.dir.readFileAlloc(io, debt_path, gpa, .unlimited);
    const date = log.today(io);
    const want_fmt = "debt:\n- other\n- slow zig build: 7.2s, budget 5s ({s}); why\n";
    const want = try std.fmt.allocPrint(gpa, want_fmt, .{&date});
    try std.testing.expectEqualStrings(want, debt);
    const index = try tmp.dir.readFileAlloc(io, log.index_path, gpa, .unlimited);
    try std.testing.expectEqual(1, std.mem.count(u8, index, "\n"));
}

test {
    std.testing.refAllDecls(@This());
}
