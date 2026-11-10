# Data Refresh Runbook

## Visao Geral

`Data.lua` na raiz do repo eh o **baseline confiavel** (dataset shippado, validado por jogadores). O scrapper aplica atualizacoes do Wowhead em cima dele:

- Se Wowhead funciona pro pet -> scrapper vence.
- Se Wowhead falha pro pet -> usa o registro do `Data.lua` como fallback.
- Se uma familia inteira nao parseia ou nao tem cache -> carrega todos pets daquela familia direto do baseline.
- Build so falha se **zero** registros foram produzidos no total.

## Backends disponiveis

Existem dois CLIs equivalentes:

| Modulo | Velocidade | Quando usar |
|---|---|---|
| `scrapper.refresh_data_v_fast` | ~3-4x mais rapido | **Padrao recomendado.** Usa python urllib com gzip/brotli, keep-alive, headers Chrome completos, referer chain, jitter no delay. |
| `scrapper.refresh_data` | Mais lento, requer `agent-browser` | Fallback se algo der errado no v-fast. Mantido intocado pra estabilidade. |

Cache e manifest sao **compartilhados** entre os dois — pode alternar livremente.

## Passo a Passo (Pets)

### 1. Coleta (uma vez ou ate completar)

```bash
python3 -m scrapper.refresh_data_v_fast collect-pets --limit-pages 200 --delay 2
```

- Resumivel: rerode quantas vezes precisar, ele continua de onde parou.
- Erros HTTP individuais (403, 404, etc.) sao logados no manifest e o run **nao aborta mais**. Continue rodando ate o output reportar 0 paginas novas coletadas.
- Nao precisa mais de `while true; sleep 5; ...` por fora — `_collect_one` engole erros transientes e segue.
- Se Cloudflare comecar a 403'ar: suba `--delay 3` ou `--delay 4`. Espere alguns minutos antes de retomar.

### 2. Build a partir do cache

```bash
python3 -m scrapper.refresh_data_v_fast build-pets --from-cache --output scrapper/generated/Data.candidate.lua
```

- Le o `Data.lua` da raiz como baseline e passa para `generate_pets`.
- Output em `scrapper/generated/Data.candidate.lua` (NAO sobrescreva producao ainda).
- Build agora roda ate o fim mesmo com paginas ruins; usa baseline pra preencher buracos.

### 3. Inspecao dos relatorios

```bash
# Pets recuperados do baseline (scrape falhou, fallback fez efeito)
head -50 scrapper/generated/pet-fallback.md

# Pets sem fallback nem scrape (perdidos nessa rodada — geralmente dungeon pets)
head -50 scrapper/generated/pet-skipped.md

# Diferencas scraper vs baseline pra auditoria manual
head -50 scrapper/generated/pet-scraper-vs-baseline-diff.md
```

Procure no diff log:
- `ZONE_DIFF` -> Wowhead trocou o uiMapId; valide se a nova zona faz sentido.
- `COORD_COUNT_DIFF` -> contagem de coords mudou >50%; pode ser pet movido ou bug do parser.

O `build-pets` tambem roda o resolvedor de areas nos registros com `zone_name` vazio e grava `scrapper/generated/pet-area-resolution.md` (ver "Resolvedor de areas" abaixo).

### 4. Comparacao com producao

```bash
grep -c '\["NpcId"\]' Data.lua scrapper/generated/Data.candidate.lua
git diff --no-index Data.lua scrapper/generated/Data.candidate.lua | head -200
```

O parser do baseline (`scrapper/existing_pet_data.py`) so descarta entradas sem `NpcId`, sem campo `zoneID` ou sem coordenadas validas. Entradas com `zoneID = 0` sao **mantidas** e passam na validacao (`scrapper/lua_export.py`): eh o marcador "sem mapa no mundo" gravado pelo resolvedor de areas (ver abaixo). Com `zone_name` preenchido o registro eh de instancia (o nome eh o da instancia, ex. "Blackwing Lair", e o pet finder mostra "Inside an instance - no map"); com `zone_name = ""` o local eh desconhecido (o pet finder mostra "Unknown location"). Nenhum dos dois recebe pin. Diferenca de contagem entre candidate e `Data.lua` deve ser explicada pelos relatorios.

### 5. Substituicao em producao

So substitua `Data.lua` quando:

- `pet-fallback.md` esta dentro do esperado (sem regressoes massivas).
- `pet-scraper-vs-baseline-diff.md` foi auditado linha a linha e os mismatches sao aceitaveis.
- `pet-validation-errors.md` esta vazio/ausente.
- Spot-check de pets de expansao atual existe no output.

```bash
cp Data.lua Data.lua.bak
cp scrapper/generated/Data.candidate.lua Data.lua
```

## Resolvedor de areas (`scrapper/area_map_resolver.py`)

Quando o `g_mapperData` do Wowhead nao traz `uiMapId`, o build cai no location do Wowhead (um ID da AreaTable) e deixa `zone_name` vazio. Esse ID nao eh uiMapID: o addon poe o pin num mapa sem relacao ou em nenhum. O resolvedor converte esses IDs usando as tabelas do cliente da Blizzard (UiMapAssignment, UiMap, AreaTable, Map) e so escolhe mapas jogaveis (Zone ou Orphan, mundo aberto, com posicao de mundo). As regras estao na docstring do modulo.

- Tabelas de referencia: `scrapper/reference/blizzard/` (`UiMap.csv`, `UiMapAssignment.csv`, `AreaTable.csv`, `Map.csv`), copias reduzidas dos exports CSV do wago.tools. Build e URLs de origem em `manifest.json` (atualmente build 12.1.5.70783).
- Atualizar as tabelas para um build novo (baixe os 4 CSVs completos do wago.tools numa pasta):

```bash
python -m scrapper.area_map_resolver prepare-tables --source <pasta-com-os-csv> --build <build>
```

- Aplicar a um arquivo de dados (so reescreve `zone_name`/`zoneID` dos registros com `zone_name` vazio e `zoneID` diferente de 0; recusa gravar se outra linha mudar ou se `--output` for igual a `--input`):

```bash
python -m scrapper.area_map_resolver apply
# padroes (--kind pets): --input Data.lua --output scrapper/generated/Data.area-resolved.candidate.lua --report scrapper/generated/area-resolution-report.md
python -m scrapper.area_map_resolver apply --kind stable-masters
# padroes: --input StableMastersData.lua --output scrapper/generated/StableMastersData.area-resolved.candidate.lua --report scrapper/generated/stable-master-area-resolution.md
```

- Os builds tambem rodam o resolvedor: `build-pets` grava `scrapper/generated/pet-area-resolution.md` e `build-stable-masters` grava `scrapper/generated/stable-master-area-resolution.md` (o mesmo caminho do `apply --kind stable-masters`: a ultima execucao sobrescreve o relatorio). Para stable masters nao ha checagem de coordenadas (ela compara pets da mesma familia).
- Resultado por registro:
  - Resolvido: recebe `zone_name` e `zoneID` do mapa escolhido (Zone ou Orphan jogavel).
  - Area dentro de uma instancia (dungeon, raid, scenario...): `zoneID = 0` e `zone_name` = nome do Map da instancia em ingles (ex. area 2677 -> "Blackwing Lair"). O pet finder mostra esse nome e "Inside an instance - no map" no lugar do botao "Show on map".
  - Nao resolvido no mundo aberto (sem assignment, ambigua, coordenadas sem corroboracao...): `zone_name = ""` e `zoneID = 0`, ou seja "local desconhecido".
  - Nenhum uiMap tem ID 0, entao registros com `zoneID = 0` nunca recebem pin.
- O candidate vai para `scrapper/generated/` e eh promovido **a mao**, depois de revisar o relatorio:

```bash
cp Data.lua Data.lua.bak
cp scrapper/generated/Data.area-resolved.candidate.lua Data.lua
# stable masters:
cp StableMastersData.lua StableMastersData.lua.bak
cp scrapper/generated/StableMastersData.area-resolved.candidate.lua StableMastersData.lua
```

Estado em 2026-11-09 (historico): o `Data.lua` da raiz tinha 341 registros com `zone_name` vazio e um ID de area no `zoneID`; `StableMastersData.lua` tinha 26 e nao passava pelo resolvedor.

Estado em 2026-11-10: os dois candidates foram **promovidos** para a raiz (relatorios em `scrapper/generated/area-resolution-report.md` e `scrapper/generated/stable-master-area-resolution.md`).

- `Data.lua`: dos 341, 138 resolvidos para um uiMap, 158 com nome de instancia (61 dungeon, 40 raid, 57 scenario) e 45 desconhecidos; 203 registros tem `zoneID = 0`.
- `StableMastersData.lua`: dos 26 (nenhum recebia pin antes, porque nenhum ID de area coincidia com um uiMapID), 17 resolvidos, 4 com nome de instancia e 5 desconhecidos.
- Ressalva: tres stable masters resolvidos sao duvidosos e ainda nao foram conferidos no jogo, porque o mapa escolhido pode nao ser o das coordenadas: Beastkeeper Krista (area Elysian Hold -> Bastion, pela area pai), Darwishi (area Vision of the Twisting Sands -> uiMap 1571 Uldum, Orphan) e Klystere (area Seat of the Archon -> uiMap 2017 Spires of Ascension, Orphan).
- Rodar o resolvedor de novo sobre os arquivos da raiz nao muda nada (nao restam registros com ID de area). Em `tests/python/test_area_map_resolver.py`, `ShippedDataTest` e `ShippedStableMastersTest` verificam isso nos arquivos da raiz (sem ID de area, 45/203 e 5/9 registros sem mapa, 7.275 e 401 registros, resolvedor sem efeito). Os testes do resultado da resolucao (138/158/45 e 17/4/5, registros especificos) rodam sobre fixtures em `tests/python/fixtures/`, extraidas do commit b381999 (antes da promocao): `pet_area_records_b381999.lua` (os 341 registros com ID de area mais os 233 registros posicionados que a checagem de coordenadas le) e `stable_master_area_records_b381999.lua` (os 26 registros).

## Passo a Passo (Stable Masters)

### Coleta + Build

```bash
python3 -m scrapper.refresh_data_v_fast collect-stable-masters --limit-pages 200 --delay 2
python3 -m scrapper.refresh_data_v_fast build-stable-masters --from-cache --output scrapper/generated/StableMastersData.lua
```

O build roda o resolvedor de areas antes da validacao e grava `scrapper/generated/stable-master-area-resolution.md`; revise esse relatorio antes de promover.

### Promocao

```bash
# Backup se ja existir, depois copia pra raiz
test -f StableMastersData.lua && cp StableMastersData.lua StableMastersData.lua.bak
cp scrapper/generated/StableMastersData.lua StableMastersData.lua
```

Stable masters **nao tem baseline shippado**; build skip-and-continue por registro mas sem fallback. Se zero stable masters validarem -> exit 1 com `stable-master-blockers.md`.

Antes de promover release, valide que `StableMastersData.lua` foi carregado pelo TOC antes de `StableMasterIndex.lua` e `StableMasterPins.lua`. A feature in-game usa `StableMasterIndex.lua` para indexar por `zoneID` e `StableMasterPins.lua` para renderizar pins independentes de pet pins.

Neutral records (`faction = "Neutral"`) sao tratados como visiveis para ambas as faccoes na v1. Se a fonte mudar a semantica desse campo, revise a regra antes de promover nova base.

### Verificacao in-game obrigatoria

- Hunter Horde em zona com stable masters Horde/Neutral: world map e minimap mostram pins esperados; Alliance-only nao aparece.
- Hunter Alliance em zona com stable masters Alliance/Neutral: world map e minimap mostram pins esperados; Horde-only nao aparece.
- Tooltip do pin mostra nome, "Stable Master" (texto do cliente, `MINIMAP_TRACKING_STABLEMASTER`), zona e faccao.
- Toggle `Show Stable Master Pins` remove e restaura pins do world map e minimap sem `/reload`.
- Toggle e filtros de pet pins continuam funcionando sem alterar pins de stable master.
- Confirmar que `Interface\\Icons\\INV_Misc_Horseshoe_01` (icone usado em `StableMasterPins.lua`) renderiza como icone de stable master; se aparecer textura ausente, escolher fallback antes do release.

## Onde Fica o Estado

- `scrapper/generated/cache/` — paginas HTML cacheadas (compartilhado entre v-fast e classico).
- `scrapper/generated/refresh-manifest.json` — status por URL (ok / parse_error / error).
- Manifesto agora se auto-cura: pagina marcada como `parse_error` que parseia OK em build subsequente volta a `ok`.

## Limpeza de Cache Lixo

Runs antigas do `agent-browser` deixaram stubs de 39 bytes marcados como `ok`. Pra detectar e limpar:

```bash
python3 -c "
import json
from pathlib import Path
m_path = Path('scrapper/generated/refresh-manifest.json')
m = json.loads(m_path.read_text())
removed = []
for key, e in list(m['sources'].items()):
    p = Path(e['path']) if e.get('path') else None
    if p and p.exists() and p.stat().st_size < 1000:
        p.unlink()
        del m['sources'][key]
        removed.append(e['url'])
m_path.write_text(json.dumps(m, indent=2, sort_keys=True) + chr(10))
print(f'Removed {len(removed)} stub entries')
"
```

Depois rode `collect-pets` novamente — vai re-baixar essas paginas com headers corretos.

## Quando Usar `--reset-cache`

Quase nunca. So quando:
- Mudou estrutura de cache key.
- Quer forcar recoleta total (vai demorar horas mesmo com v-fast).

```bash
python3 -m scrapper.refresh_data_v_fast collect-pets --limit-pages 1 --delay 2 --reset-cache
```

## Diagnostico de Falhas

Se `build-pets` exit 1 (zero registros — caso extremo):

```bash
sed -n '1,120p' scrapper/generated/pet-refresh-blockers.md
```

Causas plausiveis:
- Cache totalmente vazio E `Data.lua` ausente.
- `Data.lua` corrompido a ponto do parser nao achar `GHP.pet_by_zones = {`.

Se Wowhead esta retornando 403 em massa:
- Continue rodando `collect-pets` periodicamente; o build ja nao depende mais de coleta perfeita.
- O baseline cobre o gap.
- Aumente `--delay` no v-fast (default 2; tente 3 ou 4).

Pra inspecionar o manifest:

```bash
python3 -c "
import json
m = json.load(open('scrapper/generated/refresh-manifest.json'))
total = len(m['sources'])
ok = sum(1 for e in m['sources'].values() if e['status'] == 'ok')
print(f'Total: {total}  ok: {ok}  errored: {total - ok}')
"
```

## Source Shape (Referencia)

Validado em 2026-04-28/2026-05-02 com `agent-browser 0.26.0` e `FastFetcher` (urllib + gzip):

- `https://www.wowhead.com/hunter-pets` -> `g_listviews.pets.data` (familias).
- `https://www.wowhead.com/pet=<family-id>` -> `g_listviews.tameable.data` (pets da familia).
- `https://www.wowhead.com/npc=<npc-id>` -> `g_mapperData` (coordenadas).
- `https://www.wowhead.com/search?q=stable%20master` -> `g_listviews.npcs.data`. **Atencao:** desde 2026-05 a busca devolve `data: WH.getPageData("wowhead-guid…")` apontando para um `<script type="application/json" id="data.wowhead-guid…">[…]</script>` no mesmo HTML; `extract_listview_data` segue o ponteiro automaticamente.

Para NPCs sem locais mapeados, Wowhead serve `g_mapperData = []` ou omite a atribuicao — o parser trata os dois como "sem coords" (nao eh erro fatal).

## Decisoes Locked-in

| Topico | Decisao |
|---|---|
| Backend padrao | `refresh_data_v_fast` (FastFetcher python com gzip + keep-alive) |
| Fonte fallback | `Data.lua` shippado eh autoridade |
| `wow_pets.db` | Auxiliar/comparacao apenas |
| Drop em load | Entradas sem `NpcId`, sem campo `zoneID` ou sem coords sao descartadas; `zoneID = 0` eh mantido (com `zone_name` = instancia, ou vazio = local desconhecido) |
| `zoneID = 0` | Sem mapa no mundo, nunca recebe pin. `zone_name` preenchido = nome da instancia (pet finder: "Inside an instance - no map"); `zone_name` vazio = local desconhecido (pet finder: "Unknown location"). Vale para pets e stable masters |
| Area ID do Wowhead (`zone_name` vazio) | Resolvido para uiMapID com as tabelas da Blizzard (`scrapper/area_map_resolver.py`), em `build-pets`, `build-stable-masters` e `apply`; sem mapa -> `zoneID = 0` com o nome da instancia, ou vazio |
| Conflito scraper vs baseline | Scraper vence quando scrape sucede; diff logado |
| Familia (id, nome) | Wowhead vence sobre baseline em fallback |
| `g_mapperData` vazio/ausente | Tratado como "sem coords" (nao fatal); cura manifest |
| Row malformada em listview de familia | Drop apenas a row; familia continua |
| Stable masters | Sem fallback, skip-and-continue por registro; `StableMastersData.lua` promove para raiz e alimenta `StableMasterIndex.lua` + `StableMasterPins.lua` |
| Stable master neutral records | `faction = "Neutral"` visivel para Alliance e Horde na v1 |
| Loop externo `while true` | Nao mais necessario |

## Comandos Equivalentes (referencia rapida)

| Acao | v-fast (recomendado) | classico |
|---|---|---|
| Coletar pets | `python3 -m scrapper.refresh_data_v_fast collect-pets --limit-pages 200 --delay 2` | `python3 -m scrapper.refresh_data collect-pets --limit-pages 200 --delay 5` |
| Build pets | `python3 -m scrapper.refresh_data_v_fast build-pets --from-cache --output scrapper/generated/Data.candidate.lua` | `python3 -m scrapper.refresh_data build-pets --from-cache --output scrapper/generated/Data.candidate.lua` |
| Coletar stable masters | `python3 -m scrapper.refresh_data_v_fast collect-stable-masters --limit-pages 200 --delay 2` | `python3 -m scrapper.refresh_data collect-stable-masters --limit-pages 50 --delay 5` |
| Build stable masters | `python3 -m scrapper.refresh_data_v_fast build-stable-masters --from-cache --output scrapper/generated/StableMastersData.lua` | `python3 -m scrapper.refresh_data build-stable-masters --from-cache --output scrapper/generated/StableMastersData.lua` |
