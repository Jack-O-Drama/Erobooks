# EroBooks Framework

*Algumas histórias continuam com você depois de fechar o livro.*

**EroBooks é um framework de leitura baseado em SLO Aroused NG.** Livros compatíveis influenciam a excitação da personagem de acordo com a categoria da obra, as preferências do jogador e o tempo dedicado à leitura.

Criadores podem adicionar suporte aos seus livros por meio de arquivos JSON, sem editar o plugin do EroBooks ou escrever scripts.

## Como funciona

Ao fechar um livro compatível, o framework avalia o tempo de leitura e aplica a contribuição correspondente no SLO Aroused NG. Os efeitos diminuem com o passar do tempo no jogo, e as releituras têm rendimento reduzido.

O framework oferece quatro categorias:

| Categoria | Identificador no JSON |
| --- | --- |
| Romance | `romance` |
| Erotic | `erotic` |
| Explicit | `explicit` |
| Dark | `dark` |

Para cada categoria, o jogador pode configurar sua preferência no MCM:

- **Gosta:** a leitura pode aumentar a excitação.
- **Neutro:** a leitura não acrescenta uma nova contribuição de excitação.
- **Repulsa:** a leitura pode reduzir a excitação.

A intensidade e a duração dos efeitos podem ser ajustadas. A classificação identifica o gênero do livro; a reação depende das preferências configuradas.

## Recursos

- Integração com SLO Aroused NG para aplicar os efeitos da leitura.
- Preferências individuais para as quatro categorias.
- Tempo mínimo de leitura e contribuição proporcional ao tempo até o limite configurado.
- Intervalo entre leituras aceitas do mesmo livro e redução do efeito em releituras.
- Decaimento dos efeitos ao longo do tempo no jogo.
- Menu MCM com configurações, diagnóstico e recarga dos pacotes JSON.
- Integração de livros por plugin de origem e FormID local.

O sistema mede o tempo em que o livro permanece aberto; não verifica se todas as páginas foram lidas. Apenas livros registrados no framework recebem uma categoria: o EroBooks não analisa automaticamente o título ou o texto da obra.

## Requisitos

| Mod | Finalidade |
| --- | --- |
| **SLO Aroused NG** | Base do sistema de excitação. Instale também todas as dependências obrigatórias indicadas na página dele. |
| **powerofthree’s Papyrus Extender** | Necessário para detectar os eventos de leitura. É obrigatório para o EroBooks. |
| **SkyUI** | Necessário para o menu de configuração MCM. |

Use versões compatíveis com seu Skyrim e SKSE. O EroBooks foi testado pelo autor com **SLO Aroused NG 3.3.5**.

## Instalação

Os arquivos `.pex` são os scripts compilados utilizados pelo jogo. Com eles incluídos no download, não é necessário compilar os fontes `.psc` para jogar.

1. Instale os requisitos e suas dependências.
2. Instale os arquivos do EroBooks pelo seu gerenciador de mods e ative o plugin `.esp`.
3. Instale um pacote JSON que registre os livros desejados e os mods que fornecem esses livros.
4. Inicie o jogo pelo SKSE e ajuste suas preferências no MCM do EroBooks.

### Download pelo GitHub

Você pode baixar o repositório pela opção **Code → Download ZIP**. Extraia o arquivo e use a pasta que contém o plugin `.esp` como raiz do mod: `Scripts`, `Interface` e as demais pastas do jogo devem ficar ao lado dele.

Para instalar pelo MO2, compacte o conteúdo dessa pasta em um ZIP e instale-o normalmente. Se utilizar diretamente o ZIP do GitHub, ajuste a raiz no instalador para a pasta que contém o `.esp`; o ZIP pode incluir uma pasta externa com o nome do repositório.

Os arquivos `.psc` são fornecidos para consulta e modificação. O jogo utiliza os `.pex` correspondentes.

## Integração de livros por JSON

Crie um arquivo com nome único, como `SeuAutor_SeuPacote.json`, e instale-o em:

```text
Data/SKSE/Plugins/StorageUtilData/EroBooks/Packs/SeuAutor_SeuPacote.json
```

Dentro de um pacote de mod, o caminho normalmente começa em `SKSE/`, pois o gerenciador instala seu conteúdo dentro de `Data`.

### Exemplo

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

**Os nomes e IDs acima são fictícios.** Substitua-os pelos dados reais dos seus livros.

Cada entrada segue o formato:

```text
categoria|Plugin.ext|0xFormIDLocal
```

- A chave externa **`"0"` é fixa** e contém todas as entradas. Ela não representa uma categoria.
- Utilize uma das quatro categorias da tabela.
- Informe o nome completo do plugin de origem, incluindo `.esp`, `.esm` ou `.esl`.
- Utilize o **FormID local do registro BOOK**, sem o prefixo da ordem de carregamento. Não use o ID de uma referência colocada no mundo.
- Não adicione espaços extras em torno dos separadores `|`.
- Salve em **UTF-8 sem BOM**, com a extensão `.json`, sem comentários ou vírgula após a última entrada.
- Coloque o arquivo diretamente em `EroBooks/Packs/`, sem subpastas.

Exemplos de conversão: um FormID completo `05000800` corresponde ao local `0x000800`. Para um plugin leve, `FE123800` corresponde ao local `0x800`.

O JSON apenas classifica livros que já existem. Ele não cria livros nem os distribui em lojas, recipientes ou NPCs. Você pode registrar vários livros no mesmo arquivo; separar pacotes por mod facilita a manutenção.

Após instalar ou alterar um pacote, use a recarga de JSON no MCM. Se adicionou arquivos novos pelo gerenciador, reinicie o jogo para que estejam disponíveis. Confira os contadores e o diagnóstico do MCM para verificar o carregamento.

## Atualizações e problemas

Ao atualizar, mantenha os `.psc` e `.pex` da mesma versão. Alterar apenas um `.psc` não modifica o comportamento no jogo: o `.pex` também precisa ser recompilado e atualizado.

Ao reportar um problema, informe a versão do EroBooks, do Skyrim e do SLO Aroused NG, os passos para reproduzir e, quando envolver integração de livros, o JSON utilizado e os contadores exibidos no MCM. Se houver log do Papyrus, inclua os trechos identificados por `[EroBooksNG]` ou `[EroBooksNG JSON]`.

## Créditos

Agradecimentos aos autores e colaboradores de **SLO Aroused NG**, **SKSE**, **SkyUI**, **PapyrusUtil** e **powerofthree’s Papyrus Extender**, que fornecem os recursos utilizados pelo framework.
