import Std.Tactic

theorem u8_div3 (x : Nat) (h : x < 256) :
    x / 3 = x * 171 / 512 := by omega

theorem u8_rem3 (x : Nat) (h : x < 256) :
    x % 3 = x - (x * 171 / 512) * 3 := by
  rw [← u8_div3 x h]
  omega

theorem u8_div3_product_bound (x : Nat) (h : x < 256) :
    x * 171 < 65536 := by omega

theorem u8_div5 (x : Nat) (h : x < 256) :
    x / 5 = x * 205 / 1024 := by omega

theorem u8_rem5 (x : Nat) (h : x < 256) :
    x % 5 = x - (x * 205 / 1024) * 5 := by
  rw [← u8_div5 x h]
  omega

theorem u8_div5_product_bound (x : Nat) (h : x < 256) :
    x * 205 < 65536 := by omega

theorem u8_div7 (x : Nat) (h : x < 256) :
    x / 7 = x * 293 / 2048 := by omega

theorem u8_rem7 (x : Nat) (h : x < 256) :
    x % 7 = x - (x * 293 / 2048) * 7 := by
  rw [← u8_div7 x h]
  omega

theorem u8_div7_product_bound (x : Nat) (h : x < 256) :
    x * 293 < 131072 := by omega

theorem u8_div9 (x : Nat) (h : x < 256) :
    x / 9 = x * 57 / 512 := by omega

theorem u8_rem9 (x : Nat) (h : x < 256) :
    x % 9 = x - (x * 57 / 512) * 9 := by
  rw [← u8_div9 x h]
  omega

theorem u8_div9_product_bound (x : Nat) (h : x < 256) :
    x * 57 < 16384 := by omega

theorem u8_div10 (x : Nat) (h : x < 256) :
    x / 10 = x * 205 / 2048 := by omega

theorem u8_rem10 (x : Nat) (h : x < 256) :
    x % 10 = x - (x * 205 / 2048) * 10 := by
  rw [← u8_div10 x h]
  omega

theorem u8_div10_product_bound (x : Nat) (h : x < 256) :
    x * 205 < 65536 := by omega

theorem u8_div12 (x : Nat) (h : x < 256) :
    x / 12 = x * 171 / 2048 := by omega

theorem u8_rem12 (x : Nat) (h : x < 256) :
    x % 12 = x - (x * 171 / 2048) * 12 := by
  rw [← u8_div12 x h]
  omega

theorem u8_div12_product_bound (x : Nat) (h : x < 256) :
    x * 171 < 65536 := by omega

theorem u8_div13 (x : Nat) (h : x < 256) :
    x / 13 = x * 79 / 1024 := by omega

theorem u8_rem13 (x : Nat) (h : x < 256) :
    x % 13 = x - (x * 79 / 1024) * 13 := by
  rw [← u8_div13 x h]
  omega

theorem u8_div13_product_bound (x : Nat) (h : x < 256) :
    x * 79 < 32768 := by omega

theorem u8_div17 (x : Nat) (h : x < 256) :
    x / 17 = x * 241 / 4096 := by omega

theorem u8_rem17 (x : Nat) (h : x < 256) :
    x % 17 = x - (x * 241 / 4096) * 17 := by
  rw [← u8_div17 x h]
  omega

theorem u8_div17_product_bound (x : Nat) (h : x < 256) :
    x * 241 < 65536 := by omega

theorem u8_div31 (x : Nat) (h : x < 256) :
    x / 31 = x * 265 / 8192 := by omega

theorem u8_rem31 (x : Nat) (h : x < 256) :
    x % 31 = x - (x * 265 / 8192) * 31 := by
  rw [← u8_div31 x h]
  omega

theorem u8_div31_product_bound (x : Nat) (h : x < 256) :
    x * 265 < 131072 := by omega

theorem u8_div63 (x : Nat) (h : x < 256) :
    x / 63 = x * 261 / 16384 := by omega

theorem u8_rem63 (x : Nat) (h : x < 256) :
    x % 63 = x - (x * 261 / 16384) * 63 := by
  rw [← u8_div63 x h]
  omega

theorem u8_div63_product_bound (x : Nat) (h : x < 256) :
    x * 261 < 131072 := by omega

theorem u8_div127 (x : Nat) (h : x < 256) :
    x / 127 = x * 259 / 32768 := by omega

theorem u8_rem127 (x : Nat) (h : x < 256) :
    x % 127 = x - (x * 259 / 32768) * 127 := by
  rw [← u8_div127 x h]
  omega

theorem u8_div127_product_bound (x : Nat) (h : x < 256) :
    x * 259 < 131072 := by omega

theorem u8_div255 (x : Nat) (h : x < 256) :
    x / 255 = x * 129 / 32768 := by omega

theorem u8_rem255 (x : Nat) (h : x < 256) :
    x % 255 = x - (x * 129 / 32768) * 255 := by
  rw [← u8_div255 x h]
  omega

theorem u8_div255_product_bound (x : Nat) (h : x < 256) :
    x * 129 < 65536 := by omega

theorem u16_div3 (x : Nat) (h : x < 65536) :
    x / 3 = x * 43691 / 131072 := by omega

theorem u16_rem3 (x : Nat) (h : x < 65536) :
    x % 3 = x - (x * 43691 / 131072) * 3 := by
  rw [← u16_div3 x h]
  omega

theorem u16_div3_product_bound (x : Nat) (h : x < 65536) :
    x * 43691 < 4294967296 := by omega

theorem u16_div5 (x : Nat) (h : x < 65536) :
    x / 5 = x * 52429 / 262144 := by omega

theorem u16_rem5 (x : Nat) (h : x < 65536) :
    x % 5 = x - (x * 52429 / 262144) * 5 := by
  rw [← u16_div5 x h]
  omega

theorem u16_div5_product_bound (x : Nat) (h : x < 65536) :
    x * 52429 < 4294967296 := by omega

theorem u16_div7 (x : Nat) (h : x < 65536) :
    x / 7 = x * 74899 / 524288 := by omega

theorem u16_rem7 (x : Nat) (h : x < 65536) :
    x % 7 = x - (x * 74899 / 524288) * 7 := by
  rw [← u16_div7 x h]
  omega

theorem u16_div7_product_bound (x : Nat) (h : x < 65536) :
    x * 74899 < 8589934592 := by omega

theorem u16_div9 (x : Nat) (h : x < 65536) :
    x / 9 = x * 58255 / 524288 := by omega

theorem u16_rem9 (x : Nat) (h : x < 65536) :
    x % 9 = x - (x * 58255 / 524288) * 9 := by
  rw [← u16_div9 x h]
  omega

theorem u16_div9_product_bound (x : Nat) (h : x < 65536) :
    x * 58255 < 4294967296 := by omega

theorem u16_div10 (x : Nat) (h : x < 65536) :
    x / 10 = x * 52429 / 524288 := by omega

theorem u16_rem10 (x : Nat) (h : x < 65536) :
    x % 10 = x - (x * 52429 / 524288) * 10 := by
  rw [← u16_div10 x h]
  omega

theorem u16_div10_product_bound (x : Nat) (h : x < 65536) :
    x * 52429 < 4294967296 := by omega

theorem u16_div12 (x : Nat) (h : x < 65536) :
    x / 12 = x * 43691 / 524288 := by omega

theorem u16_rem12 (x : Nat) (h : x < 65536) :
    x % 12 = x - (x * 43691 / 524288) * 12 := by
  rw [← u16_div12 x h]
  omega

theorem u16_div12_product_bound (x : Nat) (h : x < 65536) :
    x * 43691 < 4294967296 := by omega

theorem u16_div13 (x : Nat) (h : x < 65536) :
    x / 13 = x * 20165 / 262144 := by omega

theorem u16_rem13 (x : Nat) (h : x < 65536) :
    x % 13 = x - (x * 20165 / 262144) * 13 := by
  rw [← u16_div13 x h]
  omega

theorem u16_div13_product_bound (x : Nat) (h : x < 65536) :
    x * 20165 < 2147483648 := by omega

theorem u16_div17 (x : Nat) (h : x < 65536) :
    x / 17 = x * 61681 / 1048576 := by omega

theorem u16_rem17 (x : Nat) (h : x < 65536) :
    x % 17 = x - (x * 61681 / 1048576) * 17 := by
  rw [← u16_div17 x h]
  omega

theorem u16_div17_product_bound (x : Nat) (h : x < 65536) :
    x * 61681 < 4294967296 := by omega

theorem u16_div31 (x : Nat) (h : x < 65536) :
    x / 31 = x * 67651 / 2097152 := by omega

theorem u16_rem31 (x : Nat) (h : x < 65536) :
    x % 31 = x - (x * 67651 / 2097152) * 31 := by
  rw [← u16_div31 x h]
  omega

theorem u16_div31_product_bound (x : Nat) (h : x < 65536) :
    x * 67651 < 8589934592 := by omega

theorem u16_div63 (x : Nat) (h : x < 65536) :
    x / 63 = x * 66577 / 4194304 := by omega

theorem u16_rem63 (x : Nat) (h : x < 65536) :
    x % 63 = x - (x * 66577 / 4194304) * 63 := by
  rw [← u16_div63 x h]
  omega

theorem u16_div63_product_bound (x : Nat) (h : x < 65536) :
    x * 66577 < 8589934592 := by omega

theorem u16_div127 (x : Nat) (h : x < 65536) :
    x / 127 = x * 66053 / 8388608 := by omega

theorem u16_rem127 (x : Nat) (h : x < 65536) :
    x % 127 = x - (x * 66053 / 8388608) * 127 := by
  rw [← u16_div127 x h]
  omega

theorem u16_div127_product_bound (x : Nat) (h : x < 65536) :
    x * 66053 < 8589934592 := by omega

theorem u16_div255 (x : Nat) (h : x < 65536) :
    x / 255 = x * 32897 / 8388608 := by omega

theorem u16_rem255 (x : Nat) (h : x < 65536) :
    x % 255 = x - (x * 32897 / 8388608) * 255 := by
  rw [← u16_div255 x h]
  omega

theorem u16_div255_product_bound (x : Nat) (h : x < 65536) :
    x * 32897 < 4294967296 := by omega

theorem u16_div257 (x : Nat) (h : x < 65536) :
    x / 257 = x * 65281 / 16777216 := by omega

theorem u16_rem257 (x : Nat) (h : x < 65536) :
    x % 257 = x - (x * 65281 / 16777216) * 257 := by
  rw [← u16_div257 x h]
  omega

theorem u16_div257_product_bound (x : Nat) (h : x < 65536) :
    x * 65281 < 4294967296 := by omega

theorem u16_div1000 (x : Nat) (h : x < 65536) :
    x / 1000 = x * 67109 / 67108864 := by omega

theorem u16_rem1000 (x : Nat) (h : x < 65536) :
    x % 1000 = x - (x * 67109 / 67108864) * 1000 := by
  rw [← u16_div1000 x h]
  omega

theorem u16_div1000_product_bound (x : Nat) (h : x < 65536) :
    x * 67109 < 8589934592 := by omega

theorem u16_div65535 (x : Nat) (h : x < 65536) :
    x / 65535 = x * 32769 / 2147483648 := by omega

theorem u16_rem65535 (x : Nat) (h : x < 65536) :
    x % 65535 = x - (x * 32769 / 2147483648) * 65535 := by
  rw [← u16_div65535 x h]
  omega

theorem u16_div65535_product_bound (x : Nat) (h : x < 65536) :
    x * 32769 < 4294967296 := by omega

theorem u32_div3 (x : Nat) (h : x < 4294967296) :
    x / 3 = x * 2863311531 / 8589934592 := by omega

theorem u32_rem3 (x : Nat) (h : x < 4294967296) :
    x % 3 = x - (x * 2863311531 / 8589934592) * 3 := by
  rw [← u32_div3 x h]
  omega

theorem u32_div3_product_bound (x : Nat) (h : x < 4294967296) :
    x * 2863311531 < 18446744073709551616 := by omega

theorem u32_div5 (x : Nat) (h : x < 4294967296) :
    x / 5 = x * 3435973837 / 17179869184 := by omega

theorem u32_rem5 (x : Nat) (h : x < 4294967296) :
    x % 5 = x - (x * 3435973837 / 17179869184) * 5 := by
  rw [← u32_div5 x h]
  omega

theorem u32_div5_product_bound (x : Nat) (h : x < 4294967296) :
    x * 3435973837 < 18446744073709551616 := by omega

theorem u32_div7 (x : Nat) (h : x < 4294967296) :
    x / 7 = x * 4908534053 / 34359738368 := by omega

theorem u32_rem7 (x : Nat) (h : x < 4294967296) :
    x % 7 = x - (x * 4908534053 / 34359738368) * 7 := by
  rw [← u32_div7 x h]
  omega

theorem u32_div7_product_bound (x : Nat) (h : x < 4294967296) :
    x * 4908534053 < 36893488147419103232 := by omega

theorem u32_div9 (x : Nat) (h : x < 4294967296) :
    x / 9 = x * 954437177 / 8589934592 := by omega

theorem u32_rem9 (x : Nat) (h : x < 4294967296) :
    x % 9 = x - (x * 954437177 / 8589934592) * 9 := by
  rw [← u32_div9 x h]
  omega

theorem u32_div9_product_bound (x : Nat) (h : x < 4294967296) :
    x * 954437177 < 4611686018427387904 := by omega

theorem u32_div10 (x : Nat) (h : x < 4294967296) :
    x / 10 = x * 3435973837 / 34359738368 := by omega

theorem u32_rem10 (x : Nat) (h : x < 4294967296) :
    x % 10 = x - (x * 3435973837 / 34359738368) * 10 := by
  rw [← u32_div10 x h]
  omega

theorem u32_div10_product_bound (x : Nat) (h : x < 4294967296) :
    x * 3435973837 < 18446744073709551616 := by omega

theorem u32_div12 (x : Nat) (h : x < 4294967296) :
    x / 12 = x * 2863311531 / 34359738368 := by omega

theorem u32_rem12 (x : Nat) (h : x < 4294967296) :
    x % 12 = x - (x * 2863311531 / 34359738368) * 12 := by
  rw [← u32_div12 x h]
  omega

theorem u32_div12_product_bound (x : Nat) (h : x < 4294967296) :
    x * 2863311531 < 18446744073709551616 := by omega

theorem u32_div13 (x : Nat) (h : x < 4294967296) :
    x / 13 = x * 1321528399 / 17179869184 := by omega

theorem u32_rem13 (x : Nat) (h : x < 4294967296) :
    x % 13 = x - (x * 1321528399 / 17179869184) * 13 := by
  rw [← u32_div13 x h]
  omega

theorem u32_div13_product_bound (x : Nat) (h : x < 4294967296) :
    x * 1321528399 < 9223372036854775808 := by omega

theorem u32_div17 (x : Nat) (h : x < 4294967296) :
    x / 17 = x * 4042322161 / 68719476736 := by omega

theorem u32_rem17 (x : Nat) (h : x < 4294967296) :
    x % 17 = x - (x * 4042322161 / 68719476736) * 17 := by
  rw [← u32_div17 x h]
  omega

theorem u32_div17_product_bound (x : Nat) (h : x < 4294967296) :
    x * 4042322161 < 18446744073709551616 := by omega

theorem u32_div31 (x : Nat) (h : x < 4294967296) :
    x / 31 = x * 4433514629 / 137438953472 := by omega

theorem u32_rem31 (x : Nat) (h : x < 4294967296) :
    x % 31 = x - (x * 4433514629 / 137438953472) * 31 := by
  rw [← u32_div31 x h]
  omega

theorem u32_div31_product_bound (x : Nat) (h : x < 4294967296) :
    x * 4433514629 < 36893488147419103232 := by omega

theorem u32_div63 (x : Nat) (h : x < 4294967296) :
    x / 63 = x * 4363141381 / 274877906944 := by omega

theorem u32_rem63 (x : Nat) (h : x < 4294967296) :
    x % 63 = x - (x * 4363141381 / 274877906944) * 63 := by
  rw [← u32_div63 x h]
  omega

theorem u32_div63_product_bound (x : Nat) (h : x < 4294967296) :
    x * 4363141381 < 36893488147419103232 := by omega

theorem u32_div127 (x : Nat) (h : x < 4294967296) :
    x / 127 = x * 4328785937 / 549755813888 := by omega

theorem u32_rem127 (x : Nat) (h : x < 4294967296) :
    x % 127 = x - (x * 4328785937 / 549755813888) * 127 := by
  rw [← u32_div127 x h]
  omega

theorem u32_div127_product_bound (x : Nat) (h : x < 4294967296) :
    x * 4328785937 < 36893488147419103232 := by omega

theorem u32_div255 (x : Nat) (h : x < 4294967296) :
    x / 255 = x * 2155905153 / 549755813888 := by omega

theorem u32_rem255 (x : Nat) (h : x < 4294967296) :
    x % 255 = x - (x * 2155905153 / 549755813888) * 255 := by
  rw [← u32_div255 x h]
  omega

theorem u32_div255_product_bound (x : Nat) (h : x < 4294967296) :
    x * 2155905153 < 18446744073709551616 := by omega

theorem u32_div257 (x : Nat) (h : x < 4294967296) :
    x / 257 = x * 4278255361 / 1099511627776 := by omega

theorem u32_rem257 (x : Nat) (h : x < 4294967296) :
    x % 257 = x - (x * 4278255361 / 1099511627776) * 257 := by
  rw [← u32_div257 x h]
  omega

theorem u32_div257_product_bound (x : Nat) (h : x < 4294967296) :
    x * 4278255361 < 18446744073709551616 := by omega

theorem u32_div1000 (x : Nat) (h : x < 4294967296) :
    x / 1000 = x * 274877907 / 274877906944 := by omega

theorem u32_rem1000 (x : Nat) (h : x < 4294967296) :
    x % 1000 = x - (x * 274877907 / 274877906944) * 1000 := by
  rw [← u32_div1000 x h]
  omega

theorem u32_div1000_product_bound (x : Nat) (h : x < 4294967296) :
    x * 274877907 < 2305843009213693952 := by omega

theorem u32_div65535 (x : Nat) (h : x < 4294967296) :
    x / 65535 = x * 2147516417 / 140737488355328 := by omega

theorem u32_rem65535 (x : Nat) (h : x < 4294967296) :
    x % 65535 = x - (x * 2147516417 / 140737488355328) * 65535 := by
  rw [← u32_div65535 x h]
  omega

theorem u32_div65535_product_bound (x : Nat) (h : x < 4294967296) :
    x * 2147516417 < 18446744073709551616 := by omega

theorem u64_div3 (x : Nat) (h : x < 18446744073709551616) :
    x / 3 = x * 12297829382473034411 / 36893488147419103232 := by omega

theorem u64_rem3 (x : Nat) (h : x < 18446744073709551616) :
    x % 3 = x - (x * 12297829382473034411 / 36893488147419103232) * 3 := by
  rw [← u64_div3 x h]
  omega

theorem u64_div3_product_bound (x : Nat) (h : x < 18446744073709551616) :
    x * 12297829382473034411 < 340282366920938463463374607431768211456 := by omega

theorem u64_div5 (x : Nat) (h : x < 18446744073709551616) :
    x / 5 = x * 14757395258967641293 / 73786976294838206464 := by omega

theorem u64_rem5 (x : Nat) (h : x < 18446744073709551616) :
    x % 5 = x - (x * 14757395258967641293 / 73786976294838206464) * 5 := by
  rw [← u64_div5 x h]
  omega

theorem u64_div5_product_bound (x : Nat) (h : x < 18446744073709551616) :
    x * 14757395258967641293 < 340282366920938463463374607431768211456 := by omega

theorem u64_div7 (x : Nat) (h : x < 18446744073709551616) :
    x / 7 = x * 21081993227096630419 / 147573952589676412928 := by omega

theorem u64_rem7 (x : Nat) (h : x < 18446744073709551616) :
    x % 7 = x - (x * 21081993227096630419 / 147573952589676412928) * 7 := by
  rw [← u64_div7 x h]
  omega

theorem u64_div7_product_bound (x : Nat) (h : x < 18446744073709551616) :
    x * 21081993227096630419 < 680564733841876926926749214863536422912 := by omega

theorem u64_div9 (x : Nat) (h : x < 18446744073709551616) :
    x / 9 = x * 16397105843297379215 / 147573952589676412928 := by omega

theorem u64_rem9 (x : Nat) (h : x < 18446744073709551616) :
    x % 9 = x - (x * 16397105843297379215 / 147573952589676412928) * 9 := by
  rw [← u64_div9 x h]
  omega

theorem u64_div9_product_bound (x : Nat) (h : x < 18446744073709551616) :
    x * 16397105843297379215 < 340282366920938463463374607431768211456 := by omega

theorem u64_div10 (x : Nat) (h : x < 18446744073709551616) :
    x / 10 = x * 14757395258967641293 / 147573952589676412928 := by omega

theorem u64_rem10 (x : Nat) (h : x < 18446744073709551616) :
    x % 10 = x - (x * 14757395258967641293 / 147573952589676412928) * 10 := by
  rw [← u64_div10 x h]
  omega

theorem u64_div10_product_bound (x : Nat) (h : x < 18446744073709551616) :
    x * 14757395258967641293 < 340282366920938463463374607431768211456 := by omega

theorem u64_div12 (x : Nat) (h : x < 18446744073709551616) :
    x / 12 = x * 12297829382473034411 / 147573952589676412928 := by omega

theorem u64_rem12 (x : Nat) (h : x < 18446744073709551616) :
    x % 12 = x - (x * 12297829382473034411 / 147573952589676412928) * 12 := by
  rw [← u64_div12 x h]
  omega

theorem u64_div12_product_bound (x : Nat) (h : x < 18446744073709551616) :
    x * 12297829382473034411 < 340282366920938463463374607431768211456 := by omega

theorem u64_div13 (x : Nat) (h : x < 18446744073709551616) :
    x / 13 = x * 5675921253449092805 / 73786976294838206464 := by omega

theorem u64_rem13 (x : Nat) (h : x < 18446744073709551616) :
    x % 13 = x - (x * 5675921253449092805 / 73786976294838206464) * 13 := by
  rw [← u64_div13 x h]
  omega

theorem u64_div13_product_bound (x : Nat) (h : x < 18446744073709551616) :
    x * 5675921253449092805 < 170141183460469231731687303715884105728 := by omega

theorem u64_div17 (x : Nat) (h : x < 18446744073709551616) :
    x / 17 = x * 17361641481138401521 / 295147905179352825856 := by omega

theorem u64_rem17 (x : Nat) (h : x < 18446744073709551616) :
    x % 17 = x - (x * 17361641481138401521 / 295147905179352825856) * 17 := by
  rw [← u64_div17 x h]
  omega

theorem u64_div17_product_bound (x : Nat) (h : x < 18446744073709551616) :
    x * 17361641481138401521 < 340282366920938463463374607431768211456 := by omega

theorem u64_div31 (x : Nat) (h : x < 18446744073709551616) :
    x / 31 = x * 19041800334151795217 / 590295810358705651712 := by omega

theorem u64_rem31 (x : Nat) (h : x < 18446744073709551616) :
    x % 31 = x - (x * 19041800334151795217 / 590295810358705651712) * 31 := by
  rw [← u64_div31 x h]
  omega

theorem u64_div31_product_bound (x : Nat) (h : x < 18446744073709551616) :
    x * 19041800334151795217 < 680564733841876926926749214863536422912 := by omega

theorem u64_div63 (x : Nat) (h : x < 18446744073709551616) :
    x / 63 = x * 18739549535197004817 / 1180591620717411303424 := by omega

theorem u64_rem63 (x : Nat) (h : x < 18446744073709551616) :
    x % 63 = x - (x * 18739549535197004817 / 1180591620717411303424) * 63 := by
  rw [← u64_div63 x h]
  omega

theorem u64_div63_product_bound (x : Nat) (h : x < 18446744073709551616) :
    x * 18739549535197004817 < 680564733841876926926749214863536422912 := by omega

theorem u64_div127 (x : Nat) (h : x < 18446744073709551616) :
    x / 127 = x * 18591994027045847299 / 2361183241434822606848 := by omega

theorem u64_rem127 (x : Nat) (h : x < 18446744073709551616) :
    x % 127 = x - (x * 18591994027045847299 / 2361183241434822606848) * 127 := by
  rw [← u64_div127 x h]
  omega

theorem u64_div127_product_bound (x : Nat) (h : x < 18446744073709551616) :
    x * 18591994027045847299 < 680564733841876926926749214863536422912 := by omega

theorem u64_div255 (x : Nat) (h : x < 18446744073709551616) :
    x / 255 = x * 9259542123273814145 / 2361183241434822606848 := by omega

theorem u64_rem255 (x : Nat) (h : x < 18446744073709551616) :
    x % 255 = x - (x * 9259542123273814145 / 2361183241434822606848) * 255 := by
  rw [← u64_div255 x h]
  omega

theorem u64_div255_product_bound (x : Nat) (h : x < 18446744073709551616) :
    x * 9259542123273814145 < 340282366920938463463374607431768211456 := by omega

theorem u64_div257 (x : Nat) (h : x < 18446744073709551616) :
    x / 257 = x * 18374966859414961921 / 4722366482869645213696 := by omega

theorem u64_rem257 (x : Nat) (h : x < 18446744073709551616) :
    x % 257 = x - (x * 18374966859414961921 / 4722366482869645213696) * 257 := by
  rw [← u64_div257 x h]
  omega

theorem u64_div257_product_bound (x : Nat) (h : x < 18446744073709551616) :
    x * 18374966859414961921 < 340282366920938463463374607431768211456 := by omega

theorem u64_div1000 (x : Nat) (h : x < 18446744073709551616) :
    x / 1000 = x * 18889465931478580855 / 18889465931478580854784 := by omega

theorem u64_rem1000 (x : Nat) (h : x < 18446744073709551616) :
    x % 1000 = x - (x * 18889465931478580855 / 18889465931478580854784) * 1000 := by
  rw [← u64_div1000 x h]
  omega

theorem u64_div1000_product_bound (x : Nat) (h : x < 18446744073709551616) :
    x * 18889465931478580855 < 680564733841876926926749214863536422912 := by omega

theorem u64_div65535 (x : Nat) (h : x < 18446744073709551616) :
    x / 65535 = x * 9223512776490647553 / 604462909807314587353088 := by omega

theorem u64_rem65535 (x : Nat) (h : x < 18446744073709551616) :
    x % 65535 = x - (x * 9223512776490647553 / 604462909807314587353088) * 65535 := by
  rw [← u64_div65535 x h]
  omega

theorem u64_div65535_product_bound (x : Nat) (h : x < 18446744073709551616) :
    x * 9223512776490647553 < 340282366920938463463374607431768211456 := by omega
