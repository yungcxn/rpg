//! the states a walk reaches, level by level over every core, in the order one core finds them

const std = @import("std");

// a walk asks again for free cores after so many levels or states
const levels_a_round = 256;
const states_a_round = 1 << 14;

// threads at work over all walks: a level takes what cores are free, never more
var busy: std.atomic.Value(usize) = .init(1);

fn take_cores(wanted: usize) usize {
    var now = busy.load(.monotonic);
    while (true) {
        const got = @min(wanted, cores() -| now);
        now = busy.cmpxchgWeak(now, now + got, .monotonic, .monotonic) orelse return got;
    }
}

fn give_cores(count: usize) void {
    _ = busy.fetchSub(count, .monotonic);
}

/// `run(*Job) void` of every job, side by side: a walk whose levels are narrow fills one core
pub fn each(gpa: std.mem.Allocator, jobs: anytype, comptime run: anytype) !void {
    const Side = struct {
        fn work(all: @TypeOf(jobs), next: *std.atomic.Value(usize)) void {
            while (true) {
                const at = next.fetchAdd(1, .monotonic);
                if (at >= all.len) return;
                run(&all[at]);
            }
        }
        fn work_beside(all: @TypeOf(jobs), next: *std.atomic.Value(usize)) void {
            work(all, next);
            give_cores(1);
        }
    };
    var next: std.atomic.Value(usize) = .init(0);
    const handles = try gpa.alloc(std.Thread, take_cores(jobs.len -| 1));
    defer gpa.free(handles);
    for (handles) |*handle|
        handle.* = try std.Thread.spawn(.{}, Side.work_beside, .{ jobs, &next });
    Side.work(jobs, &next);
    for (handles) |handle| handle.join();
}

/// `Key`: what tells two states apart. `Visitor`: one a thread, what it counts stays with it; its
/// visit(*Visitor, *Finds, *const State, part) hands every state one step on to finds.add, a
/// state's steps in `parts` that any thread takes
pub fn Of(comptime State: type, comptime Key: type, comptime Visitor: type) type {
    return struct {
        const Self = @This();
        const Words = Packed(Key);
        pub const Seen = std.HashMapUnmanaged(Words, void, Mixed, 50);
        const Mixed = struct {
            pub fn hash(_: Mixed, words: Words) u64 {
                return mix(&words);
            }
            pub fn eql(_: Mixed, a: Words, b: Words) bool {
                return std.mem.eql(u64, &a, &b);
            }
        };

        seen: Seen = .empty,
        states: std.ArrayList(State) = .empty,

        pub fn deinit(self: *Self, gpa: std.mem.Allocator) void {
            self.seen.deinit(gpa);
            self.states.deinit(gpa);
        }

        pub fn start(self: *Self, gpa: std.mem.Allocator, key: Key, state: *const State) !void {
            const entry = try self.seen.getOrPut(gpa, pack(key));
            if (!entry.found_existing) try self.states.append(gpa, state.*);
        }

        /// what one state led to, in its order
        pub const Finds = struct {
            gpa: std.mem.Allocator,
            seen: *const Seen,
            // of this thread's level: the same find again is dropped here
            mine: Seen = .empty,
            // the last finds by their hash: most steps of a state end where another one did
            recent: [recent_len]Words = @splat(@splat(0)),
            found: std.ArrayList(Found) = .empty,
            parent: u32 = 0,

            const recent_len = 1 << 12;
            const Found = struct { parent: u32, words: Words, state: State };

            pub fn add(finds: *Finds, key: Key, state: *const State) !void {
                const words = pack(key);
                const hash = mix(&words);
                const last = &finds.recent[@as(usize, @intCast(hash >> 40)) % recent_len];
                if (std.mem.eql(u64, last, &words)) return;
                last.* = words;
                if (finds.seen.contains(words)) return;
                const entry = try finds.mine.getOrPut(finds.gpa, words);
                if (entry.found_existing) return;
                const found: Found = .{ .parent = finds.parent, .words = words, .state = state.* };
                try finds.found.append(finds.gpa, found);
            }
        };

        // what the threads of a walk work on: a level at a time, a part of a state a turn
        const Round = struct {
            states: []const State = &.{},
            next: std.atomic.Value(u32) = .init(0),
            // counts up as a level is laid out, the helpers wait for it
            level: std.atomic.Value(u32) = .init(0),
            over: bool = false,
            done: std.atomic.Value(usize) = .init(0),
        };

        const Thread = struct {
            visitor: *Visitor,
            finds: Finds,
            result: anyerror!void = {},

            fn run(self: *Thread, round: *Round) void {
                self.visit_all(round) catch |err| {
                    self.result = err;
                };
            }

            fn visit_all(self: *Thread, round: *Round) !void {
                while (true) {
                    const at = round.next.fetchAdd(1, .monotonic);
                    if (at >= round.states.len * Visitor.parts) return;
                    self.finds.parent = at;
                    const state = &round.states[at / Visitor.parts];
                    try self.visitor.visit(&self.finds, state, at % Visitor.parts);
                }
            }

            // started once a round: narrow levels take less time than starting a thread does
            fn help(self: *Thread, round: *Round) void {
                var level: u32 = 0;
                while (true) {
                    while (round.level.load(.acquire) == level) std.Thread.yield() catch {};
                    level += 1;
                    if (round.over) return;
                    self.run(round);
                    _ = round.done.fetchAdd(1, .release);
                }
            }
        };

        /// walks on until no state is new; a visitor a thread
        pub fn walk(
            self: *Self,
            gpa: std.mem.Allocator,
            visitors: []Visitor,
            most_states: usize,
        ) !void {
            const threads = try gpa.alloc(Thread, visitors.len);
            defer gpa.free(threads);
            for (threads, visitors) |*thread, *visitor|
                thread.* = .{ .visitor = visitor, .finds = .{ .gpa = gpa, .seen = &self.seen } };
            defer for (threads) |*thread| {
                thread.finds.mine.deinit(gpa);
                thread.finds.found.deinit(gpa);
            };
            const handles = try gpa.alloc(std.Thread, visitors.len);
            defer gpa.free(handles);
            var done: usize = 0;
            while (done < self.states.items.len)
                done = try self.walk_round(gpa, threads, handles, done, most_states);
        }

        // some levels on the cores free as it starts, given back after them; the states done
        fn walk_round(
            self: *Self,
            gpa: std.mem.Allocator,
            threads: []Thread,
            handles: []std.Thread,
            from: usize,
            most_states: usize,
        ) !usize {
            const helpers = take_cores(threads.len - 1);
            defer give_cores(helpers);
            var round: Round = .{};
            var started: usize = 0;
            defer {
                round.over = true;
                _ = round.level.fetchAdd(1, .release);
                for (handles[0..started]) |handle| handle.join();
            }
            for (threads[1..][0..helpers], handles[0..helpers]) |*thread, *handle| {
                handle.* = try std.Thread.spawn(.{}, Thread.help, .{ thread, &round });
                started += 1;
            }
            const at_work = threads[0 .. helpers + 1];
            var done = from;
            for (0..levels_a_round) |_| {
                if (done == self.states.items.len or done - from > states_a_round) break;
                round.states = self.states.items[done..];
                round.next.store(0, .monotonic);
                round.done.store(0, .monotonic);
                _ = round.level.fetchAdd(1, .release);
                at_work[0].run(&round);
                while (round.done.load(.acquire) < helpers) std.Thread.yield() catch {};
                for (at_work) |*thread| try thread.result;
                done = self.states.items.len;
                try self.merge(gpa, at_work);
                if (self.states.items.len > most_states) return error.StateSpaceTooBig;
            }
            return done;
        }

        // the threads' finds by the state that led there: the order of a walk on one core
        fn merge(self: *Self, gpa: std.mem.Allocator, threads: []Thread) !void {
            var at: [64]usize = @splat(0);
            std.debug.assert(threads.len <= at.len);
            while (true) {
                var first: ?usize = null;
                var parent: u32 = std.math.maxInt(u32);
                for (threads, 0..) |*thread, which| {
                    if (at[which] >= thread.finds.found.items.len) continue;
                    const next = thread.finds.found.items[at[which]].parent;
                    if (next >= parent) continue;
                    first = which;
                    parent = next;
                }
                const items = threads[first orelse break].finds.found.items;
                while (at[first.?] < items.len and items[at[first.?]].parent == parent) {
                    const found = &items[at[first.?]];
                    at[first.?] += 1;
                    if ((try self.seen.getOrPut(gpa, found.words)).found_existing) continue;
                    try self.states.append(gpa, found.state);
                }
            }
            for (threads) |*thread| {
                thread.finds.mine.clearRetainingCapacity();
                thread.finds.found.clearRetainingCapacity();
            }
        }
    };
}

/// as many visitors as cores
pub fn cores() usize {
    return @min(64, std.Thread.getCpuCount() catch 1);
}

/// a key's fields without the gaps between them: two keys are one when their words are
pub fn Packed(comptime Key: type) type {
    return [(bits_of(Key) + 63) / 64]u64;
}

pub fn pack(key: anytype) Packed(@TypeOf(key)) {
    var words: Packed(@TypeOf(key)) = @splat(0);
    put(&words, 0, key);
    return words;
}

fn bits_of(comptime T: type) comptime_int {
    @setEvalBranchQuota(100_000);
    return switch (@typeInfo(T)) {
        .void => 0,
        .bool => 1,
        .int => |int| int.bits,
        .@"enum" => bits_of(@typeInfo(T).@"enum".tag_type),
        .optional => |optional| 1 + bits_of(optional.child),
        .array => |array| array.len * bits_of(array.child),
        .vector => |vector| vector.len * bits_of(vector.child),
        .@"struct" => sum: {
            var bits = 0;
            for (std.meta.fieldNames(T)) |name| bits += bits_of(@FieldType(T, name));
            break :sum bits;
        },
        else => @compileError("no key is made of " ++ @typeName(T)),
    };
}

inline fn put(words: []u64, comptime at: comptime_int, value: anytype) void {
    const T = @TypeOf(value);
    switch (@typeInfo(T)) {
        .void => {},
        .bool => put(words, at, @intFromBool(value)),
        .int => |int| {
            const plain: u64 = @as(@Int(.unsigned, int.bits), @bitCast(value));
            const shift = at % 64;
            words[at / 64] |= plain << shift;
            if (shift + int.bits > 64) words[at / 64 + 1] |= plain >> (64 - shift);
        },
        .@"enum" => put(words, at, @backingInt(value)),
        // the bits of a null stay 0, whatever its place held
        .optional => if (value) |held| {
            put(words, at, @as(u1, 1));
            put(words, at + 1, held);
        },
        .array => |array| inline for (0..array.len) |i|
            put(words, at + i * bits_of(array.child), value[i]),
        .vector => |vector| inline for (0..vector.len) |i|
            put(words, at + i * bits_of(vector.child), value[i]),
        .@"struct" => {
            comptime var next = at;
            inline for (comptime std.meta.fieldNames(T)) |name| {
                put(words, next, @field(value, name));
                next += bits_of(@FieldType(T, name));
            }
        },
        else => @compileError("no key is made of " ++ @typeName(T)),
    }
}

/// of a key: the same on every run
pub fn hash_of(key: anytype) u64 {
    return mix(&pack(key));
}

fn mix(words: []const u64) u64 {
    var hash: u64 = 0x9e3779b97f4a7c15;
    for (words) |word| {
        const wide = @as(u128, hash ^ word) * 0xd6e8feb86659fd93;
        hash = @as(u64, @truncate(wide)) ^ @as(u64, @truncate(wide >> 64)) ^ 0x2545f4914f6cdd1d;
    }
    return hash;
}

test "walk frontier: a packed key tells every field apart, over the words' edges too" {
    const Way = enum(u3) { a, b, g = 6 };
    const Sample = struct {
        low: u60,
        way: Way,
        signed: i8,
        maybe: ?u5,
        pair: [2]bool,
        side: @Vector(2, i16),
    };
    const base: Sample = .{
        .low = 0,
        .way = .a,
        .signed = 0,
        .maybe = null,
        .pair = .{ false, false },
        .side = .{ 0, 0 },
    };
    var others: [12]Sample = @splat(base);
    others[0].low = 1 << 59;
    others[1].way = .b;
    others[2].way = .g;
    others[3].signed = -1;
    others[4].signed = 1;
    others[5].maybe = 0;
    others[6].maybe = 31;
    others[7].pair[0] = true;
    others[8].pair[1] = true;
    others[9].side[0] = -1;
    others[10].side[1] = 1;
    others[11].side[1] = std.math.minInt(i16);
    try std.testing.expectEqual(2, pack(base).len);
    for (others, 0..) |other, i| {
        try std.testing.expect(!std.mem.eql(u64, &pack(base), &pack(other)));
        for (others[0..i]) |before|
            try std.testing.expect(!std.mem.eql(u64, &pack(before), &pack(other)));
    }
}

test "walk frontier: every job is run once, the cores are free again" {
    const Job = struct {
        runs: usize = 0,
        fn run(job: *@This()) void {
            job.runs += 1;
        }
    };
    var jobs: [100]Job = @splat(.{});
    try each(std.testing.allocator, @as([]Job, &jobs), Job.run);
    for (jobs) |job| try std.testing.expectEqual(1, job.runs);
    try std.testing.expectEqual(1, busy.load(.monotonic));
}

test "walk frontier: over many threads the states come in one core's order" {
    const Count = struct {
        steps: usize = 0,

        const Reached = Of(u32, u32, @This());
        const limit = 50_000;
        pub const parts = 2;

        pub fn visit(self: *@This(), finds: *Reached.Finds, state: *const u32, part: u32) !void {
            const steps = [_]u32{ state.* * 3 + 1, state.* / 2, state.* + 7, state.* ^ 5 };
            for (steps[part * 2 ..][0..2]) |next| {
                self.steps += 1;
                if (next < limit) try finds.add(next, &next);
            }
        }
    };
    const gpa = std.testing.allocator;
    var orders: [2]std.ArrayList(u32) = @splat(.empty);
    defer for (&orders) |*order| order.deinit(gpa);
    for (&orders, [_]usize{ 1, 7 }) |*order, count| {
        var frontier: Count.Reached = .{};
        defer frontier.deinit(gpa);
        const first: u32 = 1;
        try frontier.start(gpa, first, &first);
        var visitors: [7]Count = @splat(.{});
        try frontier.walk(gpa, visitors[0..count], Count.limit);
        var steps: usize = 0;
        for (visitors) |visitor| steps += visitor.steps;
        try std.testing.expectEqual(4 * frontier.states.items.len, steps);
        try order.appendSlice(gpa, frontier.states.items);
    }
    try std.testing.expect(orders[0].items.len > 10_000);
    try std.testing.expectEqualSlices(u32, orders[0].items, orders[1].items);
}
