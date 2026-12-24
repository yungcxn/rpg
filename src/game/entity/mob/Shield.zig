//! the shield over a mob: its own way cracks it, three and it is hot, then any blow splits it

const std = @import("std");

const Shield = @This();

pub const hot_at = 3;
// a mob whose shield is not hot keeps this much hp whatever strikes or drains it
const sliver = 1;

/// what happened to it last, the bigger news of one tick last: a blow landed, a blow stopped at
/// the sliver, a crack, the end
const News = enum { none, struck, glint, cracked, split };

cracks: u2 = 0,
news: News = .none,
/// ticks since the news, held at its top
ago: u8 = std.math.maxInt(u8),

pub fn hot(self: Shield) bool {
    return self.cracks == hot_at;
}

/// the mob fought in its own way: a crack more
pub fn crack(self: *Shield) void {
    if (self.hot()) return;
    self.cracks += 1;
    self.tell(.cracked);
}

/// nothing is left to crack it with: any blow ends it at once
pub fn heat(self: *Shield) void {
    if (self.hot()) return;
    self.cracks = hot_at;
    self.tell(.cracked);
}

/// the hp left of `hp` once a blow of `damage` landed: all gone under a hot shield
pub fn struck(self: *Shield, hp: u16, damage: u16) u16 {
    if (damage == 0) return hp;
    if (self.hot()) {
        self.tell(.split);
        return 0;
    }
    self.tell(if (hp == sliver) .glint else .struck);
    return @max(sliver, hp -| damage);
}

/// a blow that does not go in, whatever hp is left
pub fn glint(self: *Shield) void {
    self.tell(.glint);
}

/// the hp left of `hp` once `amount` drained away (poison, a burn): no blow, so no news but its end
pub fn drained(self: *Shield, hp: u16, amount: u16) u16 {
    if (!self.hot()) return @max(@min(hp, sliver), hp -| amount);
    if (amount >= hp) self.tell(.split);
    return hp -| amount;
}

pub fn tick(self: *Shield) void {
    self.ago +|= 1;
}

/// the news is from this tick, or from after the last one
pub fn fresh(self: Shield, news: News) bool {
    return self.news == news and self.ago == 0;
}

fn tell(self: *Shield, news: News) void {
    if (self.ago == 0 and @backingInt(self.news) > @backingInt(news)) return;
    self.news = news;
    self.ago = 0;
}

test "blows and drains stop at the sliver until three cracks, then the lightest blow ends it" {
    const t = std.testing;
    for ([_]u16{ 1, 2, 40, 1000 }) |full| for ([_]u16{ 1, 39, 40, std.math.maxInt(u16) }) |harm| {
        var shield: Shield = .{};
        for (0..hot_at) |cracks| {
            try t.expectEqual(cracks, shield.cracks);
            try t.expectEqual(@max(1, full -| harm), shield.struck(full, harm));
            try t.expectEqual(@max(1, full -| harm), shield.drained(full, harm));
            shield.crack();
        }
        try t.expect(shield.hot());
        try t.expectEqual(full -| harm, shield.drained(full, harm));
        try t.expectEqual(0, shield.struck(full, 1));
        try t.expect(shield.fresh(.split));
    };
}

test "a blow of no harm tells nothing and ends nothing, a crack past hot is none" {
    const t = std.testing;
    var shield: Shield = .{};
    try t.expectEqual(20, shield.struck(20, 0));
    try t.expectEqual(News.none, shield.news);
    for (0..hot_at + 2) |_| shield.crack();
    try t.expectEqual(hot_at, shield.cracks);
    try t.expectEqual(20, shield.struck(20, 0));
}

test "one tick keeps its biggest news, a later tick takes any" {
    const t = std.testing;
    var shield: Shield = .{};
    shield.crack();
    _ = shield.struck(20, 5);
    try t.expect(shield.fresh(.cracked));
    shield.tick();
    try t.expect(!shield.fresh(.cracked));
    _ = shield.struck(20, 5);
    try t.expect(shield.fresh(.struck));
    _ = shield.struck(1, 5);
    try t.expect(shield.fresh(.glint));
}
