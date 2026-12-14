extends RefCounted
## Every farm carries its own journal. Reading cards never advances time or rolls farm RNG.
## "need" checks cumulative progress. Only "give" entries consume inventory on turn-in.

var npc_ids: Array = ["qiao", "su", "lu", "yu"]
var extra: Array = []
const HEART = 4
const MAX_POINTS = 5 * HEART
const CROPS = {
	"wheat": "小麦", "carrot": "胡萝卜", "rice": "水稻",
	"corn": "玉米", "tomato": "番茄", "melon": "甜瓜",
	"potato": "土豆", "pumpkin": "南瓜", "grape": "葡萄",
	"beet": "甜菜", "berry": "星莓", "cotton": "棉花",
}
const MATERIALS = {
	"wood": "原木", "stone": "岩石", "coal": "煤炭", "ore": "铁矿石", "iron": "铁锭",
	"copper": "赤铜", "gear": "齿轮", "crystal": "星晶", "plate": "钢板", "chip": "芯片",
	"glass": "玻璃", "sand": "细沙", "brick": "红砖", "plank": "木板", "flour": "面粉",
	"bread": "麦香面包", "stew": "田园炖菜", "juice": "星莓果汁", "milk": "牛奶",
	"egg": "鸡蛋", "wool": "羊毛", "fish": "鲜鱼", "trout": "鳟鱼", "koi": "锦鲤",
}
const LABELS = {
	"harvest": "收获", "plant": "播种", "water": "手动浇水", "met": "结识伙伴",
	"craft": "制作", "tech": "科技等级", "build": "放置设备", "min_heart": "全员最低好感",
	"travel": "星际旅行", "mine": "采集", "fish": "钓鱼", "breed": "育种",
	"order": "交付日单", "gift": "赠礼", "rare": "收获精品", "sell": "售出",
	"species": "收获品种", "seal": "节庆印章", "level": "农庄等级", "harvest_wheat": "收割小麦",
}

const PEOPLE = {
	"qiao": {
		"name": "桥叔", "role": "钟表匠", "likes": ["copper", "gear", "bread"],
		"bio": "能听出哪一颗螺丝松了。围裙口袋里总有面包屑。",
		"intro": "在呢。叫我桥叔。打从七年前那声长鸣起，塔里的钟就没再走过。",
		"thanks": "正合用！瞧，围裙上还有个空兜，专给它留的。",
		"ordinary": "送我%s？好，我把它搁在工作台边上。",
		"memories": ["那枚铜片的字，我认出来了。师父写「分」字，总把最后一撇拖得老长。", "师父拧发条的时候也爱哼歌。唱完一段，正好上满。", "你来啦？按我的表算，这炉面包还有一分钟才出炉。"],
		"chat": [
			"滴，答。听见没？河上的水车比昨天快了半拍。",
			"拧螺丝前，先拿布把零件铺开。往日我趴地上找弹簧，一找就半天。",
			"年轻时我守夜，光听锄头落地的声儿，就知道哪家先下田。",
			"你走路的节拍我认得了。脚步一拐进巷子，我就给茶壶添水。",
			"有回我把钟拨快了一刻。那天下午，整个山谷都早早收了工。嘘。",
			"工具箱第二层，那把刻了麦穗的小扳手，往后归你保管。",
		],
		"time": ["先上发条，再泡茶。早晨就这两件大事。", "日头正好，把表盘拿到窗边来。", "嘘，夜里听得清。连星环都在沙沙转。"],
		"fest": ["麦秆也能当指针，瞧，风往哪儿吹。", "这盏河灯装了个小水轮，逆流也走得动。", "比南瓜还大的秤砣？得给我半天。", "别抹窗上的霜。里面能看见灯，刚好。"],
		"after": "那枚慢针我没再调。晚饭刚好够吃两碗。",
	},
	"su": {
		"name": "苏芽", "role": "育种员", "likes": ["carrot", "cotton", "berry"],
		"bio": "用旧车票给种子做标签，在田埂上写观察簿。",
		"intro": "在呢！我是苏芽。你听过麦子说话吗？凑近一点，叶鞘里有滴答声。",
		"thanks": "等等，我先画下来！啊，今天连页边都写满了。",
		"ordinary": "今天的观察簿多一条，收到了你送的%s。",
		"memories": ["弯腰那根胡萝卜啊，原来是在给一颗小石子让路。", "第三张画像我添了点绿。刚发芽的小叶子，得凑近看。", "咱们的书被借走了。登记簿上，下一位读者排到明年春天。"],
		"chat": [
			"观察簿第一条，雨来之前，蚂蚁会把麦壳搬上坡。",
			"同一把种子也有急性子和慢性子。留两株给我比一比，好吗？",
			"我给田里最矮的苗画了张像。今天再去，整整高出一节指头！",
			"你猜我为什么把种子放在票夹里？总觉得它们还要去很远的地方。",
			"我想在别的星球种一小块田，看看麦芒会不会朝着家乡长。",
			"观察簿里夹的那片叶子，是咱们初次见面那天捡的。你看，还是绿的。",
		],
		"time": ["露水还在，正好量叶片。", "午间观察，豆娘落了三回，都是同一根草尖。", "夜间观察，棉铃裂开的时候，会有很轻的一声啪。"],
		"fest": ["交换种子的时候，记得连它的故事一起送出去。", "我把落花夹进河灯里了。明早去下游找！", "今天不用量尺。南瓜长到要两个人抬啦。", "雪下得厚，种子在雪底下反而暖和。"],
		"after": "你听，新一批苗破土时，也会跟钟声一唱一和了。",
	},
	"lu": {
		"name": "莉露", "role": "餐车主厨", "likes": ["tomato", "pumpkin", "trout"],
		"bio": "餐车开到哪儿，哪儿就有人聚餐。习惯多摆一副碗筷。",
		"intro": "在呢！莉露的餐车，收摊前都管饭。钟不响了，闻着汤香来也成。",
		"thanks": "哎呀，正缺这口鲜！锅边头一勺，算你的。",
		"ordinary": "一忙起来，连%s都是你惦记着呢。谢啦！",
		"memories": ["今天还没送汤，船上的保温桶就摆好了。", "记住了，夜班那份不搁葱。幸好前几天葱还没长出来！", "今儿个空碗让一位迷路的旅客端走啦。还得再添一个。"],
		"chat": [
			"先闻闻再猜，锅里咕嘟的是什么？猜错了也有一碗。",
			"甜菜要慢慢烤，烤到糖汁冒小泡，连锅底都有人抢。",
			"头回出摊我带了十把勺子，忘了带锅。那天卖的是凉拌胡萝卜。",
			"餐车左边的位置给你空着。那儿能晒到背，又不会晒着眼睛。",
			"要是哪天我也坐飞船，第一站就去尝尝绯樱星的盐。",
			"我把压箱底的方子告诉你吧。大锅里多搁一瓢水，等人来，再下面。",
		],
		"time": ["面包刚出炉，掰开当心烫。", "晌午过啦。先吃饭，田又不会长腿跑。", "把锅挪到小火上。夜里还会有人路过。"],
		"fest": ["留两把麦子给我，明早就有新麦饼。", "河面全是星星，舀碗凉汤都能捞到一颗。", "长桌再接两张！南瓜汤不够就加面疙瘩。", "捧好这碗热汤。连手套都省啦。"],
		"after": "一听钟声，大伙儿就各自拎着小板凳来了。我连吆喝都省了。",
	},
	"yu": {
		"name": "阿屿", "role": "星际邮差", "likes": ["grape", "fish", "glass"],
		"bio": "熟记三颗星球的邮路，正在给没有门牌的地方取名字。",
		"intro": "在呢，阿屿签收！我在找一封没有回执的信。寄件地址只写了星穗谷。",
		"thanks": "签收！这件我得贴上私人物品的蓝星星，免得顺手送走。",
		"ordinary": "收件人阿屿，包裹里是%s。本人签收啦！",
		"memories": ["我把七个河弯画进邮路图了，最后一个看上去像只耳朵。", "小信箱的窗子今天起了雾，从里面画了张笑脸。奇怪，谁画的呢？", "回信已经取走了。信箱里多了一粒葡萄籽。"],
		"chat": [
			"早班邮船报到。今天的风从赤砂星来，信封边上全是红粉。",
			"地图上那弯河像个问号。每回飞过，我都想替它补上底下的点。",
			"从前想把所有路都走完。后来才知道，星星一直在挪地方。",
			"我给你家门前那段路取了个名字，叫快到啦巷。念起来很提气。",
			"把回程的船票夹在帽檐里，抬头就看见家。这个法子送给你。",
			"有封信我一直没寄。只想说一句，回来真好。现在当面说完啦。",
		],
		"time": ["晨雾散开了，邮路畅通！", "午班船刚走。要不我们沿着河散会儿步？", "那颗闪两下、停一下的亮点，是最后一班邮船。"],
		"fest": ["邮袋里全是种子，跑起来像一场小雨。", "河灯漂得比我当年划船快。别告诉桥叔。", "给远方的信里夹片葡萄叶，拆信就知道入秋了。", "我在雪上踩了条航线。明早就有新脚印跟上来。"],
		"after": "山谷的晚饭钟成了新航标。飞得再远，也能听见回家的路。",
	},
}

const MAIN = [
	{
		"title": "一 · 麦芒里的滴答", "npc": "su", "need": {"harvest": 3}, "coins": 45,
		"desc": "钟楼沉默了七年。风吹过麦田，却有秒针在走。收割三株作物，找找声音的来处。",
		"end": "麦秆下藏着一只黄铜听筒，背面刻着四个人的名字。",
	},
	{
		"title": "二 · 四声应答", "npc": "qiao", "need": {"met": 4}, "coins": 55,
		"desc": "检修门上有个圆孔，正好放下听筒。和四位伙伴各聊一次，录下他们的声音。",
		"end": "四声「在呢」落进锁孔。门开了，发条底下盘着一丛银白色的根。",
	},
	{
		"title": "三 · 会喝水的发条", "npc": "su", "need": {"plant": 6, "water": 4},
		"coins": 60, "bonus": {"copper": 2},
		"desc": "苏芽沿着银根一路挖回农庄。补种空田，用洒水壶亲手浇水，让根脉苏醒。",
		"end": "水声沿螺旋梯一路向上。塔里的摆轮颤了颤，又卡住了。",
	},
	{
		"title": "四 · 锈住的雨季", "npc": "qiao", "need": {"craft": 2}, "give": {"gear": 2},
		"coins": 120, "bonus": {"glass": 1},
		"desc": "雨水泡坏了传动箱。去工坊用铁矿石和煤炭炼铁，再配上赤铜，换掉两枚旧齿轮。",
		"end": "桥叔转动手柄。一截发黄的纸带探出头来，打着七年前的日期。",
	},
	{
		"title": "五 · 纸带上的航线", "npc": "yu", "need": {"tech": 1, "build": 3},
		"coins": 135, "bonus": {"crystal": 1},
		"desc": "研究冶金学，试装三件设备，传送带也算。阿屿要借这套装置读出纸带上的孔码。",
		"end": "「致飞过星环的人，听见晚饭钟，请回答。」寄信的那晚，塔顶的信号灯烧坏了。",
	},
	{
		"title": "六 · 星环，请回答", "npc": "yu", "need": {"tech": 2}, "give": {"chip": 1},
		"coins": 190, "bonus": {"plate": 2},
		"desc": "信还没发出去，钟楼却一直在等回音。研究智能制造，给信号灯换上新芯片。",
		"end": "塔灯亮了。邮船早已改道，阿屿展开星图，指向最靠近星环的那条旧航线。",
	},
	{
		"title": "七 · 多带一份晚饭", "npc": "lu", "need": {"min_heart": 1}, "give": {"bread": 2},
		"coins": 220, "bonus": {"gear": 2, "crystal": 2},
		"desc": "和四位伙伴各结一颗心。带两份麦香面包到餐车，一份今晚吃，另一份留给明天的飞行员。",
		"end": "大家把零件和晚饭装好。莉露替你拉紧背包，轻声说，「这次，换你回信。」",
	},
	{
		"title": "八 · 星穗谷，收到", "npc": "qiao", "need": {"tech": 3, "travel": 1},
		"coins": 550, "bonus": {"juice": 4},
		"desc": "研究恒星能源，在工坊造飞船，从星图前往另一颗星球。把飞行记录接到钟楼的听筒上。",
		"end": "「星穗谷，收到！」你的声音穿过星环。钟楼响了八下，长桌边，四个人一起向你挥手。",
	},
]

# Personal stories unlock at first meeting, two hearts and four hearts respectively.
const ARCS = {
	"qiao": [
		{
			"title": "多余的圆片", "give": {"copper": 1}, "coins": 28,
			"desc": "桥叔的旧表盒里有枚磨薄的铜片。带块赤铜，让他照着敲一枚新的。",
			"end": "擦去铜绿，背面露出一行小字，「慢一分钟」。桥叔忽然不说话了。",
		},
		{
			"title": "少掉的六十秒", "need": {"craft": 5}, "give": {"gear": 1}, "coins": 80,
			"desc": "做几样东西练练手，再给怀表换一只齿轮，看看少掉的时间去了哪儿。",
			"end": "新表分秒不差。桥叔叹了口气，「从前师父总赶不上收摊前最后一炉面包。」",
		},
		{
			"title": "把一分钟还给他", "give": {"bread": 1}, "coins": 105, "bonus": {"gear": 2},
			"desc": "带一个麦香面包去修表铺。趁面包还热，陪桥叔聊聊那枚写着「慢一分钟」的铜片。",
			"end": "面包掰成两半。桥叔把铜片重新装好，「总得有块表，肯等等晚下工的人。」",
		},
	],
	"su": [
		{
			"title": "一对双胞胎", "give": {"carrot": 2}, "coins": 38,
			"desc": "苏芽的观察簿里缺一幅插图。送两根胡萝卜，最好让她一眼就认出谁是谁。",
			"end": "一根笔直，一根弯腰。苏芽给它们分别画了像，作者那一栏空着。",
		},
		{
			"title": "第三张画像", "need": {"breed": 1}, "coins": 60, "bonus": {"seed_cotton": 4},
			"desc": "收获两株同种作物，挑两个不同亲本育种。苏芽想画下它们的孩子。",
			"end": "第三幅画旁，苏芽写下你的名字。「我只是记录的人，也能署名吗？」",
		},
		{
			"title": "扉页上的名字", "give": {"cotton": 3}, "coins": 105, "bonus": {"seed_melon": 5},
			"desc": "送去一捧棉花，捻成线，把散开的观察簿装订成书。封面上要绣两个人的名字。",
			"end": "《星穗谷田野小志》印了两本。苏芽在你这本扉页上画了一根弯腰的胡萝卜。",
		},
	],
	"lu": [
		{
			"title": "总有一只空碗", "give": {"potato": 3}, "coins": 48,
			"desc": "莉露又多摆了一只碗。她说土豆最经得起小火慢炖，想替一个人留点。",
			"end": "那碗汤被装进保温桶，挂在了过河的小船上。天黑前，桶里多了条鱼。",
		},
		{
			"title": "河那头的菜单", "need": {"fish": 2}, "coins": 65, "bonus": {"seed_pumpkin": 4},
			"desc": "到水边钓两回鱼，打听打听，谁在给餐车添菜？钓到的鱼自己留着。",
			"end": "船舷上刻着一行字，「夜班摆渡员，忌葱，想吃甜的。」莉露笑得直拍大腿。",
		},
		{
			"title": "今晚吃甜的", "give": {"pumpkin": 2}, "coins": 108, "bonus": {"stew": 3},
			"desc": "带两个南瓜给莉露。今天餐车要开到渡口，连同那只从没坐过人的小凳子。",
			"end": "摆渡员刚坐下，莉露就又摆了一只空碗。「万一还有人肚子饿呢？」",
		},
	],
	"yu": [
		{
			"title": "没有门牌的信", "give": {"wood": 5}, "coins": 32,
			"desc": "阿屿有一封寄给「河流拐弯的地方」的信。帮他找些原木，做几块路牌。",
			"end": "河有七个弯。第七块牌子钉下去时，石缝里露出一只旧信箱。",
		},
		{
			"title": "第七个弯", "need": {"mine": 8}, "give": {"glass": 1}, "coins": 68,
			"desc": "练练采集的手艺，替阿屿清掉石缝里的碎屑，再给信箱嵌上玻璃窗。",
			"end": "玻璃映出阿屿的脸。他认出了信封上歪歪扭扭的字，「这是小时候的我写的！」",
		},
		{
			"title": "给长大的我", "give": {"grape": 3}, "coins": 125, "bonus": {"crystal": 2},
			"desc": "旧信问，长大后有没有去看星星。带些葡萄，坐在河边陪阿屿给小时候的自己回信。",
			"end": "「看过啦。最亮的那一颗，原来从咱们家河里也看得见。」信封里还夹了张船票。",
		},
	],
}

const ROUTES = {
	"field": [
		{"title": "第一把留种", "npc": "su", "need": {"harvest_wheat": 3}, "coins": 24,
			"desc": "给苏芽看三株小麦的收割记录。收获的麦子和种子都归你。", "end": "育种簿上添了三串新记号。"},
		{"title": "隔壁种了什么", "npc": "su", "need": {"species": 6}, "coins": 85, "bonus": {"seed_rice": 5},
			"desc": "种子交换会要出一张小报，征集六种不同作物的收获记录。", "end": "小报的头版画着你的田。"},
		{"title": "一篮星光", "npc": "su", "need": {"rare": 5, "breed": 3}, "coins": 170,
			"desc": "试着育种，积累五次精品收成。种当季作物更容易遇到精品。", "end": "精品记录收进了谷里的种子档案。"},
	],
	"square": [
		{"title": "敲两次门", "npc": "lu", "need": {"gift": 2}, "coins": 36,
			"desc": "挑小礼物送给伙伴。每人每天能收一份，喜爱的礼物会多添好感。", "end": "餐车旁多了两张手写的谢笺。"},
		{"title": "街角的订货簿", "npc": "lu", "need": {"order": 4}, "coins": 72, "bonus": {"bread": 2},
			"desc": "帮街坊交付四张日单，跨天也累计。日单每天换新，别忘了按时交货。", "end": "订单簿上，你的名字被描成了金色。"},
		{"title": "山谷全家福", "npc": "lu", "need": {"min_heart": 3}, "coins": 200,
			"desc": "和每位伙伴都攒满三颗心。莉露借来一架老相机，想给大家拍张合照。", "end": "照片里人人都笑着，桥叔还举着半片面包。"},
	],
	"map": [
		{"title": "矿层的颜色", "npc": "qiao", "need": {"mine": 5}, "coins": 35,
			"desc": "沿山谷采集五次资源。把一路见到的岩层颜色记下来，交给桥叔。", "end": "赤铜色的等高线爬满了地图。"},
		{"title": "顺着水走", "npc": "yu", "need": {"fish": 4}, "coins": 80, "bonus": {"iron": 2},
			"desc": "在水边钓上四条鱼，把鱼群出没的地方标给阿屿。任何鱼都算。", "end": "河流的弯道里多了四枚鱼形邮戳。"},
		{"title": "回程票根", "npc": "yu", "need": {"travel": 2}, "coins": 220,
			"desc": "累计两次星际旅行，替邮局核对新航线的里程。", "end": "阿屿把票根做成了星形书签。"},
	],
}
const FESTS = [
	{
		"title": "春 · 换种会", "npc": "su", "give": {"wheat": 4, "carrot": 2},
		"coins": 88, "bonus": {"seed_melon": 5}, "seal": "芽",
		"desc": "把小麦和胡萝卜装进纸袋，在苏芽的种子摊换一包夏天。",
		"end": "摊上的纸袋换了主人。袋底留着一句话，「明年告诉我，它长得好不好。」",
	},
	{
		"title": "夏 · 流萤夜", "npc": "yu", "give": {"corn": 3, "wood": 4},
		"coins": 90, "bonus": {"seed_grape": 5}, "seal": "萤",
		"desc": "削一叶小木船，给它支起玉米叶的帆。阿屿会把许愿灯送到河心。",
		"end": "一盏灯在水面打了个旋，带着整条河的星星出发了。",
	},
	{
		"title": "秋 · 百家长桌", "npc": "lu", "give": {"pumpkin": 2, "potato": 3},
		"coins": 135, "bonus": {"seed_berry": 5}, "seal": "穗",
		"desc": "送南瓜和土豆去餐车。长桌从桥这边一直摆到对岸。",
		"end": "大家一碗接一碗地传汤。最后一碗回到你手里，还是滚烫的。",
	},
	{
		"title": "冬 · 暖窗节", "npc": "qiao", "give": {"cotton": 3, "glass": 1},
		"coins": 120, "bonus": {"seed_rice": 5}, "seal": "雪",
		"desc": "给钟楼的高窗补上玻璃，在窗缝里塞好棉花。桥叔带来了旧夜灯。",
		"end": "灯火透过飘雪。一年走到尽头，最早一班春天的邮船进港了。",
	},
]
const BADGES = [
	{"title": "开门大吉", "desc": "在集市累计卖出二十件货物。", "need": {"sell": 20}, "coins": 65},
	{"title": "忙碌的小院", "desc": "让农庄升到五级。", "need": {"level": 5}, "coins": 110, "bonus": {"stew": 2}},
	{"title": "十二色田垄", "desc": "收获过全部十二种基础作物。", "need": {"species": 12}, "coins": 260},
	{"title": "四季邮册", "desc": "收齐芽、萤、穗、雪四枚节庆印章。错过的印章来年可补。", "need": {"seal": 4}, "coins": 450},
	{"title": "有灯为你而留", "desc": "和四位伙伴都达到五颗心。", "need": {"min_heart": 5}, "coins": 400},
]
# Pools never draw the same item in two slots. Prices pay above ordinary market rates.
# Each entry is [item, minimum quantity, maximum quantity, coins per unit, requester, note].
const DAILY = [
	[
		["wheat", 5, 9, 13, "lu", "餐车今天上新烤饼，留点小麦给我磨粉吧。"],
		["rice", 4, 7, 16, "su", "借几穗稻子，我要做一页压干的标本。"],
		["carrot", 3, 5, 21, "su", "试验田的客人是几只兔子，得先请它们吃点东西。"],
		["potato", 4, 7, 18, "lu", "夜班船的水手点了烤土豆，连皮一起烤。"],
		["beet", 3, 5, 26, "yu", "邮戳的红墨水见底了，用甜菜汁应个急。"],
		["corn", 3, 6, 23, "lu", "有人预订了一大锅玉米浓汤，想用新收的。"],
		["tomato", 3, 5, 24, "lu", "今早的番茄酱刚好卖光了，还得熬一锅。"],
	],
	[
		["wood", 6, 10, 7, "qiao", "替老钟做个防尘罩，先搭个木架子。"],
		["ore", 3, 6, 13, "qiao", "试炉用的矿石，能填满这只小桶就行。"],
		["gear", 1, 2, 72, "qiao", "手摇收音机偶尔卡顿，该换小齿轮了。"],
		["plank", 6, 10, 5, "yu", "给码头最矮的台阶垫几块板，下雨就不湿鞋了。"],
		["stone", 6, 10, 8, "su", "压住育苗棚的四个角，还能剩几块铺路。"],
		["glass", 1, 3, 26, "yu", "邮车上的小圆窗碎了一块。小心搬，别碰着手。"],
	],
	[
		["fish", 1, 3, 30, "lu", "河鲜锅差几尾鱼，刚钓起来的最好。"],
		["berry", 2, 4, 39, "yu", "飞船上想尝点家乡味，酸一点的也行。"],
		["grape", 2, 4, 42, "su", "想拿葡萄做一串秋天的色卡。"],
		["bread", 1, 2, 87, "qiao", "修表的学徒来旁听，多备几份午饭。"],
		["cotton", 2, 4, 34, "yu", "包裹里有一窝瓷小鸟，垫点棉花才放心。"],
		["flour", 2, 4, 34, "lu", "和面时多撒一把干粉，就不粘手了。"],
	],
]

func initialize(s: Dictionary) -> void:
	if s.has("story"):
		return
	s.story = {
		"chapter": 0, "track": "", "people": {}, "routes": {}, "done": {},
		"seed": int(s.get("rng", 2791)), "orders": [0, 0, 0], "delivered": 0,
		"stamps": [0, 0, 0, 0], "fleet": 0,
	}
	for key in npc_ids:
		s.story.people[key] = {"points": 0, "talk": 0, "gift": 0, "visits": 0, "given": 0, "stage": 0}
	for key in ROUTES:
		s.story.routes[key] = 0

func _integer(n: Variant, low: int, high: int) -> bool:
	return (n is int or n is float) and is_finite(n) and n == int(n) and n >= low and n <= high

func _key_ok(key: Variant) -> bool:
	if not key is String or key.is_empty() or key.length() > 100:
		return false
	for letter in key:
		if not letter in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-.:":
			return false
	return true

func valid(s: Dictionary) -> bool:
	if not s.get("story") is Dictionary or not _integer(s.get("day"), 1, 9007199254740991):
		return false
	var j: Dictionary = s.story
	var day := int(s.day)
	if not _integer(j.get("chapter"), 0, MAIN.size()) or not _integer(j.get("seed"), 0, 2147483647):
		return false
	if not j.get("track") is String or (j.track != "" and not _key_ok(j.track)):
		return false
	if not _integer(j.get("delivered"), 0, day * DAILY.size()) or not _integer(j.get("fleet"), 0, 9007199254740991):
		return false
	if not j.get("orders") is Array or j.orders.size() != DAILY.size():
		return false
	var latest_orders := 0
	for stamp in j.orders:
		if not _integer(stamp, 0, day):
			return false
		latest_orders += int(stamp > 0)
	if j.delivered < latest_orders:
		return false
	if not j.get("stamps") is Array or j.stamps.size() != FESTS.size():
		return false
	for i in FESTS.size():
		var last_allowed := maxi(0, 1 + floori((day - (i * 7 + 5)) / 28.0))
		if not _integer(j.stamps[i], 0, last_allowed):
			return false
	if not j.get("people") is Dictionary or j.people.size() != npc_ids.size():
		return false
	for key in npc_ids:
		if not j.people.get(key) is Dictionary:
			return false
		var p: Dictionary = j.people[key]
		if not _integer(p.get("points"), 0, MAX_POINTS) or not _integer(p.get("stage"), 0, ARCS[key].size()):
			return false
		if not _integer(p.get("talk"), 0, day) or not _integer(p.get("gift"), 0, day):
			return false
		if not _integer(p.get("visits"), 0, int(p.talk)) or not _integer(p.get("given"), 0, int(p.gift)):
			return false
		if (p.talk == 0) != (p.visits == 0) or (p.gift == 0) != (p.given == 0):
			return false
		if p.stage > 0 and (p.visits == 0 or p.points < (int(p.stage) - 1) * 2 * HEART):
			return false
	if not j.get("routes") is Dictionary or j.routes.size() != ROUTES.size():
		return false
	for key in ROUTES:
		if not _integer(j.routes.get(key), 0, ROUTES[key].size()):
			return false
	if not j.get("done") is Dictionary:
		return false
	for key in j.done:
		if not _key_ok(key) or not j.done[key] is bool or not j.done[key]:
			return false
	return true

func _hearts(p: Dictionary) -> int:
	return floori(p.points / float(HEART))

func profile(s: Dictionary, npc_id: String) -> Dictionary:
	if not npc_id in PEOPLE:
		return {}
	var who: Dictionary = PEOPLE[npc_id]
	var p: Dictionary = s.story.people[npc_id]
	var note := "已是挚友" if p.points == MAX_POINTS else "下一颗心 %d/%d" % [int(p.points) % HEART, HEART]
	return {
		"name": who.name, "role": who.role, "likes": who.likes.duplicate(), "hearts": _hearts(p),
		"desc": "%s %s" % [who.bio, note], "talked": p.talk == s.day, "given": p.gift == s.day,
		"points": int(p.points), "stage": int(p.stage),
	}

func _improve(s: Dictionary, npc_id: String, amount: int) -> String:
	var p: Dictionary = s.story.people[npc_id]
	var before := _hearts(p)
	var gain := mini(amount, MAX_POINTS - int(p.points))
	p.points = int(p.points) + gain
	if gain <= 0:
		return "已是挚友"
	var msg := "好感 +%d" % gain
	if _hearts(p) > before:
		msg += " · %d 心" % _hearts(p)
		if _hearts(p) == 5:
			msg += " · 成为挚友"
	return msg

func _season(day: int) -> int:
	return floori((day - 1) / 7.0) % FESTS.size()

func _year(day: int) -> int:
	return 1 + floori((day - 1) / 28.0)

func _season_day(day: int) -> int:
	return 1 + (day - 1) % 7

func talk(s: Dictionary, npc_id: String) -> String:
	if not npc_id in PEOPLE:
		return "找不到这位伙伴。"
	var p: Dictionary = s.story.people[npc_id]
	var who: Dictionary = PEOPLE[npc_id]
	var today := int(s.day)
	var first: bool = p.talk != today
	var season := _season(today)
	var festival_start := today - _season_day(today) + 5
	var visits := int(p.visits)
	var line: String
	if visits == 0:
		line = who.intro
	elif p.talk < festival_start and today >= festival_start and s.story.stamps[season] != _year(today):
		line = who.fest[season]
	elif first and s.story.chapter == MAIN.size() and visits % 5 == 1:
		line = who.after
	elif first and p.stage > 0 and visits % 3 == 2:
		line = who.memories[int(p.stage) - 1]
	elif first and visits >= 6:
		line = who.chat[visits % (_hearts(p) + 1)]
	elif first or (visits == 1 and _hearts(p) > 0):
		line = who.chat[_hearts(p)]
	else:
		var hour := float(s.get("hour", 8))
		line = who.time[2 if hour >= 18 or hour < 5 else (0 if hour < 11 else 1)]
	var result := "%s「%s」" % [who.name, line]
	if first:
		p.talk = today
		p.visits = int(p.visits) + 1
		result += " · " + _improve(s, npc_id, 1)
	return result

func _item_name(key: String) -> String:
	if key.begins_with("seed_"):
		return CROPS.get(key.substr(5), key.substr(5)) + "种子"
	if key.begins_with("rare_"):
		return "精品" + CROPS.get(key.substr(5), key.substr(5))
	return CROPS.get(key, MATERIALS.get(key, key))

func can_gift(item_id: String) -> bool:
	return item_id.trim_prefix("rare_") in CROPS or item_id in MATERIALS

func gift_points(s: Dictionary, npc_id: String, item_id: String) -> int:
	if not npc_id in PEOPLE or not can_gift(item_id):
		return 0
	var p: Dictionary = s.story.people[npc_id]
	var base := item_id.trim_prefix("rare_")
	var points := (3 if base in PEOPLE[npc_id].likes else 2) + int(item_id.begins_with("rare_"))
	return mini(points, MAX_POINTS - int(p.points))

func gift(s: Dictionary, npc_id: String, item_id: String) -> String:
	if not npc_id in PEOPLE:
		return "找不到这位伙伴。"
	var who: Dictionary = PEOPLE[npc_id]
	var p: Dictionary = s.story.people[npc_id]
	if p.gift == s.day:
		return "%s今天收过礼物了，明天再来吧。" % who.name
	var base := item_id.trim_prefix("rare_")
	if not can_gift(item_id):
		return "请选择收成、食材、渔获或常用材料。"
	if s.inv.get(item_id, 0) < 1:
		return "背包里没有%s。" % _item_name(item_id)
	p.gift = int(s.day)
	p.given = int(p.given) + 1
	s.inv[item_id] = int(s.inv[item_id]) - 1
	var liked: bool = base in who.likes
	var reaction: String = who.thanks if liked else who.ordinary % _item_name(item_id)
	var gain := gift_points(s, npc_id, item_id)
	return "%s「%s」 · %s" % [who.name, reaction, _improve(s, npc_id, gain)]

# IDs include the original day, year or shipment number. A stale UI can never
# spend stock against a different order after midnight or after loading a save.
const CATEGORIES = {
	"clock": "主线", "daily": "委托", "route": "委托", "partner": "伙伴",
	"festival": "节庆", "badge": "成就", "fleet": "成就", "mod": "委托",
}

func _entry(kind: String, key: String, step: int, q: Dictionary, done: bool) -> Dictionary:
	var prefix := kind + "." + (key + "." if key != "" else "")
	return {
		"id": prefix + str(step + 1), "kind": kind, "key": key, "step": step,
		"npc": key if kind == "partner" else q.get("npc", ""), "q": q, "done": done,
	}

func _series(out: Array, kind: String, key: String, chapters: Array, current: int, history: bool) -> void:
	if current < chapters.size():
		out.append(_entry(kind, key, current, chapters[current], false))
	if history:
		for step in range(current - 1, -1, -1):
			out.append(_entry(kind, key, step, chapters[step], true))

func _daily(s: Dictionary, slot: int) -> Dictionary:
	var day := int(s.day)
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d/%d/%d" % [int(s.story.seed), day, slot]).sha256_text().left(12).hex_to_int()
	var pool: Array = DAILY[slot]
	var row: Array = pool[rng.randi_range(0, pool.size() - 1)]
	var count := rng.randi_range(row[1], row[2])
	var who: Dictionary = PEOPLE[row[4]]
	var q := {
		"title": "日单 · %s的%s" % [who.name, _item_name(row[0])], "npc": row[4],
		"desc": row[5] + "（今日内交付）", "coins": count * int(row[3]), "give": {row[0]: count},
		"end": "%s已签收。明天见！" % who.name,
	}
	return _entry("daily", str(day), slot, q, s.story.orders[slot] == day)

func _plain(value: String, limit: int) -> String:
	var text := value.strip_edges().replace("\n", " ").replace("\r", " ").replace("\t", " ")
	return text.replace("[", "［").replace("]", "］").left(limit)

func _append_mods(s: Dictionary, out: Array) -> void:
	var seen := {}
	for m in extra:
		if not m is Dictionary or not _key_ok(m.get("id")) or not _key_ok(m.get("item")):
			continue
		if m.id in seen or not m.get("title") is String or not m.get("desc") is String:
			continue
		var parts: PackedStringArray = m.id.split(".", true, 1)
		if parts[0].is_empty() or (parts.size() > 1 and parts[1].is_empty()):
			continue
		# Built-in IDs always end with a numeric index. Pack IDs may share their first word.
		if parts[0] in CATEGORIES and m.id.get_slice(".", m.id.count(".")).is_valid_int():
			continue
		if not _integer(m.get("count"), 1, 1000000) or not _integer(m.get("coins"), 0, 1000000):
			continue
		var q := {
			"title": _plain(m.title, 64), "desc": _plain(m.desc, 220),
			"give": {m.item: int(m.count)}, "coins": int(m.coins),
		}
		if q.title == "":
			continue
		if m.get("item_name") is String and not m.item_name.is_empty():
			q.item_name = _plain(m.item_name, 32)
		var e := _entry("mod", "", 0, q, s.story.done.has(m.id))
		e.id = m.id
		out.append(e)
		seen[m.id] = true

func _entries(s: Dictionary, history: bool) -> Array:
	var out := []
	var j: Dictionary = s.story
	var today := int(s.day)
	var season := _season(today)
	var year := _year(today)
	_series(out, "clock", "", MAIN, int(j.chapter), history)
	out.append(_entry("festival", str(year), season, FESTS[season], j.stamps[season] == year))
	for slot in DAILY.size():
		out.append(_daily(s, slot))
	for key in ROUTES:
		_series(out, "route", key, ROUTES[key], int(j.routes[key]), history)
	_append_mods(s, out)
	for npc in npc_ids:
		_series(out, "partner", npc, ARCS[npc], int(j.people[npc].stage), history)
	for i in BADGES.size():
		var e := _entry("badge", "", i, BADGES[i], false)
		e.done = j.done.has(e.id)
		out.append(e)
	# This remains available beyond the story. One counter, not an ever-growing list of claims.
	if j.chapter == MAIN.size():
		var n := int(j.fleet)
		var fleet := {
			"title": "星环粮仓 · 第 %d 船" % (n + 1),
			"desc": "农庄加入星际补给线。累计每收获 80 株，邮船捎回一笔分红。",
			"need": {"harvest": 80 * (n + 1)}, "coins": 180, "end": "补给船已平安到港。",
		}
		out.append(_entry("fleet", "", n, fleet, false))
	return out

func _value(s: Dictionary, key: String) -> int:
	var count := 0
	match key:
		"tech", "level":
			return int(s.get(key, 0))
		"met", "gift", "min_heart":
			if key == "min_heart":
				count = 5
			for p in s.story.people.values():
				if key == "met":
					count += int(p.visits > 0)
				elif key == "gift":
					count += int(p.given)
				else:
					count = mini(count, _hearts(p))
		"species":
			for crop in CROPS:
				count += int(s.stats.get("harvest_" + crop, 0) > 0)
		"order":
			count = int(s.story.delivered)
		"seal":
			for year in s.story.stamps:
				count += int(year > 0)
		_:
			count = int(s.stats.get(key, 0))
	return count

func _check(result: Dictionary, label: String, current: int, amount: int) -> void:
	result.parts.append("%s %d/%d" % [label, mini(current, amount), amount])
	if current < amount:
		result.ready = false

func _progress(s: Dictionary, e: Dictionary) -> Dictionary:
	var q: Dictionary = e.q
	var result := {"ready": true, "parts": []}
	if e.kind == "partner":
		var p: Dictionary = s.story.people[e.npc]
		if e.step == 0:
			_check(result, "交谈", int(p.visits), 1)
		else:
			_check(result, "好感", _hearts(p), 2 * int(e.step))
	elif e.kind == "festival":
		var day := _season_day(int(s.day))
		result.ready = day >= 5
		result.parts.append("本季第 5–7 天" if day < 5 else ("今日截止" if day == 7 else "本季第 7 天截止"))
	for key in q.get("need", {}):
		_check(result, LABELS[key], _value(s, key), int(q.need[key]))
	for key in q.get("give", {}):
		var item: String = q.get("item_name", _item_name(key))
		_check(result, "交付" + item, int(s.inv.get(key, 0)), int(q.give[key]))
	return {"ready": result.ready, "text": " · ".join(result.parts)}

func _friend_bonus(e: Dictionary) -> int:
	match e.kind:
		"daily":
			return 1
		"partner", "festival":
			return 2
	return 0

func _reward(s: Dictionary, e: Dictionary) -> String:
	var q: Dictionary = e.q
	var parts := ["%d 星币" % q.coins]
	for key in q.get("bonus", {}):
		parts.append("%s ×%d" % [_item_name(key), int(q.bonus[key])])
	if _friend_bonus(e) > 0 and not e.done:
		var gain := mini(_friend_bonus(e), MAX_POINTS - int(s.story.people[e.npc].points))
		if gain > 0:
			parts.append("%s好感 +%d" % [PEOPLE[e.npc].name, gain])
	if e.kind == "festival":
		parts.append("「%s」印章" % q.seal)
	return " · ".join(parts)

func _card(s: Dictionary, e: Dictionary) -> Dictionary:
	var q: Dictionary = e.q
	var progress := {"ready": false, "text": "已完成"} if e.done else _progress(s, e)
	return {
		"id": e.id, "title": q.title, "desc": q.get("end", q.desc) if e.done else q.desc,
		"category": CATEGORIES[e.kind], "progress": progress.text, "ready": progress.ready,
		"done": e.done, "reward": _reward(s, e), "npc": e.npc, "delivery": q.has("give"),
	}

func cards(s: Dictionary) -> Array:
	var current := []
	var complete := []
	for e in _entries(s, true):
		if e.done:
			complete.append(_card(s, e))
		else:
			current.append(_card(s, e))
	current.append_array(complete)
	return current

func track(s: Dictionary, id: String) -> String:
	if id == "":
		s.story.track = ""
		return "已恢复自动追踪。"
	for e in _entries(s, false):
		if id == e.id and not e.done:
			s.story.track = id
			return "正在追踪 · " + e.q.title
	return "这项任务已结束。"

func focus(s: Dictionary) -> Dictionary:
	var j: Dictionary = s.story
	var chapter := int(j.chapter)
	if j.track == "" and chapter < MAIN.size():
		return _card(s, _entry("clock", "", chapter, MAIN[chapter], false))
	var active := _entries(s, false)
	var fallback := {}
	for e in active:
		if e.done:
			continue
		if e.id == j.track:
			return _card(s, e)
		if fallback.is_empty() or (chapter == MAIN.size() and not fallback.ready):
			var c := _card(s, e)
			if fallback.is_empty() or c.ready:
				fallback = c
	return fallback

func claim(s: Dictionary, id: String) -> String:
	# Resolve against today's journal, not client-supplied quantities or cached readiness.
	for e in _entries(s, true):
		if e.id != id:
			continue
		if e.done:
			return "「%s」已经完成，奖励已领取。" % e.q.title
		var check := _progress(s, e)
		if not check.ready:
			return "还未完成 · " + check.text
		return _complete(s, e)
	return "任务未开启或已经过期，请查看最新手记。"

func _complete(s: Dictionary, e: Dictionary) -> String:
	var j: Dictionary = s.story
	var q: Dictionary = e.q
	var reward := _reward(s, e)
	for item in q.get("give", {}):
		s.inv[item] = int(s.inv[item]) - int(q.give[item])
	for item in q.get("bonus", {}):
		s.inv[item] = int(s.inv.get(item, 0)) + int(q.bonus[item])
	s.money = int(s.money) + int(q.coins)
	var next := ""
	match e.kind:
		"clock":
			j.chapter = int(j.chapter) + 1
			next = "钟楼已修复" if j.chapter == MAIN.size() else MAIN[int(j.chapter)].title
		"partner":
			var p: Dictionary = j.people[e.npc]
			p.stage = int(p.stage) + 1
			if p.stage < ARCS[e.npc].size():
				next = ARCS[e.npc][int(p.stage)].title
		"route":
			j.routes[e.key] = int(j.routes[e.key]) + 1
			if j.routes[e.key] < ROUTES[e.key].size():
				next = ROUTES[e.key][int(j.routes[e.key])].title
		"daily":
			j.orders[e.step] = int(s.day)
			j.delivered = int(j.delivered) + 1
		"festival":
			j.stamps[e.step] = _year(int(s.day))
		"fleet":
			j.fleet = int(j.fleet) + 1
		"badge", "mod":
			j.done[e.id] = true
	if _friend_bonus(e) > 0:
		_improve(s, e.npc, _friend_bonus(e))
	if j.track == e.id:
		j.track = ""
		if e.kind in ["partner", "route"] and next != "":
			j.track = "%s.%s.%d" % [e.kind, e.key, int(e.step) + 2]
	var result: String = q.get("end", "已完成「%s」。" % q.title) + " · " + reward
	if next != "":
		result += " → " + next
	return result
