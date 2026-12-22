import Std.Tactic

-- Fixed-width correctness, including all overflow patterns.
theorem u32_add_neg (x y : BitVec 32) : x - y = x + (-y) := by bv_decide
theorem u64_mul8 (x : BitVec 64) : x * 8 = x <<< 3 := by bv_decide
theorem u32_rem256 (x : BitVec 32) : x % 256 = x &&& 255 := by bv_decide
theorem u32_demorgan (x y : BitVec 32) : ~~~(x &&& y) = (~~~x) ||| (~~~y) := by bv_decide
theorem u32_min_select (x y : BitVec 32) : (if x ≤ y then x else y) = (if y < x then y else x) := by bv_decide
theorem u32_distribute (a b c : BitVec 32) : a * (b+c) = a*b+a*c := by
  exact BitVec.mul_add

-- Bias negative values before arithmetic shift to retain truncation to zero.
theorem i32_div8_bias (x : BitVec 32) :
    x.sdiv 8 = (x + ((x.sshiftRight 31) &&& 7)).sshiftRight 3 := by bv_decide

theorem i64_div8_bias (x : BitVec 64) :
    x.sdiv 8 = (x + ((x.sshiftRight 63) &&& 7)).sshiftRight 3 := by bv_decide

theorem i32_rem8_bias (x : BitVec 32) :
    x.srem 8 = x - ((x + ((x.sshiftRight 31) &&& 7)).sshiftRight 3 <<< 3) := by bv_decide

-- Constant multiply candidates using shift-add/subtract.
theorem u32_mul3 (x : BitVec 32) : x * 3 = (x <<< 1) + x := by bv_decide
theorem u64_mul5 (x : BitVec 64) : x * 5 = (x <<< 2) + x := by bv_decide
theorem u32_mul7 (x : BitVec 32) : x * 7 = (x <<< 3) - x := by bv_decide

theorem u32_rotate8 (x : BitVec 32) : x.rotateLeft 8 = (x <<< 8) ||| (x >>> 24) := by bv_decide

theorem u8_widen_truncate (x : BitVec 8) : (x.zeroExtend 32).extractLsb' 0 8 = x := by bv_decide

theorem i8_sign_widen_truncate (x : BitVec 8) : (x.signExtend 32).extractLsb' 0 8 = x := by bv_decide

theorem u32_popcount_pair (x : BitVec 32) :
    (x &&& 0x55555555) + ((x >>> 1) &&& 0x55555555) = x - ((x >>> 1) &&& 0x55555555) := by bv_decide

-- Broadly useful exact common-input factoring in integer dot products.
theorem u32_common_factor (a b x : BitVec 32) : a*x+b*x = (a+b)*x := by
  exact BitVec.add_mul.symm
