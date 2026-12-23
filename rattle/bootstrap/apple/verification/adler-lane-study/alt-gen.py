from pathlib import Path
m=1664525;c=1013904223;M=2**32
def affine(k):
 a,b=1,0
 if k>=0:
  for _ in range(k):a,b=(a*m)%M,(b*m+c)%M
 else:
  inv=pow(m,-1,M)
  for _ in range(-k):a,b=(a*inv)%M,((b-c)*inv)%M
 return a,b
out=Path('lanes.rs').read_text()
for W in (16,24,32,40,48,56,64):
 coeff=[affine(i+1-W) for i in range(W)];jump=affine(W); N=W//4
 # One aggregate prior accumulator. Balanced reducer avoids serial chain.
 def sumtree(xs):
  if len(xs)==1:return xs[0]
  i=len(xs)//2;return f'vaddq_u32({sumtree(xs[:i])},{sumtree(xs[i:])})'
 out+=f'#[unsafe(no_mangle)]\npub extern "C" fn aggregate{W}(s:u32,a:u32,b:u32,n:u32)->u32{{unsafe{{\n'
 out+=f'let g=n/{W};if g==0{{return adler_block(s,a,b,n);}}\nlet mul=vdupq_n_u32({jump[0]});let inc=vdupq_n_u32({jump[1]});let mut prior=vdupq_n_u32(0);\n'
 for j in range(N):
  aa=[x[0] for x in coeff[j*4:j*4+4]]; bb=[x[1] for x in coeff[j*4:j*4+4]]
  out+=f'let mut st{j}=vaddq_u32(vmulq_n_u32(vld1q_u32({aa}.as_ptr()),s),vld1q_u32({bb}.as_ptr()));let mut sum{j}=vdupq_n_u32(0);\n'
 out+='for _ in 0..g {\n'
 out+=f'prior=vaddq_u32(prior,{sumtree([f"sum{j}" for j in range(N)])});\n'
 for j in range(N):out+=f'st{j}=vmlaq_u32(inc,st{j},mul);sum{j}=vaddq_u32(sum{j},vshrq_n_u32::<24>(st{j}));\n'
 out+='}\nlet mut total=0u32;let mut weighted=0u32;let p=vaddvq_u32(prior);\n'
 for j in range(N):
  weights=[W-i for i in range(j*4,j*4+4)]
  out+=f'total=total.wrapping_add(vaddvq_u32(sum{j}));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum{j},vld1q_u32({weights}.as_ptr()))));\n'
 out+=f'let state=vgetq_lane_u32::<3>(st{N-1});let aa=a.wrapping_add(total);let bb=b.wrapping_add(a.wrapping_mul(g.wrapping_mul({W}))).wrapping_add(p.wrapping_mul({W})).wrapping_add(weighted);adler_block(state,aa,bb,n%{W})\n}}}}\n'
Path('lane-alt.rs').write_text(out)
