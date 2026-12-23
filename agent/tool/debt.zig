//! debt: slow runtimes noted as tech debt against per command budgets

const std = @import("std");
const store = @import("store.zig");
const hold = @import("session/hold.zig");
const shell = @import("shell.zig");

const usage =
    \\usage: zig run agent/tool/debt.zig -- <seconds> <command...>
    \\  notes a run over its budget (agent/budgets.json, per command prefix) in agent/debt.json,
    \\  updating its entry in place (shortcut entries are written by hand); gate and hook call it
    \\
;

pub const path = "agent/debt.json";
pub const budgets_path = "agent/budgets.json";

/// a slow run (cmd, secs, budget) or a shortcut (what, note)
pub const Entry = struct {
    at: []const u8,
    secs: ?f64 = null,
    budget: ?f64 = null,
    cmd: ?[]const u8 = null,
    what: ?[]const u8 = null,
    note: []const u8 = "",
};
pub const Entries = struct { entries: []const Entry = &.{} };

pub const BudgetLine = struct { prefix: []const u8, secs: u32 };
pub const Budgets = struct { budgets: []const BudgetLine = &.{} };

pub fn main(init: std.process.Init) !void {
    run(init) catch |err| return shell.end(err, usage);
}

fn run(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    if (shell.asks_help(args)) return error.Help;
    if (args.len < 3) return error.Usage;
    const secs = try std.fmt.parseFloat(f64, args[1]);
    const cmd = try std.mem.join(arena, " ", args[2..]);
    try check(init.io, arena, std.Io.Dir.cwd(), cmd, secs);
}

pub const Budget = struct {
    key: []const u8,
    secs: f64,
    named: bool = true,
    compound: bool = false,
};

/// the first budget line whose prefix starts the command; `*` matches all, its key is the
/// command's first three words; with no line matching (no budgets.json) nothing is debt
pub fn budget_for(budgets: []const BudgetLine, cmd: []const u8) Budget {
    for (budgets) |line| {
        const secs: f64 = @floatFromInt(line.secs);
        if (std.mem.eql(u8, line.prefix, "*"))
            return .{ .key = first_words(cmd, 3), .secs = secs, .named = false };
        if (std.mem.startsWith(u8, cmd, line.prefix)) return .{ .key = line.prefix, .secs = secs };
    }
    return .{ .key = first_words(cmd, 3), .secs = std.math.inf(f64), .named = false };
}

/// the commands of a shell line: split at lines, &&, ; and |, each unwrapped, empty ones skipped
const Parts = struct {
    lines: std.mem.SplitIterator(u8, .scalar),
    parts: ?std.mem.TokenIterator(u8, .any) = null,

    fn of(cmd: []const u8) Parts {
        return .{ .lines = std.mem.splitScalar(u8, cmd, '\n') };
    }

    fn next(self: *Parts) ?[]const u8 {
        while (true) {
            if (self.parts) |*parts| while (parts.next()) |part| {
                const command = unwrap(part);
                if (command.len > 0) return command;
            };
            const line = self.lines.next() orelse return null;
            self.parts = std.mem.tokenizeAny(u8, line, "&;|");
        }
    }
};

/// a compound command (lines, &&, ;, |) is judged by its part with a named budget, the
/// largest if several match; with none it is no debt (check skips it: which part was slow?)
pub fn budget_for_compound(budgets: []const BudgetLine, cmd: []const u8) Budget {
    var best: ?Budget = null;
    var first: ?[]const u8 = null;
    var count: usize = 0;
    var parts: Parts = .of(cmd);
    while (parts.next()) |part| {
        if (std.mem.startsWith(u8, part, "cd ")) continue;
        if (first == null) first = part;
        count += 1;
        const budget = budget_for(budgets, part);
        if (budget.named and (best == null or budget.secs > best.?.secs)) best = budget;
    }
    var budget = best orelse budget_for(budgets, first orelse cmd);
    budget.compound = count > 1;
    return budget;
}

/// a shell loop runs its body many times on purpose, flock waits on a lock: either total is no
/// single runtime
fn looped(cmd: []const u8) bool {
    var parts: Parts = .of(cmd);
    while (parts.next()) |part| {
        for ([_][]const u8{ "for ", "while ", "until ", "flock " }) |keyword|
            if (std.mem.startsWith(u8, part, keyword)) return true;
    }
    return false;
}

/// the command inside `time`, `timeout <n>`, `(` wrappers
fn unwrap(part: []const u8) []const u8 {
    var trimmed = std.mem.trim(u8, part, " \t()");
    while (true) {
        if (std.mem.startsWith(u8, trimmed, "time ")) {
            trimmed = std.mem.trimStart(u8, trimmed[5..], " (");
        } else if (std.mem.startsWith(u8, trimmed, "timeout ")) {
            const rest = std.mem.trimStart(u8, trimmed[8..], " ");
            const end = std.mem.indexOfScalar(u8, rest, ' ') orelse return trimmed;
            trimmed = std.mem.trimStart(u8, rest[end..], " ");
        } else return trimmed;
    }
}

fn first_words(text: []const u8, count: usize) []const u8 {
    var seen: usize = 0;
    for (text, 0..) |char, i| if (char == ' ') {
        seen += 1;
        if (seen == count) return text[0..i];
    };
    return text;
}

/// notes the command as debt when it ran over its budget
pub fn check(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    cmd: []const u8,
    secs: f64,
) !void {
    if (looped(cmd)) return;
    // another session shares the cpu and the gate's turn: the time is not the command's own
    if ((try hold.others(io, gpa, root, try hold.current(io, gpa))).len > 0) return;
    const budgets = store.load(Budgets, io, gpa, root, budgets_path) catch
        Budgets{};
    const budget = budget_for_compound(budgets.budgets, cmd);
    if (secs <= budget.secs or (budget.compound and !budget.named)) return;
    try note(io, gpa, root, budget.key, secs, budget.secs);
}

pub fn note(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    key: []const u8,
    secs: f64,
    budget: f64,
) !void {
    const turn = try store.lock(io, root, "debt");
    defer turn.close(io);
    const debt = store.load(Entries, io, gpa, root, path) catch Entries{};
    const at = try store.now(io, gpa);
    var entries: std.ArrayList(Entry) = .empty;
    try entries.appendSlice(gpa, debt.entries);
    for (entries.items) |*entry| {
        const cmd = entry.cmd orelse continue;
        if (!std.mem.eql(u8, cmd, key)) continue;
        entry.at = at;
        entry.secs = secs;
        entry.budget = budget;
        break;
    } else try entries.append(gpa, .{ .at = at, .secs = secs, .budget = budget, .cmd = key });
    const text = try store.render(gpa, Entries{ .entries = entries.items });
    try root.writeFile(io, .{ .sub_path = path, .data = text });
}

test "budget: first matching prefix, star keys on three words, cd stripped" {
    const b: []const BudgetLine = &.{
        .{ .prefix = "zig build test", .secs = 20 },
        .{ .prefix = "zig build", .secs = 10 },
        .{ .prefix = "*", .secs = 30 },
    };
    try std.testing.expectEqualStrings("zig build test", budget_for(b, "zig build test -Dx").key);
    try std.testing.expectEqual(10, budget_for(b, "zig build check").secs);
    const star = budget_for_compound(b, "cd /a b && cd c && blender -b -P x.py");
    try std.testing.expectEqualStrings("blender -b -P", star.key);
    try std.testing.expect(star.secs == 30 and !star.compound);
    try std.testing.expect(std.math.isInf(budget_for(&.{}, "zig build").secs));
}

test "compound commands: the part with a named budget decides" {
    const b: []const BudgetLine = &.{
        .{ .prefix = "zig build test", .secs = 20 },
        .{ .prefix = "zig fmt", .secs = 10 },
        .{ .prefix = "*", .secs = 30 },
    };
    const cmd = "python3 -I - <<'X'\nprint(1)\nX\nzig fmt x; zig build test 2>&1 | tail";
    const found = budget_for_compound(b, cmd);
    try std.testing.expectEqualStrings("zig build test", found.key);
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

test "loops are not judged as one command" {
    try std.testing.expect(looped("cd /x && for i in 1 2; do zig build; done"));
    try std.testing.expect(!looped("zig build test 2>&1 | grep for"));
    try std.testing.expect(looped("flock /tmp/x.lock zig build"));
}

test "a slow command updates its debt entry in place" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const io = std.testing.io;
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    try tmp.dir.createDirPath(io, "agent");
    const budgets = try store.render(gpa, Budgets{ .budgets = &.{
        .{ .prefix = "zig build", .secs = 5 },
    } });
    try tmp.dir.writeFile(io, .{ .sub_path = budgets_path, .data = budgets });
    const other = try store.render(gpa, Entries{ .entries = &.{
        .{ .at = "2026-12-01 10:00", .what = "other" },
    } });
    try tmp.dir.writeFile(io, .{ .sub_path = path, .data = other });
    try check(io, gpa, tmp.dir, "zig build", 4);
    try check(io, gpa, tmp.dir, "cd /x && zig build", 9);
    try check(io, gpa, tmp.dir, "zig build", 7.2);
    const debt = try store.load(Entries, io, gpa, tmp.dir, path);
    try std.testing.expectEqual(2, debt.entries.len);
    try std.testing.expectEqualStrings("other", debt.entries[0].what.?);
    try std.testing.expectEqualStrings("zig build", debt.entries[1].cmd.?);
    try std.testing.expectEqual(7.2, debt.entries[1].secs.?);
    try std.testing.expectEqual(5, debt.entries[1].budget.?);
    const text = try tmp.dir.readFileAlloc(io, path, gpa, .unlimited);
    try std.testing.expect(std.mem.indexOf(u8, text, "\"secs\": 7.2,") != null);
}

test {
    std.testing.refAllDecls(@This());
}
