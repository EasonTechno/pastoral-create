extends RefCounted
## Original two-tone wayfinding badges. The inventory keeps the same item
## sprites as the crafting menus. These high-contrast silhouettes are only
## used for navigation, and are rasterized once per session at 3x resolution.
const HEAD='<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48"><g stroke="#39383b" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round">'
const FOOT='</g></svg>'
const ART={
 "works":"""
 <path d="M4 39V19L16 26V16L28 23V11H37L41 39Z" fill="#c67339"/>
 <path d="M30 10H37V6H30ZM3 39H44V43H3Z" fill="#ffc954"/>
 <circle cx="23" cy="30" r="10" fill="#ffdd7c"/><circle cx="23" cy="30" r="5" fill="#287a72"/>
 <path d="M23 17V23M23 37V42M10 30H16M30 30H36M13 20L18 25M28 35L33 40M13 40L18 35M28 25L32 21" stroke="#75432c"/>
 <path d="M32 4Q27 0 25 5Q18 0 14 7" fill="none" stroke="#f3edc5" stroke-width="3"/>""",
 "bench":"""
 <path d="M20 2H28L30 8L36 10L42 8L46 16L41 21V27L46 32L42 40L36 38L30 40L28 46H20L18 40L12 38L6 40L2 32L7 27V21L2 16L6 8L12 10L18 8Z" fill="#e38d42"/>
 <circle cx="24" cy="24" r="15" fill="#ffd565"/><circle cx="24" cy="24" r="10" fill="#257272"/>
 <path d="M24 15V24L30 27" fill="none" stroke="#ffefc6"/><circle cx="24" cy="24" r="2.5" fill="#ffe28c" stroke="none"/>
 <path d="M13 18Q16 12 24 11" fill="none" stroke="#fff5c3"/>""",
 "zoom":"""
 <path fill="#ce753e" d="M25 30L31 24L44 37Q48 41 41 45L36 43Z"/>
 <circle cx="19" cy="19" r="16" fill="#ffcc53"/><circle cx="19" cy="19" r="12" fill="#96e1d6"/>
 <path d="M19 12V26M12 19H26" fill="none" stroke-width="3.5"/>""",
 "pan":"""
 <path fill="#ffd46c" d="M24 2L34 12H28V20H36V14L46 24L36 34V28H28V36H34L24 46L14 36H20V28H12V34L2 24L12 14V20H20V12H14Z"/>
 <circle cx="24" cy="24" r="6" fill="#62c0ae"/>""",
 "more":"""
 <rect x="5" y="6" width="16" height="16" rx="5" fill="#55b8a5"/>
 <rect x="27" y="6" width="16" height="16" rx="5" fill="#ffc553"/>
 <rect x="5" y="27" width="16" height="16" rx="5" fill="#f37c55"/>
 <path fill="#ffe78a" d="M35 25Q36 33 45 35Q36 36 35 45Q34 36 25 35Q34 33 35 25Z"/>""",
 "guild":"""
 <path fill="#e28a51" d="M6 19H42V42H6Z"/><path fill="#ffefad" d="M10 41V20H38V41Z"/>
 <path fill="#5fae9c" d="M3 18L7 10L24 4L41 10L45 18Z"/>
 <path fill="#653b36" d="M18 42V32A6 6 0 0 1 30 32V42Z"/>
 <path fill="#f9c549" d="M24 5L33 13L24 22L15 13Z"/><path stroke="#ffffdc" d="M22 12L25 10"/>
 <path d="M3 42H45M8 23H13M35 23H41"/>""",
 "kitchen":"""
 <path fill="#f48a49" d="M5 35H43L39 42H9Z"/>
 <path fill="#fff7df" d="M6 34C-2 29 4 15 13 17C14 1 34 1 35 17C47 14 49 29 40 34Z"/>
 <path d="M13 28L16 34M25 25V34M35 28L32 34" stroke="#c38350"/>
 <path d="M29 12L30 8Q33 2 41 6Q39 15 29 12Z" fill="#74c05c"/>""",
 "expedition":"""
 <circle cx="24" cy="7" r="5" fill="#ffd460"/><circle cx="24" cy="26" r="19" fill="#ed9e3c"/>
 <circle cx="24" cy="26" r="15" fill="#30767a"/><path d="M12 26H36M24 14V38" stroke="#85cfba" stroke-width="2"/>
 <path fill="#fff1ba" d="M34 15L28 30L14 37L20 22Z"/><path fill="#ed553a" d="M34 15L28 30L20 22Z"/>""",
 "area":"""
 <path fill="#f4a548" d="M7 17L24 8L41 17V31L24 40L7 31Z"/>
 <path fill="#8ebb46" d="M7 17L24 8L41 17L24 26Z"/>
 <path stroke="#fff4bc" fill="none" stroke-width="2" d="M15 13L32 21M15 21L32 13"/>
 <path fill="none" d="M24 26V39M3 11V4H11M37 4H45V11M45 37V44H37M11 44H3V37"/>""",
 "rotate":"""
 <path stroke="#26393c" stroke-width="10" d="M40 25A16 16 0 1 1 31 10" fill="none"/>
 <path stroke="#62b99c" stroke-width="5" d="M40 25A16 16 0 1 1 31 10" fill="none"/>
 <path fill="#ffc34c" d="M32 2L26 18L43 15Z"/>""",
 "locate":"""
 <path fill="#fff0bb" d="M7 21H41V41H7Z"/><path fill="#ec6745" d="M2 21L24 4L46 21L41 26L24 13L7 26Z"/>
 <path fill="#54a08a" d="M18 41V30A6 6 0 0 1 30 30V41Z"/><circle cx="24" cy="21" r="3" fill="#ffda63"/>""",
 "tilt":"""
 <path fill="#469582" d="M3 32L24 22L45 32L24 43Z"/>
 <path fill="#f4a44c" d="M3 23L24 13L45 23L24 34Z"/>
 <path fill="#fff7d6" d="M3 14L24 4L45 14L24 25Z"/>""",
 "mods":"""
 <path d="M15 4H33V10H30V18L42 36Q46 44 36 44H12Q2 44 6 36L18 18V10H15Z" fill="#fff1cf"/>
 <path d="M7 35L15 23Q24 30 33 23L41 36Q44 43 36 43H12Q4 43 7 35Z" fill="#59d2c4"/>
 <path d="M18 10H30"/><circle cx="21" cy="33" r="3" fill="#ffffce" stroke="none"/>
 <circle cx="28" cy="37" r="1.5" fill="#ffffce" stroke="none"/>""",
 "exit":"""
 <path d="M21 5H7V43H21M16 24H43M33 14L43 24L33 34" stroke="#fff2c1" fill="none" stroke-width="5"/>""",
 "hand":"""
 <path fill="#fff4cd" d="M11 27V14C11 9 18 9 18 14V8C18 3 25 3 25 8V6C25 1 32 1 32 6V11C32 6 39 6 39 11L39 25Q39 33 33 38V44H16V39L4 25C1 21 6 17 9 20L11 23Z"/>
 <path d="M18 12V22M25 8V20M32 8V21M11 24Q19 24 19 31" fill="none" stroke-width="2"/>
 <path d="M16 38H34V45H16Z" fill="#4a9381"/>
 <path d="M20 41H24" stroke="#fff5cc" stroke-width="1.8"/>""",
 "wheat":"""
 <path d="M7 43L36 13" stroke-width="4"/>
 <path d="M17 34Q6 35 4 21Q17 23 17 34ZM17 34Q30 32 34 40Q21 45 17 34Z" fill="#73aa58" stroke-width="2.5"/>
 <g fill="#fff2a6" stroke-width="2.3">
 <path d="M22 27Q10 23 17 11Q26 14 22 27ZM29 20Q19 14 25 5Q33 7 29 20ZM29 20Q41 13 44 23Q34 29 29 20ZM22 27Q34 22 38 30Q27 36 22 27ZM31 16Q30 4 44 3Q43 17 31 16Z"/>
 </g>""",
 "bag":"""
 <path fill="#bd7041" d="M16 13V8Q16 2 24 2T32 8V13H27V9Q27 7 24 7T21 9V13Z"/>
 <rect x="3" y="25" width="42" height="16" rx="4" fill="#c97240"/>
 <rect x="8" y="10" width="32" height="35" rx="7" fill="#e99449"/>
 <path fill="#ffd16a" d="M24 7Q40 7 41 19V23L24 30L7 23V19Q8 7 24 7Z"/>
 <path fill="#fff0ae" stroke="none" d="M11 19Q13 8 28 10L31 11Q18 11 11 19Z"/>
 <rect x="20" y="23" width="8" height="10" rx="2" fill="#fff1b1"/>
 <path stroke="#fff0bb" d="M14 39H33"/>""",
 "craft":"""
 <path fill="#f3ae53" d="M30 12L5 35Q1 39 6 43Q9 46 13 42L36 17Z"/>
 <path stroke="#ffdf86" d="M9 38L23 24"/>
 <path fill="#72969a" d="M14 9Q28 2 36 10L44 18L34 29L26 21L27 19Q23 11 14 13Z"/>
 <path stroke="#fff7d5" d="M21 10Q30 8 33 11L38 16"/>
 <path fill="#d4e7dc" d="M30 27L42 15L46 19L34 31Z"/>
 <path stroke="#92582b" d="M10 34L14 38"/>""",
 "market":"""
 <path fill="#f4ab52" d="M7 18H41V42H7Z"/>
 <path fill="#31534f" d="M11 17H37V31H11Z"/>
 <path fill="#fff5cf" d="M8 6H40L45 17V20C45 27 35 27 35 20C35 27 24 27 24 20C24 27 13 27 13 20C13 27 3 27 3 20V17Z"/>
 <path fill="#ed6646" stroke="none" d="M9 7.3L5 17V20Q8 27 12 20L14 7.3ZM20 7.3L18 17V20Q23 27 27 20L27 7.3ZM34 7.3L36 17V20Q40 27 44 20V17L39 7.3Z"/>
 <path fill="#ffe49a" d="M4 31H44V36H4Z"/>
 <path stroke-width="2" d="M4 17H44M14 36V41M34 36V41"/>""",
 "book":"""
 <path fill="#ffe5a3" d="M6 11L39 4L43 37L12 45Q6 46 6 40Z"/>
 <path fill="#e4533e" d="M6 12Q6 8 11 7L40 2V33L11 39Q6 40 6 43Z"/>
 <path stroke="#ffbb65" d="M12 11V35"/>
 <path stroke="#fff1b1" fill="#fff1b1" d="M20 27L30 14M24 22Q20 22 20 17Q24 17 24 22ZM26 19Q32 21 33 17Q29 16 26 19Z"/>
 <path fill="#48a78a" stroke-width="2" d="M29 36L35 35V45L32 43L29 46Z"/>""",
 "friends":"""
 <path fill="#ea5244" d="M24 43L7 26C-7 11 14 -3 24 12C35 -3 55 11 41 26Z"/>
 <path fill="#ff8661" stroke="none" d="M5 17C6 7 16 5 23 15C30 6 42 9 43 16Q24 11 12 28Q5 22 5 17Z"/>
 <path fill="none" stroke="#fffada" stroke-width="4" d="M10 17Q11 11 17 13"/>
 <path stroke="#ffc17a" d="M37 25L27 35"/>""",
 "map":"""
 <path fill="#a2d89a" d="M3 9L17 4L31 10L45 5V38L31 43L17 37L3 42Z"/>
 <path fill="#fff4be" stroke="none" d="M17 5L31 11V42L17 36Z"/>
 <path fill="none" stroke="#fdf4c6" stroke-width="5" d="M6 24L17 19L31 33L43 28"/>
 <path stroke-width="2" d="M17 5V37M31 11V42"/>
 <path fill="#f06342" d="M31 28C22 19 20 16 20 11C20 0 42 0 42 11C42 16 40 19 31 28Z"/>
 <circle fill="#fff4b6" stroke-width="2" cx="31" cy="12" r="4"/>""",
 "online":"""
 <path fill="#4aa893" d="M3 39Q3 23 16 23Q29 23 29 39Z"/>
 <circle fill="#ffcd7c" cx="16" cy="15" r="9"/>
 <path fill="#f17b4b" d="M19 43Q19 27 32 27Q45 27 45 43Z"/>
 <circle fill="#ffde91" cx="32" cy="19" r="9"/>
 <path stroke="#fff9db" stroke-width="3" d="M11 14L13 11M28 17L30 15M25 38L27 35"/>""",
 "settings":"""
 <path fill="#ef9c3a" d="M19 3H29L30 8L34 10L39 8L45 17L41 21V27L45 31L39 40L34 38L30 40L29 45H19L18 40L14 38L9 40L3 31L7 27V21L3 17L9 8L14 10L18 8Z"/>
 <path fill="#ffda6d" stroke="none" d="M20 5H28L29 10L34 12L38 10L42 17L39 20Q19 14 9 29V20L5 17L10 10L14 12L19 10Z"/>
 <circle fill="#ffe6a1" cx="24" cy="24" r="11"/>
 <circle fill="#326661" cx="24" cy="24" r="6.7"/>""",
 "sun":"""
 <g stroke="#ffe585" stroke-width="4">
 <path d="M24 3V7M24 41V45M3 24H7M41 24H45M9 9L12 12M36 36L39 39M9 39L12 36M36 12L39 9"/>
 <circle fill="#ffb944" stroke-width="2" cx="24" cy="24" r="12"/>
 </g>
 <path fill="none" stroke="#fff8d4" stroke-width="3" d="M17 22Q18 17 23 17"/>""",
 "moon":"""
 <path fill="#ffd563" stroke="#fff5bf" d="M22 4C-6 13 3 51 31 43Q42 39 44 30C22 39 11 16 22 4Z"/>
 <path stroke="#fff9db" fill="#fff9db" d="M33 5L35 11L40 13L35 15L33 22L31 15L26 13L31 11Z"/>""",
 "cloud":"""
 <circle cx="32" cy="16" r="11" stroke="#fff2a0" fill="#ffc157"/>
 <path fill="#b7dfed" d="M11 38Q-5 32 7 22Q12 9 25 13Q33 14 34 22Q44 20 45 28Q46 38 36 38Z"/>
 <path fill="none" stroke="#fffdea" stroke-width="4" d="M11 23Q18 11 28 20"/>""",
 "rain":"""
 <path fill="#92c5de" d="M11 29Q-5 23 7 13Q12 0 25 4Q33 5 34 13Q44 11 45 19Q46 29 36 29Z"/>
 <path fill="none" stroke="#fffdea" stroke-width="4" d="M11 14Q18 2 28 11"/>
 <path stroke="#88e5ff" stroke-width="4" d="M16 35L12 42M26 35L22 42M36 35L32 42"/>""",
 "coin":"""
 <circle fill="#f2a344" cx="24" cy="24" r="20"/>
 <circle fill="#ffd367" cx="24" cy="24" r="14" stroke="#be7326"/>
 <path stroke="#92522d" fill="#fff4a4" d="M24 14L31 24L24 34L17 24Z"/>""",
 "energy":"""
 <path fill="#ffbd43" d="M19 3H39L26 19H39L9 45L18 27H7Z"/>"""
}
var cache={}

func get_badge(id:String,ui):
 if id=="room":id="online"
 if not ART.has(id):return ui.texture(id)
 if not cache.has(id):
  var img=Image.new()
  if not img.has_method("load_svg_from_string") or img.load_svg_from_string(HEAD+ART[id]+FOOT,3.)!=OK:
   cache[id]=ui.texture(id)
  else:
   img.generate_mipmaps()
   cache[id]=ImageTexture.create_from_image(img)
 return cache[id]
