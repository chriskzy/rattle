# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Generate exact unsigned reciprocal candidates, with an input-range bound.
Lean checks the actual equalities independently; the search criterion below
only proposes candidates. No compiler widening or codegen claim is made.
"""
import csv
from pathlib import Path

here = Path(__file__).resolve().parent
proofs = ['import Std.Tactic\n']
rows = []
for bits in (8, 16, 32, 64):
    bound = 1 << bits
    for divisor in (3, 5, 7, 9, 10, 12, 13, 17, 31, 63, 127, 255, 257, 1000, 65535):
        if divisor >= bound:
            continue
        for shift in range(1, 2 * bits + 2):
            scale = 1 << shift
            multiplier = (scale + divisor - 1) // divisor
            if (bound - 1) * (multiplier * divisor - scale) < scale:
                break
        else:
            raise AssertionError((bits, divisor))
        name = f'u{bits}_div{divisor}'
        product_bits = ((bound - 1) * multiplier).bit_length()
        proofs.append(f'theorem {name} (x : Nat) (h : x < {bound}) :\n'
                      f'    x / {divisor} = x * {multiplier} / {scale} := by omega\n')
        proofs.append(f'theorem u{bits}_rem{divisor} (x : Nat) (h : x < {bound}) :\n'
                      f'    x % {divisor} = x - (x * {multiplier} / {scale}) * {divisor} := by\n'
                      f'  rw [← {name} x h]\n  omega\n')
        proofs.append(f'theorem {name}_product_bound (x : Nat) (h : x < {bound}) :\n'
                      f'    x * {multiplier} < {1 << product_bits} := by omega\n')
        rows.append((bits, divisor, multiplier, shift, product_bits,
                     '32' if product_bits <= 32 else '64' if product_bits <= 64 else '128' if product_bits <=128 else 'wider'))
(here/'Reciprocal.lean').write_text('\n'.join(proofs))
with (here/'reciprocal-candidates.csv').open('w', newline='') as f:
    w=csv.writer(f,lineterminator='\n');w.writerow(('input_bits','divisor','multiplier','shift','exact_product_bits','minimum_supported_product_width'));w.writerows(rows)
print(len(rows), 'candidates;', len(rows)*3, 'theorems')
