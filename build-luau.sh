#!/usr/bin/env sh
set -eu
cd "$(dirname "$0")"
mkdir -p dist
out=dist/MiniDex.lua
{
  printf '%s\n' '-- MiniDex++ V2 | Pure Luau | Explicitly provided source/bytecode only' 'local Modules = {}'
  for module in Lexer Renamer Bytecode UI; do
    printf 'Modules.%s = (function()\n' "$module"
    cat "src_luau/$module.luau"
    printf '\nend)()\n'
  done
  printf '%s\n' 'if game ~= nil then Modules.UI.start() end' 'return Modules'
} > "$out"
printf 'Built %s\n' "$out"
