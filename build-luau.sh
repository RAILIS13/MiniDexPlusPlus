#!/usr/bin/env sh
set -eu
cd "$(dirname "$0")"
mkdir -p dist
out=dist/MiniDex.lua
{
 printf '%s\n' '-- MiniDex++ V3 | Pure Luau' 'local Modules = {}'
 for file in Core/Config Delta/DeltaApis Delta/DeltaApisDecompile Explorer/Scanner Lexer Renamer/FlowHints Renamer Bytecode Validation/SyntaxGuard Decompiler/Pipeline UI; do
  name=${file##*/}
  printf 'Modules.%s = (function()\n' "$name"
  cat "src_luau/$file.luau"
  printf '\nend)()\n'
 done
 printf '%s\n' 'if game ~= nil then Modules.UI.start() end' 'return Modules'
} > "$out.tmp"
mv "$out.tmp" "$out"
printf 'Built %s\n' "$out"
