//! release: the player release (-Ddev=false) builds and holds no symbol of a dev file

const std = @import("std");
const elf = std.elf;
const shell = @import("shell.zig");

const usage =
    \\usage: zig run agent/tool/release.zig
    \\  builds the player release (zig build install -Ddev=false, debug: what analysis reaches,
    \\  nothing inlined away) into .zig-cache/release and fails on a symbol of a dev file:
    \\  src/game/dev/, src/engine/dev/ or the state dump (kb/design/code.txt dev mode)
    \\
;

const build = "zig build install -Ddev=false -p .zig-cache/release/zig-out";
const exe_path = ".zig-cache/release/rpg";
const engine_dev_dir = "src/engine/dev";
// game files are named by their path below src/game, each engine file by its own name
const game_dev_prefix = "dev.";
const dump_prefix = "dump.";
const shown_most = 20;
const exe_bytes_most = 1 << 30;
const sections_most = 128;

pub fn main(init: std.process.Init) !void {
    run(init) catch |err| return shell.end(err, usage);
}

fn run(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    if (shell.asks_help(args)) return error.Help;
    if (args.len > 1) return error.Usage;

    const built = try shell.run(io, arena, build);
    if (!built.ok) {
        var lines = std.mem.splitScalar(u8, built.out, '\n');
        while (lines.next()) |line| {
            if (std.mem.indexOf(u8, line, "error:") != null) std.debug.print("{s}\n", .{line});
        }
        std.debug.print("release: {s} failed\n", .{build});
        return error.Failed;
    }

    const root = std.Io.Dir.cwd();
    const prefixes = try dev_prefixes(io, arena, root);
    const exe = try root.readFileAlloc(io, exe_path, arena, .limited(exe_bytes_most));
    var found: usize = 0;
    var symbols = try Symbols.init(exe);
    while (try symbols.next()) |name| {
        if (!has_prefix(name, prefixes)) continue;
        if (found < shown_most) std.debug.print("{s}\n", .{name});
        found += 1;
    }
    if (found > 0) {
        std.debug.print("release: {d} symbols of dev files in {s}\n", .{ found, exe_path });
        return error.Failed;
    }
}

// the symbol name prefixes of dev code: the game's dev folder, each engine dev file, the dump
fn dev_prefixes(io: std.Io, arena: std.mem.Allocator, root: std.Io.Dir) ![]const []const u8 {
    var prefixes: std.ArrayList([]const u8) = .empty;
    try prefixes.appendSlice(arena, &.{ game_dev_prefix, dump_prefix });
    var dir = try root.openDir(io, engine_dev_dir, .{ .iterate = true });
    defer dir.close(io);
    var entries = dir.iterate();
    while (try entries.next(io)) |entry| {
        if (entry.kind != .file or !std.mem.endsWith(u8, entry.name, ".zig")) continue;
        const stem = entry.name[0 .. entry.name.len - ".zig".len];
        try prefixes.append(arena, try std.fmt.allocPrint(arena, "{s}.", .{stem}));
    }
    return prefixes.items;
}

fn has_prefix(name: []const u8, prefixes: []const []const u8) bool {
    for (prefixes) |prefix| if (std.mem.startsWith(u8, name, prefix)) return true;
    return false;
}

// the names in a 64 bit little endian elf file's symbol table
const Symbols = struct {
    table: []const u8,
    names: []const u8,
    at: usize = 0,

    fn init(file: []const u8) !Symbols {
        var reader: std.Io.Reader = .fixed(file);
        const header = try elf.Header.read(&reader);
        if (!header.is_64 or header.endian != .little) return error.NotElf64Little;
        var buf: [sections_most]elf.Elf64_Shdr = undefined;
        var sections: std.ArrayList(elf.Elf64_Shdr) = .initBuffer(&buf);
        var headers = header.iterateSectionHeadersBuffer(file);
        while (try headers.next()) |section| try sections.appendBounded(section);
        for (sections.items) |section| {
            if (section.sh_type != @backingInt(elf.SHT.SYMTAB)) continue;
            const names = sections.items[section.sh_link];
            return .{
                .table = file[section.sh_offset..][0..section.sh_size],
                .names = file[names.sh_offset..][0..names.sh_size],
            };
        }
        return error.NoSymbolTable;
    }

    fn next(self: *Symbols) !?[]const u8 {
        const size = @sizeOf(elf.Elf64_Sym);
        if (self.at + size > self.table.len) return null;
        const symbol = std.mem.bytesToValue(elf.Elf64_Sym, self.table[self.at..][0..size]);
        self.at += size;
        if (symbol.st_name >= self.names.len) return error.BadSymbolName;
        return std.mem.sliceTo(self.names[symbol.st_name..], 0);
    }
};

test "dev prefixes match a dev file's symbols, never a name that only starts alike" {
    const prefixes = [_][]const u8{ game_dev_prefix, dump_prefix, "golden." };
    try std.testing.expect(has_prefix("dev.Control.cmd_mob", &prefixes));
    try std.testing.expect(has_prefix("dump.read_record__func_12", &prefixes));
    try std.testing.expect(has_prefix("golden.replay", &prefixes));
    try std.testing.expect(!has_prefix("device.open", &prefixes));
    try std.testing.expect(!has_prefix("debug.dumpStackTrace", &prefixes));
    try std.testing.expect(!has_prefix("Session.frame", &prefixes));
}
