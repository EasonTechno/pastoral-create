extends "res://src/neighbors_ink.gd"
## Wearables, cut, complexion and textile swatches shared with the 3D
## procession. Sigils are drawn in pin-size on hats and full-size on coats.
const CUT=["he","mo","ting","cen","ma","xia"]
# face, hat, hair colour, skin tone, fabric, seam, glass, enamel motif
const STYLE=[
 [1,1,"4c3041","ffc18b","247e83","f29348","7df4df",0],
 [2,5,"68312c","d78551","b84b37","ffce72","fff1b8",1],
 [0,3,"e5d9c3","e89a6e","154564","75d6cb","fff5d4",2],
 [5,1,"602641","ffb394","985478","f8b848","92f4ff",3],
 [3,5,"594648","df8f5c","37555b","eda845","fcdb77",0],
 [4,0,"803134","ffcb95","c94746","ffb56a","acd45c",1],
 [3,3,"494b60","b76645","26546f","d3ac58","ffe7ac",2],
 [5,0,"284655","fbe2c3","447c62","cf4456","f3c848",1],
 [1,2,"a83727","cf794f","d8842f","175558","ffe399",0],
 [0,4,"e7d1aa","ffd297","6877a5","d95874","ffcd8d",3],
 [2,4,"522244","ed9760","6b3661","df6e29","fbee72",3],
 [3,1,"e5c6ad","edab68","785247","f38f3a","8be5dc",0],
 [4,3,"3e314b","ba6854","316393","dada96","fef2ca",2],
 [0,5,"562e4a","ffae9b","c34648","61364c","8eebbd",3],
 [2,2,"543335","ec9f60","81ae46","29604d","f3d970",1],
 [1,3,"622e25","f8b47c","37525a","dca162","f0d69e",0],
 [5,4,"614371","ecc59b","385c85","c86d72","bacce5",2],
 [2,0,"2e4340","ffca82","96b648","457d56","eeae3d",1],
 [3,0,"c1b7b3","d57d52","384568","db7848","ffbe51",3],
 [4,2,"763736","f5b678","e1a839","834237","fffabc",1],
 [0,1,"443046","b96a46","57406a","df9166","b5ddfe",3],
 [5,2,"bb573e","ffda99","d74a3a","683841","ffffd9",1],
 [3,4,"7d332a","c76945","982937","e68939","ffbd44",0],
 [1,5,"653035","fbad6c","287b58","e39d3e","f9e983",2],
 [5,5,"8b3f5f","ffcca3","543464","d34c69","fec868",1],
 [2,3,"942f46","d98560","702d4b","ed9344","fff2cd",0],
 [0,2,"f4d8c0","e3a079","b9a044","783657","e9d96b",1],
 [4,5,"472d31","d98562","266462","e26c42","fae7c1",3],
 [1,4,"443e60","c5734e","304f78","38a6bf","effdff",2],
 [0,0,"5a485b","f5be8d","297e9d","cc5648","dedff8",3],
 [4,1,"462737","faaf72","417984","d18441","faeb92",2],
 [2,1,"955035","ffc18d","e37836","c14142","48cebb",0]
]
var index=0

static func dyes(i):
 var a=STYLE[i]
 var col=Color(a[4])
 return [a[2],a[3],a[4],a[5],a[6],Color(a[2]).lightened(.3).to_html(false),
  PALETTE[CUT[a[0]]][6],col.darkened(.12).to_html(false),col.lightened(.54).to_html(false),PALETTE[CUT[a[0]]][9]]

func _init(i=0,small=false,smile=false):
 index=i
 super(CUT[STYLE[index][0]],small,smile)
 var d=dyes(i)
 hair=d[0]
 skin=d[1]
 cloth=d[2]
 trim=d[3]
 pin=d[4]
 glint=d[5]
 sky=d[7]
 sun=d[8]

func _seal(x,y):
 match STYLE[index][7]:
  0:
   for j in 8:
    var t=TAU*j/8.
    _egg(x+cos(t)*12,y+sin(t)*12,4,5,"f8ae46",1.45,t)
   _egg(x,y,12,12,"ffcb60",2.)
   _egg(x,y,8,8,WHITE,1.6)
   _stroke([x,y-5,x,y,x+4,y+1],LINE,2.3)
  1:
   for j in [-1,1]:
    _egg(x+9*j,y+3,6,13,"7ab856",1.8,.84*j)
    _stroke([x,y+9,x+j*14,y-2],"3e6542",1.7)
   _bloom(x,y-3,11)
  2:
   _egg(x,y,14,14,"ffbf65",2.)
   _egg(x,y,11,11,"285471",1.5)
   _star(x,y,16,WHITE)
   _patch([x,y-12,x+4,y,x,y+12,x-4,y],trim,1.4)
   _egg(x,y,2,2,pin)
  3:
   _patch([x,y-17,x+14,y-4,x+7,y+12,x-8,y+11,x-14,y-3],pin,2.)
   _patch([x-13,y-3,x+14,y-4,x+7,y+12],"14265356")
   _stroke([x-9,y-2,x-2,y-9],LIGHT,3.)
   _star(x+12,y-5,7,WHITE)

func _draw():
 _at()
 if not miniature:_paper()
 var look=STYLE[index]
 id=CUT[look[0]]
 _hairback()
 _torso()
 _face()
 _bangs()
 id=CUT[look[1]]
 _hat()
 if id=="he" and look[0]!=0:
  _egg(124,57,52,11,trim,2.4,-.09)
  _stroke([58,76,143,45,174,30],LINE,6.)
  _stroke([58,76,143,45,174,30],"f7ba5a",3.)
  _bloom(170,33,10)
 if not miniature:
  _seal(156,207)
  _star(35,113,8,WHITE)
  _star(209,151,8,"ffdc72")
  _star(217,163,4,WHITE)
  _star(44,132,4,pin)
 _seal(65 if look[1] in [1,2,5] else 177,76)
