extends SceneTree
## The real game camera, streamed plot tiles and paintings, with an isolated
## local exhibition. Set STUDIO_PREVIEW to a path prefix for visual checks.
const S=preload("res://src/studio.gd")
const Eye=S.Eye
const Works=preload("res://src/works_core.gd")
const Beast=preload("res://src/fauna_core.gd")
const Decor=Eye.Decor
var dest=OS.get_environment("STUDIO_PREVIEW")
var a
var art
var failed=0
var checks=0

func _initialize():run.call_deferred()

func check(value,why):
 checks+=1
 if not value:
  failed+=1
  printerr("FAILED ",why)

func frame(tag=""):
 for i in 4:await process_frame
 if a.page=="studio":
  var size=a.body.get_combined_minimum_size()
  check(size.x<=a.scroll.size.x+1.,tag+" width "+str([size,a.scroll.size]))
  check(size.y<=a.scroll.size.y+1.,tag+" height "+str([size,a.scroll.size]))
 if dest and tag:
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(dest+tag+".png")

func run():
 root.size=Vector2i(1630,750)
 a=preload("res://main.tscn").instantiate()
 a.storage._root="user://studio-tests-%d/"%Time.get_ticks_usec()
 DirAccess.make_dir_recursive_absolute(a.storage._root)
 root.add_child(a)
 a.settings.touch=true
 a.settings.survey=true
 a.settings.reduced=true
 a.new_survey=true
 a.ui.reduced=true
 a.ui.defer_buttons=false
 a.new_farm({"text":"铜雀"})
 a.world.detail=0
 a.arrival.age=10.
 a.set_process(false)
 a.touch=true
 a.fit_interfaces(Rect2(76,15,1452,690))
 await frame()
 art=a.panels.studio
 var s=a.farm.s
 var v=a.world
 a.open("studio")
 check(a.page=="studio","opening day entry")
 if a.page!="studio":
  quit(1)
  return
 await frame("daily")
 for d in 12:
  var cards=S.Book.daily(d+1)
  check(cards[0][2]!=cards[1][2] and cards[2][2] not in [cards[0][2],cards[1][2]],"distinct daily plates")
 var before=hash(s)
 var shot=Eye.observe(a,0)
 check(shot.get("wheat",0)>=3 and shot.get("ripe",0)>=3 and shot.get("cat")==1,"visible plots and livestock")
 check(shot.get("machine",0)>=5 and shot.get("human",0)>=4 and not shot.has("hero"),"visible machines and actors")
 check(art.keys.size()==50 and art.titles.size()==53,"complete catalogue")
 check("可交画" in art.cue(a,0),"viewfinder suggestions")
 check(not art.expose(a,0,"../outside"),"bad filename")
 var first="1000000000000000"
 var result=art.expose(a,0,first)
 check("第一阵风" in result and art._find("1-0").get("id")==first and art._find("d0").get("id")==first,"dual credit")
 check(not art.expose(a,0,first) and art.state.frames.size()==1,"idempotent retry")
 art.tracked="1-1"
 check("油画" in art.cue(a,0) and "可以交画" in art.cue(a,3),"style cue")
 art.expose(a,3,"1000000000000001")
 check(art._find("1-1") and not art.tracked and art.seal(a)==0,"oil painting")
 art.tracked="1-5"
 art.expose(a,0,"1000000000000002")
 check(art.seal(a)==1 and art._total(1)==3,"stamp unlocked")
 art._press(a,2)
 check(art.seal(a)==1,"locked stamp")
 art._press(a,1)
 check(art.seal(a)==0,"remove stamp")
 art._press(a,1)
 var loaded=S.new()
 check(loaded.seal(a)==1 and loaded._total(1)==3,"load saved collection")
 check(not loaded.expose(a,3,first),"deduplicate after reload")
 check(hash(s)==before,"no simulation writes")
 # The two paper commissions can both be met in a fresh farm.
 art._take(a,"1-8")
 check(a.page=="lens" and v.style==4 and "叠一垄春天" in a.dial.cue.text,"paper special opens paper viewfinder")
 check("纸雕" in art.cue(a,3) and "可以交画" in art.cue(a,4),"folded paper crops")
 check("叠一垄春天" in art.expose(a,4,"1000000000000004"),"new crop painting")
 a.open("studio")
 art._take(a,"3-8")
 v.pan_to(Vector2(1.8,-4.6))
 v.fit_survey()
 check("纸雕" in art.cue(a,1) and "可以交画" in art.cue(a,4),"folded mill composition "+art.cue(a,4))
 check("纸上的风" in art.expose(a,4,"1000000000000005"),"new mill painting")
 var reopened=S.new()
 reopened._read(a)
 check(reopened._find("3-8").get("style")==4 and reopened._find("1-8").get("style")==4 and reopened._find("1-0").get("id")==first,"paper prints survive a relaunch beside existing pictures")
 a.open("studio")
 a.settings.paint=0
 a.medium.apply(0,1,a.farm.daylight())
 v.pan_to(Vector2(0,-1))
 v.fit_survey()
 var old=art.dailies.duplicate(true)
 art.tracked="d0"
 s.day=2
 art._read(a)
 check(art.dailies!=old and art._total(0)==0 and not art.tracked,"day change")
 s.day=1
 art._read(a)
 check(art.dailies==old and art._total(0)>0,"return to farm day")
 art._choose(a,1,0)
 await frame("wheat")
 art._choose(a,1,8)
 await frame("nine")
 art._choose(a,3,8)
 await frame("mill")
 art._choose(a,4,7)
 await frame("machine")
 a.fit_interfaces(Rect2(88,28,1011,653))
 art.tracked="6-7"
 art._choose(a,6,7)
 await frame("narrow")
 for p in [1,2,3,4,5]:
  art.tracked=art._id(p,7)
  art._choose(a,p,7)
  await frame()
 a.close()
 a.touch=false
 a.open("studio")
 art._choose(a,2,7)
 await frame("desktop")
 a.close()
 a.touch=true
 a.fit_interfaces(Rect2(76,15,1452,690))
 a.open("studio")
 art._take(a,"1-0")
 check(a.page=="lens" and art.tracked=="1-0","track in camera")
 await frame("camera")
 if dest:
  await a.dial.capture(a)
  var pic=art._find("1-0").id
  check(pic!=first and a.album_texture(pic)!=null,"real plate and thumbnail")
 else:art.expose(a,0,"1000000000000003")
 check(art._find("1-0").id!=first and not art.tracked,"replace painting")
 a.open("studio")
 check(art.page==1 and art.pick==0,"return to painting")
 await frame("collection")
 a.close()
 v.animals.cat.hide()
 check(not Eye.observe(a,1).has("cat"),"hidden subjects")
 v.animals.cat.show()
 v.survey_center=Vector2(100,100)
 v.camera_move()
 shot=Eye.observe(a,0)
 check(not shot.has("house") and not shot.has("crop") and not shot.has("pet"),"off camera subjects")
 v.survey=false
 v.mode=2
 v.camera_move()
 check(Eye.observe(a,0).has("hero"),"roaming portrait")
 v.survey=true
 v.survey_center=Vector2.ZERO
 v.camera_move()
 s.fauna=Beast.BLANK.duplicate(true)
 s.fauna.graze=0
 s.fauna.trail=1
 v.wildlife.update(v,.75)
 shot=Eye.observe(a,0)
 check(shot.has("graze") and shot.has("trail"),"wildlife visit")
 var note=Works.execute(a.farm,["stamp","0",-3,0,0,0,0,0])
 a.works.layer._process(.75)
 shot=Eye.observe(a,2)
 check(shot.get("part",0)>=4 and shot.has("rotor"),"mechanical installation "+note)
 s.decor=Decor.EMPTY.duplicate(true)
 s.decor.maps["0"]={}
 for i in 4:s.decor.maps["0"]["%d,4"%i]={"id":Decor.BUILDINGS+i,"dir":0,"day":1,"care":i<3,"t":Decor.minute(s)}
 a.decor.layer._process(.75)
 a.decor.layer._process(.75)
 check(Eye.observe(a,1).get("bloom")==3,"open blossoms only")
 for site in [0,1,2,3,7,8,9,11]:
  var place=Eye.Waymarks.I.PLACES[site]
  s.planet=place[1]
  v.survey_center=Vector2(place[2],place[3])
  v.camera_move()
  for child in v.get_children():
   if child is Eye.Waymarks:child._process(0.)
  check(Eye.observe(a,2).has("site%d.c"%site),"landmark "+place[0])
 for key in art.titles:
  var card=art.titles[key]
  var match_all={}
  for rule in card[3]:
   check(not S._missing(card,match_all).is_empty(),"incomplete "+key)
   match_all[rule[0]]=rule[1]
  check(S._missing(card,match_all).is_empty(),"eligible "+key)
 print("Studio: ",checks," checks · ",failed," failures")
 a.queue_free()
 await process_frame
 quit(int(failed>0))
