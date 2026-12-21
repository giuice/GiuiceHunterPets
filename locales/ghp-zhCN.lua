-- Simplified Chinese. Must define every key of ghp-enUS.lua (tests/locale_parity_test.lua).
-- Wording follows the zhCN client: hunter pets are "猎人宠物".
local L = LibStub("AceLocale-3.0"):NewLocale("GiuiceHunterPets", "zhCN")
if not L then return end

-- Stable window
L["WINDOW_TITLE"] = "Giuice 的猎人宠物查看器"
L["SEARCH_OPTIONS"] = "搜索选项"
L["FAMILY"] = "种类"
L["DIET"] = "食物"
L["NORMAL"] = "普通"
L["STABLE_UNLOADED"] = "当前无法获取兽栏数据。要查看完整的兽栏数据，可能需要离开副本或与兽栏管理员对话。"
L["STABLE_EMPTY"] = "该猎人没有返回任何兽栏宠物。"
L["ACTIVE_PETS_HINT"] = "下方仅列出你当前出战的宠物。"
L["FAMILY_FILTER_ALL"] = "所有种类"
L["FAMILY_FILTER_COUNT"] = "%d 个种类"
L["NO_SEARCH_MATCH"] = "没有符合搜索条件的宠物。"
L["NO_PET_TO_SHOW"] = "暂无可显示的宠物。游戏返回你的出战或兽栏宠物后，它们会显示在这里。"
L["LOADED_MESSAGE"] = "GiuiceHunterPets 加载成功！"

-- Main window views
L["TAB_MY_PETS"] = "我的宠物"
L["TAB_PET_FINDER"] = "宠物查找器"

-- Pet finder (wild pets from the addon data)
L["FINDER_CLASSIFICATION"] = "分类"
L["FINDER_CLASS_ALL"] = "全部"
L["FINDER_CLASS_RARE"] = "稀有"
L["FINDER_CLASS_ELITE"] = "精英"
L["FINDER_CLASS_RARE_AND_ELITE"] = "稀有和精英"
L["FINDER_RESULT_COUNT"] = "找到 %d 只宠物"
L["FINDER_NO_MATCH"] = "没有符合搜索条件的野生宠物。"
L["FINDER_SELECT_HINT"] = "在列表中选择一只宠物以查看详情。"
L["FINDER_ZONE"] = "区域：%s"
L["FINDER_SHOW_ON_MAP"] = "在地图上显示"
L["UNKNOWN_LOCATION"] = "未知位置"
L["FINDER_INSTANCE_NO_MAP"] = "副本内 - 无地图"
L["FINDER_MAP_IN_COMBAT"] = "宠物查找器无法在战斗中打开世界地图。"

-- Minimap button tooltip
L["MINIMAP_LEFT_CLICK"] = "左键点击：打开/关闭宠物窗口"
L["MINIMAP_RIGHT_CLICK"] = "右键点击：打开设置"

-- World-map pin tooltip
L["PIN_LEVEL_RANGE"] = "等级 %d-%d"
L["PIN_SPAWN_POINTS"] = "%d 个刷新点（悬停时显示）"
L["PIN_CLICK_WAYPOINT"] = "点击设置路径点"
L["PIN_WAYPOINT_INVALID_MAP"] = "无法在此地图上设置路径点。"
L["PIN_ABILITIES"] = "技能："

-- Pet family diet (food types)
L["DIET_MEAT"] = "肉类"
L["DIET_FISH"] = "鱼类"
L["DIET_RAW_MEAT"] = "生肉"
L["DIET_RAW_FISH"] = "生鱼"
L["DIET_CHEESE"] = "奶酪"
L["DIET_BREAD"] = "面包"
L["DIET_FUNGUS"] = "真菌"
L["DIET_FRUIT"] = "水果"

-- Creature classification (labels with no matching Blizzard global string)
L["CLASSIFICATION_TRIVIAL"] = "低等级"
L["CLASSIFICATION_MINOR"] = "次级"

-- Unit tooltip
L["UNIT_TOOLTIP_HEADER"] = "猎人宠物信息："
L["UNIT_CLASSIFICATION"] = "分类：%s"
L["UNIT_TAMEABLE"] = "可驯服：%s"
L["TAMEABLE_YES_REQUIRES_BM"] = "是 - 需要野兽控制专精"
L["TAMEABLE_YES_EXOTIC"] = "是（特殊）"
L["CREATURE_ID"] = "生物 ID：%s"

-- Settings panel
L["SETTING_STABLE_MASTER_PINS"] = "显示兽栏管理员标记"
L["SETTING_STABLE_MASTER_PINS_TOOLTIP"] = "启用或禁用世界地图和小地图上的兽栏管理员标记"
L["SETTING_WORLD_MAP_PINS"] = "在世界地图上显示宠物标记"
L["SETTING_WORLD_MAP_PINS_TOOLTIP"] = "启用或禁用世界地图上可驯服宠物位置的显示。"
L["SETTING_PINS_ALL"] = "所有宠物标记"
L["SETTING_PINS_RARE"] = "稀有宠物标记"
L["SETTING_PINS_ELITE"] = "精英宠物标记"
L["SETTING_PINS_RARE_AND_ELITE"] = "稀有和精英宠物标记"
L["SETTING_PINS_DISABLED"] = "禁用宠物标记"
L["SETTING_MINIMAP_PINS"] = "在小地图上显示宠物标记"
L["SETTING_MINIMAP_PINS_TOOLTIP"] = "启用或禁用小地图上附近可驯服宠物的显示"
L["SETTING_UNIT_TOOLTIPS"] = "在野兽的鼠标提示中显示宠物信息"
L["SETTING_UNIT_TOOLTIPS_TOOLTIP"] = "启用或禁用添加到野兽鼠标提示中的猎人宠物信息行（种类、分类、可驯服、生物 ID）"
L["SETTING_NAME_LANGUAGE"] = "数据库名称语言"
L["SETTING_NAME_LANGUAGE_TOOLTIP"] = "选择插件数据库中宠物、种类和区域名称所使用的语言，或同时显示中文/葡萄牙语和英文。"
L["SETTING_NAME_LANGUAGE_AUTO"] = "跟随客户端"
L["SETTING_NAME_LANGUAGE_BILINGUAL"] = "中英双语"
L["SETTING_NAME_LANGUAGE_BILINGUAL_PTBR"] = "葡英双语（巴西葡萄牙语 + 英语）"
L["SETTING_NAME_LANGUAGE_ENGLISH"] = "English"
L["SETTING_NAME_LANGUAGE_CHINESE"] = "简体中文"
L["SETTING_NAME_LANGUAGE_PORTUGUESE"] = "巴西葡萄牙语"
