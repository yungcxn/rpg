//! what lies in the way until cleared: pots and rocks are lifted and thrown, bushes cut

pub const max = 64;

pub const Object = enum(u8) {
    pot,
    rock,
    bush,

    pub fn liftable(self: Object) bool {
        return self != .bush;
    }
};
