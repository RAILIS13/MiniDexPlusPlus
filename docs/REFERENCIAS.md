# Referências estudadas

Inventário e leitura seletiva dos nove ZIPs fornecidos. Não houve auditoria semântica integral.

| Arquivo | Observações da fonte | Uso nesta versão |
|---|---|---|
| luau-master.zip | Ast/include/Luau/Ast.h: AstLocal, AstExprLocal, AstVisitor; Compiler/include/Luau/Compiler.h: CompileOptions | Parser e compilador oficiais integrados, licença MIT |
| luau-decompiler-master.zip | README: motor offline Rust; crates/luau-core/src/decompiler/lifter/naming.rs e módulos de lifter; Cargo.toml do CLI | Fonte preservada como backend opcional; não compilado/testado aqui |
| lua-decompiler-ast.zip | README descreve AST e suporte Lua/Luau, processamento offline | Referência arquitetural, não incorporado |
| decompiler-main.zip | README identifica LunaUX, descompilação/disassembly e exemplos | Referência, não incorporado |
| Highlighter-main.zip | README e arquivos src/lexer: destaque por lexer | Inspiração de interface; implementação visual própria simples |
| FxkeDex-main (1).zip | README descreve Explorer e ferramentas; arquivo Lua concentra módulos | Inspiração para organização visual, sem integrar recursos de executor |
| react-luau-main.zip | README descreve tradução ReactJS 17 para Luau | Referência para estado e componentes, sem dependência |
| lune-main.zip | README apresenta runtime independente Luau | Referência para ferramentas offline; sem dependência |
| creator-docs-main.zip | README: guias e documentação da API Roblox | Contexto de desenvolvimento; sem conteúdo redistribuído |

Apenas duas fontes de terceiros são distribuídas, nos ZIPs originais enviados. Os respectivos avisos MIT estão em `vendor/`. Não foram copiados arquivos de FxkeDex, Highlighter ou outros projetos para o código próprio.
