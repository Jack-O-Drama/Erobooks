# Livros de criadores — formato JSON v2 (EroBooks 0.2.1)

Registra BOOKs existentes nas quatro categorias. O mod de conteúdo continua responsável pelo plugin, texto, capas e colocação dos livros no mundo. Não exige scripts/quests de registro no pacote do criador, nem alterar o ESP do EroBooks.

## Arquivo e pasta

Crie um JSON com nome único, por exemplo `MeuAutor_MeuPacote.json`, neste local do jogo:

`Data/SKSE/Plugins/StorageUtilData/EroBooks/Packs/MeuAutor_MeuPacote.json`

Na raiz de um mod/ZIP para MO2, comece em `SKSE/`, sem Data adicional. Somente JSONs diretamente em Packs são lidos; não há pesquisa recursiva. Use `.json` minúsculo e UTF-8 sem BOM. Nomes únicos evitam sobrescritas entre autores.

## Modelo

```json
{
  "0": [
    "romance|MeuMod.esp|0x000800",
    "erotic|MeuMod.esp|0x000801",
    "explicit|MeuMod.esp|0x000802",
    "dark|MeuMod.esp|0x000803"
  ]
}
```

Os IDs acima são fictícios. A chave `"0"` é fixa e contém todas as entradas. Não é o ID da categoria. Ela é numérica para que a grafia dos caminhos consultados no JSON não possa ser alterada pelo cache case-insensitive de strings do Papyrus. O objeto externo é necessário porque a implementação JsonUtil verificada descarta arrays na raiz.

Cada entrada: `genero|NomeDoPlugin.ext|0xIDLOCAL`, sem espaços ao redor dos separadores. Espaços pertencentes ao nome do plugin são permitidos. O nome do gênero é comparado sem distinção de caixa; `Romance`, `romance` e `ROMANCE` funcionam como valores. A grafia dos valores pode mudar no log devido ao cache, sem afetar a categoria.

| Primeiro campo | Categoria no MCM | ID da API |
|---|---|---:|
| romance | Romance | 1 |
| erotic | Erótico | 2 |
| explicit | Explícito | 3 |
| dark | BDSM / Dark Fantasy | 4 |

Aceita um pacote vazio `{"0": []}`. Não adicione `schema`, `books`, `name`, comentários ou outros membros na raiz. Não repita a chave `0`. Não use o formato antigo `{"romance": [...]}`: ele dependia da grafia das chaves que atravessavam o cache de strings.

## Identificação do livro

Informe o plugin ativo que contém o BOOK base e seu ID local. Não use referência colocada no mundo, título traduzido ou EditorID.

- Plugin completo: ID local de até 24 bits. Exemplo `05000800` em `MeuMod.esp` vira `MeuMod.esp|0x000800`, removendo os dois dígitos de ordem de carregamento.
- Plugin light (ESL ou ESP/ESM marcado light): apenas os 12 bits locais. `FE123800` vira `MeuMod.esp|0x800`.
- Compactação dos FormIDs ou mudança de nome do plugin exige atualizar o manifesto.
- Zero, texto hexadecimal inválido, IDs acima de `0xFFFFFF` e IDs light acima de `0xFFF` são rejeitados. Um ID completo numericamente indistinguível de um ID local não pode ser identificado automaticamente: confira a origem do registro.

A categoria usa os valores do MCM: intensidade, preferência, meia-vida, familiaridade e cooldown. Não há metadados individuais de efeito por livro.

## Recarga e precedência

O scan ocorre na inicialização/carregamento de save e no botão Recarregar pacotes JSON do MCM. Não há polling durante os ciclos de decaimento. Reinicie o jogo quando necessário para que alterações na montagem do MO2 fiquem visíveis ao processo.

Precedência: `RegisterBook()` por API > JSON > FormLists. Entre classificações JSON discordantes, vence Dark > Explícito > Erótico > Romance, independentemente da ordem dos arquivos. É uma regra de desempate, não uma escala de intensidade. Duplicatas iguais não duplicam bônus ou livros; conflitos aparecem no MCM/log para correção pelo autor.

Os registros JSON ficam em dois bancos de listas próprios da quest Core. Uma recarga constrói o banco inativo e publica o resultado ao terminar. O banco anterior fica inativo até ser reutilizado. As chaves da API e o histórico nunca são usados como armazenamento dos cadastros JSON.

Remover/alterar uma entrada ou arquivo atualiza sua classificação na próxima recarga. API/FormLists podem continuar classificando esse mesmo livro. Histórico e efeitos já aplicados permanecem; efeitos seguem seu decaimento normal. Recarregar não restaura bônus de primeira leitura.

## Erros e contadores

- JSON ilegível, raiz diferente do envelope exato `{"0": [...]}` ou valor de `0` não array: arquivo inteiro ignorado.
- Linha inválida, gênero desconhecido, plugin ausente/inativo, ID errado ou registro que não seja BOOK: apenas a linha é ignorada.
- Pacotes que ficam inválidos perdem os registros JSON anteriores na recarga. Corrigir e recarregar restaura o cadastro, sem apagar histórico.
- Pasta ausente/vazia: zero arquivos e livros JSON.

O MCM mostra arquivos com estrutura válida, livros JSON únicos, erros e conflitos. Um arquivo válido pode ter zero livros utilizáveis. Contagens não incluem cadastros apenas por API/FormLists. Linhas `[EroBooksNG JSON]` detalham erros quando o log Papyrus do jogo estiver habilitado; não dependem de DebugLogging do EroBooks.

O loader faz Unload(False) antes/depois da leitura para evitar cache de conteúdo e não grava os arquivos. Caminhos usados no nativo: `.`, `.0` e `.0[índice]`. Não utiliza PathMembers nem devolve nomes de gênero como caminhos.

## Converter pacotes 0.2.0

Use `tools/convert_packs.py entrada.json saida.json`, com Python 3, ou edite manualmente o modelo. O conversor aceita chaves antigas nas quatro categorias, grava UTF-8 sem BOM, preserva o original e recusa sobrescrever a saída. Ele valida formato/hexadecimal, mas não sabe se o plugin está instalado, se é light ou se o registro é BOOK. Instale somente a cópia convertida. Não há suporte simultâneo ao formato antigo no runtime.

## Dependências e testes

Continua usando PapyrusUtil/StorageUtil/JsonUtil e SKSE já requeridos. JsonUtil precisa expor JsonInFolder, Load, Unload, IsGood, GetErrors, IsPathObject, IsPathArray, PathCount e GetPathStringValue. Compilação usa os PSC oficiais dessas dependências. Não distribuir/instalar stubs no lugar delas.

Os testes locais simulam o cache de strings e as dependências; não equivalem ao Skyrim. Execute `TESTES_JSON.md` após compilar a 0.2.1. Os modelos de teste ficam fora de Data e não são ativados automaticamente.
