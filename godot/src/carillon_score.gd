extends RefCounted
## The punched strip contains two bars of eight quavers. A trial fixes the
## melody and lets a player turn individual rings. A link transmits one
## tooth in the same or opposite direction to the ring immediately below.
const PITCHES=[74,71,69,66,64,62]
const SOLFEGE=["高哆","啦","嗦","咪","来","哆"]
const SPEEDS=[72,84,96,108,120,132,144,160]
const SLOTS=["杏树","白帆","灯塔","星河"]
const TIMBRES=["铜铃","拨弦","木笛"]
const DAILY=12
const PATH="windmill-music.json"
# Title, scene, lead, accompaniment, links (top down), initial turns,
# tempo, text. Lead and bass use ascending scale degrees, 0 means a rest.
const PIECES=[
 ["初晴的铃",0,"12350461","10001000",[0,0,0,0,0],[0,0,0,0,-1,0],2,"麦田醒了，窗台上的铜铃差了一拍。"],
 ["蜂巢邮票",2,"34125064","00001020",[0,0,0,0,0],[1,0,0,-1,0,0],3,"把寄错格子的小蜜蜂送回花信箱。"],
 ["风里的白帆",8,"64235410","10020120",[0,0,0,0,0],[0,-2,0,1,0,-1],1,"船铃要在退潮前响成同一个和弦。"],
 ["琥珀橱窗",3,"34026543","10002010",[0,-1,0,0,0],[0,-1,0,0,1,0],2,"橱窗刚装上一对反转的黄铜小轮。"],
 ["猫爪舞曲",4,"43162534","20001000",[0,0,1,0,-1],[1,0,1,0,2,0],5,"一脚踩动丝带，下一行也会跟着走。"],
 ["玻璃花房",5,"64523241","10040020",[-1,0,1,0,-1],[1,0,-2,0,1,1],1,"每对铃圈都藏着一株相伴生长的藤蔓。"],
 ["磨坊的三拍",1,"13546132","20001040",[1,-1,0,-1,0],[-1,2,0,1,-1,0],4,"上圈转过一齿，下面两圈谁会跟来？"],
 ["矿车夜班",6,"23564134","10002010",[-1,1,0,1,-1],[2,-1,1,0,-1,1],5,"两列矿车要在月落前一齐回到站台。"],
 ["鲸落的回音",7,"65241345","10002001",[1,-1,1,-1,0],[-1,1,0,2,-2,1],0,"追上云鲸留下的回声，别惊动她。"],
 ["钟楼追风",9,"32546324","10001030",[-1,-1,-1,-1,-1],[1,-2,1,1,0,-2],6,"六层钟楼的轮齿首尾相扣，层层反向。"],
 ["萤火渡口",10,"14563425","30002010",[1,1,-1,1,-1],[-2,1,2,-2,1,1],3,"萤火在玻璃河面倒映，走过长长的栈桥。"],
 ["星穗圆舞",11,"36452314","10001020",[-1,1,1,-1,1],[2,-2,-1,2,2,-2],4,"从第一声钟响开始，让六颗行星同时归位。"]
]
var targets=[]
var links=[]
var phases=[]
var periods=[]
var moves=0
var par=0
var title=""
var story=""
var speed=2
var landscape=0
var number=0
var day=1
var history=[]
var solution=[]
var is_solved=false
var progress={}
var archive={}
var sheets=[]
var edits=[]
var slot=0
var bar=0
var ink=1
var storage

static func empty_sheet():
 var beats=[]
 beats.resize(96)
 beats.fill(0)
 return {"notes":beats,"speed":2}

static func valid_int(value,max_value):
 return (value is int or value is float) and value>=0 and value<=max_value and int(value)==value

static func valid_sheet(raw):
 if not raw is Dictionary or not valid_int(raw.get("speed"),SPEEDS.size()-1):return false
 var data=raw.get("notes")
 if not data is Array or data.size()!=96:return false
 for entry in data:
  if not valid_int(entry,3):return false
 return true

func load_book(store,current_day):
 storage=store
 day=maxi(1,int(current_day))
 progress={}
 archive={}
 sheets=[]
 edits=[]
 bar=0
 ink=1
 var data=storage._load_or_recover(storage._root.path_join(PATH),storage.SETTINGS_LIMIT)
 var songs=data.get("songs",[])
 for i in SLOTS.size():
  var valid=songs is Array and songs.size()>i and valid_sheet(songs[i])
  var song=songs[i] if valid else empty_sheet()
  song.speed=int(song.speed)
  if valid:
   for cell in 96:song.notes[cell]=int(song.notes[cell])
  sheets.append(song)
 slot=int(data.slot) if valid_int(data.get("slot"),3) else 0
 var medals=data.get("medals")
 if medals is Dictionary:
  for i in PIECES.size()+1:
   var k=str(i) if i!=DAILY else "d"+str(day)
   if valid_int(medals.get(k),3):progress[k]=int(medals[k])
 if medals is Dictionary:
  # Keep recent encores across farms even when they are on different days.
  for k in medals:
   if progress.size()>=60:break
   if k.begins_with("d") and k.length()<=10 and k.substr(1).is_valid_int() and valid_int(medals[k],3):
    progress[k]=int(medals[k])
 var states=data.get("games")
 if states is Dictionary:
  for i in PIECES.size()+1:
   var key=board_key(i)
   var item=states.get(key)
   if not item is Dictionary or not valid_int(item.get("moves"),99999):continue
   var rings=item.get("rings")
   if not rings is Array or rings.size()!=6:continue
   var ok=true
   for v in rings:
    if not valid_int(v,7):ok=false
   if ok:
    archive[key]={"rings":rings.map(func(v):return int(v)),"moves":int(item.moves)}
 var last=data.get("piece")
 tune(int(last) if valid_int(last,DAILY) else 0)

func board_key(n):return "d"+str(day) if n==DAILY else str(n)

func save():
 if not storage:return false
 archive[board_key(number)]={"rings":phases.duplicate(),"moves":moves}
 var data={"games":archive,"songs":sheets,"piece":number,"slot":slot,"medals":progress}
 return storage._save(storage._root.path_join(PATH),data,storage.SETTINGS_LIMIT)

func tune(n,fresh=false):
 history=[]
 number=n
 var special=n==DAILY
 var piece=PIECES[(day*7+3)%PIECES.size() if special else n]
 title="第 %d 日加演"%day if special else piece[0]
 story="今日的风向改变了谱面。每个农庄日都能再来一曲。" if special else piece[7]
 speed=piece[6]
 landscape=piece[1]
 links=piece[4].duplicate()
 var offset=piece[5].duplicate()
 targets=[]
 phases=[]
 periods=[]
 var rng=RandomNumberGenerator.new()
 rng.seed=day*256+47
 var rotation=rng.randi_range(0,7) if special else 0
 if special:
  for i in 5:links[i]=rng.randi_range(-1,1)
  for i in 6:offset[i]=rng.randi_range(-2,2)
 for row in 6:
  var ring=[]
  for beat in 8:
   var source=posmod(beat+rotation,8)
   if special and day%2==0:source=7-source
   var pitch=6-row
   ring.append(1 if int(piece[2][source])==pitch else (2 if int(piece[3][source])==pitch else 0))
  targets.append(ring)
  phases.append(0)
  # Repeated notes can have more than one correct physical alignment.
  var period=8
  for p in [1,2,4]:
   var same=true
   for x in 8:
    if ring[x]!=ring[(x+p)%8]:same=false
   if same:
    period=p
    break
  periods.append(period)
 for row in 6:shift(row,offset[row])
 moves=0
 evaluate()
 if is_solved:
  shift(0,1)
  evaluate()
 par=distance()
 var saved=archive.get(board_key(number))
 if saved and not fresh:
  phases=saved.rings.duplicate()
  moves=saved.moves
  evaluate()

func shift(row,n):
 phases[row]=posmod(phases[row]+n,8)
 if row<5:phases[row+1]=posmod(phases[row+1]+links[row]*n,8)

func turn(row,n):
 if is_solved or row<0 or row>5 or absi(n)!=1:return
 history.append(phases.duplicate())
 if history.size()>96:history.pop_front()
 shift(row,n)
 moves=mini(99999,moves+1)
 evaluate()
 if is_solved:
  var key=board_key(number)
  progress[key]=maxi(progress.get(key,0),grade())

func undo_turn():
 if not history:return
 phases=history.pop_back()
 moves=maxi(0,moves-1)
 evaluate()

func grade():
 if not is_solved:return 0
 return 3 if moves<=par else 2 if moves<=par+3 else 1

func position(row,col):
 return targets[row][posmod(col-phases[row],8)]

func aligned(row):
 return int(phases[row])%int(periods[row])==0

# A row affects only itself and the next row, so the incoming offset is the
# full state needed by the next stage. Minimize over the eight possible turns
# instead of assuming a single phase for a repeated melody.
func evaluate():
 var plans={0:{"cost":0,"plan":[]}}
 for row in 6:
  var next={}
  for incoming in plans:
   for n in range(-3,5):
    if posmod(phases[row]+incoming+n,periods[row])!=0:continue
    var carry=posmod(n*links[row],8) if row<5 else 0
    var cost=plans[incoming].cost+absi(n)
    if next.has(carry) and next[carry].cost<=cost:continue
    next[carry]={"cost":cost,"plan":plans[incoming].plan+[n]}
  plans=next
 solution=plans[0].plan
 is_solved=plans[0].cost==0

func distance():
 var count=0
 for n in solution:count+=absi(n)
 return count

func advice():
 for i in 6:
  if solution[i]!=0:return Vector2i(i,signi(solution[i]))
 return Vector2i(-1,0)

func remember():
 edits.append(sheets[slot].duplicate(true))
 if edits.size()>40:edits.pop_front()

func rollback():
 if not edits:return
 sheets[slot]=edits.pop_back()

func set_slot(index):
 slot=index
 bar=0
 edits=[]

func rework(index):
 set_slot(index)
 remember()
 var song=empty_sheet()
 song.speed=speed
 for row in 6:
  for k in 8:
   song.notes[row*16+k]=targets[row][k]
   # The second phrase answers the first one with a woodwind inversion.
   if targets[row][k]:song.notes[(5-row)*16+k+8]=3 if targets[row][k]==1 else 2
 sheets[slot]=song

func transform(action):
 remember()
 var score=sheets[slot].notes
 for row in 6:
  for col in 8:
   var idx=row*16+8*bar+col
   match action:
    "clear":score[idx]=0
    "copy":score[row*16+8*(1-bar)+col]=score[idx]
    "reverse":
     if col<4:
      var other=row*16+8*bar+7-col
      var tmp=score[idx]
      score[idx]=score[other]
      score[other]=tmp
 if action=="copy":bar=1-bar
