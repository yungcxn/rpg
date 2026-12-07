//! the item enum alone: the world places items without the item table

pub const Item = enum(u8) {
    lantern,
    apple,
    soda,
    moon_ring,
    plated_ring,
    blood_ring,
    animal_ring,
    spark_scroll,
    burst_scroll,
    scare_em,
    slowheal,
    ragebait,
};
