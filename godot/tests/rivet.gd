extends SceneTree
const F=preload("res://src/farm.gd")
const Packs=preload("res://src/packs.gd")
var fail=0
var count=0
func check(value,label):
 count+=1
 if not value:
  fail+=1
  push_error(label)

func _initialize():
 var f=F.new()
 f.start()
 var m=f.program
 for example in m.EXAMPLES:
  var code=m.compile(example[2],example[3],f.items)
  check(not code.error,"compile "+example[0]+str(code.error))
  if code.error:continue
  for k in code.events:
   var before=JSON.stringify(f.s)
   var r=m.run(f,code,k,{},1,true)
   check(not r.error and JSON.stringify(f.s)==before,"pure dry run "+k)
 var example=m.EXAMPLES[0]
 var packs=Packs.new("")
 var raw={"id":"baker","name":example[0],"script":example[2],"buttons":example[3]}
 packs.install(JSON.stringify(raw))
 packs.toggle("baker")
 f.s.mods=packs.active()
 f.s.inv.wheat=10
 f.s.inv.flour=0
 f.tick(20)
 check(f.s.inv.wheat==6 and f.s.inv.flour==2,"two pulses")
 check(f.s.program.by.baker.vars.milled==2,"persistent counters")
 var n=f.s.inv.bread
 m.execute(f,["run","baker","bake",0])
 check(f.s.inv.bread==n+1 and f.s.inv.flour==0,"button recipe")
 m.execute(f,["run","baker","bake",0])
 check(f.s.program.rev==1,"decline stale command")
 m.execute(f,["toggle","baker","",1])
 f.tick(10)
 check(f.s.inv.wheat==6,"disabled")
 check(f.validate(JSON.parse_string(JSON.stringify(f.s))),"mod save")
 for src in ["on day\ncoins 5 7\nend","on x\nend","call bad","on pulse\ncall unknown\nend","on day\ncoins /\nend","on day\ngive missing 2\nend","on day\nif 1\nend","on day\nfile anything\nend","on day\nset invalid-key 0\nend","on pulse\nset a abc\nend","on day\nif 1\nelse\nelse\nend\nend"]:
  check(m.compile(src,{},f.items).error!="","reject "+src)
 var p=m.compile("on day\nrepeat 4\nif index 1 >\nset aa $aa index +\nelse\nset bb $bb 1 +\nend\nend\nend",{},f.items)
 var q=m.run(f,p,"day",{})
 check(not q.error and q.vars.aa==5 and q.vars.bb==2,"nested expressions")
 for src in ["coins 1 0 /","give wheat -9000","repeat 32\nrepeat 32\ncoins 1\nend\nend","call busy"]:
  var src2="proc busy\ncall busy\nend\non day\ncoins 25\n"+src+"\nend"
  var before=JSON.stringify(f.s)
  check(m.run(f,m.compile(src2,{},f.items),"day",{}).error!="" and JSON.stringify(f.s)==before,"rollback "+src)
 m.install(f,"on run\nif @wheat 0 >\nset acc @wheat !harvest +\nend\nend",{"run":"观察"})
 m.execute(f,["run","_desk","run",f.s.program.rev])
 check(f.s.program.by._desk.vars.acc==6,"desk button")
 check(f.validate(f.s),"desk save")
 var copy=f.s.duplicate(true)
 copy.program.by._desk.vars.acc="not a number"
 check(not f.validate(copy),"reject corrupt state")
 print("Rivet: ",count," checks, ",fail," failures")
 quit(fail)
