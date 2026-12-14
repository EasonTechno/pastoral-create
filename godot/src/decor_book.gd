extends RefCounted
## Each pavilion pairs a functional workshop with a roof rig. ID math is part
## of save compatibility. Keep order stable; never use locale or RNG as key.
const BLOCKS=["花街","水岸","山居","集场","天庭"]
const FORM=[
	"磨坊","烘焙铺","茶屋","琴社","钟表店","书局","花房","织造所",
	"船屋","潮汐井","水塔","灯塔","浮桥亭","鱼市","码头","喷泉",
	"林间斋","双子楼","观鸟台","驿站","粮仓","蜂巢屋","雪顶阁","山门",
	"篷车","野餐桌","果摊","报亭","旋转木马","马厩","杂耍棚","舞台",
	"琉璃殿","风琴堂","金字塔","日晷","火箭台","星轨台","天文馆","空中庭院"
]
# Basic building → garden partner, material, reach and aligned season.
const COST=["wood","plank","grass","stone","copper","wool","glass","brick"]
const COMPANION=[2,0,4,1,7,3,8,10, 12,5,8,6,10,0,9,4, 14,1,6,2,15,4,9,13, 3,14,11,8,12,13,7,2, 5,6,7,10,14,15,13,11]
const RADIUS=[1,1,2,1,2,2,3,1, 1,2,2,3,1,2,2,1, 2,1,3,2,2,1,2,1, 2,2,1,1,2,2,3,1, 3,2,2,2,1,1,3,2]
# The goods delivered by visiting artisans. Names match the rig silhouettes.
const TOPS=[
	["纸风车","flour"],["西风旗","wool"],["南瓜灯","pumpkin"],["风信鸡","egg"],["铜铃","milk"],["玻璃穹","glass"],["羊角包","bread"],
	["潮轮","fish"],["鱼骨帆","trout"],["水滴","juice"],["雨伞","rice"],["荷叶","seed_pea"],["螺旋桨","iron"],["双桅","plank"],
	["烟囱","coal"],["棱镜","copper"],["齿轮","gear"],["尖塔","brick"],["飞鸟","seed_grape"],["双锤","ore"],["杉木","wood"],
	["月牙","seed_sunflower"],["七芒星","crystal"],["浑天仪","plate"],["行星环","seed_melon"],["望远镜","seed_kale"],["长明灯","stew"],["热气球","cotton"]
]
# Named ornamentals, separate from the agricultural variety catalogue.
# Ten controls per species are supplied by the ten-entry tables below.
const BOTANY=["球根","鸢尾","星菊","玫瑰","香草","水园","蝶兰","垂铃","穗花","藤蔓","芍药","多肉","山野","灌木","花树","观叶"]
const NAMES=[
	["郁金香","风信子","洋水仙","葡萄风信子","百合","番红花","朱顶红","石蒜","晚香玉","雪滴花"],
	["德国鸢尾","黄菖蒲","花菖蒲","马蔺","蝴蝶花","射干","燕子花","溪荪","唐菖蒲","小苍兰"],
	["雏菊","矢车菊","金盏菊","松果菊","黑心菊","翠菊","大滨菊","天人菊","蓝目菊","波斯菊"],
	["月季","蔷薇","玫瑰","木香花","缫丝花","刺梨花","黄刺玫","十姐妹","野蔷薇","金樱子"],
	["薰衣草","蓝香芥","猫薄荷","藿香","香雪球","紫苏","鼠尾草","香蜂草","牛至","柠檬马鞭草"],
	["荷花","睡莲","荇菜","水葫芦","梭鱼草","水芙蓉","千屈菜","雨久花","香蒲","黄花蔺"],
	["蝴蝶兰","春兰","石斛兰","文心兰","大花蕙兰","兜兰","墨兰","建兰","卡特兰","万代兰"],
	["铃兰","风铃草","倒挂金钟","毛地黄","宫灯百合","荷包牡丹","紫斑风铃草","吊钟花","宝莲灯","垂筒花"],
	["鲁冰花","金鱼草","蜀葵","飞燕草","穗花婆婆纳","落新妇","火炬花","鸡冠花","蛇鞭菊","耧斗菜"],
	["紫藤","凌霄","牵牛花","铁线莲","金银花","茑萝","络石","炮仗花","使君子","珊瑚藤"],
	["牡丹","芍药","蕨叶牡丹","紫斑牡丹","黄牡丹","草芍药","川赤芍","白芍","滇牡丹","矮牡丹"],
	["石莲花","玉露","生石花","姬胧月","熊童子","虹之玉","山地玫瑰","佛珠","火祭","青锁龙"],
	["虞美人","桔梗","萱草","龙胆","报春花","福寿草","白头翁","蓝花亚麻","银莲花","迎春花"],
	["绣球","杜鹃","山茶","栀子","瑞香","木槿","连翘","绣线菊","醉鱼草","紫丁香"],
	["樱花","红梅","白玉兰","碧桃","紫荆","海棠","桂花","紫薇","凤凰木","蓝花楹"],
	["龟背竹","合果芋","孔雀竹芋","吊兰","文竹","波士顿蕨","彩叶草","虎尾兰","铁线蕨","观音莲"]
]
# Authored corollas / inflorescence counts and stem heights in centimetres.
const PETALS=[
	[6,5,6,9,6,6,6,7,9,3],[6,6,6,6,6,6,6,6,6,6],
	[12,9,11,9,8,12,11,9,8,8],[11,7,9,12,5,5,5,10,5,5],
	[7,6,5,8,4,9,6,5,5,7],[12,11,5,6,8,5,8,6,3,3],
	[5,5,6,5,5,5,5,5,5,5],[4,5,4,5,5,3,5,6,4,6],
	[10,8,6,9,11,8,7,6,11,5],[8,5,5,6,5,5,5,5,5,5],
	[12,10,9,8,7,8,8,12,9,7],[11,8,4,8,5,7,12,6,8,9],
	[4,5,6,5,5,9,5,5,7,5],[4,5,9,8,4,5,4,5,4,4],
	[5,5,6,8,5,6,4,6,5,5],[8,5,7,9,8,10,5,6,11,9]
]
const HEIGHT=[
	[43,31,38,25,68,19,47,52,74,23],[68,80,73,48,53,70,64,65,88,42],
	[23,62,41,74,55,37,64,50,33,60],[47,61,55,62,53,41,50,44,58,56],
	[51,45,37,39,21,57,49,34,38,63],[41,24,23,32,57,22,71,34,87,62],
	[49,33,44,63,60,31,45,38,52,57],[33,50,58,83,69,62,45,72,57,41],
	[77,58,93,85,48,62,71,41,68,53],[89,84,69,76,72,82,66,86,74,81],
	[63,52,41,71,65,44,49,56,66,37],[27,18,14,33,39,31,22,44,36,50],
	[47,42,60,28,29,24,33,55,38,62],[60,64,75,67,32,86,72,49,78,89],
	[112,99,123,101,110,91,107,117,132,126],[78,45,66,39,58,53,42,64,50,33]
]
const HUES=[
	"fc4938 ab80f7 fff2aa 765bef fff5cd be69eb ff6971 e13a32 fefbde fffff5",
	"6b60d8 ffc934 8968ff c3b2ff cbcffc ff6d28 6956d9 849afd ff6983 fffb6d",
	"fff9d7 5e8eff ffa632 ff83ce ffb326 db70e8 fffed9 f65430 c487ed ed76ab",
	"e54169 ff91ac f53f58 ffec83 f88aa9 ff72a0 fdc93b ff5c86 fde4c6 fffce4",
	"a993fe 87b4fb c3f6d9 fae4ee ff9ac1 c46bd7 7c68e5 fdf4ca ffaffc f0beff",
	"ff9cb8 fff9de ffe14c b98aff 8582ff 9bf6b7 f95693 92adff a55627 f7c046",
	"ee85db f5f5b6 d87ac1 ffc420 9bef68 f7a665 955357 c9f679 f687aa 4ea8f2",
	"fffde8 7299ff f54179 cc89ff fc7730 f34f86 ffdbf0 f8988f f38ed1 f49c80",
	"c971f7 e85e62 ff9eb6 7175ea 73a5fc e884c3 b5dfff a377eb cc52f0 8a8cfb",
	"b990ff fd622d 6f92ff 8768ed fffa95 e42a21 fcfaee f57d31 f794cd fb81ae",
	"ec3466 ff98bf f55893 fff6d8 ffce38 fdf8d3 e65981 fff5ec f57b8e f0b3cf",
	"66c7ae 69eeae c3aa75 f89db6 93cf8b e0916f 78b585 b1dc77 fe6e47 88bca9",
	"ee4131 7889fc ff762a 405df8 f768b5 ffe34b ddb4ff 82a5fb f9ffea ffd127",
	"79bcff ff5d71 ef3c57 fdfde1 ff99c0 f385db ffd035 fcfeea b689ee c881fb",
	"ffbed8 ec4667 fcfbe7 ff7eb4 d65ee6 f7869f ffb522 f369ad f93723 6b81fb",
	"399d50 79d170 61c7a5 b7ef7b 61c981 68bb6e d54570 96ab63 56b97e 8fd194"
]
const FORMS=40
const CROWNS=28
const BUILDINGS=FORMS*CROWNS
const FLOWERS=160
const TOTAL=BUILDINGS+FLOWERS

static func flower(id):return id>=BUILDINGS
static func form(id):return int(id)/CROWNS
static func crown(id):return int(id)%CROWNS
static func family(id):return (int(id)-BUILDINGS)/10
static func num(id):return (int(id)-BUILDINGS)%10
static func tint(id):return Color(HUES[family(id)].get_slice(" ",num(id)))
static func title(id):
	if flower(id):return NAMES[family(id)][num(id)]
	return TOPS[crown(id)][0]+" · "+FORM[form(id)]
static func season_for(id):
	return [0,1,2,0,1,1,3,0,1,1,0,2,0,0,0,2][family(id)] if flower(id) else form(id)%4
static func requirement(id):
	if flower(id):return {}
	var type=form(id)
	var item=COST[(type/8+type%8)%8]
	return {item:1+int(type%3==1)}
static func cost(id):
	if flower(id):return 6+family(id)%4+num(id)%3
	return 24+form(id)%8*3+4*(crown(id)/7)
static func produce(id):return TOPS[crown(id)][1]
static func distance(id):return RADIUS[form(id)]
static func partner(id):return COMPANION[form(id)]
