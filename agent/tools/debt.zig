//! debt: slow runtimes noted as tech debt against per command budgets

// debt: slow runtimes as tech debt. Budgets per command prefix in agent/budgets.json; a run
// over its budget updates its entry in agent/debt.json (work.zig types) in place. Used by
// gate.zig and hook.zig.
// usage: zig run agent/tools/debt.zig -- <seconds> <command...>
const std = @import("std");
const Io = std.Io;
const heavy = @import("heavy.zig");
const work = @import("work.zig");

const BudgetLine = work.BudgetLine;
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
pub fn budget_for(budgets: []const BudgetLine, cmd: []const u8) Budget {
    for (budgets) |line| {
        const secs: f64 = @floatFromInt(line.secs);
        if (std.mem.eql(u8, line.prefix, "*"))
            return .{ .key = first_words(cmd, 3), .secs = secs, .named = false };
        if (std.mem.startsWith(u8, cmd, line.prefix)) return .{ .key = line.prefix, .secs = secs };
    }
    return .{ .key = first_words(cmd, 3), .secs = default_budget, .named = false };
}

/// A compound command (lines, &&, ;, |) is judged by its part with a named budget, the
/// largest if several match; with none it is no debt (check skips it: which part was slow?).
pub fn budget_for_compound(budgets: []const BudgetLine, cmd: []const u8) Budget {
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
    const budgets = work.load(work.Budgets, io, gpa, root, work.budgets_path) catch
        work.Budgets{};
    const b = budget_for_compound(budgets.budgets, cmd);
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
    const debt = work.load(work.Debt, io, gpa, root, work.debt_path) catch work.Debt{};
    const at = try work.now(io, gpa);
    var entries: std.ArrayList(work.DebtEntry) = .empty;
    try entries.appendSlice(gpa, debt.entries);
    for (entries.items) |*e| {
        const cmd = e.cmd orelse continue;
        if (!std.mem.eql(u8, cmd, key)) continue;
        e.at = at;
        e.secs = secs;
        e.budget = budget;
        break;
    } else try entries.append(gpa, .{ .at = at, .secs = secs, .budget = budget, .cmd = key });
    const text = try work.render(gpa, work.Debt{ .entries = entries.items });
    try root.writeFile(io, .{ .sub_path = work.debt_path, .data = text });
}

test "budget: first matching prefix, star keys on three words, cd stripped" {
    const b: []const BudgetLine = &.{
        .{ .prefix = "zig build test", .secs = 20 },
        .{ .prefix = "zig build", .secs = 10 },
        .{ .prefix = "*", .secs = 30 },
    };
    try std.testing.expectEqualStrings("zig build test", budget_for(b, "zig build test -Dx").key);
    try std.testing.expectEqual(10, budget_for(b, "zig build check").secs);
    const star = budget_for(b, core("cd /a b && cd c && blender -b -P x.py"));
    try std.testing.expectEqualStrings("blender -b -P", star.key);
    try std.testing.expectEqual(30, star.secs);
}

test "compound commands: the part with a named budget decides" {
    const b: []const BudgetLine = &.{
        .{ .prefix = "zig build test", .secs = 20 },
        .{ .prefix = "zig fmt", .secs = 10 },
        .{ .prefix = "*", .secs = 30 },
    };
    const cmd = "python3 -I - <<'X'\nprint(1)\nX\nzig fmt x; zig build test 2>&1 | tail";
    const c = budget_for_compound(b, cmd);
    try std.testing.expectEqualStrings("zig build test", c.key);
    const python = budget_for_compound(b, "python3 -I - x");
    try std.testing.expectEqualStrings("python3 -I -", python.key);
    const wrapped = "sed -i x f && time (timeout 600 zig build test 2>&1 | head)";
    try std.testing.expectEqualStrings("zig build test", budget_for_compound(b, wrapped).key);
}

test "an unnamed compound command is no debt, a named part still is" {
    const b: []const BudgetLine = &.{
        .{ .prefix = "zig build test", .secs = 20 },
        .{ .prefix = "*", .secs = 30 },
    };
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

test "a slow command updates its debt entry in place" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const io = std.testing.io;
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    try tmp.dir.createDirPath(io, "agent");
    const budgets = try work.render(gpa, work.Budgets{ .budgets = &.{
        .{ .prefix = "zig build", .secs = 5 },
    } });
    try tmp.dir.writeFile(io, .{ .sub_path = work.budgets_path, .data = budgets });
    const other = try work.render(gpa, work.Debt{ .entries = &.{
        .{ .at = "2026-12-01 10:00", .what = "other" },
    } });
    try tmp.dir.writeFile(io, .{ .sub_path = work.debt_path, .data = other });
    try check(io, gpa, tmp.dir, "zig build", 4);
    try check(io, gpa, tmp.dir, "cd /x && zig build", 9);
    try check(io, gpa, tmp.dir, "zig build", 7.2);
    const debt = try work.load(work.Debt, io, gpa, tmp.dir, work.debt_path);
    try std.testing.expectEqual(2, debt.entries.len);
    try std.testing.expectEqualStrings("other", debt.entries[0].what.?);
    try std.testing.expectEqualStrings("zig build", debt.entries[1].cmd.?);
    try std.testing.expectEqual(7.2, debt.entries[1].secs.?);
    try std.testing.expectEqual(5, debt.entries[1].budget.?);
}

test {
    std.testing.refAllDecls(@This());
}
