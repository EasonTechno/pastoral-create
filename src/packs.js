// Optional local overrides. This module has no dependency on the game or save data.
const storageKey = 'pastoral-create.pack.v1';
const maxFile = 2 * 1024 * 1024;
const crops = {wheat:'小麦', carrot:'胡萝卜', potato:'土豆', beet:'甜菜', pumpkin:'南瓜', berry:'星莓'};
const items = {
  ...crops, hoe:'铜锄', can:'洒水壶', axe:'伐木斧', pick:'矿镐', hand:'空手',
  wood:'原木', stone:'岩石', coal:'煤炭', ore:'铁矿石', iron:'铁锭', copper:'赤铜', gear:'齿轮',
  crystal:'星晶', plate:'钢板', chip:'芯片', glass:'玻璃', sand:'细沙', brick:'红砖', plank:'木板',
  flour:'面粉', bread:'麦香面包', grass:'草方块', fence:'木篱笆', rocket:'星际飞船',
  miner:'采矿机', furnace:'熔炉', belt:'传送带', chest:'木箱', solar:'太阳能板', cable:'电缆',
  boiler:'蒸汽锅炉', lamp:'路灯', assembler:'组装机', smelter:'炼铁炉', ironBox:'铁箱',
  generator:'发电机', sprinkler:'洒水器', deepMiner:'深层采矿机', fastBelt:'高速传送带',
  compressor:'压缩机', refinery:'精炼机', foundry:'铸造厂', battery:'蓄电池', harvester:'收割机', reactor:'水晶反应堆'
};
const sample = {
  colors:{grass:'#9fca79', foliage:'#5fa97d', path:'#f3c592', sand:'#efdaa9', soil:'#b47656', water:'#58c6d9', wood:'#9b5c3c'},
  crops:{wheat:{name:'晨光麦', price:12, seconds:45, yield:3}}
};
const blank = () => ({colors:{}, crops:{}, icons:{}});
const prefix = 'data:image/png;base64,';
function requireValid(ok) { if (!ok) throw new Error('invalid pack'); }
function fields(value, allowed) {
  requireValid(value && typeof value === 'object' && !Array.isArray(value));
  const entries = Object.entries(value);
  requireValid(entries.every(([key]) => Object.hasOwn(allowed,key)));
  return entries;
}

// Reject oversized rasters before invoking the image decoder. Only small, static
// PNG data may reach the renderer, including on a synchronous load from storage.
function png(bytes,limit) {
  const v = new DataView(bytes.buffer,bytes.byteOffset,bytes.byteLength);
  requireValid(v.getUint32(0)===0x89504e47 && v.getUint32(4)===0x0d0a1a0a &&
    v.getUint32(8)===13 && v.getUint32(12)===0x49484452);
  const w = v.getUint32(16), h = v.getUint32(20);
  requireValid(w && h && w<=limit && h<=limit);
  let pixels = false;
  for (let i=33; i+12<=bytes.length; i+=v.getUint32(i)+12) {
    const type = v.getUint32(i+4);
    requireValid(type!==0x6163544c); // acTL
    if (type===0x49444154) pixels = true; // IDAT
    if (type===0x49454e44 && pixels && i+12===bytes.length && !v.getUint32(i)) return bytes;
  }
  throw new Error('invalid PNG');
}
function iconBytes(url) {
  requireValid(typeof url==='string' && url.length<=32768 && url.startsWith(prefix));
  const data = url.slice(prefix.length);
  requireValid(/^[A-Za-z0-9+/]+={0,2}$/.test(data));
  return png(Uint8Array.from(atob(data), c=>c.charCodeAt(0)),64);
}
async function raster(bytes) {
  const img = await createImageBitmap(new Blob([png(bytes,2048)],{type:'image/png'}));
  try {
    const canvas = document.createElement('canvas');
    const scale = Math.min(1,64/Math.max(img.width,img.height));
    canvas.width = Math.max(1,Math.round(img.width*scale));
    canvas.height = Math.max(1,Math.round(img.height*scale));
    const ctx = canvas.getContext('2d');
    ctx.imageSmoothingEnabled = false;
    ctx.drawImage(img,0,0,canvas.width,canvas.height);
    return canvas.toDataURL('image/png');
  } finally { img.close(); }
}

function parse(text) {
  requireValid(text.length<=maxFile);
  const source = JSON.parse(text);
  const pack = blank();
  fields(source,{version:1,...pack});
  requireValid(source.version===undefined || source.version===1);
  const {colors={},crops:edits={},icons={}} = source;
  for (const [id,value] of fields(colors,sample.colors)) {
    requireValid(typeof value==='string' && /^#[0-9a-f]{6}$/i.test(value));
    pack.colors[id] = value;
  }
  const limits = {name:16,price:9999,seconds:86400,yield:100};
  for (const [id,spec] of fields(edits,crops)) {
    for (const [key,value] of fields(spec,limits)) {
      requireValid(key==='name' ?
        typeof value==='string' && value.trim() && /^[\p{L}\p{N} ·_-]{1,16}$/u.test(value) :
        Number.isInteger(value) && value>0 && value<=limits[key]);
      (pack.crops[id] ??= {})[key] = key==='name' ? value.trim() : value;
    }
  }
  for (const [id,value] of fields(icons,items)) {
    iconBytes(value);
    pack.icons[id] = value;
  }
  return pack;
}
export function readPack() {
  try { return parse(localStorage.getItem(storageKey) || '{}'); }
  catch { return blank(); }
}
function download(name,pack) {
  const json = JSON.stringify({version:1,...pack},null,2);
  const url = URL.createObjectURL(new Blob([json],{type:'application/json'}));
  const a = document.createElement('a');
  a.href = url; a.download = name+'.pcmod'; a.click();
  setTimeout(()=>URL.revokeObjectURL(url),1000);
}

export function mountPacks(root,{toast,refresh}) {
  root.innerHTML = `
    <div style="display:grid;gap:12px">
      <section class="tile" style="display:grid;gap:8px">
        <div class="row"><strong>本地扩展包</strong><span class="muted" data-count></span></div>
        <div class="muted">导入会替换当前扩展包，仅在本机生效。更换扩展包不会重置农庄。</div>
        <div class="row" style="flex-wrap:wrap">
          <button type="button" class="primary" data-open>导入 .pcmod</button>
          <input type="file" hidden accept=".pcmod,.json,application/json" aria-label="选择扩展包">
          <button type="button" data-save>导出当前包</button>
          <button type="button" data-example>下载示例</button>
          <button type="button" data-reset>恢复默认</button>
        </div>
        <details class="muted">
          <summary style="cursor:pointer">如何编辑示例</summary>
          用文本编辑器打开示例，保留想修改的字段。colors 依次对应草地、树叶、小径、沙地、泥土、水面、树干，颜色使用 #RRGGBB。<br>
          crops 可选 ${Object.entries(crops).map(([id,label])=>label+' '+id).join('、')}。name 最多 16 个字符，price 为基础售价（1–9999），seconds 为生长秒数（1–86400），yield 为基础产量（1–100）。请填写整数。<br>
          存为 UTF-8 编码的 JSON 文件再导入。文件上限 2 MB，仅接受数据和 PNG 图标。
        </details>
      </section>
      <section class="tile" style="display:grid;gap:8px">
        <strong>物品图标</strong>
        <div class="row" style="flex-wrap:wrap">
          <select aria-label="选择物品" style="max-width:100%"></select>
          <img alt="当前图标" width="32" height="32" hidden style="image-rendering:pixelated;object-fit:contain">
          <button type="button" data-image>选择 PNG</button>
          <input type="file" hidden accept=".png,image/png" aria-label="选择 PNG 图标">
          <button type="button" data-remove>还原图标</button>
        </div>
        <div class="muted">每次替换一件物品的图标。静态 PNG 最大 2 MB、2048 × 2048 像素，按比例缩至 64 × 64 像素以内。</div>
      </section>
      <div class="muted" role="status"></div>
    </div>`;
  const panel = root.firstElementChild;
  const get = selector=>panel.querySelector(selector);
  const [file,image] = panel.querySelectorAll('input');
  const select = get('select'), preview = get('img'), status = get('[role=status]');
  const button = key=>get('[data-'+key+']');
  let pack = readPack();
  function show() {
    const id = select.value || 'wheat';
    const selected = pack.icons[id];
    select.replaceChildren(...Object.entries(items).map(([key,label])=>
      new Option((pack.icons[key]?'• ':'')+(pack.crops[key]?.name || label)+' · '+key,key)));
    select.value = id;
    button('remove').disabled = preview.hidden = !selected;
    if (selected) preview.src = selected;
    else preview.removeAttribute('src');
    const [a,b,c] = [pack.colors,pack.crops,pack.icons].map(set=>Object.keys(set).length);
    button('reset').disabled = button('save').disabled = !a && !b && !c;
    get('[data-count]').textContent = a+b+c ? `${a} 种颜色 · ${b} 种作物 · ${c} 个图标` : '默认外观与数值';
  }
  function apply(next,message) {
    try {
      if (next) localStorage.setItem(storageKey,JSON.stringify({version:1,...next}));
      else localStorage.removeItem(storageKey);
    } catch {
      status.textContent = '无法保存，请检查浏览器的本地存储权限和可用空间。';
      return;
    }
    pack = next || blank();
    show();
    status.textContent = message;
    refresh();
    toast(message);
  }
  async function load(input) {
    const picked = input.files[0], id = select.value;
    if (!picked) return;
    input.value = '';
    const controls = panel.querySelectorAll('button,select,input');
    controls.forEach(c=>c.disabled=true);
    status.textContent = '正在检查文件…';
    let next;
    try {
      requireValid(picked.size && picked.size<=maxFile);
      if (input===image) {
        const url = await raster(new Uint8Array(await picked.arrayBuffer()));
        next = {...pack,icons:{...pack.icons,[id]:url}};
      } else {
        next = parse(await picked.text());
        requireValid(Object.values(next).some(section=>Object.keys(section).length));
        for (const key of Object.keys(next.icons)) next.icons[key] = await raster(iconBytes(next.icons[key]));
      }
    } catch {
      status.textContent = input===image ? '图标无效，请选择符合大小要求的静态 PNG。' : '导入失败，请对照示例检查字段、数值范围和图标。原配置已保留。';
      return;
    } finally {
      controls.forEach(c=>c.disabled=false);
      show();
    }
    if (next && root.firstElementChild===panel) apply(next,input===image?'已更新物品图标':'扩展包已生效');
  }
  select.onchange = show;
  button('open').onclick = ()=>file.click();
  button('image').onclick = ()=>image.click();
  file.onchange = ()=>load(file);
  image.onchange = ()=>load(image);
  button('example').onclick = ()=>download('晨光农庄示例',sample);
  button('save').onclick = ()=>download('我的农庄',pack);
  button('reset').onclick = ()=>apply(null,'已恢复默认外观与作物数值');
  button('remove').onclick = ()=>{
    const icons = {...pack.icons};
    delete icons[select.value];
    apply({...pack,icons},'已还原物品图标');
  };
  show();
}
