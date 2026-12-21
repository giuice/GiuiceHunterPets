-- Brazilian Portuguese. Must define every key of ghp-enUS.lua (tests/locale_parity_test.lua).
-- Wording follows the ptBR client: hunter pets are "ajudantes".
local L = LibStub("AceLocale-3.0"):NewLocale("GiuiceHunterPets", "ptBR")
if not L then return end

-- Stable window
L["WINDOW_TITLE"] = "Visualizador de ajudantes de caçador do Giuice"
L["SEARCH_OPTIONS"] = "Opções de busca"
L["FAMILY"] = "Família"
L["DIET"] = "Dieta"
L["NORMAL"] = "Normal"
L["STABLE_UNLOADED"] = "Os dados do estábulo não estão disponíveis no momento. Para ver todos os dados do estábulo, talvez seja preciso sair da instância ou falar com um mestre de estábulo."
L["STABLE_EMPTY"] = "Nenhum ajudante do estábulo foi retornado para este caçador."
L["ACTIVE_PETS_HINT"] = "Apenas seus ajudantes ativos estão listados abaixo."
L["FAMILY_FILTER_ALL"] = "Todas as famílias"
L["FAMILY_FILTER_COUNT"] = "%d famílias"
L["NO_SEARCH_MATCH"] = "Nenhum ajudante corresponde à sua busca."
L["NO_PET_TO_SHOW"] = "Nenhum ajudante para mostrar ainda. Os ajudantes aparecerão aqui assim que o jogo retornar seus ajudantes ativos ou do estábulo."
L["LOADED_MESSAGE"] = "GiuiceHunterPets carregado com sucesso!"

-- Main window views
L["TAB_MY_PETS"] = "Meus ajudantes"
L["TAB_PET_FINDER"] = "Localizador de ajudantes"

-- Pet finder (wild pets from the addon data)
L["FINDER_CLASSIFICATION"] = "Classificação"
L["FINDER_CLASS_ALL"] = "Todos"
L["FINDER_CLASS_RARE"] = "Raros"
L["FINDER_CLASS_ELITE"] = "Elite"
L["FINDER_CLASS_RARE_AND_ELITE"] = "Raros e elite"
L["FINDER_RESULT_COUNT"] = "%d ajudantes encontrados"
L["FINDER_NO_MATCH"] = "Nenhum ajudante selvagem corresponde à sua busca."
L["FINDER_SELECT_HINT"] = "Selecione um ajudante na lista para ver os detalhes."
L["FINDER_ZONE"] = "Zona: %s"
L["FINDER_SHOW_ON_MAP"] = "Mostrar no mapa"
L["UNKNOWN_LOCATION"] = "Local desconhecido"
L["FINDER_INSTANCE_NO_MAP"] = "Dentro de uma instância - sem mapa"
L["FINDER_MAP_IN_COMBAT"] = "O localizador de ajudantes não pode abrir o mapa-múndi durante o combate."

-- Minimap button tooltip
L["MINIMAP_LEFT_CLICK"] = "Clique esquerdo: mostrar/ocultar a janela de ajudantes"
L["MINIMAP_RIGHT_CLICK"] = "Clique direito: abrir as configurações"

-- World-map pin tooltip
L["PIN_LEVEL_RANGE"] = "Nível %d-%d"
L["PIN_SPAWN_POINTS"] = "%d pontos de surgimento (exibidos ao passar o mouse)"
L["PIN_CLICK_WAYPOINT"] = "Clique para pôr um marcador no mapa"
L["PIN_WAYPOINT_INVALID_MAP"] = "Você não pode pôr um marcador neste mapa."
L["PIN_ABILITIES"] = "Habilidades:"

-- Pet family diet (food types)
L["DIET_MEAT"] = "Carne"
L["DIET_FISH"] = "Peixe"
L["DIET_RAW_MEAT"] = "Carne crua"
L["DIET_RAW_FISH"] = "Peixe cru"
L["DIET_CHEESE"] = "Queijo"
L["DIET_BREAD"] = "Pão"
L["DIET_FUNGUS"] = "Fungo"
L["DIET_FRUIT"] = "Fruta"

-- Creature classification (labels with no matching Blizzard global string)
L["CLASSIFICATION_TRIVIAL"] = "Trivial"
L["CLASSIFICATION_MINOR"] = "Menor"

-- Unit tooltip
L["UNIT_TOOLTIP_HEADER"] = "Informações de ajudante de caçador:"
L["UNIT_CLASSIFICATION"] = "Classificação: %s"
L["UNIT_TAMEABLE"] = "Domável: %s"
L["TAMEABLE_YES_REQUIRES_BM"] = "Sim - Requer Domínio das Feras"
L["TAMEABLE_YES_EXOTIC"] = "Sim (Exótico)"
L["CREATURE_ID"] = "ID da criatura: %s"

-- Settings panel
L["SETTING_STABLE_MASTER_PINS"] = "Mostrar marcadores de mestres de estábulo"
L["SETTING_STABLE_MASTER_PINS_TOOLTIP"] = "Ativa ou desativa os marcadores de mestres de estábulo no mapa-múndi e no minimapa"
L["SETTING_WORLD_MAP_PINS"] = "Mostrar marcadores de ajudantes no mapa-múndi"
L["SETTING_WORLD_MAP_PINS_TOOLTIP"] = "Ativa ou desativa a exibição dos locais de ajudantes domáveis no mapa-múndi."
L["SETTING_PINS_ALL"] = "Marcadores de todos os ajudantes"
L["SETTING_PINS_RARE"] = "Marcadores de ajudantes raros"
L["SETTING_PINS_ELITE"] = "Marcadores de ajudantes elite"
L["SETTING_PINS_RARE_AND_ELITE"] = "Marcadores de ajudantes raros e elite"
L["SETTING_PINS_DISABLED"] = "Desativar marcadores de ajudantes"
L["SETTING_MINIMAP_PINS"] = "Mostrar marcadores de ajudantes no minimapa"
L["SETTING_MINIMAP_PINS_TOOLTIP"] = "Ativa ou desativa a exibição de ajudantes domáveis próximos no minimapa"
L["SETTING_UNIT_TOOLTIPS"] = "Mostrar informações de ajudante nas dicas de feras"
L["SETTING_UNIT_TOOLTIPS_TOOLTIP"] = "Ativa ou desativa as linhas de ajudante de caçador (família, classificação, domável, ID da criatura) adicionadas às dicas de feras"
L["SETTING_NAME_LANGUAGE"] = "Idioma dos nomes do banco de dados"
L["SETTING_NAME_LANGUAGE_TOOLTIP"] = "Escolha o idioma usado para nomes de ajudantes, famílias e zonas do banco de dados do addon, ou mostre chinês/português e inglês juntos."
L["SETTING_NAME_LANGUAGE_AUTO"] = "Seguir o cliente"
L["SETTING_NAME_LANGUAGE_BILINGUAL"] = "Chinês + inglês (bilíngue)"
L["SETTING_NAME_LANGUAGE_BILINGUAL_PTBR"] = "Português (Brasil) + inglês (bilíngue)"
L["SETTING_NAME_LANGUAGE_ENGLISH"] = "Inglês"
L["SETTING_NAME_LANGUAGE_CHINESE"] = "Chinês (simplificado)"
L["SETTING_NAME_LANGUAGE_PORTUGUESE"] = "Português (Brasil)"
