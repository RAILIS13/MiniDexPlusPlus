#!/usr/bin/env python3
"""Offline file analysis. Never executes submitted Luau source or bytecode."""
import argparse, json, subprocess, os, pathlib, shutil, tempfile, difflib
ROOT = pathlib.Path(__file__).resolve().parents[1]
LIMIT = 1024 * 1024

def native():
    p = ROOT / 'build' / 'minidex-native'
    if not p.is_file(): raise RuntimeError('Execute bash build.sh primeiro.')
    return p

def run(args, data=None, timeout=25):
    try:
        p = subprocess.run([str(a) for a in args], input=data, stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=timeout, check=False)
    except subprocess.TimeoutExpired: raise RuntimeError('Limite de tempo excedido.')
    if p.returncode != 0: raise RuntimeError(p.stderr.decode('utf-8','replace')[:4000] or f'Erro {p.returncode}')
    if len(p.stdout)>LIMIT: raise RuntimeError('Saída excede 1 MiB.')
    return p.stdout.decode('utf-8'),p.stderr.decode('utf-8','replace')

def process(data, mode='rename'):
    if len(data)>LIMIT: raise RuntimeError('Arquivo excede 1 MiB.')
    if mode=='bytecode':
        exe = ROOT/'build'/'luau-decompiler'
        if not exe.is_file(): raise RuntimeError('Motor offline opcional não instalado: bash build.sh --decompiler')
        # A fixed command, explicit local input, never a shell or game process.
        with tempfile.TemporaryDirectory() as tmp:
            f=pathlib.Path(tmp)/'input.luac'; f.write_bytes(data)
            raw, diagnostic=run([exe,f], timeout=40)
        original=raw
        if len(raw.encode())>LIMIT: raise RuntimeError('Saída muito grande.')
        data=raw.encode()
    elif mode=='rename':
        original=data.decode('utf-8'); diagnostic=''
    else: raise RuntimeError('Modo inválido.')
    new, log=run([native()],data)
    diff=''.join(difflib.unified_diff(original.splitlines(True),new.splitlines(True),fromfile='original',tofile='renamed'))
    return {'original':original,'renamed':new,'diff':diff[:LIMIT], 'diagnostics':(diagnostic+'\n'+log).strip(), 'mode':mode}

def main():
    p=argparse.ArgumentParser(); p.add_argument('file',type=pathlib.Path);p.add_argument('--bytecode',action='store_true');p.add_argument('-o','--output',type=pathlib.Path); a=p.parse_args()
    try:
        with a.file.open('rb') as f: data=f.read(LIMIT+1)
        result=process(data,'bytecode' if a.bytecode else 'rename')
        if a.output: a.output.write_text(result['renamed'],encoding='utf-8')
        else: print(result['renamed'])
        import sys; print(result['diagnostics'],file=sys.stderr)
    except (RuntimeError,UnicodeError,OSError) as e: p.exit(2,f'Erro: {e}\n')
if __name__=='__main__': main()
