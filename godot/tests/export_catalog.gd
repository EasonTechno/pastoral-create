extends SceneTree
## Rebuild the player index from the exact registry used by the client.
## godot --headless --path godot --script res://tests/export_catalog.gd -- /absolute/path/catalog.csv
const Farm=preload("res://src/farm.gd")
const T=preload("res://src/registry.gd")
const Keys=["F3","F3","F2","F5","F5","X","X","F8","F2","F4","F4","F4","F9"]
const Desk=["万种苗圃","万种苗圃","花园营造","万灵牧场","万灵牧场","大地机械","大地机械","百味食谱","花园营造","百家灯会","百家灯会","百家灯会","十二奇境"]
var f=Farm.new()

func detail(cat,id):
 match cat:
  0:
   var c=f.crops[id[0]]
   return "基础生长 %d 秒，产量 %d，基础价格 %d"%[c.seconds,c.yield,c.price]
  1:return "第 %d 代，亲本作物为%s"%[id[1]+1,f.crops[id[0]].name]
  2:return T.D.BOTANY[T.D.family(id)]+"，适宜"+f.seasons[T.D.season_for(id)]+"季"
  3:return T.F.BEASTS[id].back()
  4:return T.F.FISH[id-T.F.BEASTS.size()].back()
  5,6:return T.W.PART[id][3]
  7:
   var needs=[]
   var recipe=T.G.BOOK[id][2]
   for k in recipe:needs.append(f.items[k].name+" ×"+str(recipe[k]))
   return "、".join(needs)
  8:return "冠饰产出%s，配对%s，范围 %d 格"%[f.items[T.D.produce(id)].name,T.D.BOTANY[T.D.partner(id)],T.D.distance(id)]
  9:return T.S.CAST[id].intro
  10:return "在%s的手册中按顺序阅读，已读章节可以回看"%T.S.CAST[id].name
  11:return T.S.FIRES[id][1]
  12:
   var p=T.R.PLACES[id]
   return "%s（%d，%d），每座航标消耗%s ×%d"%[f.regions[p[1]],p[2],p[3],f.items[p[6]].name,p[7]]
 return ""

func _initialize():
 var args=OS.get_cmdline_user_args()
 if args.size()!=1:
  quit(2)
  return
 var file=FileAccess.open(args[0],FileAccess.WRITE)
 if not file:
  quit(3)
  return
 file.store_string("\ufeff")
 file.store_csv_line(["卷目","卷内序号","名称","游戏入口","电脑快捷键","玩法提示"])
 f.start()
 var bins=T.index(f)
 var rows=0
 for cat in bins.size():
  for i in bins[cat].size():
   var row=bins[cat][i]
   file.store_csv_line([T.TITLES[cat],str(i+1),row[0],Desk[cat],Keys[cat],detail(cat,row[1])])
   rows+=1
 file.close()
 print("Exported %d rows"%rows)
 quit()
