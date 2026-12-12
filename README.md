# MiniDex++ Offline — v1.0

Ferramenta de desenvolvimento para analisar **arquivos Luau próprios ou autorizados** no Android/Termux. Interface local para explorar arquivos, descompilar bytecode offline (backend opcional) e renomear variáveis de maneira conservadora. Não é um executor Roblox, não lê memória de jogos, não altera identidade de thread e não injeta código. Não executa o código analisado.

## Android / Termux

```sh
pkg update
pkg install python clang cmake make unzip git -y
termux-setup-storage
cd ~
unzip /sdcard/Download/MiniDexPlusPlus_v1.zip
cd MiniDexPlusPlus
bash build.sh
python tools/server.py
```

Abra `http://127.0.0.1:8765` no navegador do próprio telefone. Abra arquivos `.lua` ou `.luau`, selecione um arquivo e toque em Analisar. Use Original, Inteligente e Diff. Salvar exporta o resultado. Ctrl+C encerra o servidor. Execute a build dentro do diretório privado do Termux, não em `/sdcard`.

### Descompilação offline opcional

```sh
pkg install rust -y
bash build.sh --decompiler
```

Usa o código-fonte MIT do projeto `PumbaaDev/luau-decompiler` fornecido no ZIP. A instalação de dependências Cargo pode precisar de internet; a análise posterior é local. O backend Rust e a compilação no Android não foram testados neste ambiente. Se a build falhar, o renomeador e a interface permanecem independentes. O modo bytecode aceita arquivos compilados locais e não coleta scripts do Roblox.

### Linha de comando

```sh
python tools/minidex.py examples/editor.luau -o editor.renamed.luau
python tools/minidex.py meu_bytecode.luac --bytecode -o reconstruido.luau
python tests/test_renamer.py
```

## Publicação no GitHub

Revise `vendor/` e as licenças antes de publicar. Os ZIPs de terceiros são mantidos separados do código original, com avisos de licença. Nenhum binário de Linux é distribuído no ZIP. Não há carregador remoto nem comando Delta. Para hospedar o código, crie um repositório vazio no GitHub, depois:

```sh
git init
git add .
git commit -m 'MiniDex++ Offline v1'
git branch -M main
git remote add origin https://github.com/SEU_USUARIO/SEU_REPOSITORIO.git
git push -u origin main
```

Autentique-se com as opções oficiais do GitHub; não coloque tokens no repositório. Não foi criado um repositório externo.

## Como funciona

- O parser oficial Luau constrói uma AST. Cada variável local é identificada pelo vínculo real (`AstLocal*`), não por texto ou regex global.
- O motor sugere nomes com base em inicializadores (serviços, filhos, propriedades, tabelas, operações conhecidas). Nomes desconhecidos ou já significativos são mantidos. A reserva de nomes é deliberadamente conservadora e pode acrescentar sufixos mesmo quando uma palavra só aparece em uma string ou comentário.
- Alterações são feitas somente nas localizações verificadas do identificador. Comentários, strings e campos de tabelas não são alterados.
- O código é compilado antes e depois em O0 e O1, debug 0. Só se aceita a transformação se os bytes compilados forem idênticos em ambas as configurações. Se diferirem, retorna o original. Isso **não** prova a equivalência do decompilador com o bytecode de entrada nem garante o comportamento com recursos de depuração ou em todas as versões Roblox.
- O viewer limita arquivos a 1 MiB, até 100 arquivos por sessão, e renderiza 120 linhas por página. Linhas maiores que 4000 caracteres são cortadas apenas na visualização; o arquivo exportado preserva o texto.
- Destaque visual simples por linha, não um lexer completo. Não há inferência global de tipos, CFG/SSA próprio, ou recuperação garantida de nomes originais. O motor de descompilação é um componente de terceiros opcional, não uma implementação do zero.

## Segurança e limites

Use arquivos de confiança. O servidor escuta apenas localhost e exige token de sessão para pedidos de análise. Não exponha o servidor na internet; não é um serviço multiusuário. Subprocessos têm limites de entrada e tempo, mas não são sandbox de segurança. Os projetos de terceiros não foram auditados linha a linha. Não há garantia de 0% de erros de descompilação. Veja `docs/REFERENCIAS.md` e `docs/TESTES.md`.
