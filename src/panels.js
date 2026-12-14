import { icon } from './icons.js'
import { get, button as btn, pic, label, priceTag as coin, clock, dirName, link, placeable } from './hud.js'
import {
  goals,
  crops,
  orders,
  items,
  crafts,
  has,
  techNames,
  geneName,
  geneInfo,
  imageOf,
  nameOf,
  hot,
  cost,
  seedOf,
  weather,
} from './farm.js'
import { machines, recipes, feed, take, accepts } from './industry.js'
import { regions } from './world.js'
import { cloud } from './cloud.js'
import { mountPacks } from './packs.js'
const grid = (content) => '<div class="grid">' + content + '</div>'
const row = (content) => '<div class="row">' + content + '</div>'
const pair = (content) => '<div class="pair">' + content + '</div>'
const info = (content) => '<div class="info">' + content + '</div>'
const tile = (content) => '<div class="tile">' + content + '</div>'
const tabs = (names, i) =>
  '<div class="tabs">' + names.map((n, j) => btn('tab:' + j, n, i === j ? 'on' : '')).join('') + '</div>'
const amount = (n, t) => '<span class="' + (n >= t ? 'good' : 'bad') + '">' + n + ' / ' + t + '</span>'
const juice = (a, b) => '<div class="gauge"><span style="width:' + Math.min(100, (100 * a) / b) + '%"></span></div>'
const list = (arr) => arr.join('')
const resource = (id, n) => '<span class="row">' + icon(imageOf(id), 24) + nameOf(id) + ' ×' + n + '</span>'
const flag = (locked) => (locked ? 'disabled' : '')
const empty = (txt) => info(txt)
const techLink = (t) => btn('open:tech', icon('chip', 20) + '研究' + techNames[t])
const cropKeys = Object.keys(crops)
const allTools = ['hoe', 'axe', 'pick', 'can']
const goodId = (s, id) => s.inv[id] > 0 && !id.startsWith('seed_') && !allTools.includes(id) && id !== 'rocket'
const directions = ['南 ↓', '东 →', '北 ↑', '西 ←']
function goalPanel(s) {
  const q = goals[s.quest],
    n = q ? Math.min(s.stats[q[2]] || 0, q[3]) : 0
  return q
    ? tile(
        pair('<h3>' + icon('book', 30) + q[0] + '</h3>' + coin(q[4])) +
          pair('<p>' + q[1] + '</p>' + amount(n, q[3])) +
          juice(n, q[3]) +
          '<p>' +
          q[5] +
          '</p>' +
          row(
            btn('claim', '领取奖励', 'primary', flag(n < q[3])) +
              link(['help', 'seed', 'help', 'market', 'map', 'breed', 'craft', 'market', 'map'][s.quest]),
          ),
      )
    : tile('<h3>' + icon('trophy') + '星际农场主</h3><p>全部目标已达成。星穗谷等着你继续扩建，每天都有新订单。</p>')
}
function costs(s, c) {
  return row(
    list(
      Object.entries(c).map(
        ([id, n]) => '<span class="row">' + icon(id, 22) + nameOf(id) + ' ' + amount(s.inv[id] || 0, n) + '</span>',
      ),
    ),
  )
}
function drawRecipes(s, id) {
  const [c, n, t = 0] = crafts[id]
  return tile(
    pair(
      '<h3>' +
        icon(id, 34) +
        nameOf(id) +
        ' ×' +
        n +
        '</h3>' +
        (t > s.tech ? techLink(t) : btn('make:' + id, '制作', 'primary', flag(!has(s, c)))),
    ) +
      (machines[id] ? '<p>' + machines[id].desc + '</p>' : '') +
      costs(s, c),
  )
}
export class Panels {
  constructor(app) {
    this.app = app
    this.el = get('overlay')
  }
  open(name, k) {
    this.name = name
    this.key = k
    this.tab = 0
    this.made = null
    this.choice = null
    this.parents = []
    this.parentId = this.app.s.seed
    if (name === 'breed' && this.app.s.bank[this.parentId].length < 2)
      this.parentId = cropKeys.find((id) => this.app.s.bank[id].length >= 2) || this.parentId
    this.el.hidden = false
    get('hud').inert = true
    this.app.input?.clear()
    this.app.fx.play('open')
    this.render(false)
  }
  close() {
    this.name = null
    this.el.hidden = true
    this.el.innerHTML = ''
    get('hud').inert = false
    this.app.save()
    this.app.input?.clear()
    this.app.hud.refresh()
  }
  render(keep = true) {
    const { s } = this.app,
      which = this.name
    if (!which) return
    let scroll = keep ? get('bodyPanel')?.scrollTop || 0 : 0
    const title = which === 'machine' ? nameOf(s.machines[this.key]?.id) : label[which]
    this.el.innerHTML = `<section class="panel" role="dialog" aria-modal="true" aria-labelledby="paneTitle"><header>${icon(pic[which], 32)}<h2 id="paneTitle">${title}</h2>${coin(s.money)}${btn('close', '×', 'close', 'aria-label="关闭"')}</header><div id="bodyPanel" class="panelBody"></div></section>`
    const b = get('bodyPanel')
    if (which === 'cloud')
      cloud(b, {
        toast: (t) => this.app.notify(t),
        get: () => structuredClone(s),
        load: (data) => this.app.load(data),
      })
    else if (which === 'pack')
      mountPacks(b, { toast: (t) => this.app.notify(t), refresh: () => this.app.applyPack() })
    else b.innerHTML = this.content(s, which)
    b.scrollTop = scroll
  }
  content(s, which) {
    const t = this.tab,
      selected = this.choice
    switch (which) {
      case 'home':
        return (
          tile(
            pair('<h3>' + icon('home', 32) + regions[s.planet] + ' · 第 ' + s.day + ' 天</h3>' + clock(s)) +
              '<p>天气' +
              { sun: '晴朗', cloud: '多云', rain: '有雨' }[weather(s)] +
              '　坐标 ' +
              Math.round(s.player.x) +
              '，' +
              Math.round(s.player.z) +
              '</p>' +
              pair('<b>农庄等级 ' + s.level + '</b>' + amount(s.xp, s.level * 65)) +
              juice(s.xp, s.level * 65),
          ) +
          tile(
            '<h3>' +
              icon('moon', 28) +
              '休息到清晨</h3><p>睡到 06:00，所有在田作物成熟。跨天后集市和订单会刷新，机器在休息时停工。</p>' +
              row(btn('sleep', '休息', 'primary') + btn('home', '返回出生点')),
          ) +
          row(link('map') + link('book') + link('settings') + link('help'))
        )
      case 'bag': {
        const ids = Object.keys(s.inv).filter(
          (id) =>
            s.inv[id] > 0 &&
            (!t ||
              [
                null,
                allTools.includes(id) || placeable(id),
                id.startsWith('seed_') || crops[id],
                !allTools.includes(id) && !placeable(id) && !id.startsWith('seed_') && !crops[id],
              ][t]),
        )
        const id = selected && ids.includes(selected) ? selected : null
        return (
          tabs(['全部', '工具与建造', '农作物', '材料'], t) +
          (id
            ? tile(
                pair(
                  '<h3>' +
                    icon(imageOf(id)) +
                    nameOf(id) +
                    ' ×' +
                    s.inv[id] +
                    '</h3>' +
                    row(
                      (allTools.includes(id) || placeable(id) || id.startsWith('seed_')
                        ? btn('use:' + id, '装备', 'primary')
                        : '') +
                        (goodId(s, id) ? btn('sellItem:' + id, '去出售') : id === 'rocket' ? link('map') : ''),
                    ),
                ) + (machines[id] ? '<p>' + machines[id].desc + '</p>' : ''),
              )
            : '<p>选中物品可装备或出售。新装备的物品会出现在快捷栏。</p>') +
          (ids.length
            ? grid(
                list(
                  ids.map((i) =>
                    btn(
                      'choice:' + i,
                      icon(imageOf(i), 34) + '<b>' + s.inv[i] + '</b>' + nameOf(i),
                      i === id ? 'active' : '',
                    ),
                  ),
                ),
              )
            : empty('这个分类还是空的。')) +
          row(link('seed') + link('market') + link('craft') + link('breed'))
        )
      }
      case 'seed':
        return (
          info('选择要播种的种子，再点击空田。优先使用最新培育的种子。') +
          list(
            cropKeys.map((id) => {
              const n = (s.inv[seedOf(id)] || 0) + s.strains[id].length
              return tile(
                pair(
                  '<span>' +
                    icon(id, 36) +
                    '<span class="stack"><b>' +
                    nameOf(id) +
                    ' ×' +
                    n +
                    '</b><small>' +
                    crops[id][2] +
                    ' 秒 · 优选 ' +
                    s.strains[id].length +
                    '</small></span></span>' +
                    row(
                      btn('buy:' + seedOf(id) + ':1', coin(cost(s, seedOf(id), true)) + ' 买 1 粒') +
                        btn('use:' + seedOf(id), s.seed === id ? '已选择' : '选用', 'primary', flag(n === 0)),
                    ),
                ),
              )
            }),
          ) +
          row(link('breed') + link('bag'))
        )
      case 'book':
        return (
          tabs(['农庄目标', '成就', '生产概况'], t) +
          (t === 0
            ? goalPanel(s) +
              '<h3>农场手册</h3>' +
              row(link('help') + link('breed') + link('tech') + link('map')) +
              info(
                '完成 ' +
                  s.quest +
                  ' / ' +
                  goals.length +
                  ' 项目标。收获、采集和交付订单会积累经验，升级奖励 40 星币。',
              )
            : t === 1
              ? list(
                  goals.map((q, i) =>
                    tile(
                      pair(
                        '<span>' +
                          icon(i < s.quest ? 'trophy' : i === s.quest ? 'star' : 'leaf', 26) +
                          q[0] +
                          '</span>' +
                          (i < s.quest ? '已达成' : amount(Math.min(s.stats[q[2]] || 0, q[3]), q[3])),
                      ) +
                        '<p>' +
                        q[1] +
                        '</p>',
                    ),
                  ),
                )
              : tile(
                  pair(
                    '<b>田地 ' +
                      Object.keys(s.plots).length +
                      ' 块</b>可收获 ' +
                      Object.values(s.plots).filter((p) => p.growth >= 1).length +
                      ' 株',
                  ) +
                    pair('<b>采收 ' + (s.stats.harvest || 0) + ' 株</b>杂交 ' + (s.stats.breed || 0) + ' 次') +
                    pair('<b>交付 ' + (s.stats.order || 0) + ' 单</b>售出 ' + (s.stats.sell || 0) + ' 件'),
                ) +
                '<h3>本星球设备</h3>' +
                list(
                  Object.entries(s.machines).map(([k, m]) =>
                    btn('machine:' + k, icon(m.id, 24) + nameOf(m.id) + '　(' + k + ')　' + m.status),
                  ),
                ))
        )
      case 'map':
        return (
          info(
            '当前位置　' +
              regions[s.planet] +
              '　X ' +
              Math.round(s.player.x) +
              '　Z ' +
              Math.round(s.player.z) +
              '。其他星球的设备会在你离开后暂停。',
          ) +
          list(
            regions.map((r, i) =>
              tile(
                pair(
                  '<h3>' +
                    icon(['home', 'leaf', 'crystal'][i], 36) +
                    r +
                    '</h3>' +
                    btn(
                      'travel:' + i,
                      i === s.planet ? '回出生点' : i === 0 ? '返回农庄' : '启航',
                      'primary',
                      flag(i !== 0 && !s.inv.rocket),
                    ),
                ) +
                  '<p>' +
                  [
                    '风车、集市和你的第一片麦田。出生点北侧有一条正在运行的炼铁生产线。',
                    '遍布樱树林的潮湿星球，适合采集木材和寻找星晶。',
                    '风沙形成了裸露的矿脉。在这里，平地上的采矿机也能开采星晶。',
                  ][i] +
                  '</p>',
              ),
            ),
          ) +
          (s.inv.rocket ? info('星际飞船已就绪，可自由往返。') : drawRecipes(s, 'rocket')) +
          row(link('craft') + link('tech'))
        )
      case 'market': {
        const sale = t === 0,
          all = Object.keys(items)
        const ids = sale
          ? all.filter((i) => goodId(s, i)).sort((a, b) => Number(!!crops[b]) - Number(!!crops[a]))
          : t === 1
            ? cropKeys.map(seedOf).concat(all.filter((i) => !machines[i] && items[i][1] && i !== 'rocket'))
            : Object.keys(machines)
        const id = selected && ids.includes(selected) ? selected : ids[0]
        return (
          tabs(['出售', '进货', '设备', '订单'], t) +
          (t === 3
            ? info('每个订单每天可交付一次，零点更新。') +
              list(
                orders(s).map((o, i) =>
                  tile(
                    pair('<h3>' + o.who + '</h3>' + coin(o.reward)) +
                      pair(
                        '<span>' +
                          icon(o.id, 32) +
                          nameOf(o.id) +
                          ' ' +
                          amount(s.inv[o.id] || 0, o.n) +
                          '</span>' +
                          btn(
                            'order:' + i,
                            o.done ? '已交付' : '交付',
                            'primary',
                            flag(o.done || s.inv[o.id] < o.n),
                          ),
                      ),
                  ),
                ),
              )
            : !id
              ? empty('背包里还没有可出售的货物。收获成熟的作物，再来看看。')
              : tile(
                  pair(
                    '<h3>' +
                      icon(imageOf(id), 32) +
                      nameOf(id) +
                      (hot(s, id) ? '<small class="tag">今日热卖</small>' : '') +
                      '</h3>' +
                      '<div class="row">' +
                      coin(cost(s, id, !sale)) +
                      ' / 件</div>',
                  ) +
                    (machines[id] ? '<p>' + machines[id].desc + '</p>' : '') +
                    row(
                      '<span class="inventory-count">库存 ' +
                        (s.inv[id] || 0) +
                        '</span>' +
                        (!sale && machines[id]?.tech > s.tech
                          ? techLink(machines[id].tech)
                          : list(
                              [...new Set([1, 5, sale ? s.inv[id] : 10])].map((n) =>
                                btn(
                                  (sale ? 'sell:' : 'buy:') + id + ':' + n,
                                  (sale ? '出售' : '买入') + ' ×' + n,
                                  n === 1 ? 'primary' : '',
                                  flag(sale ? s.inv[id] < n : s.money < n * cost(s, id, true)),
                                ),
                              ),
                            )),
                    ),
                ) +
                grid(
                  list(
                    ids.map((i) =>
                      btn(
                        'choice:' + i,
                        icon(imageOf(i), 32) +
                          (sale ? '<b>' + s.inv[i] + '</b>' : '') +
                          nameOf(i) +
                          coin(cost(s, i, !sale)),
                        i === id ? 'active' : '',
                      ),
                    ),
                  ),
                ) +
                '<p>每日热卖 · ' +
                nameOf(cropKeys.find((i) => hot(s, i))) +
                ' 售价提升 50%</p>')
        )
      }
      case 'craft': {
        const ids = Object.keys(crafts).filter((id) =>
          !t ? !machines[id] : t === 1 ? machines[id] && !machines[id].tech : machines[id]?.tech,
        )
        return (
          tabs(['手工制作', '基础设备', '进阶设备'], t) +
          row(link('tech') + link('bag') + link('help')) +
          list(
            ids.map(
              (i) =>
                drawRecipes(s, i) +
                (this.made === i ? row(btn('use:' + i, icon(i, 25) + '装备' + nameOf(i), 'primary')) : ''),
            ),
          )
        )
      }
      case 'tech':
        return (
          info('研究后可在工坊制作相应设备，也能在集市直接购买。') +
          list(
            techNames.slice(1).map((n, i) =>
              tile(
                pair(
                  '<h3>' +
                    icon(['gear', 'chip', 'reactor'][i], 30) +
                    n +
                    '</h3>' +
                    (s.tech > i
                      ? '已掌握'
                      : btn('research', coin([120, 260, 540][i]) + ' 研究', 'primary', flag(s.tech !== i))),
                ) +
                  '<p>' +
                  Object.keys(crafts)
                    .filter((id) => crafts[id][2] === i + 1)
                    .map(nameOf)
                    .join(' · ') +
                  '</p>',
              ),
            ),
          ) +
          row(link('craft') + link('market'))
        )
      case 'breed': {
        const id = this.parentId,
          bank = s.bank[id],
          ns = s.strains[id]
        return (
          row(list(cropKeys.map((i) => btn('crop:' + i, icon(i, 24) + nameOf(i), i === id ? 'active' : '')))) +
          info(
            '每次收获会留下一份亲本样本，保留最近 8 份。选择两个亲本，各随机传递每组中的一个基因。大写 A 丰产、B 早熟，两枚小写 c 可耐旱。',
          ) +
          (bank.length < 2
            ? empty('再收获 ' + (2 - bank.length) + ' 株' + nameOf(id) + '，就能选育新品种。')
            : grid(
                list(
                  bank.map((g, i) =>
                    btn(
                      'parent:' + i,
                      icon(id, 26) + '<strong>' + geneName(g) + '</strong><small>' + geneInfo(g) + '</small>',
                      this.parents.includes(i) ? 'active' : '',
                    ),
                  ),
                ),
              ) +
              row(
                btn('breed', coin(12) + ' 杂交选育 ×3', 'primary', flag(this.parents.length !== 2)) + link('seed'),
              )) +
          tile(
            '<h3>优选种子 ×' +
              ns.length +
              '</h3><p>' +
              (ns.length
                ? '待播种 · ' + geneName(ns[0]) + '　' + geneInfo(ns[0])
                : '选育后会优先播种，亲本可重复使用。') +
              '</p>',
          )
        )
      }
      case 'machine': {
        const m = s.machines[this.key],
          def = machines[m.id],
          input = accepts(m).filter((i) => s.inv[i] > 0)
        return (
          tile(
            '<p>' +
              def.desc +
              '</p><div id="process">' +
              this.status(m) +
              '</div>' +
              row(
                btn('take', '收取产物', 'primary') +
                  btn('takeAll', '取出全部') +
                  btn('turn', '朝' + directions[m.dir] + ' ↻'),
              ),
          ) +
          (recipes[m.id]
            ? tile(
                '<h3>加工配方</h3>' +
                  row(
                    btn('recipe:auto', '自动', m.recipe === 'auto' ? 'active' : '') +
                      list(
                        recipes[m.id].map((r) =>
                          btn(
                            'recipe:' + r.out,
                            icon(r.out, 19) + nameOf(r.out),
                            m.recipe === r.out ? 'active' : '',
                          ),
                        ),
                      ),
                  ) +
                  list(
                    recipes[m.id]
                      .filter((r) => m.recipe === 'auto' || r.out === m.recipe)
                      .map(
                        (r) =>
                          '<p>' +
                          Object.entries(r.input)
                            .map(([id, n]) => nameOf(id) + ' ×' + n)
                            .join(' ＋ ') +
                          ' → ' +
                          nameOf(r.out) +
                          ' ×' +
                          r.qty +
                          '　' +
                          r.time +
                          ' 秒</p>',
                      ),
                  ),
              )
            : '') +
          (accepts(m).length
            ? tile(
                '<h3>放入物品</h3>' +
                  (input.length
                    ? row(list(input.map((i) => btn('feed:' + i, icon(i, 23) + nameOf(i) + ' ×' + s.inv[i]))))
                    : '<p>背包里没有可放入的物品。</p>'),
              )
            : '') +
          row(link('book') + btn('dismantle', '拆除并回收', 'danger'))
        )
      }
      case 'settings':
        return (
          tile(
            pair(
              '<h3>画面质量</h3>' +
                row(
                  list(
                    ['auto', 'high', 'low'].map((q, i) =>
                      btn('quality:' + q, ['自适应', '精细', '省电'][i], q === s.settings.quality ? 'active' : ''),
                    ),
                  ),
                ),
            ) +
              pair(
                '<b>音量</b><input aria-label="音量" id="volume" type="range" min="0" max="100" value="' +
                  Math.round(s.settings.volume * 100) +
                  '">',
              ) +
              list(
                [
                  ['music', '背景音乐'],
                  ['motion', '环境动效'],
                  ['showQuest', '目标提示'],
                ].map(([id, txt]) =>
                  pair(
                    '<b>' +
                      txt +
                      '</b>' +
                      btn('toggle:' + id, s.settings[id] ? '开启' : '关闭', s.settings[id] ? 'active' : ''),
                  ),
                ),
              ),
          ) +
          tile(
            '<h3>进度管理</h3><p>每 12 秒自动保存到当前浏览器。导入和读取前，会在本机保留上一份进度。</p>' +
              row(
                btn('save', '保存', 'primary') +
                  btn('export', '导出') +
                  btn('import', '导入') +
                  link('cloud') +
                  btn('backup', '恢复备份'),
              ) +
              '<input id="saveInput" type="file" accept=".json" hidden>',
          ) +
          row(
            link('help') + link('home') + link('pack') + btn('view', '切换视角') + btn('new', '新建农庄', 'danger'),
          ) +
          '<p>发条农庄 · 星穗谷　v2.0.0</p>'
        )
      case 'help':
        return (
          tabs(['开始种田', '操作', '自动化', '育种与探索'], t) +
          [
            tile(
              '<h3>' +
                icon('wheat') +
                '第一天</h3><p>点金色麦穗收割，在留下的空田上再点一次播种。点击生长中的作物可浇水。成熟作物不会枯萎。</p><p>在草地用锄头开垦，种子袋连续点两次可更换品种。深色的土壤表示湿润，雨天自动补水。</p>',
            ) +
              tile(
                '<h3>' +
                  icon('coin') +
                  '农场收入</h3><p>点击红白遮阳棚或右上角集市卖货。先看订单，再卖余粮。别忘了在手记里领取奖励！</p>',
              ) +
              row(link('seed') + link('market') + link('book')),
            tile(
              '<h3>键鼠与触摸</h3><p>WASD 或左侧摇杆移动，空格跳跃，Shift 奔跑。拖动画面或按 Q / E 旋转，滚轮或双指缩放。V 切换跟随、俯视、第一人称。</p><p>点击地块直接操作，F 或互动键处理附近目标。1–8 选择工具，R 转动待放置设备，右键或矿镐回收。点树木和石块获取材料。被困时，点击左上角时间返回出生点。</p><p>Tab 背包　T 工坊　M 集市　J 手记　U 研究　G 星图　B 育种　Esc 返回或暂停。</p>',
            ) + row(link('home') + link('map')),
            tile(
              '<h3>' +
                icon('factory') +
                '从矿石到铁锭</h3><p>集市前的生产线会自动运转，点击最右端的木箱领取铁锭。太阳能板紧靠矿机即可通电，传送带也能导电，夜间用电池或锅炉补足电力。</p><p>在背包中装备机器，点空地放置。沿矿机的输出方向排列传送带、熔炉、传送带和木箱。点击设备调整朝向或指定加工配方。</p><p>给洒水器和收割机通电后，它们会照料周围两格内的农田。自动收割时原地补种，产物从设备前方输出。</p>',
            ) + row(link('craft') + link('tech')),
            tile(
              '<h3>星际计划</h3><p>收割同种作物两株后，在育种室选择两个亲本。每个基因随机继承两者各一半，优先保留显性丰产、早熟和隐性耐旱的亲本。</p><p>完成三阶研究后，备齐钢板、齿轮、芯片和星晶，在工坊造出星际飞船。打开星图去探索新的星球。</p>',
            ) + row(link('breed') + link('map') + link('tech')),
          ][t]
        )
    }
  }
  status(m) {
    const content = (obj) =>
      row(
        list(
          Object.entries(obj)
            .filter(([, n]) => n)
            .map(([id, n]) => resource(id, n)),
        ),
      )
    return (
      pair(
        '<b>' +
          m.status +
          '</b><span>' +
          icon('energy', 18) +
          m.net.supply.toFixed(1) +
          ' / ' +
          m.net.demand.toFixed(1) +
          ' kW 供需</span>',
      ) +
      juice(m.progress, 1) +
      (m.net.capacity ? '<p>电池储能 ' + Math.round(m.net.storage) + ' / ' + m.net.capacity + ' kJ</p>' : '') +
      content(m.input) +
      content(m.output)
    )
  }
  handle(cmd, id, n) {
    const a = this.app,
      { s, farm: f } = a,
      m = s.machines[this.key]
    switch (cmd) {
      case 'close':
        return this.close()
      case 'open':
        return this.open(id)
      case 'tab':
        this.tab = +id
        this.choice = null
        return this.render(false)
      case 'choice':
        this.choice = id
        return this.render(false)
      case 'slot':
        return a.hud.select(+id, true)
      case 'view':
        if (this.name) this.close()
        return a.cameraMode()
      case 'interact':
        return a.input.interact()
      case 'jump':
        a.input.jump = true
        return
      case 'rotate':
        s.dir = (s.dir + 1) % 4
        a.hud.refresh(true)
        return
      case 'use':
        return a.hud.equip(id)
      case 'sellItem':
        this.open('market')
        this.choice = id
        break
      case 'sell':
      case 'buy':
        f.trade(id, +n, cmd === 'buy')
        break
      case 'order':
        f.order(+id)
        break
      case 'make':
        if (f.craft(id) && placeable(id)) this.made = id
        break
      case 'sleep':
        f.sleep()
        return this.close()
      case 'home':
      case 'travel':
        if (f.travel(cmd === 'home' ? s.planet : +id)) {
          a.resetCamera()
          this.close()
        }
        return
      case 'claim':
        f.claim()
        break
      case 'research':
        f.research()
        break
      case 'machine':
        return this.open('machine', id)
      case 'turn':
        m.dir = (m.dir + 1) % 4
        a.view.dirty(this.key)
        break
      case 'recipe':
        m.recipe = id
        m.progress = 0
        delete m.current
        break
      case 'take':
      case 'takeAll': {
        const count = take(m, s.inv, cmd === 'takeAll')
        a.notify(count ? '已取出 ' + count + ' 件' : '暂时没有可取的物品', count ? 'harvest' : 'click')
        break
      }
      case 'feed':
        a.notify(feed(m, s.inv, id, 1) ? '放入 ' + nameOf(id) : '没有剩余空间', 'click')
        break
      case 'dismantle':
        f.act(m.x, m.z, 'pick')
        return this.close()
      case 'crop':
        this.parentId = id
        this.parents = []
        break
      case 'parent':
        if (this.parents.includes(+id)) this.parents = this.parents.filter((i) => i !== +id)
        else {
          if (this.parents.length === 2) this.parents.shift()
          this.parents.push(+id)
        }
        break
      case 'breed':
        if (f.breed(this.parentId, ...this.parents)) {
          this.parents = []
        }
        break
      case 'toggle':
        s.settings[id] = !s.settings[id]
        a.configure()
        break
      case 'quality':
        s.settings.quality = id
        a.configure()
        break
      case 'save':
        if (a.save()) a.notify('已保存到本机', 'reward')
        return
      case 'export':
        return a.download()
      case 'import':
        return get('saveInput').click()
      case 'backup':
      case 'new':
        return a.replace(cmd)
      default:
        return
    }
    this.render()
  }
}
