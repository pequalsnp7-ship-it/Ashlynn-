import Lake
open Lake DSL

package «m311-sha256-verification» where
  version := v!"0.1.0"

require «lean4-hash» from git
  "https://github.com/pure-algebra/lean4-hash" @
  "ab7eda433f0390fde7aa240189761540c9744c79"

lean_lib M311SHA256Verification
