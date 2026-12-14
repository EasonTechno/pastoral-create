extends RefCounted
## Each entry is a process, in dependency order within and between chapters.
## Key, machine, product, W at 30 rpm, turns, tech, batch, inputs, engraving.
## A line consumes actual parcels and operates only on kinetic power.
const PROCESSES={
	"黄铜工场":[
		["brass","黄铜轧机","黄铜板",58,3,0,2,{"copper":3,"ore":1},"press"],
		["rivet","铆钉冲模","铆钉",29,1,0,6,{"iron":1},"small"],
		["wire","拉丝轮","铜丝",33,2,0,4,{"copper":1},"large"],
		["tube","卷管机","铜管",42,2,0,2,{"made_brass":1},"drum"],
		["valve","阀座铰床","铜阀",51,3,1,1,{"made_tube":1,"gear":1},"clutch"],
		["boiler","锅炉铆床","汽包",86,5,1,1,{"made_valve":1,"plate":2,"made_rivet":4},"steam"],
		["whistle","汽哨调台","百灵汽哨",18,2,1,2,{"made_tube":1,"made_wire":1},"bell"],
		["siren","风琴装台","汽鸣风琴",76,6,2,1,{"made_whistle":3,"made_boiler":1,"plank":4},"wind"]
	],
	"织造染坊":[
		["yarn","走锭纺车","棉纱",14,1,0,3,{"cotton":1},"wind"],
		["silk","云丝络筒","云丝",24,2,0,2,{"flax":1,"made_yarn":1},"drum"],
		["felt","缩绒机","毛毡",28,2,0,1,{"wool":2},"press"],
		["dye","青靛染缸","青染液",23,2,0,3,{"berry":1,"kale":1},"pump"],
		["brocade","提花织机","海浪锦",43,4,1,1,{"made_dye":1,"made_silk":2},"sower"],
		["cord","绳索捻车","缆绳",21,2,0,2,{"flax":2},"traction"],
		["sail","篷帆缝台","远洋帆",36,3,1,1,{"made_cord":2,"made_yarn":4},"wind"],
		["tapestry","绣花机","海图挂毯",56,5,1,1,{"made_brocade":1,"made_felt":1,"made_wire":2},"large"]
	],
	"玻璃窑谷":[
		["clay","陶泥练机","白陶泥",37,2,0,2,{"stone":1,"sand":1},"mill"],
		["glaze","釉料熔锅","琥珀釉",45,3,0,2,{"glass":1,"coal":1},"steam"],
		["porcelain","白瓷窑","釉瓷",54,4,0,1,{"made_clay":1,"made_glaze":1},"oven"],
		["vitreous","彩窗炉","海蓝玻璃",66,3,1,2,{"glass":2,"made_dye":1},"oven"],
		["lens","曲面研盘","凸透镜",31,3,1,1,{"glass":2,"sand":1},"large"],
		["prism","分光切台","三棱镜",46,3,1,1,{"glass":2,"made_vitreous":1},"saw"],
		["gem","星钻磨床","星钻",62,6,2,1,{"crystal":2,"sand":3},"small"],
		["scope","镜筒校台","望远镜",49,4,2,1,{"made_lens":2,"made_tube":2,"made_prism":1},"sensor"]
	],
	"树脂纸坊":[
		["pulp","碎木槽","木浆",46,2,0,3,{"wood":2},"saw"],
		["paper","抄纸帘","云纹纸",23,2,0,4,{"made_pulp":2,"flax":1},"shaft"],
		["oil","葵油榨床","葵油",32,2,0,2,{"sunflower":2},"press"],
		["varnish","熬漆炉","亮漆",26,2,0,3,{"wood":2,"made_oil":1},"oven"],
		["ink","墨辊","松烟墨",16,1,0,3,{"coal":1,"made_oil":1},"drum"],
		["atlas","铜版印机","星区图",38,3,1,2,{"made_ink":1,"made_paper":2,"made_brass":1},"press"],
		["book","锁线订机","航海日志",25,3,1,1,{"made_atlas":1,"made_yarn":1,"made_paper":3},"junction"],
		["globe","地球仪床","浑天星球仪",60,5,2,1,{"made_atlas":2,"made_varnish":1,"gear":2},"water"]
	],
	"钟表街":[
		["pin","针轴车床","针轴",39,2,1,4,{"iron":1,"made_wire":1},"shaft"],
		["ruby","宝石钻台","宝石轴承",47,4,2,3,{"made_gem":1,"made_pin":3},"small"],
		["coil","卷簧台","游丝",21,2,1,2,{"made_wire":3},"spring"],
		["anchor","棘爪刨床","擒纵叉",34,2,1,2,{"made_brass":1,"made_pin":2},"reaper"],
		["balance","摆轮校床","摆轮",26,3,1,1,{"made_coil":1,"made_anchor":1,"gear":1},"large"],
		["dial","表盘彩釉","珐琅盘",34,3,1,2,{"made_glaze":1,"made_brass":1,"made_ink":1},"sensor"],
		["watch","怀表工台","星刻怀表",44,4,2,1,{"made_dial":1,"made_balance":1,"made_ruby":1},"bell"],
		["chime","鸣钟机芯","布谷座钟",58,5,2,1,{"made_watch":1,"made_whistle":2,"plank":4},"drum"]
	],
	"糖果巷":[
		["sugar","甜菜糖锅","白砂糖",36,2,0,3,{"beet":2},"oven"],
		["butter","奶油搅桶","黄油",16,1,0,2,{"milk":1},"drum"],
		["jam","星莓熬锅","星莓果酱",27,2,0,2,{"berry":2,"made_sugar":1},"steam"],
		["dough","揉面车","酥皮",24,2,0,3,{"flour":1,"made_butter":1},"mill"],
		["pie","派皮烤架","日落南瓜派",37,3,0,1,{"pumpkin":1,"made_dough":1,"egg":1},"oven"],
		["drop","糖珠滚盘","星莓糖珠",25,2,0,4,{"made_jam":1,"made_sugar":2},"large"],
		["wrap","糖衣折机","纸包糖",28,2,1,2,{"made_drop":4,"made_paper":1},"sower"],
		["hamper","礼盒封台","午茶礼盒",38,4,1,1,{"made_wrap":2,"made_pie":1,"made_silk":1},"press"]
	],
	"山港木坞":[
		["veneer","旋切机","薄木片",29,1,0,3,{"plank":2},"saw"],
		["glue","鱼胶炉","鱼胶",32,3,0,2,{"fish":1,"coal":1},"steam"],
		["ply","胶合机","层积板",41,2,0,2,{"made_veneer":4,"made_glue":1},"press"],
		["wheel","弯木车轮","木轮",38,2,0,2,{"plank":3,"made_rivet":2},"large"],
		["beam","龙骨锯","船龙骨",48,3,1,1,{"made_ply":2,"wood":2},"saw"],
		["hull","船身拼床","漆木船身",79,4,1,1,{"made_beam":1,"made_ply":3,"made_varnish":2},"shaft"],
		["cart","轮轴装台","港口小车",46,3,1,1,{"made_wheel":2,"made_ply":1,"made_pin":1},"traction"],
		["boat","帆艇坞","云海帆艇",87,6,2,1,{"made_sail":2,"made_hull":1,"made_scope":1},"wind"]
	],
	"星火电坊":[
		["winding","绕线机","线圈",20,2,1,2,{"made_wire":4,"made_paper":1},"spring"],
		["magnet","磁极炉","磁芯",57,3,1,2,{"iron":2,"crystal":1},"oven"],
		["relay","接点台","继电器",36,3,1,1,{"made_winding":1,"made_magnet":1,"made_pin":1},"clutch"],
		["lamp","灯泡吹台","星灯泡",26,2,1,2,{"glass":1,"made_wire":2},"pump"],
		["diode","晶体切台","光晶管",74,4,2,2,{"chip":1,"made_prism":1},"sensor"],
		["board","焊锡台","控制盘",48,4,2,1,{"made_relay":1,"made_diode":1,"plate":1},"junction"],
		["dynamo","电枢装床","手摇电机",66,4,2,1,{"made_magnet":2,"made_winding":2,"gear":1},"water"],
		["beacon","塔灯总装","引航信标",78,5,2,1,{"made_board":1,"made_lamp":3,"made_dynamo":1},"bell"]
	],
	"玩具橱窗":[
		["reed","簧片剪床","簧片",16,1,1,4,{"made_brass":1,"made_varnish":1},"reaper"],
		["roll","音筒钉机","乐谱滚筒",38,2,1,2,{"made_tube":1,"made_pin":4},"drum"],
		["music","八音盒台","八音盒",35,3,1,1,{"made_roll":1,"made_reed":3,"made_coil":1},"bell"],
		["kite","风筝架","纸鸢",18,2,0,1,{"made_paper":2,"made_yarn":2,"made_veneer":1},"wind"],
		["duck","木鸭雕床","发条鸭",25,2,1,1,{"wood":2,"made_coil":1,"made_wheel":2},"saw"],
		["dragon","扎灯架","琉璃灯龙",44,4,1,1,{"made_kite":1,"made_vitreous":1,"made_lamp":1},"pump"],
		["horse","木马机架","旋转木马",54,4,2,1,{"made_music":1,"made_dynamo":1,"made_ply":2},"large"],
		["show","影戏装台","星影剧箱",67,6,2,1,{"made_music":1,"made_lens":1,"made_dragon":1},"sensor"]
	],
	"月桂星港":[
		["foil","压箔辊","星金箔",73,3,2,4,{"made_brass":1,"crystal":1},"press"],
		["shield","隔热窑","隔热瓦",64,4,2,2,{"made_porcelain":2,"made_foil":1},"oven"],
		["bladder","织囊架","浮空气囊",46,3,2,1,{"made_silk":3,"made_glue":1,"made_valve":1},"wind"],
		["rotor","桨叶平衡","飞行桨",88,5,2,2,{"made_ply":2,"made_ruby":2,"plate":1},"large"],
		["gyro","陀螺校台","星罗盘",72,5,2,1,{"made_balance":1,"made_board":1,"made_gem":1},"small"],
		["engine","星炉总装","星焰机",96,6,3,1,{"made_boiler":1,"made_rotor":2,"made_shield":2},"steam"],
		["gondola","吊舱铆台","玻璃客舱",83,5,3,1,{"made_hull":1,"made_vitreous":4,"made_gyro":1},"drum"],
		["airship","星艇船坞","月桂号星艇",108,8,3,1,{"made_gondola":1,"made_engine":1,"made_bladder":2},"traction"]
	]
}

## New drive, timing, sorting and motion modules. The editor reads these same
## labels and descriptions, while Works resolves their physical behavior.
const SOURCES={
	"solar":["日晷盘","wind",0,"白昼输出 160 W，晴日增强到 240 W，入夜停转。"],
	"lunar":["月相盘","large",0,"夜间输出 180 W，白昼停转。和日晷盘并联可覆盖全天。"],
	"rainwheel":["雨钟轮","water",0,"雨天集水带动叶轮，输出 340 W。"],
	"cloudwheel":["云帆轮","wind",0,"阴天高空风输出 290 W，其他天气只输出 60 W。"],
	"woodfire":["柴火机","oven",0,"有负载时每 15 秒消耗一份原木，稳定输出 200 W。"],
	"biofire":["葵油机","pump",0,"每份葵油供能 60 秒，输出 460 W。葵油由葵油榨床制成。"],
	"crystaldrive":["星晶机","spring",0,"每份星晶供能 120 秒，驱动 720 W 重载产线。"],
	"frostwheel":["霜叶轮","small",0,"雪天输出 380 W，逆转 30 转/分。可用换向箱并轴。"]
}
# Per item, duration in fifths of a second, available watts.
const FUEL={"woodfire":["wood",75,200],"biofire":["made_oil",300,460],"crystaldrive":["crystal",600,720]}
const TEETH={"pinion":6,"spoke":8,"triskel":9,"orb":15,"hex":16,"wheel":18,"halo":30,"crown":36}
const GEARS=["六齿星","八齿芯","九齿花","十五齿盘","十六齿轮","十八齿轮","三十齿环","王冠轮"]
const RATIOS={"triple":3.,"third":1./3.,"quad":4.,"quarter":.25,"over":1.5,"under":2./3.,"backfast":-2.,"backslow":-.5}
const BOXES=["飞梭箱","蜗杆箱","风暴箱","塔轮箱","跃进箱","巡航箱","逆速箱","回行箱"]
# Geneva and cam gates fire on the marked detents of the input shaft.
const CAMS={
	"detent":["日轮擒纵",1,8],"quaver":["双拍凸轮",1,2],"waltz":["圆舞凸轮",1,3],
	"polka":["方步凸轮",1,4],"triplet":["切分凸轮",2,3],"dotted":["附点凸轮",3,4],
	"crescent":["半月擒纵",4,8],"sync":["复调擒纵",5,8]
}
const TIMERS={
	"morning":["晓钟轴","bell",1,"每日 6 到 10 时接通，适合清晨浇水。"],
	"noon":["正午轴","large",1,"每日 10 到 14 时接通。"],
	"dusk":["暮钟轴","bell",1,"每日 14 到 18 时接通。"],
	"vigil":["灯塔轴","sensor",1,"每日 18 到 24 时接通。"],
	"early":["晨星轴","small",1,"午夜到 6 时接通，开动夜班生产。"],
	"even":["双日轴","junction",1,"每逢偶数日接通整天。"],
	"odd":["单日轴","drum",1,"每逢奇数日接通整天。"],
	"cycle":["时分轴","spring",1,"每个整点的前半小时接通。"]
}
const LOGIC={
	"reserve":["余粮锁","sower",1,"背包里指定物品不少于设定件数时接通。"],
	"shortage":["补货锁","sower",1,"背包里指定物品低于设定件数时接通。"],
	"batch":["满仓阀","press",1,"右侧一格的库存达到设定件数时接通。"],
	"hungry":["空仓阀","sensor",1,"右侧一格的库存低于设定件数时接通。"],
	"both":["与门","junction",1,"左右两侧的库存都达到设定件数时接通。"],
	"either":["或门","clutch",1,"至少有一侧库存达到设定件数时接通。"],
	"xor":["异或门","reverse",1,"恰好一侧库存达到设定件数时接通。"],
	"equal":["同或门","spring",1,"两侧库存同时达到或同时低于设定件数时接通。"]
}
const ROUTERS={
	"runner":["快线带","speed",8,"每四分之一圈送出一件。逆转时货物改为回送。"],
	"ratchet":["棘轮带","clutch",3,"无论正反转，始终朝箭头送货。"],
	"bridge":["跨线桥","shaft",6,"跨过一格，把货送往前方第二格。跨接时需另配动力。"],
	"chute":["滑索","traction",9,"飞越两格，把货送往前方第三格。"],
	"fanout":["三分器","junction",7,"直行、右转、左转依次轮替，自动绕过堵塞出口。"],
	"bypass":["溢流阀","elbow",4,"优先直行，遇到阻塞才右转。"],
	"crosswise":["双翼器","reverse",5,"右转和左转轮替出货，不占前方通道。"],
	"quota":["分批器","drum",6,"每送完指定件数就切换直行和右转。出口阻塞时等待。"]
}
const SORTERS={
	"produce":["果蔬筛","sower",4,"普通农作物直行，其余右转。"],
	"premium":["金穗筛","reaper",4,"精品作物直行，其余右转。"],
	"rock":["矿料筛","saw",4,"岩石、矿石、煤、赤铜、星晶和沙直行，其余右转。"],
	"goods":["成品筛","press",4,"专机出产的工艺品直行，其余右转。"],
	"seafood":["渔获筛","pump",4,"鲜鱼、鳟鱼和锦鲤直行，其余右转。"],
	"flock":["牧产筛","wind",4,"牛奶、鸡蛋和羊毛直行，其余右转。"],
	"value":["估价秤","sensor",5,"基础单价达到设定星币数的物品直行，其余右转。"],
	"reject":["剔除秤","clutch",4,"选中的物品右转，其余直行。"]
}
const TRAVEL={
	"orbital":["偏心轮","large",14,"机架保持方向，沿圆形轨迹平移。行程决定圆的直径。"],
	"oval":["椭圆规","small",17,"机架沿椭圆平移，长轴等于设定行程，短轴为一半。"],
	"weave":["织梭轨","shaft",18,"机架按 8 字轨迹平移。箭头指向长轴。"],
	"square":["方框轨","junction",19,"机架沿正方形四边巡回，行程为边长。"],
	"diagonal":["斜行轨","elbow",15,"机架沿右前 45 度往复，两轴都移动设定行程。"],
	"camrail":["歇停轨","drum",16,"两端各停留四分之一周期，适合定点装货。"],
	"rocker":["摇臂台","clutch",13,"机架摆过 90 度后折返，每格行程再平移一格。"],
	"spiral":["花瓣台","wind",20,"旋转同时伸缩两次，扫过花瓣状地块。"]
}
const HEADS={
	"picker":["专收头","reaper",15,"只收割设定作物，其他农田保持原状。"],
	"rainbar":["雨幕架","pump",19,"同时浇灌中心和左右两格，朝向随转台旋转。"],
	"arch":["门形镰","reaper",43,"同时收割中心和左右两格的成熟作物。"],
	"twins":["双行播机","sower",22,"在中心和右边各播一粒设定作物种子。"],
	"nurse":["育苗机","water",20,"播下设定的种子并立刻浇水。"],
	"selectfork":["分拣钩","saw",12,"只从货仓或地面设备抓取指定货物。"],
	"selectpalm":["配货钩","clutch",12,"只卸下指定货物，用同一组机架配送多道原料。"],
	"shuttle":["穿梭钩","traction",18,"遇货仓优先取货，遇其他设备自动卸货。"]
}
const TINT=["ed8d49","edbf63","559fac","c77957","5aa597","78b0b6","d37348","68ac89","8e82ab","739845",
	"d6814e","b16b7a","4d9fba","8f9e56","ae8453","df8d6d","af6746","519996","b86b65","687cb4"]
