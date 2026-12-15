extends SceneTree
## Full content and simulation sweep including command guards, JSON and
## every decision in both directions. See social_world.gd for the actual UI.
const Farm=preload("res://src/farm.gd")
const S=Farm.Social
const P=preload("res://src/social_portrait.gd")
var n=0
var failed=0
var f=Farm.new()

func check(ok,what):
 n+=1
 if not ok:
  if failed<30:printerr("FAILED ",what)
  failed+=1

func act(op,i,x=0):
 var cmd=S.args(f.s,op,i,x)
 var rev=S.state(f.s).rev
 var response=S.execute(f,cmd)
 check(S.state(f.s).rev!=rev,"expected successful "+str(cmd)+" got "+response)
 check(S.valid(f.s),"invalid after "+str(cmd))
 var snapshot=S.state(f.s).duplicate(true)
 S.execute(f,cmd)
 check(S.state(f.s)==snapshot,"stale "+str(cmd))

func reject(op,i,x=0):
 var before=var_to_bytes(f.s)
 S.execute(f,S.args(f.s,op,i,x))
 check(before==var_to_bytes(f.s),"not rejected "+str([op,i,x]))

func _initialize():
 f.start()
 var names={}
 var questions={}
 var beats={}
 var events={}
 var looks={}
 var titles={}
 check(S.valid(f.s) and not f.s.has("social"),"old farm")
 check(S.CAST.size()==32 and S.FIRES.size()==32 and S.STORIES.size()==32 and P.STYLE.size()==32,"all books")
 for i in S.CAST.size():
  var c=S.CAST[i]
  var fair=S.FIRES[i]
  names[c.name]=1
  titles[c.title]=1
  events[fair[0]]=1
  looks[str(P.STYLE[i])]=1
  check(c.route.length()==4 and c.route.is_valid_int(),"schedule")
  for a in c.route:check(int(a)<8,"location")
  for item in [c.dawn,c.dusk,c.gift,fair[2]]:check(item in f.items,"unknown "+item)
  check(c.dawn!=c.dusk and c.sunset!=c.moonset and not c.intro.is_empty(),"ending "+c.name)
  check(S.STORIES[i].size()==16,"chapter count")
  for part in S.STORIES[i]:
   beats[part[0]]=1
   check(part.size()==3 and part[1]!=part[2],"story options")
  check(fair[3].size()==3,"round count")
  for q in fair[3]:
   questions[q[0]]=1
   check(q.size()==4 and q[1]!=q[2] and q[1]!=q[3] and q[2]!=q[3],"fair options")
 check(names.size()==32 and looks.size()==32 and titles.size()==32,"distinct characters")
 check(beats.size()==512,"distinct prompts")
 check(events.size()==32 and questions.size()==96,"distinct games and questions")
 for choice in 2:
  f.start()
  for chapter in 4:
   for i in S.CAST.size():
    for j in 4:
     var ix=chapter*4+j
     var text=S.prompt(i,ix,S.sheet(f.s,i).line)
     check(not text.contains("[") and not text.contains("]"),"broken condition")
     act("read",i,choice)
     check(S.stage(f.s,i)==ix+1,"progress")
    reject("read",i,choice)
    if chapter==0:
     f.s.inv[S.CAST[i].gift]=1
     act("gift",i)
     reject("gift",i)
   if chapter!=0:f.s.day+=1
   f.s=JSON.parse_string(JSON.stringify(f.s))
   check(f.validate(f.s),"farm valid roundtrip "+str(chapter))
  check(f.s.stats.fair_friend==32 and f.s.stats.fair_event==512,"all 512")
  act("invite",31)
  var goal=S.CAST[31].dawn if not choice else S.CAST[31].dusk
  var before=f.s.inv.get(goal,0)
  S.tick(f)
  S.tick(f)
  check(f.s.inv[goal]==before+1,"one gift per day")
  f.s.day+=1
  S.tick(f)
  check(f.s.inv[goal]==before+2,"daily gifts")
  check(S.solar(S.sheet(f.s,31).line)==(choice==0),"ending")
  check(S.visitors(f.s).size()==5 and 31 in S.visitors(f.s),"map shift")
  var bad=f.s.duplicate(true)
  bad.social.readers["31"].line="BAD"
  check(not S.valid(bad),"reject broken line")
  bad=f.s.duplicate(true)
  bad.social.guest=999
  check(not S.valid(bad),"reject invalid guest")
  bad=f.s.duplicate(true)
  bad.social.readers["20"].gift=f.s.day+1
  check(not S.valid(bad),"reject future gift")
 f.start()
 reject("read",99)
 reject("gift",0)
 reject("read",0,2)
 reject("invite",0)
 reject("fair",1)
 for day in range(1,57):
  f.s.day=day
  var live=0
  for i in S.FIRES.size():
   if not S.active(day,i):continue
   live+=1
   var key=S.right(day,i,0)+3*S.right(day,i,1)+9*S.right(day,i,2)
   reject("fair",i,(key+1)%27)
   var coin=f.s.money
   act("fair",i,key)
   check(f.s.money==coin+(55 if day<=28 else 20),"reward")
   reject("fair",i,key)
  check(live==(2 if day%7==0 else 1),"calendar")
 check(S.state(f.s).stamps.size()==32 and f.s.stats.fair_festival==64,"all played twice")
 check(f.validate(JSON.parse_string(JSON.stringify(f.s))),"calendar roundtrip")
 print("Social: ",names.size()," distinct residents, ",beats.size()," unique decisions, ",events.size()," festivals, ",questions.size()," challenges, ",n," checks, ",failed," failures")
 quit(failed)
