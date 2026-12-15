# 在星穗谷写一个模组

从主页进入「模组」，可以先启用内置的「渡口早餐铺」或「钟楼守夜人」。想自己改一改，打开 [黄昏果园](orchard.json)，把全部文本粘贴到游戏的模组编辑器中，检查并安装，随后在列表启用。建一个新存档，在手记里就能看到两项新委托，在种子袋中能找到琥珀葡萄。

扩展包是 UTF-8 JSON，每包最多 64 KiB。最多在本地保留 16 个包，一次同时启用 8 个。6.0 支持[发条谱事件脚本](../../v6/rivet.md)，不加载动态库或外部图片。新建农庄时，游戏把启用的包复制到存档中。朋友来访、下载云档或移除本地模组后，存档继续使用当时的定义。修改配方请在新建的测试农庄里验证。

| 字段 | 约定 |
| --- | --- |
| id、name | 必填。ID 长度为 1 至 24，首字符为小写英文字母，其余只能用小写字母、数字、下划线。名称最长 32 字。 |
| version、author、desc | 可选。版本写成字符串，作者最长 32 字，简介最长 180 字。 |
| depends、conflicts | 可选的 ID 数组。先启用依赖项。循环依赖和冲突会阻止启用。 |
| script、buttons | 可选。脚本源码和最多六个按钮的标题，见[示例](../../v6/twilight.json)。 |
| colors | 可以修改 grass、water、wood，颜色写成 #RRGGBB。 |
| crops | 覆盖已有作物。name 最长 16 字，price 为 1 至 9999，seconds 为 1 至 86400，yield 为 1 至 100，season 为 0 至 3（春至冬）。 |
| crafts | 最多 16 个配方。以成品 ID 为键。cost 最多 8 项，数量 1 至 999。count 为 1 至 100，tech 为 0 至 3。 |
| quests | 最多 12 个交付委托。每项包含独立的 id、title、desc、item、count 和 coins。标题最多 32 字，说明最多 160 字。 |

作物 ID 为 wheat、carrot、potato、beet、pumpkin、berry、corn、tomato、melon、grape、rice、cotton、pea、flax、sunflower、pepper、buckwheat、soy、kale、radish。种子 ID 在作物前加 `seed_`，精品加 `rare_`。其他物品、配方和校验逻辑分别见 [farm.gd](../../../godot/src/farm.gd)、[industry.gd](../../../godot/src/industry.gd) 和 [packs.gd](../../../godot/src/packs.gd)。
