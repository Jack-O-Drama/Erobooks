# API v1 — EroBooks Framework 0.2.1

Acesso: propriedade tipada `EBF_Core Property Core Auto`, preenchida com EBF_CoreQuest no CK. Não existe lookup por FormID hardcoded. O contrato é para o jogador, não para um Actor arbitrário.

## Classificação e consulta

| Método | Retorno / semântica |
|---|---|
| `GetAPIVersion()` | 1 |
| `RegisterBook(Book, Int)` | Bool; define override persistente de categoria, 1–4 |
| `UnregisterBook(Book)` | Remove override da API; JSON/FormLists continuam válidos |
| `GetBookCategory(Book)` | 0 desconhecido; 1 Romance; 2 Erótico; 3 Explícito; 4 BDSM/Dark Fantasy |
| `GetBookReadCount(Book)` | Total de sessões aceitas, desde instalação ou ResetHistory |
| `GetBookFamiliarity(Book)` | 0–4 leituras recentes saturadas; retorna 0 após recuperação |
| `GetLastBook()` | Último livro com sessão aceita, ou None |
| `GetLastCategory()` | Categoria da última sessão aceita |
| `GetLastAppliedDelta()` | Contribuição calculada e enviada ao SLO na última leitura (não é confirmação de execução da DLL) |
| `GetReadingStimulation()` | Soma atual dos oito efeitos próprios, positiva ou negativa |
| `Backend.GetTotalArousal()` | Float total sem clamp 0–100; não é Exposure |
| `Backend.IsReady()` | Verificação de versão SLO; não diagnostica DLL/instalação inteira |
| `SyncGlobals()` | Atualiza amostras das duas Globals se backend responde à versão |

Precedência: override por API > JSON > FormLists. Dentro dos JSONs e, separadamente, das FormLists, Dark > Explicit > Erotic > Romance. Registro repetido do mesmo livro pela API é idempotente no índice; o último override da API vence. Addons devem evitar disputar a classificação. Nada modifica o registro BOOK no plugin.

StorageUtil usa os Book base como chave de proprietário para `EBF.v1.Category`, `EBF.v1.TotalReads`, `EBF.v1.RecentReads`, `EBF.v1.LastDay`. Índices `EBF.v1.History` e `EBF.v1.Registered` são de propriedade da quest Core. Não usar `None` como proprietário dessas chaves, nem limpar StorageUtil globalmente.

Criadores podem cadastrar livros sem scripts por JSON: veja `PACOTES_JSON.md`. A API e as FormLists continuam disponíveis. O cadastro JSON usa listas próprias e é reconstruído ao carregar o save. Registros da API em StorageUtil dependem do co-save; addons devem reconstruí-los se ele for perdido. Histórico perdido não é recuperado pelos JSONs.

### Carregador JSON (0.2.0)

| Método | Resultado |
|---|---|
| `ReloadBookPacks()` | Bool; False se ocupado; True se concluiu o scan, mesmo que existam erros de arquivos/entradas |
| `GetJsonPackCount()` | Arquivos com estrutura válida no último scan |
| `GetJsonBookCount()` | Livros únicos registrados via JSON |
| `GetJsonErrorCount()` | Arquivos/entradas ignorados por erro |
| `GetJsonConflictCount()` | Ocorrências de classificação discordante entre entradas |
| `IsLoadingBookPacks()` | Recarga em andamento |

StorageUtil reserva na quest Core as listas `EBF.json.a.1` a `EBF.json.a.4` e `EBF.json.b.1` a `EBF.json.b.4`. São bancos internos alternados; não editar essas chaves por addons. O carregador nunca usa/desfaz `EBF.v1.Category` nem escreve no histórico. Os demais métodos auxiliares JSON do Core são implementação interna, sem contrato de extensão.

## Entrada de leitura

`Int ProcessReading(Book akBook, Float seconds)` é a entrada usada pelo detector e por um addon que forneça outro leitor. `seconds` deve ser tempo real de uma sessão que acabou; não é tempo de jogo. Um addon que também observe a sessão nativa não deve duplicar a chamada. Não há suporte a atores NPC.

| Código | Resultado |
|---:|---|
| 1 | Sessão aceita; contribuição pode ser zero por preferência/cap/familiaridade |
| -1 | Livro não classificado ou None |
| -2 | Framework/categoria desativado, ou propriedades essenciais ausentes |
| -3 | Duração abaixo do mínimo |
| -4 | Cooldown individual ativo |
| -5 | Versão SLO ausente/inferior à versão-alvo |
| -6 | Transação/recarga JSON em andamento; rejeição silenciosa, sem evento recursivo |

Rejeições não alteram histórico. Leituras aceitas com contribuição zero contam e renovam o prazo de recuperação. `FirstRead` significa primeira sessão aceita pelo EroBooks nesse histórico, não o flag Read do Skyrim.

Fórmula solicitada: `intensidade × preferência (-1/0/+1) × familiaridade (1/.6/.25/0) × min(segundos/tempoCompleto, 1)`. Abaixo do mínimo, rejeita antes. Os caps reduzem a contribuição aplicada. Ainda não há atenuação adicional baseada no arousal total.

## Eventos

Registrar no seu Form/Alias/ActiveEffect conforme a API SKSE. Repetir registros em seu OnPlayerLoadGame, usando alias quando necessário. Eventos são notificações assíncronas, sem garantia de entrega durável ou ordem entre listeners. Não modificar o framework recursivamente durante callbacks.

### Eventos tipados via ModEvent

```papyrus
RegisterForModEvent("EBF_BookRead", "OnRead")

Event OnRead(Form bookForm, Int category, Float seconds, Float delta, Bool firstRead, Int recentCount)
EndEvent
```

`EBF_FirstRead` usa exatamente a mesma assinatura. É emitido adicionalmente apenas na primeira sessão aceita.

```papyrus
Event OnReadingStarted(Form bookForm, Int category)
EndEvent

Event OnReadingRejected(Form bookForm, Int reason)
EndEvent
```

Registrar estes handlers em `EBF_ReadingStarted` e `EBF_ReadingRejected`, respectivamente. Sessões nativas de livro desconhecido/desativado são ignoradas antes de iniciar; não geram eventos de leitura. Rejeições de ProcessReading geram evento, exceto -6.

### Eventos padrão via SendModEvent

`EBF_Ready`: strArg="0.2.1", numArg=1 (versão da API); significa inicialização/scan JSON e registros de eventos feitos, **não** que todas as dependências ou pacotes estão saudáveis. Consultar Backend.IsReady e os contadores JSON. Recarga manual não emite EBF_Ready.

`EBF_ArousalSampled`: strArg vazio, numArg=arousal total. Emitido quando uma sincronização observa total diferente; pode ter origem em outros mods. Não é notificação de cada alteração instantânea.

```papyrus
Event OnArousalSampled(String eventName, String strArg, Float total, Form sender)
EndEvent
```

## Manutenção

- `SetEnabled(Bool)`: cancela sessão corrente e altera flag; mantém histórico/efeitos antigos.
- `CancelSession()`: cancela só sessão em progresso, sem recompensa.
- `ClearEffects()`: remove somente as oito chaves `EroBooksNG_v1_C1_Positive` até `EroBooksNG_v1_C4_Negative`; não mexe em Exposure nem em efeitos alheios.
- `ResetHistory()`: zera histórico de todos os livros rastreados e última leitura; mantém classificação e efeitos ativos. Permite novamente primeiros bônus.
- `Initialize()`: operação de ciclo de vida usada no init/load; não chamar durante callbacks de leitura.

Exemplo de consumidor em `examples/EBF_ListenerExample.psc`. Não há integração pronta com DDF, SPVS ou OStim; cada consumidor precisará de um adaptador compatível com sua própria API.


0.1.1: o backend mantém um relógio próprio e publica contribuições planas no SLO. O primeiro carregamento zera os oito efeitos legados. A API pública Core conserva assinaturas; leituras durante atualização ocupada retornam -6 sem consumir histórico. Consultas do backend atualizam o decaimento antes de ler o resultado.

## Formato dos pacotes na 0.2.1

A API Papyrus permanece v1; o formato de arquivo JSON passou para v2 (`{"0":["romance|Plugin.esp|0x800"]}`). Não há campos de versão no JSON. Os JSONs por chaves de categoria da 0.2.0 são rejeitados com instrução de conversão, para evitar resultados dependentes do cache BSFixedString. Veja PACOTES_JSON.md.
