# Testes realizados

Ambiente: Linux x86_64, g++ C++17, bibliotecas estáticas Luau compiladas a partir do ZIP fornecido. Testes Python unittest: 10/10 passaram. Casos: serviço, shadowing, closure, comentários/strings, colisão, preservação de nomes, typeof, entrada inválida, declaração múltipla e campos de tabela. Em cada transformação aceita o motor verifica bytecode idêntico em O0 e O1 sem depuração. Não houve execução de código submetido.

Não testados: build em Termux/Android, compatibilidade Roblox/Delta (não é um executor), backend Rust, renderização em navegador Android real, cobertura ampla de linguagem e equivalência de descompilação. Os testes não justificam uma alegação de 0% de erros gerais.

Teste adicional: servidor HTTP local e rota de análise verificados em Linux, com renomeação via POST e retorno válido.
