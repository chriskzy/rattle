# SPDX-License-Identifier: LicenseRef-MITNC-1.0
# Isolated empirical prototype, NOT a verified compiler transform.
import re,struct,subprocess,sys,json,pathlib,shutil
source,out=map(pathlib.Path,sys.argv[1:]); rows=[]
for line in subprocess.check_output(['otool','-tvV',str(source)],text=True).splitlines():
 m=re.fullmatch(r'([0-9a-f]{16})\s+(\S+)(?:\s+(.*))?',line)
 if m:rows.append((int(m[1],16),m[2],m[3] or ''))
# Only first generated leaf with canonical prologue and no calls/SP/FP changes in body.
starts=[i for i,r in enumerate(rows) if r[1]=='sub' and re.fullmatch(r'x16, sp, #0x[0-9a-f]+',r[2])]; assert starts
s=starts[0]; frame=int(rows[s][2].split('#')[1],16)-16
pro=next(i for i in range(s,s+30) if rows[i][1:] == ('mov','x29, x17'))
end=next(i for i in range(pro+1,len(rows)) if rows[i][1:]==('mov','sp, x29'))
body=rows[pro+1:end]; assert not any(r[1] in ('bl','blr','br','ret') or re.match(r'(sp|x29),',r[2]) for r in body)
# Keep branch destinations and code layout unchanged. Restrict to within one basic block.
targets=set(); boundary=set()
for i,(a,op,args) in enumerate(body):
 if op=='b' or op.startswith('b.') or op in ('cbz','cbnz','tbz','tbnz'):
  m=re.search(r'0x([0-9a-f]+)$',args); assert m; targets.add(int(m[1],16));boundary.add(i)
regs=lambda arg,n: bool(re.search(r'(?<![a-z0-9])(?:x|w)'+str(n)+r'(?![a-z0-9])',arg))
first=lambda arg,n: bool(re.match(r'^(?:x|w)'+str(n)+r'(?:,|$)',arg))
mem=re.compile(r'([wx]\d+|[bhsdq]\d+), \[x(\d+)(?:, #(0x[0-9a-f]+|\d+))?\]$')
# only known unsigned-offset scalar GPR load/store forms; not atomic, pair, SIMD or signed.
ops={'ldr':{ 'w':4,'x':8 },'str':{'w':4,'x':8},'ldrb':{'w':1},'strb':{'w':1},'ldrh':{'w':2},'strh':{'w':2}}
kill={'mov','add','sub','mul','and','orr','eor','ubfx','sbfx','lsl','lsr','asr','sxtw','uxtw','csel','cset','madd','msub','udiv','sdiv','adr','movz','movn','rbit','clz','neg','mvn','extr','ubfiz','sbfiz'}
bin=bytearray(source.read_bytes());patches={};records=[]
def word(a):return struct.unpack_from('<I',bin,a-0x100000000)[0]
for i,(a,op,args) in enumerate(body):
 m=re.fullmatch(r'x(\d+), x29, #(0x[0-9a-f]+|\d+)',args) if op=='sub' else None
 if not m:continue
 n=int(m[1]);depth=int(m[2],0); offset=frame-depth
 if n not in (0,1,2,3,4,5,6,7,9,10,16,17) or not (0<=offset<frame):continue
 changes=[];safe=False
 for j in range(i+1,min(i+48,len(body))):
  b,op2,args2=body[j]
  if b in targets or j in boundary:break
  if not regs(args2,n):continue
  k=mem.fullmatch(args2)
  if k and int(k[2])==n and op2 in ops and k[1][0] in ops[op2] and not (op2.startswith('str') and regs(k[1],n)):
   scale=ops[op2][k[1][0]]; off=offset+int(k[3] or '0',0)
   if off%scale or not 0<=off//scale<4096 or off+scale>frame:break
   w=word(b);assert ((w>>5)&31)==n and ((w>>10)&4095)==int(k[3] or '0',0)//scale
   # validate expected encoding: size, unsigned immediate form, load vs store
   assert ((w>>30)&3)=={1:0,2:1,4:2,8:3}[scale] and (w&0x3b000000)==0x39000000 and ((w>>22)&3)==int(op2.startswith('ldr'))
   changes.append((b, (w & ~((4095<<10)|(31<<5))) | ((off//scale)<<10) | (31<<5)))
   if op2.startswith('ldr') and regs(k[1],n):safe=True;break
   continue
  if op2 in kill and first(args2,n) and not regs(args2.split(',',1)[1] if ',' in args2 else '',n):safe=True;break
  # load that overwrites reg and doesn't read it is a safe kill
  if op2 in ops and op2.startswith('ldr') and first(args2,n) and not regs(args2.split(',',1)[1],n):safe=True;break
  break
 if safe and changes:
  assert a not in patches and all(b not in patches for b,_ in changes)
  patches[a]=0xd503201f
  for b,w in changes:patches[b]=w
  records.append({'sub':hex(a),'reg':n,'depth':depth,'mem':[(hex(b),hex(w)) for b,w in changes]})
for a,w in patches.items():struct.pack_into('<I',bin,a-0x100000000,w)
out.write_bytes(bin);out.chmod(0o755)
print(json.dumps({'file':str(source),'frame_distance':frame,'body_instructions':len(body),'subs_eliminated':len(records),'memory_readdressed':len(patches)-len(records),'records':records},indent=2))
