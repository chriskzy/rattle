import pathlib,sys
root=pathlib.Path(sys.argv[1]).resolve()
d=pathlib.Path(sys.argv[2]).resolve()
(d/'src').mkdir(parents=True,exist_ok=True)
(d/'src'/'Lib.antt').write_text('pub mod Absent\npub mod Actual\n')
mini=b'''#![targets("aarch64-macos", "aarch64-ios")]
#[lang = "copy"] pub trait Copy {}
#[lang = "prelude"] pub mod prelude { pub use crate::Copy; }
pub fn twice(value: u8) -> u8 { value + value }
'''
app=b'''#![targets("aarch64-macos", "aarch64-ios")]
fn main() -> u8 { core::twice(18) + 1 }
'''
source=(root/'library/core/src/ops.rt').read_bytes()
drop=source[source.index(b'/// A type without this is linear'):source.index(b"impl<'a, level m, T> Drop<m> for &'a pin mut T")]
control=b'''#![targets("aarch64-macos", "aarch64-ios")]
use core::Drop;
struct Guard { output: *mut u8 }
impl Drop for Guard { fn drop(&mut self) { unsafe { *self.output = 37; } } }
fn main() -> u8 { let mut result = 0u8; { let guard = Guard { output: &mut result as *mut u8 }; } result }
fn explicit(value: &mut Guard) { Drop::drop(value); }
'''
def data(s): return '[ '+', '.join(map(str,s))+' ]'
template='''from Rattle.limits.specs.TheConstants use DEFAULT_MACRO_DEPTH, DEFAULT_SEARCH_DEPTH, DEFAULT_TYPE_DEPTH
from RattleReference.Names.Crates use Crate, add_crate
from RattleReference.Names.Declarations use macos
from RattleReference.Names.Items use Items, no_items
from RattleReference.Prelude use List, Text, Result, ℕ, [], accepted, refused, text, pure, ◌>>=◌, ◌∷◌
from RattleReference.Prelude.Failures use Failure
from RattleStage0 use translate_batch, Translated

abbrev inputs : Result Items
inputs =
    let before = no_items record { max_type_depth = DEFAULT_TYPE_DEPTH }
        record { search_depth = DEFAULT_SEARCH_DEPTH; max_macro_depth = DEFAULT_MACRO_DEPTH } in
    let core : Crate = record { name = text "core"; dependencies = []; files = [ ([], CORE) ] } in
    let app : Crate = record { name = text "app"; dependencies = [ text "core" ]; files = [ ([], APP) ] } in
    add_crate macos before core >>= λ items. add_crate macos items app

pub data Verdict : Type 0 where
  translated : List (ℕ × Failure) → List (ℕ × Text × Failure) → Verdict
  naming_refused : Failure → Verdict

abbrev pub value : Verdict
value = elim (inputs tt) [
  | accepted got ↦
      let built = translate_batch got.0 0 got.0.count in
      translated built.failures built.skipped
  | refused why ↦ naming_refused why
]
'''
for name,c,a in [('Absent',mini,app),('Actual',mini+b'\n'+drop,control)]:
 (d/'src'/f'{name}.antt').write_text(template.replace('CORE',data(c)).replace('APP',data(a)))
