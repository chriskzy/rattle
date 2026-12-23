# SPDX-License-Identifier: LicenseRef-MITNC-1.0
# Isolated experiment: compact NOPed frame-address instructions in a known leaf.
# Never used as a compiler transformation. Branch relocations are checked.
import re,sys,struct,pathlib,json,subprocess
src,out,rec=map(pathlib.Path,sys.argv[1:]);info=json.loads(rec.read_text()); records=info['records']; removed={int(r['sub'],16) for r in records};data=bytearray(src.read_bytes());rows=[]
for line in subprocess.check_output(['otool','-tvV',str(src)],text=True).splitlines():
 m=re.fullmatch(r'([0-9a-f]{16})\s+(\S+)(?:\s+(.*))?',line)
 if m:rows.append((int(m[1],16),m[2],m[3] or ''))
pro=next(i for i,r in enumerate(rows) if r[1:] == ('mov','x29, x17'))
end=next(i for i in range(pro+1,len(rows)) if rows[i][1:]==('mov','sp, x29'))
body=rows[pro+1:end]; first=body[0][0];last=rows[end][0];assert len(body)==info['body_instructions'] and len(removed)>0 and removed<={r[0] for r in body}
get=lambda a:struct.unpack_from('<I',data,a-0x100000000)[0]
put=lambda a,w:struct.pack_into('<I',data,a-0x100000000,w)
assert all(get(a)==0xd503201f for a in removed)
new={};pos=first
for a,_,_ in body:
 new[a]=pos
 if a not in removed:pos+=4
new[last]=last # epilogue stays put; pad gap only reached on fallthrough
# No direct external branch into the moved interval; only known local branch forms.
def branch(op,args):
 if op=='b' or op.startswith('b.') or op in ('cbz','cbnz','tbz','tbnz','bl'):
  m=re.search(r'0x([0-9a-f]+)$',args);assert m;return int(m[1],16)
for a,op,args in rows:
 dest=branch(op,args)
 if dest is not None and first<=dest<last:assert first<=a<last,(a,dest)
words=[];relocs=0
for a,op,args in body:
 if a in removed:continue
 w=get(a); dest=branch(op,args)
 if dest is not None:
  assert op!='bl' and dest in new,(a,dest)
  disp=(dest-a)//4;n=(new[dest]-new[a])//4
  bits,shift=(26,0) if op=='b' else ((14,5) if op in ('tbz','tbnz') else (19,5));mask=(1<<bits)-1
  assert ((w>>shift)&mask)==(disp&mask) and -(1<<(bits-1))<=n<(1<<(bits-1));w=(w&~(mask<<shift))|((n&mask)<<shift);relocs+=1
 elif op in ('adr','adrp') or (op.startswith('ldr') and re.search(r'0x[0-9a-f]+$',args) and '[' not in args):assert new[a]==a,(a,op,args) # no shifted PC-relative op
 words.append(w)
assert len(words)==len(body)-len(removed)
for i,w in enumerate(words+[0xd503201f]*len(removed)):put(first+4*i,w)
out.write_bytes(data);out.chmod(0o755);print(json.dumps({'compacted':len(removed),'relocated_branches':relocs,'leaf_body_before':len(body),'leaf_body_after':len(words)}))
