
// All models face +Z. Limbs stay in rest pose in the same frame as the torso.
// Left is +X. Pivots are (±.329,.735,0) for arms and (±.129,.352,0) for legs.
export function farmer(b, part = 'body') {
  const skin = '#ffca96', tan = '#ec976d', peach = '#ff9979'
  const dark = '#342333', hair = '#482c34', lock = '#633a37', glint = '#925341'
  const cotton = '#fff4cc', hem = '#e7cb9a'
  const blue = '#36547f', denim = '#456d99', stitch = '#73a2bb', navy = '#273855'
  const leather = '#87432d', strap = '#b76537', edge = '#d78743', gold = '#ffcd53'
  const s = part.startsWith('left') ? 1 : -1
  if (part.endsWith('Arm')) {
    const x = .329*s
    b(x,.679,0,.184,.218,.275,cotton)
    b(x,.768,0,.147,.082,.22,cotton)
    b(x,.583,0,.194,.055,.284,hem)
    b(x,.607,0,.20,.052,.291,'#fff8dd')
    b(x,.507,.013,.14,.16,.191,skin)
    b(.341*s,.448,.022,.164,.052,.203,leather)
    b(.425*s,.449,.028,.018,.034,.067,gold)
    b(.341*s,.375,.042,.161,.127,.181,skin)
    b(.312*s,.395,.132,.083,.084,.06,tan)
    return
  }
  if (part.endsWith('Leg')) {
    const x = .129*s
    b(x,.304,0,.216,.205,.292,blue)
    b(x,.229,0,.23,.069,.313,denim)
    b(x,.247,.159,.211,.017,.009,stitch)
    b(x,.144,0,.206,.12,.28,leather)
    b(x,.173,0,.225,.048,.303,edge)
    b(x,.092,.039,.223,.106,.35,strap)
    b(x,.079,.193,.217,.08,.077,leather)
    b(x,.027,.042,.232,.052,.387,'#472939')
    return
  }

  // Overalls, brass studs, leather satchel and bedroll.
  b(0,.421,0,.476,.165,.344,blue)
  b(0,.605,0,.483,.272,.321,cotton)
  b(0,.737,0,.419,.102,.284,cotton)
  b(0,.503,0,.49,.059,.361,navy)
  b(0,.577,.164,.331,.144,.056,denim)
  b(0,.55,.193,.207,.081,.021,blue)
  b(0,.588,.205,.21,.016,.009,stitch)
  b(0,.618,-.224,.448,.356,.205,leather)
  b(0,.623,-.257,.414,.327,.172,strap)
  b(0,.68,-.337,.452,.144,.068,edge)
  b(0,.79,-.287,.528,.123,.137,'#879550')
  b(0,.815,-.287,.512,.089,.104,'#b4bb69')
  for (const i of [-1,1]) {
    b(i*.175,.695,.158,.065,.213,.057,denim,-i*.13)
    b(i*.151,.628,.196,.039,.039,.021,gold)
    b(i*.222,.706,0,.044,.19,.313,strap)
    b(i*.136,.671,-.296,.052,.366,.187,leather)
    b(i*.136,.596,-.393,.065,.05,.024,gold)
  }
  // A knotted red kerchief wraps the collar.
  b(0,.787,.005,.504,.119,.353,'#ba3125')
  b(0,.82,.013,.537,.091,.38,'#f5572d')
  b(-.1,.748,.182,.244,.103,.074,'#ef3924',-.31)
  b(-.186,.771,.212,.118,.113,.102,'#ff6a30',.18)
  b(-.252,.689,.209,.115,.175,.044,'#d83123',-.46)

  // Rounded stepped jaw, soft fringe and curled sideburns.
  b(0,1.123,0,.694,.457,.545,skin)
  b(0,1.093,.079,.612,.441,.428,skin)
  b(0,.9,.044,.527,.074,.41,skin)
  b(0,1.198,-.147,.761,.422,.343,hair)
  b(0,1.124,-.229,.687,.392,.25,dark)
  b(0,1.352,.019,.739,.176,.56,hair)
  for (const i of [-1,1]) {
    b(i*.359,1.039,.033,.089,.123,.155,skin)
    b(i*.394,1.033,.08,.032,.065,.083,peach)
    b(i*.341,1.254,.094,.088,.295,.342,hair)
    b(i*.32,1.184,.224,.068,.205,.136,lock)
    b(i*.369,1.218,.086,.056,.172,.123,lock)
    b(i*.381,1.255,.084,.041,.062,.061,glint)
    b(i*.257,1.275,.263,.125,.189,.116,hair)
    b(i*.229,1.26,.307,.061,.105,.051,lock)
    // Eyes with a warm lower iris and a square catchlight.
    b(i*.145,1.066,.298,.078,.137,.025,'#271e31')
    b(i*.145,1.017,.312,.063,.028,.008,'#643637')
    b(i*.145-.012,1.101,.314,.029,.033,.009,'#fffef4')
    b(i*.153,1.175,.299,.082,.019,.016,lock,i*.05)
    b(i*.234,1.007,.299,.096,.046,.016,peach)
  }
  b(.084,1.334,.281,.234,.14,.137,hair)
  b(.054,1.254,.298,.144,.099,.084,lock,.12)
  b(-.117,1.334,.289,.167,.137,.13,hair)
  b(-.15,1.257,.293,.089,.11,.101,lock,-.16)
  b(-.149,1.284,.347,.077,.024,.011,glint)
  b(0,1.004,.3,.042,.028,.035,'#f9ae7e')
  b(0,.951,.302,.069,.019,.012,'#9a4544')
  for (const i of [-1,1]) b(i*.04,.965,.302,.017,.022,.012,'#9a4544')

  // Lift the front brim so the eyes stay visible from above.
  const tilt = -.11, co = Math.cos(tilt), si = Math.sin(tilt)
  const hat = (x,y,z,w,h,d,c) =>
    b(x,1.415+y*co-z*si,y*si+z*co,w,h,d,c,0,0,tilt)
  const straw = '#ffca52', honey = '#e7972e', light = '#ffe389'
  hat(0,0,0,1.25,.071,.397,straw)
  hat(0,-.038,0,1.239,.029,.391,honey)
  for (const i of [-1,1]) {
    hat(0,0,i*.277,1.104,.071,.158,straw)
    hat(0,0,i*.415,.871,.071,.118,straw)
    hat(0,0,i*.515,.573,.071,.082,straw)
    hat(0,-.038,i*.277,1.093,.029,.158,honey)
    hat(0,-.038,i*.415,.861,.029,.118,honey)
    hat(0,-.038,i*.515,.562,.029,.082,honey)
    hat(0,.035,i*.539,.558,.017,.035,light)
    hat(i*.599,.036,0,.041,.014,.37,light)
    hat(i*.376,.039,i*.418,.096,.012,.044,light)
    hat(i*.474,.037,-i*.228,.061,.015,.046,honey)
  }
  // Red ribbon, two tiers of braided straw, and a bean sprout.
  for (const [y,w,h,d,c] of [[.075,.884,.094,.73,'#c64123'],[.11,.88,.037,.726,'#f8632c'],
                              [.166,.847,.084,.704,'#efad32'],[.224,.758,.061,.615,straw],
                              [.26,.624,.036,.507,light]]) {
    hat(0,y,0,w,h,d*.63,c)
    hat(0,y,0,w*.737,h+.002,d,c)
  }
  hat(-.367,.091,.287,.145,.105,.121,'#f55323')
  hat(-.373,.091,.351,.066,.076,.028,gold)
  b(-.235,1.737,-.039,.031,.142,.039,'#497a39',.21)
  b(-.304,1.79,-.037,.161,.062,.084,'#6fba36',-.42)
  b(-.174,1.814,-.041,.17,.067,.101,'#99d739',.55)
}

// Chicks, ginger barn cats and the two grazing animals use the same forward axis.
export function pet(b, kind) {
  const ink = '#302536', white = '#fff6d9', cream = '#f3d49d'
  const pink = '#ff9e87', amber = '#ffa130', hoof = '#573640'
  const eye = (x,y,z,w) => {
    b(x,y,z,w,w*1.26,w*.36,ink)
    b(x-w*.15,y+w*.21,z+w*.2,w*.37,w*.37,w*.105,'#ffffff')
  }
  if (kind === 'chick') {
    const down = '#ffe261'
    b(0,.18,-.014,.297,.221,.316,'#ffc635')
    b(0,.29,.066,.354,.245,.271,down)
    b(0,.314,.068,.302,.242,.237,down)
    b(0,.184,.129,.228,.17,.128,'#fff7b5')
    b(0,.255,-.173,.117,.153,.154,'#fff9b2',0,0,-.38)
    b(0,.448,.056,.079,.049,.114,'#ff823c')
    for (const i of [-1,1]) {
      b(.083*i,.036,.026,.092,.065,.15,amber)
      b(.163*i,.2,-.022,.097,.133,.233,'#ffdc55',0,0,.18)
      eye(.089*i,.302,.206,.043)
      b(.126*i,.262,.204,.047,.022,.008,pink)
    }
    b(0,.26,.227,.094,.048,.091,'#ff8123')
    return
  }

  if (kind === 'cat') {
    const ginger = '#f4983d', tiger = '#bb582b'
    b(0,.223,-.05,.272,.249,.438,ginger)
    b(0,.18,.098,.232,.189,.188,white)
    b(0,.296,.057,.307,.053,.277,'#24988f')
    b(0,.253,.213,.064,.073,.046,'#ffce4f')
    b(0,.439,.139,.408,.274,.307,ginger)
    b(0,.391,.158,.433,.126,.292,ginger)
    b(0,.365,.263,.231,.108,.107,white)
    for (const i of [-1,1]) {
      for (const j of [-1,1]) {
        b(.087*i,.101,.145*j-.044,.083,.145,.099,ginger)
        b(.087*i,.037,.145*j-.024,.092,.069,.128,white)
      }
      b(.139*i,.602,.129,.121,.1,.138,ginger)
      b(.153*i,.661,.127,.074,.056,.122,tiger)
      b(.139*i,.604,.203,.073,.067,.018,pink)
      eye(.103*i,.436,.304,.049)
      b(.164*i,.389,.309,.052,.016,.012,tiger)
      b(.048*i,.546,.296,.038,.07,.015,tiger)
      b(0,.326,-.128+.063*i,.277,.062,.041,tiger)
    }
    b(0,.391,.325,.055,.032,.024,'#844338')
    b(0,.316,-.288,.087,.169,.089,ginger,0,0,-.42)
    b(0,.423,-.319,.089,.077,.091,tiger)
    b(.021,.496,-.319,.091,.087,.091,white,-.32)
    return
  }

  const cow = kind === 'cow', fleece = '#fff4ce', wool = '#f8e1b5'
  const face = cow ? white : '#ad6b44'
  const fur = cow ? '#413440' : hoof
  const size = cow ? 1 : .86
  const box = (x,y,z,w,h,d,c,rz=0) =>
    b(x*size,y*size,z*size,w*size,h*size,d*size,c,rz)
  box(0,.463,-.067,.594,.466,.815,cow ? white : fleece)
  box(0,.5,-.061,.547,.461,.756,cow ? white : wool)
  box(0,.475,-.475,.079,.344,.066,cow ? cream : fleece)
  box(0,.316,-.492,.106,.103,.08,cow ? ink : white)
  box(0,.565,.388,.49,.417,.325,face)
  for (const i of [-1,1]) {
    for (const j of [-1,1]) {
      box(.183*i,.185,.253*j-.058,.131,.248,.153,cow ? white : '#b9774c')
      box(.183*i,.054,.253*j-.047,.137,.1,.175,hoof)
    }
    box(.285*i,.682,.328,.184,.105,.159,fur,i*.235)
    box(.305*i,.675,.412,.118,.06,.021,pink,i*.235)
    if (cow) {
      box(.165*i,.808,.315,.066,.144,.102,'#e5ad64',-i*.18)
      box(.146*i,.604,.55,.138,.217,.033,fur)
      box(.187*i,.616,.355,.133,.208,.244,fur)
      box(.201*i,.547,-.2+i*.126,.211,.281,.203,fur)
    } else {
      for (let k=0;k<3;k++) {
        box(.256*i,.462+(k%2)*.05,-.343+k*.28,.143,.341,.248,k===1 ? white : fleece)
        box(.132*i,.676,-.337+k*.281,.241,.171,.242,k%2 ? fleece : white)
      }
      box(.153*i,.753,.403,.227,.19,.347,fleece)
    }
    eye(.138*i*size,.598*size,(cow ? .575 : .557)*size,.054*size)
  }
  if (cow) {
    box(-.142,.71,.018,.265,.071,.318,fur)
    box(.117,.726,-.248,.236,.054,.222,fur)
    box(0,.436,.559,.451,.181,.165,'#fda492')
    for (const i of [-1,1]) box(i*.106,.459,.645,.061,.046,.015,'#703947')
    box(0,.333,.298,.411,.07,.127,'#ce4529')
    box(0,.259,.383,.107,.104,.087,'#ffba37')
  } else {
    box(0,.78,.476,.251,.216,.279,white)
    box(0,.476,.559,.219,.118,.08,'#edb686')
    box(0,.496,.602,.073,.039,.018,hoof)
  }
}

// Local +Z is the working face of every machine and the travel direction of belts.
export function machine(b, id) {
  const iron = '#293b51', steel = '#496279', dark = '#192737', mint = '#8afff6'
  const teal = '#26958b', petrol = '#20596b', aqua = '#56d2b4'
  const brass = '#e9a23d', gold = '#ffdc77', copper = '#bc693b', red = '#de5638'
  const sides = [-1, 1]

  function plinth(trim = brass) {
    b(0,.07,0, .96,.14,.94, iron)
    b(0,.155,0, .9,.06,.88, trim)
    b(0,.115,.46, .46,.105,.047, dark)
    for (const s of sides) b(s*.078,.117,.485, .077,.06,.015, gold, -.34)
  }

  function gauge(x,y,z) {
    b(x,y,z, .245,.235,.072, iron)
    b(x,y,z+.038, .194,.18,.028, '#fff0c9')
    b(x+.025,y+.025,z+.057, .031,.128,.016, red, -.71)
    b(x,y-.016,z+.068, .056,.056,.015, dark)
  }

  switch (id) {
    case 'belt':
    case 'fastBelt': {
      const fast = id==='fastBelt'
      b(0,.077,0, .977,.154,1, iron)
      b(0,.178,0, .8,.058,1, '#40556b')
      for (const s of sides) {
        b(.43*s,.182,0, .114,.108,1, fast ? red : teal)
        b(.43*s,.226,.38, .132,.028,.164, brass)
        for (const z of fast ? [-.325,0,.325] : [-.245,.245])
          b(.119*s,.22,z, .34,.026,.116, fast ? mint : gold, 0,.66*s)
      }
      return
    }

    case 'cable':
      b(0,.04,0, .215,.08,1, dark)
      b(0,.083,0, .097,.038,1, aqua)
      b(0,.053,0, .315,.106,.299, iron)
      for (const s of sides) b(0,.057,.104*s, .273,.114,.056, brass)
      b(0,.11,0, .16,.03,.108, mint)
      return

    case 'chest':
      b(0,.06,0, .954,.12,.785, '#743e32')
      b(0,.29,0, .92,.39,.74, '#cd6d34')
      for (const y of [.175,.305,.435]) b(0,y,.368, .908,.109,.034, '#ea8d40')
      b(0,.508,0, .978,.09,.811, '#723b32')
      b(0,.594,0, .947,.13,.758, '#e98934')
      b(0,.707,0, .94,.109,.562, '#f7ae4b')
      for (const s of sides) {
        b(s*.321,.277,0, .105,.508,.8, iron)
        b(s*.321,.588,0, .105,.165,.788, iron)
        b(s*.321,.708,0, .105,.143,.588, iron)
        for (const y of [.153,.583]) b(s*.321,y,.401, .061,.061,.029, gold)
        b(s*.469,.293,0, .061,.109,.264, iron)
      }
      b(0,.476,.414, .253,.221,.05, dark)
      b(0,.477,.445, .189,.172,.032, gold)
      b(0,.462,.463, .052,.078,.015, '#77361e')
      return

    case 'ironBox':
      b(0,.403,0, .896,.783,.773, steel)
      for (const y of [.064,.773]) b(0,y,0, .97,.128,.854, iron)
      for (const s of sides) {
        b(s*.36,.43,0, .118,.862,.874, '#9cb1c3')
        b(s*.36,.446,.442, .097,.193,.048, brass)
        b(s*.36,.446,.469, .049,.071,.023, iron)
        b(s*.451,.443,0, .07,.129,.289, iron)
      }
      b(0,.439,.393, .489,.438,.074, petrol)
      b(0,.44,.432, .271,.265,.048, teal, .7854)
      for (const angle of [0,1.571]) b(0,.44,.465, .285,.054,.043, gold, angle)
      b(0,.44,.481, .109,.102,.028, iron)
      b(0,.849,0, .488,.048,.127, teal)
      b(0,.88,0, .313,.024,.058, mint)
      return

    case 'lamp':
      b(0,.07,0, .435,.14,.435, iron)
      b(0,.173,0, .302,.101,.302, teal)
      b(0,.586,0, .143,.81,.143, petrol)
      for (const y of [.254,.914]) b(0,y,0, .202,.076,.202, brass)
      b(0,.999,0, .451,.102,.451, iron)
      b(0,1.204,0, .397,.398,.397, '#ffbc52')
      b(0,1.216,0, .408,.274,.408, '#fff7af')
      for (const x of sides) for (const z of sides) b(x*.204,1.21,z*.204, .049,.403,.049, copper)
      b(0,1.429,0, .66,.064,.66, petrol)
      b(0,1.488,0, .49,.075,.49, teal)
      b(0,1.555,0, .321,.078,.321, aqua)
      b(0,1.61,0, .125,.08,.125, gold)
      b(-.272,1.333,.274, .047,.173,.047, brass)
      b(-.272,1.224,.274, .09,.12,.09, red)
      return

    case 'sprinkler':
      b(0,.075,0, .676,.15,.676, petrol)
      b(0,.16,0, .514,.07,.514, brass)
      b(0,.322,0, .426,.26,.426, '#359cc6')
      b(0,.332,0, .446,.09,.446, mint)
      b(0,.466,0, .48,.083,.48, teal)
      b(0,.565,0, .208,.136,.208, iron)
      b(0,.656,0, .315,.177,.315, brass)
      b(0,.765,0, .194,.07,.194, gold)
      for (const s of sides) {
        b(s*.274,.667,0, .286,.099,.099, copper)
        b(s*.404,.667,0, .12,.156,.156, teal)
        b(s*.468,.667,0, .027,.094,.094, mint)
        b(0,.667,s*.274, .099,.099,.286, copper)
        b(0,.667,s*.404, .156,.156,.12, teal)
        b(0,.667,s*.468, .094,.094,.027, mint)
      }
      return

    case 'solar': {
      b(0,.092,0, .824,.184,.74, iron)
      b(0,.199,0, .715,.109,.6, teal)
      b(0,.147,.369, .431,.063,.04, mint)
      b(0,.445,0, .199,.424,.218, petrol)
      b(0,.617,0, .435,.121,.258, brass)
      const tilt = .285
      b(0,.705,0, .978,.109,.94, brass, 0,0,tilt)
      b(0,.741,.011, .942,.059,.898, dark, 0,0,tilt)
      const blues = ['#225cb2','#377ce0','#4d97f3']
      for (let i=-1; i<=1; i++) for (let j=-1; j<=1; j++) {
        const z = j*.289
        b(i*.303,.777-z*Math.sin(tilt),.022+z*Math.cos(tilt), .278,.024,.264, blues[2-Math.abs(i+j)], 0,0,tilt)
      }
      return
    }

    case 'battery':
      plinth(teal)
      b(0,.505,0, .759,.653,.729, petrol)
      for (const s of sides) {
        b(s*.357,.511,0, .094,.645,.81, teal)
        for (const y of [.286,.485,.684]) b(s*.407,y,0, .052,.083,.57, aqua)
      }
      b(0,.826,0, .846,.123,.839, brass)
      b(0,.52,.377, .461,.554,.05, dark)
      for (let i=0; i<4; i++) b(0,.338+i*.123,.409, .357,.087,.027, ['#42b486',aqua,mint,'#feffb4'][i])
      for (const s of sides) {
        b(s*.219,.923,0, .263,.095,.283, s>0 ? red : steel)
        b(s*.219,.973,0, .166,.02,.041, '#fff3cb')
      }
      b(.219,.974,0, .041,.02,.166, '#fff3cb')
      return

    case 'boiler':
      plinth(copper)
      b(0,.334,0, .803,.31,.773, iron)
      b(0,.74,0, .691,.75,.68, copper)
      b(0,.762,0, .608,.614,.719, '#da7a38')
      for (const y of [.499,.928,1.107]) b(0,y,0, .764,.08,.761, brass)
      b(0,.344,.398, .521,.187,.049, dark)
      for (let i=-2;i<=2;i++) b(i*.096,.331,.428, .058,.125-.022*Math.abs(i),.021,'#ff8927')
      gauge(0,.726,.373)
      for (const s of sides) {
        b(.419*s,.738,.071, .091,.483,.093, petrol)
        for (const y of [.559,.911]) b(.389*s,y,.071, .183,.115,.122, steel)
      }
      b(-.117,1.211,-.074, .233,.147,.231, iron)
      b(-.117,1.295,-.074, .295,.06,.289, steel)
      b(-.117,1.334,-.074, .175,.024,.177, dark)
      b(.207,1.188,0, .101,.109,.108, iron)
      b(.207,1.262,0, .225,.052,.223, red)
      return

    case 'generator':
      plinth(teal)
      b(0,.388,0, .833,.416,.699, petrol)
      b(0,.59,-.153, .878,.103,.441, teal)
      for (const s of sides) {
        b(s*.229,.817,-.135, .324,.41,.35, copper)
        for (let i=0;i<3;i++) b(s*.229,.729+.091*i,-.135, .356,.049,.379, brass)
        b(s*.229,1.015,-.135, .35,.071,.377, iron)
        b(s*.229,1.094,-.135, .159,.104,.176, mint)
        b(s*.229,1.153,-.135, .201,.047,.206, teal)
        b(s*.384,.401,.242, .085,.291,.267, steel)
      }
      // Eight-sided flywheel and its four spokes.
      for (const a of [0,.7854]) {
        b(0,.53,.207, .506,.506,.353, iron,a)
        b(0,.53,.379, .482,.482,.078, brass,a)
        b(0,.53,.425, .372,.372,.028, dark,a)
      }
      for (const a of [.32,1.89]) b(0,.53,.445, .5,.059,.034, steel,a)
      b(0,.53,.463, .159,.16,.046, teal,.7854)
      b(0,.53,.49, .077,.078,.02, mint,.7854)
      return

    case 'foundry':
      plinth(copper)
      b(0,.292,0, .86,.237,.799, steel)
      b(0,.398,.231, .561,.063,.359, dark)
      b(0,.437,.263, .392,.043,.172, '#ff8634')
      for (const s of sides) {
        b(s*.371,.53,-.087,.114,.728,.406,iron)
        b(s*.39,.799,-.087,.175,.217,.257,brass)
        b(s*.435,.799,-.087,.094,.137,.134,copper)
        b(s*.336,.431,.315,.107,.071,.168,brass)
      }
      b(0,.738,-.06, .534,.363,.508, '#b3462a')
      b(0,.891,-.06, .593,.147,.603,red)
      b(0,.976,-.06, .636,.086,.68, iron)
      b(0,1.028,-.06, .54,.026,.562,'#ff9a22')
      b(0,1.053,-.072, .371,.037,.372, '#fff072')
      b(0,1.012,.204, .162,.083,.273,'#ff9a22')
      b(0,.723,.321,.086,.568,.073,'#ffb523')
      b(0,.723,.354,.038,.567,.017,'#ffe269')
      return

    case 'smelter':
    case 'furnace': {
      const hot = id==='smelter'
      plinth(copper)
      b(0,.503,0, .826,.659,.761, hot ? petrol : '#a74734')
      for (const s of sides) {
        b(s*.388,.51,0, .091,.668,.839, steel)
        for (const y of [.358,.519,.68]) b(s*.439,y,0, .04,.112,.49, '#db7242')
      }
      b(0,.438,.401, .606,.402,.087, iron)
      b(0,.658,.401, .428,.065,.087, iron)
      b(0,.445,.444, .509,.29,.049, dark)
      b(0,.37,.47, .437,.123,.029, '#ff7430')
      for (const s of sides) b(s*.119,.438,.473, .096,.144,.028, '#ffb228')
      b(.02,.445,.479, .1,.209,.024, '#ffd344')
      b(-.046,.387,.488, .148,.132,.018, '#ffffa3')
      b(0,.827,0, .911,.126,.862, iron)
      b(0,.903,0, .769,.058,.744, hot ? steel : copper)
      b(-.133,1.056,-.076, .329,.254,.342, steel)
      b(-.133,1.149,-.076, .401,.094,.409, brass)
      b(-.133,1.208,-.076, .258,.035,.28, dark)
      if (hot) {
        b(.242,1.122,-.076, .235,.404,.251, petrol)
        b(.242,1.283,-.076, .278,.11,.312, brass)
        b(.242,1.351,-.076, .181,.034,.192, dark)
        b(0,.753,.401, .637,.065,.083, brass)
        for (const s of sides) b(s*.396,.745,0, .143,.203,.854, teal)
      } else for (const x of [.175,.308]) b(x,.94,-.01, .074,.029,.423, iron)
      return
    }

    case 'miner':
    case 'deepMiner': {
      const deep = id==='deepMiner'
      const paint = deep ? '#76539e' : teal
      const trim = deep ? '#cf9afb' : brass
      plinth()
      b(0,.195,0, .837,.082,.827, petrol)
      b(0,.237,.051, .552,.033,.571, dark)
      for (const s of sides) {
        b(s*.36,.6,0, .122,.762,.355, steel)
        b(s*.365,.366,0, .159,.253,.434, paint)
        b(s*.36,.63,.187, .062,.29,.055, trim)
        b(s*.36,.873,0, .181,.142,.42, brass)
        if (deep) {
          b(s*.364,.623,-.208, .222,.863,.363, '#443756')
          b(s*.364,1.066,-.208, .203,.085,.343, trim)
          b(s*.364,1.148,-.208, .143,.109,.235, dark)
        }
      }
      b(0,.653,.057, .137,.61,.138, iron)
      for (let i=0; i<4; i++) {
        const w=.134+i*.084
        b(0,.323+.116*i,.057, w,.151,w, i%2 ? steel : '#93adc2', 0,.19*i)
        b(0,.307+.116*i,.057, w+.026,.057,w+.024, trim, .15,.19*i)
      }
      b(0,.811,.057, .308,.152,.316, iron)
      b(0,.951,0, .936,.16,.537, paint)
      b(0,.959,.269, .406,.099,.05, dark)
      b(0,.959,.299, .319,.042,.027, deep ? '#ffb8ff' : mint)
      b(0,1.076,0, .519,.103,.455, brass)
      b(0,1.155,0, .439,.071,.374, iron)
      for (const x of [-.12,0,.12]) b(x,1.199,0, .056,.026,.277, deep ? trim : steel)
      return
    }

    case 'assembler':
      plinth()
      b(0,.281,0, .843,.203,.796, petrol)
      b(0,.406,0, .923,.102,.857, teal)
      b(0,.459,.071, .627,.036,.56, dark)
      for (const x of [-.193,0,.193]) b(x,.302,.409, .098,.068,.027, mint)
      // Workpiece and inlaid brass corners
      b(.043,.551,.097, .241,.169,.237, copper)
      b(.043,.604,.097, .252,.052,.243, gold)
      for (const s of sides) b(s*.38,.466,.332, .109,.063,.139, brass)
      // Jointed pick-and-place arm
      b(-.243,.583,-.24, .243,.293,.256, iron)
      b(-.243,.716,-.24, .275,.098,.294, brass)
      b(-.243,.895,-.24, .183,.306,.199, teal)
      b(-.243,1.07,-.24, .259,.223,.242, iron)
      b(-.243,1.07,-.105, .155,.132,.065, gold)
      b(-.087,1.069,-.24, .373,.145,.194, brass)
      b(.044,1.071,-.057, .202,.182,.531, teal)
      b(.044,1.102,.098, .222,.207,.244, petrol)
      b(.044,1.216,.098, .132,.037,.128, mint)
      b(.044,.931,.098, .108,.155,.112, steel)
      b(.044,.86,.098, .422,.096,.139, brass)
      for (const s of sides) {
        b(.044+s*.169,.761,.098, .078,.158,.109, iron)
        b(.044+s*.143,.683,.098, .127,.062,.109, steel)
      }
      return

    case 'refinery':
      plinth(teal)
      // Copper still and condenser
      b(-.161,.485,0, .552,.614,.656, copper)
      b(-.161,.493,0, .592,.381,.708, '#e38b38')
      for (const y of [.288,.684]) b(-.161,y,0, .629,.089,.739, brass)
      b(-.161,.795,0, .421,.107,.504, copper)
      b(-.161,.925,0, .254,.171,.275, teal)
      b(-.161,1.039,0, .304,.091,.312, gold)
      b(-.161,1.158,0, .135,.173,.135, brass)
      b(.079,1.219,0, .615,.123,.136, brass)
      b(.311,1.118,0, .137,.224,.138, brass)
      b(.311,.614,0, .265,.872,.353, petrol)
      for (let i=0; i<5; i++) b(.311,.342+i*.148,0, .317,.09,.403, i%2 ? aqua : teal)
      b(.311,.655,.214, .075,.416,.035, mint)
      b(.311,1.03,0, .303,.11,.4, brass)
      gauge(-.161,.495,.368)
      return

    case 'reactor':
      plinth(aqua)
      b(0,.249,0, .843,.157,.843, petrol)
      b(0,.626,0, .547,.615,.547, '#47e8be', 0,.7854)
      b(0,.631,0, .559,.318,.559, '#cbffac', 0,.7854)
      for (const s of sides) {
        b(0,.629+s*.257,0, .633,.062,.633, brass, 0,.7854)
        for (const t of sides) {
          b(s*.361,.641,t*.361, .115,.768,.115, iron)
          b(s*.361,.641,t*.361, .143,.245,.143, teal)
          b(s*.361,.641,t*.361, .155,.081,.155, mint)
        }
      }
      b(0,1,0, .918,.137,.918, petrol)
      b(0,1.088,0, .759,.067,.759, brass)
      b(0,1.136,0, .605,.05,.605, iron)
      b(0,1.179,0, .35,.04,.35, mint, 0,.7854)
      b(0,1.21,0, .187,.03,.187, '#eeffab', 0,.7854)
      return

    case 'harvester':
      // A slatted pickup reel sits in front of the grain hopper.
      b(0,.147,-.144, .89,.294,.596, iron)
      b(0,.443,-.128, .78,.354,.629, '#8cac3d')
      b(0,.669,-.143, .862,.145,.657, '#587d3d')
      b(0,.749,-.143, .764,.037,.558, '#604334')
      for (let i=-1; i<=1; i++) {
        b(i*.18,.803,-.163, .173,.118-.036*Math.abs(i),.344, i ? brass : gold)
      }
      for (const s of sides) {
        b(s*.412,.289,-.194, .126,.401,.49, dark)
        b(s*.462,.289,-.194, .061,.262,.276, red)
        b(s*.4,.266,.244, .131,.398,.473, red)
        b(s*.409,.274,.316, .171,.159,.164, brass)
        b(s*.277,.54,.203, .144,.083,.07, '#fff398')
      }
      b(0,.251,.315, .773,.279,.268, copper)
      b(0,.251,.315, .723,.245,.235, brass, 0,0,.7854)
      for (let i=-2; i<=2; i++) b(i*.129,.251,.315, .058,.315,.304, gold)
      b(0,.534,.206, .239,.113,.042, dark)
      b(0,.534,.23, .159,.048,.02, mint)
      return

    case 'compressor':
      plinth()
      b(0,.263,0, .857,.167,.788, teal)
      for (const s of sides) {
        b(s*.207,.49,-.088, .349,.315,.49, red)
        b(s*.207,.51,-.088, .363,.105,.51, copper)
        b(s*.207,.665,-.088, .386,.078,.514, gold)
        b(s*.207,.771,-.088, .154,.139,.199, '#b3cdd2')
        b(s*.383,.615,.265, .109,.697,.139, iron)
        b(s*.383,.86,.265, .128,.136,.168, brass)
      }
      b(0,.919,0, .902,.176,.787, petrol)
      b(0,1.036,0, .693,.103,.621, teal)
      b(0,1.112,0, .446,.063,.426, brass)
      for (const x of [-.114,0,.114]) b(x,1.144,0, .059,.025,.302, copper)
      b(0,.514,.222, .358,.375,.159, iron)
      gauge(0,.548,.334)
      b(0,.924,.401, .409,.059,.042, mint)
      return
  }
}


// A plot seed fixes stem positions while the crop advances through four stages.
export function crop(b, id, stage, seed = .5) {
  let state = Math.floor(seed * 0x7fffffff) ^ 0x71ba061c
  const rand = () => {
    state = (Math.imul(state, 1664525) + 1013904223) | 0
    return (state >>> 0) / 4294967296
  }
  const dark = '#33743e', leaf = '#56a135', light = '#87c632', lemon = '#b3dc45'
  const ripe = stage === 3, green = [dark,leaf,light,lemon]
  const density = [.26,.51,.77,1][stage]
  // Rosette leaves with their lower ends buried in the same crown.
  const blade = (x,y,z,h,w,d,c,angle) =>
    b(x-Math.sin(angle)*h*.44,y+Math.cos(angle)*h*.45,z,w,h,d,c,angle)

  if (id === 'wheat') {
    const straw = ['#b58024','#de9822','#e8b92f']
    const ears = ['#ffba26','#ffce33','#ffdb47','#f5ae1c']
    for (let i=0; i<9; i++) {
      const x = (i%3-1)*.316 + (rand()-.5)*.097
      const z = (Math.floor(i/3)-1)*.317 + (rand()-.5)*.095
      const height = (.846+rand()*.309)*density
      const side = rand()<.5 ? -1 : 1
      const tone = Math.floor(rand()*4)
      const swing = (.24+rand()*.285)*side
      const lean = (rand()-.5)*.29
      if (!stage) {
        blade(x,0,z,height,.045,.074,leaf,swing)
        blade(x,0,z,height*.66,.048,.081,light,-swing*1.7)
        continue
      }
      const stalk = ripe ? straw[tone%3] : green[tone%3]
      b(x,height*.365,z,.057,height*.76,.059,stalk)
      blade(x,height*.17,z,height*.49,.068,.097,ripe?'#eeb52a':leaf,swing)
      if (i%2===0 || stage===1)
        blade(x,height*.24,z,height*.41,.06,.086,ripe?'#ffcf39':light,-swing*1.39)
      if (stage>=2) {
        const y = height*.757
        b(x,y,z,.146,height*.297,.138,ripe?ears[tone]:light,lean)
        b(x-lean*height*.172,y+height*.176,z,.088,height*.142,.084,
          ripe ? tone%2?'#ffea76':'#ffdd4c' : lemon,lean)
        if (ripe && i%2===0)
          b(x+side*.047,y+.028,z+.048,.053,height*.133,.061,'#ffe05a',lean-.38*side)
      }
    }
    return
  }

  if (id === 'carrot' || id === 'beet' || id === 'potato') {
    const beet = id === 'beet', potato = id === 'potato'
    for (let i=0;i<4;i++) {
      const x=(i%2 ? 1 : -1)*.236+(rand()-.5)*.08
      const z=(i<2 ? -1 : 1)*.24+(rand()-.5)*.068
      const s=density*(.878+rand()*.191)
      const lean=(rand()-.5)*.32
      const sign=i%2 ? 1 : -1
      if (!stage) {
        blade(x,0,z,s*.76,.064,.096,leaf,.52+lean)
        blade(x,0,z,s*.93,.062,.087,light,-.44+lean)
        continue
      }
      if (potato) {
        b(x,s*.264,z,.069,s*.55,.067,dark,lean)
        if (stage>=2) {
          b(x,s*.076,z+.031,s*.36,s*.17,s*.271,'#cb823b')
          b(x,s*.151,z+.019,s*.276,s*.133,s*.225,'#eeaf54')
          if (ripe) b(x-.063,.184*s,z+.136,.045,.034,.016,'#aa6130')
        }
        for (let j=0;j<3;j++)
          b(x+s*(j-1)*.115,s*(j===1?.562:.392),z+s*(j-1)*.057*sign,
            s*.249,s*.178,s*.283,green[(i+j)%3],(j-1)*.39,-j*.41)
        if (ripe) {
          const y=s*.693
          b(x,y,z,.179,.061,.074,'#fff7eb')
          b(x,y,z,.081,.065,.186,'#ffedf4')
          b(x,y+.039,z,.065,.049,.066,'#ffc22c')
        }
        continue
      }
      if (stage>=2) {
        const inset = ripe ? 0 : s*.155
        const bright = beet ? '#f45689' : '#ffab2e'
        if (ripe) b(x,.078*s,z,s*(beet?.345:.218),s*.182,s*(beet?.319:.206),beet?'#ae2957':'#de521f')
        b(x,.191*s-inset,z,s*(beet?.387:.287),s*.179,s*(beet?.366:.251),beet?'#dc3167':'#ff791b')
        b(x,.272*s-inset,z,s*(beet?.294:.249),s*.094,s*(beet?.259:.212),bright)
        if (ripe) b(x-.067*s,.195*s,z+s*(beet?.184:.128),.078,.041,.014,bright)
      }
      const root=ripe ? s*.29 : stage===2 ? s*.135 : 0
      const h=stage>=2 ? s : s*1.37
      if (beet) {
        b(x,root+h*.122,z,.079,h*.268,.082,'#be3654',lean)
        for (const j of [-1,1]) {
          blade(x,root+h*.09,z-.029*j,h*.422,.146*h,.194*h,j===sign?dark:leaf,.575*j+lean)
        }
        blade(x,root+h*.13,z,h*.492,.14*h,.14*h,light,lean)
      } else {
        blade(x,root,z,h*.577,.087*h,.115*h,light,lean)
        blade(x,root,z,h*.492,.089*h,.129*h,leaf,.408+lean)
        blade(x,root,z,h*.457,.091*h,.144*h,dark,-.437+lean)
        b(x,root+h*.18,z+.091*h,.128*h,.399*h,.086*h,leaf,.069,0,.478)
        if (stage>=2) b(x-h*.154,root+h*.347,z,h*.119,h*.082,h*.167,lemon,.31)
      }
    }
    return
  }

  const s = density*(.936+rand()*.082)
  if (id === 'pumpkin') {
    // Low tendrils and broad leaves beneath the ribbed fruit.
    for (let i=0;i<6;i++) {
      const a=i*Math.PI/3+.18
      const x=Math.cos(a)*s*.422, z=Math.sin(a)*s*.422
      b(x*.54,.056*s,z*.54,.46*s,.065*s,.079*s,dark,0,-a)
      b(x,s*(.12+rand()*.08),z,.273*s,.104*s,.308*s,green[i%3],x*.68,a)
    }
    if (stage<2) {
      blade(0,.01,0,.887*s,.222*s,.482*s,leaf,.411)
      blade(0,.01,.029,.722*s,.25*s,.424*s,light,-.611)
      if (stage) b(.167,.249,.048,.149,.145,.17,'#ffcb37')
      return
    }
    const orange = ripe ? '#ff7913' : '#6f9e38'
    const amber = ripe ? '#ffa326' : '#9eb939'
    const rust = ripe ? '#dd4f0b' : '#527832'
    b(0,.331*s,0,.66*s,.61*s,.665*s,rust)
    for (let i=0;i<8;i++) {
      const a=i*Math.PI*.25
      const x=Math.cos(a)*s*.326,z=Math.sin(a)*s*.326
      b(x,.335*s,z,.237*s,.507*s,.267*s,i%2?orange:amber,0,-a)
      b(x*.84,.591*s,z*.84,.23*s,.139*s,.249*s,i%2?amber:orange,0,-a)
      b(x*.91,.098*s,z*.91,.188*s,.147*s,.239*s,orange,0,-a)
    }
    b(0,.683*s,0,.139*s,.204*s,.124*s,'#527d2a',-.23)
    b(.103*s,.796*s,0,.197*s,.084*s,.085*s,'#739933',.193)
    b(-.109*s,.741*s,.04,.236*s,.065*s,.208*s,leaf,-.22,.21)
    return
  }

  // A berry cane with fruit clusters on all sides and lighter new leaves.
  b(0,.294*s,0,.127*s,.588*s,.139*s,'#795431')
  b(0,.496*s,0,.658*s,.48*s,.671*s,dark)
  b(0,.748*s,0,.472*s,.231*s,.404*s,leaf)
  if (ripe) {
    b(-.1,.898*s,.119,.174,.155,.165,'#bc3283')
    b(.048,.899*s,.139,.147,.114,.152,'#de4991')
    b(-.122,.98*s,.139,.061,.036,.052,'#ff9cc5')
    b(.099,.884*s,-.085,.241,.099,.141,light,.44)
  }
  for (let i=0;i<8;i++) {
    const a=i*Math.PI/4+.13
    const x=Math.cos(a)*s*.327,z=Math.sin(a)*s*.327
    const high=s*(.457+rand()*.19)
    b(x,high,z,.307*s,.292*s,.261*s,green[i%2],0,-a)
    b(x*.84,high+.166*s,z*.84,.298*s,.157*s,.284*s,green[1+i%2],x*.701,-a)
    if (stage>=2) {
      const y=high+s*(i%2 ? .132 : -.064)
      const px=x*1.48,pz=z*1.48
      b(px,y,pz,.153*s,.158*s,.162*s,ripe?'#c0378c':'#9abe35')
      if (ripe) {
        b(px*.997,y-.084,pz,.107,.089,.112,'#862561')
        b(px-.038,y+.073,pz+.024,.064,.044,.073,'#ff82bd')
      }
    }
  }
}
