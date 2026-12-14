extends RefCounted
## Each site lives on the world's editable grid. These addresses are fixed
## save coordinates. The coarse index avoids scanning sites on every tile.
const MAPS=preload("res://src/trail_maps.gd").MAPS
const PLACES=[
 ["麦风岬",0,-288,-96,"e6b951","收割机停在风口。给三个风向标挂上麦穗，风车就会替谷仓筛种。","wheat",2,"seed_barley",6,["西垄","回水弯","谷仓口"]],
 ["朱鹭桥",0,288,-96,"df8060","溪流带走了朱鹭的巢。沿桥架起三盏引路灯，等它们重回杉林。","wood",2,"egg",3,["左岸","杉木阶","上游"]],
 ["穹顶花房",0,-96,-288,"b8a4e8","紫雾从玻璃接缝溢出。给三支滴管装上玻璃罩，收好明晨的露水。","glass",1,"seed_basil",4,["东圃","西渠","南窗"]],
 ["雪松水车",0,96,-288,"78ad95","上游的雪堵住了轮槽。带一捆木板，顺着水声修好雪松山的渡槽。","plank",2,"flour",4,["雪坡","山脚","分水口"]],
 ["蜜桃驿",0,-288,96,"edadaa","一窝野蜂把信箱当成了家。把浆果摆在树梢下，为它们留出新路。","berry",2,"seed_peach",4,["桃枝","蜜棚","落花沟"]],
 ["菌盖小屋",0,288,96,"98ba73","小屋的灯菌不再发亮。为三个菌床送去菌种，傍晚会有人来敲窗。","mushroom",1,"truffle",1,["菌床","石窟","林沼"]],
 ["秋歌林",0,-96,288,"d18b3b","山谷管风琴走了调。赤铜能补好三根簧片，试试看风会唱什么。","copper",2,"gear",2,["低音","中音","高音"]],
 ["绯潮灯塔",0,96,288,"76b9ad","礁石吞掉了旧航线。给海图上的三座灯桩添煤，为夜班邮轮领航。","coal",2,"trout",3,["内湾","礁岸","栈道"]],
 ["蓝晶回廊",1,-288,-96,"56b8cd","洞中有两片倒映彼此的湖。把三枚星晶嵌回石座，照亮湖底航标。","crystal",1,"glass",7,["冰顶","湖心","裂谷"]],
 ["赤铜环线",1,288,96,"ca7852","最后一辆矿车停在弯道。找出三段断轨，接上铁锭，再让它跑一圈。","iron",2,"plate",3,["换轨处","北矿脉","转台"]],
 ["金针绿洲",2,-96,-288,"dca957","沙漏里最后一滴水正沿着针尖爬升。翻转三座沙漏，让泉水倒流。","sand",4,"seed_watermelon",8,["西井","北井","东井"]],
 ["晨星仪庭",2,96,288,"9d9bca","黄铜星盘等着最后一次校准。把三组齿轮装入轨道，让流星再次赴约。","gear",2,"chip",2,["极星","弦月","晨星"]]
]
const OBJECTS={"T":"pine","G":"gold","O":"oak","P":"pink","C":"copper","L":"coal","I":"ore","K":"crystal","R":"stone","Q":"crystal","U":"pine","H":"ore","J":"copper"}
const SECTORS=[{ -903:0,897:1,-309:2,291:3,-897:4,903:5,-291:6,309:7 },{-903:8,903:9},{-309:10,309:11}]
static func site(s,x:int,z:int)->int:
 if absi(x)>301 or absi(z)>301 or (absi(x)<275 and absi(z)<275) or abs(absi(x)+absi(z)-384)>26:return -1
 var i=SECTORS[int(s.planet)].get(roundi(x/32.)*100+roundi(z/32.),-1)
 if i<0 or absi(x-PLACES[i][2])>13 or absi(z-PLACES[i][3])>13:return -1
 return i
static func cell(s,x:int,z:int)->String:
 var i=site(s,x,z)
 if i<0:return ""
 return MAPS[i][z-PLACES[i][3]+13][x-PLACES[i][2]+13]
static func height(mark):
 if mark=="~":return -1
 if mark in ["Q","U","H","J"]:return 2
 if mark in ["1","2","3"]:return int(mark)
 return 0
static func pigment(s,x,z,col):
 var i=site(s,x,z)
 if i<0:return col
 var c=cell(s,x,z)
 if c=="v":return Color("9d6bc4").lerp(col,.17)
 if i==9 and c in ["2","1"]:return Color("be6835").lerp(col,.23)
 if i==11 and c in ["2","1"]:return Color("de9b61").lerp(col,.22)
 if i==8 and c in ["2","1"]:return Color("7994c7").lerp(col,.23)
 return col.lerp(Color(PLACES[i][4]),.46)
static func marker(i,j):
 for z in 27:
  var x=MAPS[i][z].find("abc"[j])
  if x>=0:return Vector2i(x-13,z-13)
 return Vector2i.ZERO
