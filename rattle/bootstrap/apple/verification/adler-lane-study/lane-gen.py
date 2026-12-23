from pathlib import Path
m=1664525;c=1013904223;M=2**32
def affine(k):
 if k>=0:
  a,b=1,0
  for _ in range(k):a,b=(a*m)%M,(b*m+c)%M
 else:
  a,b=1,0; inv=pow(m,-1,M)
  for _ in range(-k):a,b=(a*inv)%M,((b-c)*inv)%M
 return a,b
base=Path("control.rs").read_text()
out=base+'\nuse std::arch::aarch64::*;\n'
for W in (4,8,12,16,24,32):
 coeff=[affine(i+1-W) for i in range(W)]; jump=affine(W)
 # vector explicit with each stream in separate vector reg
 out+=f'#[unsafe(no_mangle)]\npub extern "C" fn lanes{W}(s:u32,a:u32,b:u32,n:u32)->u32{{unsafe{{\n'
 out+=f'let g=n/{W}; if g==0{{return adler_block(s,a,b,n);}}\nlet mul=vdupq_n_u32({jump[0]});let inc=vdupq_n_u32({jump[1]});\n'
 for j in range(W//4):
  aa=[x[0] for x in coeff[j*4:j*4+4]]; bb=[x[1] for x in coeff[j*4:j*4+4]]
  out+=f'let mut st{j}=vaddq_u32(vmulq_n_u32(vld1q_u32({aa}u32.as_ptr()),s),vld1q_u32({bb}u32.as_ptr()));\n'.replace(']u32',']') # infer u32 from pointer type needs annotation first value
  out+=f'let mut sum{j}=vdupq_n_u32(0);let mut pre{j}=vdupq_n_u32(0);\n'
 out+='for _ in 0..g {\n'
 for j in range(W//4):
  out+=f'st{j}=vmlaq_u32(inc,st{j},mul);let x{j}=vshrq_n_u32::<24>(st{j});pre{j}=vaddq_u32(pre{j},sum{j});sum{j}=vaddq_u32(sum{j},x{j});\n'
 out+='}\nlet mut total=0u32;let mut weighted=0u32;let mut prior=0u32;\n'
 for j in range(W//4):
  weights=[W-i for i in range(j*4,j*4+4)]
  out+=f'total=total.wrapping_add(vaddvq_u32(sum{j}));prior=prior.wrapping_add(vaddvq_u32(pre{j}));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum{j},vld1q_u32({weights}.as_ptr()))));\n'
 out+=f'let state=vgetq_lane_u32::<3>(st{W//4-1});let aa=a.wrapping_add(total);let bb=b.wrapping_add(a.wrapping_mul(g.wrapping_mul({W}))).wrapping_add(prior.wrapping_mul({W})).wrapping_add(weighted);adler_block(state,aa,bb,n%{W})\n}}}}\n'
Path('lanes.rs').write_text(out)
