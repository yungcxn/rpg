//! hot: memcpy, math calls and integer divides the player release's code compiles to, ratcheted

const std = @import("std");
const shell = @import("shell.zig");
const Ratchet = @import("Ratchet.zig");

const usage =
    \\usage: zig run agent/tool/hot.zig [-- --lower | --list]
    \\  builds the player release optimized (zig build install -Ddev=false
    \\  -Doptimize=ReleaseFast) into .zig-cache/hot and reads its disassembly with source lines
    \\  (objdump -d -l --inlines): each call or tail jump to memcpy, memset, memmove, a compiler_rt
    \\  or std.math routine, each integer divide and rep string op, at the innermost repo line it
    \\  comes from (std code inlined into a repo line counts there); the lines per kind, file and
    \\  function ratchet against agent/tool/hot/allow.txt (kb/perf.txt levers)
    \\  --lower: writes the allow-list counts down to the hits left (never up)
    \\  --list: prints every hit line (file:line: kind in function, the copied bytes)
    \\
;

const build = "zig build install -Ddev=false -Doptimize=ReleaseFast -p .zig-cache/hot/zig-out";
const exe_path = ".zig-cache/hot/rpg";
const allow_path = "agent/tool/hot/allow.txt";
const disassemble = "objdump -d -l --inlines --no-show-raw-insn -M intel " ++ exe_path;
// the repo files a hit is put on: below these, relative to the repo root
const scanned = "src/";
const inlines_most = 64;
// a memcpy's byte count is the mov into its third argument a few instructions before the call
const size_lookback = 6;

pub fn main(init: std.process.Init) !void {
    run(init) catch |err| return shell.end(err, usage);
}

fn run(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    if (shell.asks_help(args)) return error.Help;
    var lower = false;
    var list = false;
    for (args[1..]) |arg| {
        if (std.mem.eql(u8, arg, "--lower")) {
            lower = true;
        } else if (std.mem.eql(u8, arg, "--list")) {
            list = true;
        } else return error.Usage;
    }

    const built = try shell.run(io, arena, build);
    if (!built.ok) {
        var lines = std.mem.splitScalar(u8, built.out, '\n');
        while (lines.next()) |line| {
            if (std.mem.indexOf(u8, line, "error:") != null) std.debug.print("{s}\n", .{line});
        }
        std.debug.print("hot: {s} failed\n", .{build});
        return error.Failed;
    }
    const dumped = try shell.run(io, arena, disassemble);
    if (!dumped.ok) {
        std.debug.print("{s}\nhot: {s} failed\n", .{ shell.tail(dumped.out, 5), disassemble });
        return error.Failed;
    }

    const cwd = try std.process.currentPathAlloc(io, arena);
    const root = try std.fmt.allocPrint(arena, "{s}/", .{cwd});
    const hits = try scan(arena, root, dumped.out);

    var buf: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writerStreaming(io, &buf);
    const out = &stdout.interface;
    if (list) for (hits) |hit| try out.print("{s}\n", .{hit.text});
    const ratchet = try Ratchet.load(io, arena, allow_path, "hot.zig");
    const fails = try ratchet.check(arena, out, hits, lower);
    if (lower) try ratchet.write_lowered(io, arena, hits);
    try out.flush();
    if (fails != 0) return error.Failed;
}

// a source line and the function it sits in
const Place = struct { file: []const u8, line: []const u8, function: []const u8 };

// one hit per kind, repo line and function (an unrolled or duplicated site counts once), keyed
// for the ratchet by kind, file and function
fn scan(arena: std.mem.Allocator, root: []const u8, dump: []const u8) ![]Ratchet.Hit {
    var hits: std.ArrayList(Ratchet.Hit) = .empty;
    var seen: std.StringHashMapUnmanaged(void) = .empty;
    var function: []const u8 = "";
    var innermost: ?Place = null;
    var inlines: [inlines_most]Place = undefined;
    var inline_count: usize = 0;
    // an inlined by line after an instruction starts the next instruction's chain
    var chain_open = false;
    var recent: [size_lookback][]const u8 = @splat("");
    var recent_at: usize = 0;

    var lines = std.mem.splitScalar(u8, dump, '\n');
    while (lines.next()) |line| {
        if (line.len == 0) continue;
        if (std.mem.startsWith(u8, line, "inlined by ")) {
            if (!chain_open) inline_count = 0;
            chain_open = true;
            if (inline_count == inlines_most) return error.InlineChainTooDeep;
            inlines[inline_count] = inlined_by(line["inlined by ".len..]) orelse continue;
            inline_count += 1;
        } else if (line[0] == '/') {
            innermost = located(line, function);
            inline_count = 0;
            chain_open = true;
        } else if (line[0] == ' ') {
            chain_open = false;
            const tab = std.mem.indexOfScalar(u8, line, '\t') orelse continue;
            const instruction = line[tab + 1 ..];
            defer {
                recent[recent_at] = instruction;
                recent_at = (recent_at + 1) % size_lookback;
            }
            const kind = try kind_of(arena, instruction) orelse continue;
            const place = repo_place(root, innermost, inlines[0..inline_count]) orelse continue;
            const name = try plain_name(arena, place.function);
            const id = try std.fmt.allocPrint(arena, "{s} {s}:{s} {s}", .{
                kind, place.file, place.line, name,
            });
            if ((try seen.getOrPut(arena, id)).found_existing) continue;
            const bytes = if (is_memory(kind)) copied_bytes(recent, recent_at) else null;
            const text = if (bytes) |count|
                try std.fmt.allocPrint(arena, "{s}:{s}: {s} in {s}, {s} B", .{
                    place.file, place.line, kind, name, count,
                })
            else
                try std.fmt.allocPrint(arena, "{s}:{s}: {s} in {s}", .{
                    place.file, place.line, kind, name,
                });
            const key = try std.fmt.allocPrint(arena, "{s} {s} {s}", .{ kind, place.file, name });
            try hits.append(arena, .{ .key = key, .text = text });
        } else if (std.mem.endsWith(u8, line, "():")) {
            function = line[0 .. line.len - "():".len];
        } else if (std.mem.endsWith(u8, line, ">:")) {
            const open = std.mem.indexOfScalar(u8, line, '<') orelse continue;
            function = line[open + 1 .. line.len - ">:".len];
            innermost = null;
            inline_count = 0;
        }
    }
    return hits.items;
}

// "/abs/file.zig:31" or "/abs/file.zig:31 (discriminator 2)"
fn located(line: []const u8, function: []const u8) ?Place {
    const spot = line[0 .. std.mem.indexOfScalar(u8, line, ' ') orelse line.len];
    const colon = std.mem.lastIndexOfScalar(u8, spot, ':') orelse return null;
    return .{ .file = spot[0..colon], .line = spot[colon + 1 ..], .function = function };
}

// "/abs/file.zig:138 (view.scene.sprites)", a discriminator maybe between: the caller's line
fn inlined_by(rest: []const u8) ?Place {
    const open = std.mem.lastIndexOfScalar(u8, rest, '(') orelse return null;
    if (!std.mem.endsWith(u8, rest, ")")) return null;
    return located(rest, rest[open + 1 .. rest.len - 1]);
}

// the innermost place below the scanned repo folder, outward along the inline chain
fn repo_place(root: []const u8, innermost: ?Place, inlines: []const Place) ?Place {
    if (innermost) |place| if (in_repo(root, place)) |found| return found;
    for (inlines) |place| if (in_repo(root, place)) |found| return found;
    return null;
}

fn in_repo(root: []const u8, place: Place) ?Place {
    if (!std.mem.startsWith(u8, place.file, root)) return null;
    const file = place.file[root.len..];
    if (!std.mem.startsWith(u8, file, scanned)) return null;
    return .{ .file = file, .line = place.line, .function = place.function };
}

const memory_kinds = [_][]const u8{ "memcpy", "memset", "memmove" };
// compiler_rt's names for its memory routines
const memory_names = [_][2][]const u8{
    .{ "memcpyFast", "memcpy" }, .{ "fastMemset", "memset" }, .{ "memmoveFast", "memmove" },
};

fn is_memory(kind: []const u8) bool {
    for (memory_kinds) |name| if (std.mem.eql(u8, kind, name)) return true;
    return false;
}

// the hit kind of an instruction: a divide, a rep string op, or the routine a call or tail
// jump reaches (memcpy, sinf, atan2); null for everything else
fn kind_of(arena: std.mem.Allocator, instruction: []const u8) !?[]const u8 {
    const end = std.mem.indexOfAny(u8, instruction, " \t") orelse instruction.len;
    const mnemonic = instruction[0..end];
    if (std.mem.eql(u8, mnemonic, "div") or std.mem.eql(u8, mnemonic, "idiv")) return "div";
    if (std.mem.startsWith(u8, instruction, "rep stos")) return "rep_stos";
    if (std.mem.startsWith(u8, instruction, "rep movs")) return "rep_movs";
    if (!std.mem.eql(u8, mnemonic, "call") and !std.mem.eql(u8, mnemonic, "jmp")) return null;

    const open = std.mem.indexOfScalar(u8, instruction, '<') orelse return null;
    const close = std.mem.lastIndexOfScalar(u8, instruction, '>') orelse return null;
    const target = instruction[open + 1 .. close];
    // a jump inside a function names its own symbol plus an offset
    if (std.mem.indexOfScalar(u8, target, '+') != null) return null;
    const symbol = if (std.mem.endsWith(u8, target, "@plt"))
        target[0 .. target.len - "@plt".len]
    else
        target;
    for (memory_kinds) |name| if (std.mem.eql(u8, symbol, name)) return name;
    const routine = std.mem.startsWith(u8, symbol, "compiler_rt.") or
        std.mem.startsWith(u8, symbol, "math.");
    if (!routine) return null;
    const leaf = symbol[(std.mem.lastIndexOfScalar(u8, symbol, '.') orelse 0) + 1 ..];
    for (memory_names) |pair| if (std.mem.eql(u8, leaf, pair[0])) return pair[1];
    return try plain_name(arena, leaf);
}

// the immediate moved into edx or rdx (a memory routine's length) shortly before the call
fn copied_bytes(recent: [size_lookback][]const u8, next: usize) ?[]const u8 {
    for (0..size_lookback) |back| {
        const instruction = recent[(next + size_lookback - 1 - back) % size_lookback];
        for ([_][]const u8{ "mov    edx,", "mov    rdx," }) |prefix| {
            if (!std.mem.startsWith(u8, instruction, prefix)) continue;
            const value = instruction[prefix.len..];
            if (value.len == 0 or !std.ascii.isDigit(value[0])) return null;
            return value;
        }
    }
    return null;
}

// a symbol without generic arguments and the numbers zig appends (__func_712, __anon_566449),
// so keys stay put across builds: particle.Pool(...).emit is particle.Pool.emit
fn plain_name(arena: std.mem.Allocator, symbol: []const u8) ![]const u8 {
    var name: std.ArrayList(u8) = .empty;
    var depth: usize = 0;
    for (symbol) |char| switch (char) {
        '(' => depth += 1,
        ')' => depth -|= 1,
        else => if (depth == 0) try name.append(arena, char),
    };
    var segments = std.mem.splitScalar(u8, name.items, '.');
    var plain: std.ArrayList(u8) = .empty;
    while (segments.next()) |segment| {
        var kept = std.mem.trimEnd(u8, segment, "0123456789");
        kept = if (kept.len < segment.len and std.mem.endsWith(u8, kept, "_"))
            kept[0 .. kept.len - 1]
        else
            segment;
        if (std.mem.endsWith(u8, kept, "__func")) kept = kept[0 .. kept.len - "__func".len];
        if (plain.items.len > 0) try plain.append(arena, '.');
        try plain.appendSlice(arena, kept);
    }
    return plain.items;
}

test "plain names drop generic arguments and zig's numbers" {
    var state: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer state.deinit();
    const arena = state.allocator();
    const pool = "particle.Pool(fx.particle.kind.Id,.{ .values = .{ ... } },160).emit";
    try std.testing.expectEqualStrings("particle.Pool.emit", try plain_name(arena, pool));
    const thread = "Thread.PosixThreadImpl.spawn__func_712.Instance.entryFn";
    try std.testing.expectEqualStrings(
        "Thread.PosixThreadImpl.spawn.Instance.entryFn",
        try plain_name(arena, thread),
    );
    try std.testing.expectEqualStrings("__anon", try plain_name(arena, "__anon_566449"));
    try std.testing.expectEqualStrings("vec2", try plain_name(arena, "vec2"));
}

test "kinds: divides, rep ops, memory and math routines; jumps inside a function are none" {
    var state: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer state.deinit();
    const arena = state.allocator();
    const expect = std.testing.expectEqualStrings;
    try expect("div", (try kind_of(arena, "div    ecx")).?);
    try expect("div", (try kind_of(arena, "idiv   r8")).?);
    try std.testing.expectEqual(null, try kind_of(arena, "vdivss xmm0,xmm0,xmm1"));
    try expect("rep_stos", (try kind_of(arena, "rep stos QWORD PTR es:[rdi],rax")).?);
    try expect("memcpy", (try kind_of(arena, "call   24676 <compiler_rt.memcpy.memcpyFast>")).?);
    try expect("memset", (try kind_of(arena, "jmp    24676 <compiler_rt.fastMemset>")).?);
    try expect("memmove", (try kind_of(arena, "call   2467 <memmove@plt>")).?);
    try expect("sincosf", (try kind_of(arena, "call   2467 <compiler_rt.sincos.sincosf>")).?);
    try expect("atan2", (try kind_of(arena, "call   2467 <math.atan2.atan2__func_1170>")).?);
    try std.testing.expectEqual(null, try kind_of(arena, "jmp    23f1 <view.scene.sprites+0x62>"));
    try std.testing.expectEqual(null, try kind_of(arena, "call   2467 <vkCmdDraw@plt>"));
}

test "a hit lands on the innermost repo line, std code inlined into it counts there" {
    var state: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer state.deinit();
    const arena = state.allocator();
    const dump =
        "0000000002323000 <view.scene.sprites>:\n" ++
        "view.world.leaf.leaves():\n" ++
        "/r/src/game/view/world/leaf.zig:31\n" ++
        "inlined by /r/src/game/view/scene.zig:138 (view.scene.sprites)\n" ++
        " 23f14d5:\tcall   2467 <compiler_rt.fmod.fmodf>\n" ++
        "inlined by /r/src/game/view/scene.zig:138 (view.scene.sprites)\n" ++
        " 23f14da:\tcall   2467 <compiler_rt.fmod.fmodf>\n" ++
        "/z/lib/std/Io/Writer.zig:627\n" ++
        "inlined by /r/src/engine/dump.zig:33 (dump.write__func_1165)\n" ++
        "inlined by /r/src/game/Session.zig:139 (Session.keep)\n" ++
        " 23a039e:\tmov    edx,0x40\n" ++
        " 23a03a1:\tcall   2467690 <compiler_rt.memcpy.memcpyFast>\n" ++
        "/z/lib/std/mem.zig:10\n" ++
        " 23a03b0:\tdiv    rcx\n" ++
        "/r/tool/image/png.zig:183\n" ++
        " 23a03c0:\tcall   2467690 <compiler_rt.memcpy.memcpyFast>\n";
    const hits = try scan(arena, "/r/", dump);
    try std.testing.expectEqual(2, hits.len);
    try std.testing.expectEqualStrings("fmodf src/game/view/world/leaf.zig " ++
        "view.world.leaf.leaves", hits[0].key);
    try std.testing.expectEqualStrings("src/game/view/world/leaf.zig:31: fmodf in " ++
        "view.world.leaf.leaves", hits[0].text);
    try std.testing.expectEqualStrings("memcpy src/engine/dump.zig dump.write", hits[1].key);
    const memcpy_text = "src/engine/dump.zig:33: memcpy in dump.write, 0x40 B";
    try std.testing.expectEqualStrings(memcpy_text, hits[1].text);
}
