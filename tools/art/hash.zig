//! the bakes' px noise: a u32 of a px and a seed (the drawn art rolls on it)

// not engine.Rng: a new hash would move every rolled px of the baked art (bake output stays
// byte identical, kb/design/dev.txt shared code)
pub fn at(x: i32, y: i32, seed: u32) u32 {
    var v: u32 = @bitCast(x *% 73856093 ^ y *% 19349663);
    v ^= seed *% 2654435761;
    v ^= v >> 13;
    v *%= 0x5bd1e995;
    v ^= v >> 15;
    return v;
}
