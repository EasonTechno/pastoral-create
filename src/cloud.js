// Cloud storage is opt-in. Opening this panel only reads the account and slots.
const slotNumbers = [1, 2, 3];

async function request(path, method = 'GET', data) {
  const abort = new AbortController();
  const timeout = setTimeout(() => abort.abort(), 12000);
  try {
    const response = await fetch('/api/' + path, {
      method, credentials: 'same-origin', cache: 'no-store', signal: abort.signal,
      headers: data === undefined ? {} : {'Content-Type': 'application/json'},
      body: data === undefined ? undefined : JSON.stringify(data)
    });
    const result = await response.json();
    if (!result || typeof result !== 'object') throw new Error('offline');
    if (!response.ok) {
      throw Object.assign(new Error(result.error || 'server'), {status: response.status});
    }
    return result;
  } catch (error) {
    if (error.status) throw error;
    throw new Error('offline');
  } finally {
    clearTimeout(timeout);
  }
}

function description(data) {
  const value = key => Number.isFinite(data[key]) ? data[key].toLocaleString('zh-CN') : '—';
  return '第 ' + value('day') + ' 天 · 等级 ' + value('level') + ' · ' + value('money') + ' 金币';
}

function validSlot(slot) {
  if (!Number.isSafeInteger(slot.rev) || slot.rev < 0 ||
      !(slot.data === null ||
        slot.rev > 0 && slot.data && typeof slot.data === 'object' && !Array.isArray(slot.data))) {
    throw new Error('bad_slot');
  }
  return slot;
}

export function cloud(root, api) {
  root.innerHTML = `
    <section style="display:grid;gap:10px">
      <div class="row"><strong>云端存档</strong><span class="muted"></span></div>
      <div role="status" aria-live="polite" class="muted"></div>
      <div style="display:grid;gap:10px"></div>
    </section>`;
  const panel = root.firstElementChild;
  const [header, status, body] = panel.children;
  const identity = header.querySelector('span');
  const connected = root.isConnected;
  const active = () => root.firstElementChild === panel && (!connected || root.isConnected);
  let username = '', busy = false;

  function element(tag, className, text) {
    const node = document.createElement(tag);
    if (className) node.className = className;
    if (text) node.textContent = text;
    return node;
  }
  function button(text, action, className) {
    const node = element('button', className, text);
    node.type = 'button';
    node.onclick = () => { if (!busy) action(); };
    return node;
  }
  function lock(value) {
    busy = value;
    panel.setAttribute('aria-busy', String(value));
    panel.querySelectorAll('button,input').forEach(node => { node.disabled = value; });
  }
  function notice(text) {
    status.textContent = text;
    status.hidden = !text;
  }
  function offline() {
    identity.textContent = '离线';
    notice('云端服务不可用，本地存档仍可使用。请在游戏目录运行 npm start，再打开终端显示的网址。');
    body.replaceChildren();
    if (location.protocol !== 'file:') body.append(button('重新连接', connect));
  }
  async function run(message, task) {
    if (busy || !active()) return;
    lock(true);
    notice(message);
    try {
      await task();
    } catch (err) {
      if (!active()) return;
      if (err.message === 'offline' || err.status === 404 || err.status === 405 || err.status >= 500) {
        offline();
      } else if (err.status === 401 && username) {
        signedOut('登录已失效，请重新登录。');
      } else if (err.status === 401) {
        notice('用户名或密码不正确，请重试。');
      } else if (err.status === 403) {
        notice('当前网址无法访问云端存档，请使用游戏服务器提供的网址。');
      } else if (err.status === 429) {
        notice('操作过于频繁，请稍后重试。');
      } else if (err.status === 413) {
        notice('三个存档的总容量上限为 10 MB。上传失败，请保留本地存档。');
      } else if (err.status === 409) {
        notice('这个用户名已被使用，请登录或换一个名字。');
      } else if (err.message === 'bad_slot') {
        notice('云端存档格式有误，本地进度未变。请刷新后重试。');
      } else if (err.message === 'bad_load') {
        notice('无法读取这份存档，请检查游戏版本。');
      } else {
        notice('操作失败，请检查输入或稍后重试。');
      }
    } finally {
      lock(false);
    }
  }

  function signedOut(message = '') {
    username = '';
    identity.textContent = '未登录';
    notice(message);
    body.innerHTML = `
      <form style="display:grid;gap:10px">
        <div class="muted">登录后可手动上传、读取三个云端存档。注册和登录都不会更改本地进度。</div>
        <label>用户名
          <input name="username" autocomplete="username" autocapitalize="none" spellcheck="false"
            style="display:block;width:100%;box-sizing:border-box" placeholder="2–24 个字母、汉字、数字、_ 或 -" required>
        </label>
        <label>密码
          <input name="password" type="password" autocomplete="current-password"
            style="display:block;width:100%;box-sizing:border-box" placeholder="8–128 个字符" required>
        </label>
        <div class="row">
          <button type="submit" value="login" class="primary">登录</button>
          <button type="submit" value="register">注册新账号</button>
        </div>
      </form>`;
    const form = body.firstElementChild;
    form.onsubmit = event => {
      event.preventDefault();
      const name = form.elements.username.value.normalize('NFKC').trim();
      const password = form.elements.password.value;
      if (!/^[\p{L}\p{N}_-]{2,24}$/u.test(name)) {
        notice('用户名需为 2–24 个字符，仅支持文字、数字、下划线和短横线。');
        return;
      }
      if ([...password].length < 8 || [...password].length > 128) {
        notice('密码长度需为 8–128 个字符。');
        return;
      }
      const register = event.submitter?.value === 'register';
      run(register ? '正在注册…' : '正在登录…', async () => {
        const {user} = await request(register ? 'register' : 'login', 'POST', {username: name, password});
        if (!active()) return;
        form.elements.password.value = '';
        if (!user?.username) return signedOut('请使用新账号登录。');
        await showAccount(user);
      });
    };
  }

  async function showAccount(user, message = '') {
    if (!user?.username) return signedOut(message);
    username = user.username;
    identity.textContent = username;
    identity.style.overflowWrap = 'anywhere';
    const tools = element('div', 'row');
    tools.append(button('刷新存档', connect), button('退出登录', () =>
      run('正在退出…', async () => {
        await request('logout', 'POST', {});
        if (active()) signedOut('已退出登录，本地存档已保留。');
      })));
    const list = element('div');
    list.style.cssText = 'display:grid;gap:8px';
    body.replaceChildren(element('div', 'muted', '只有点击上传才会保存到云端。读取前请先备份重要的本地进度。'), tools, list);
    lock(true);
    notice('正在获取存档…');
    const slots = await Promise.all(slotNumbers.map(n => request('saves/' + n).then(validSlot)));
    if (!active()) return;
    slots.forEach((slot, i) => {
      const tile = element('div', 'tile');
      tile.style.cssText = 'display:grid;gap:8px';
      list.append(tile);
      drawSlot(tile, slotNumbers[i], slot);
    });
    notice(message);
  }

  function drawSlot(tile, n, slot, confirm = '') {
    const heading = element('div', 'row');
    heading.append(element('strong', '', '存档 ' + n),
      element('span', 'muted', slot.data ? description(slot.data) : '空档位'));
    const actions = element('div', 'row');
    tile.replaceChildren(heading);
    if (confirm) {
      const upload = confirm === 'upload';
      tile.append(element('div', '', upload ?
        '用当前进度覆盖这份云端存档？原存档将无法恢复。' :
        '用这份云端存档替换本地进度？未备份的本地进度将丢失。'));
      actions.append(button(upload ? '确认覆盖' : '确认读取',
        () => transfer(tile, n, slot, upload), 'danger'),
        button('取消', () => drawSlot(tile, n, slot)));
    } else {
      actions.append(button('上传当前进度', () => slot.data ?
        drawSlot(tile, n, slot, 'upload') : transfer(tile, n, slot, true), 'primary'));
      if (slot.data) actions.append(button('读取', () => drawSlot(tile, n, slot, 'load')));
    }
    tile.append(actions);
  }

  function transfer(tile, n, slot, upload) {
    run(upload ? '正在上传…' : '正在读取…', async () => {
      // Another tab can change both the session and the slot while this panel is open.
      const {user} = await request('me');
      if (!active()) return;
      if (user?.username !== username) return showAccount(user, '登录账号已变化，本次操作已取消。');
      const path = 'saves/' + n;
      let current, conflict = false;
      if (upload) {
        try {
          current = validSlot(await request(path, 'PUT', {rev: slot.rev, data: api.get()}));
        } catch (err) {
          if (err.status !== 409) throw err;
          conflict = true;
        }
      }
      if (!upload || conflict) {
        current = validSlot(await request(path));
        conflict ||= current.rev !== slot.rev;
      }
      if (!active()) return;
      drawSlot(tile, n, current);
      if (conflict) {
        notice('云端存档 ' + n + ' 已在别处更新。本次操作已取消，请核对新进度。');
        return;
      }
      if (!upload) {
        try {
          await api.load(current.data);
        } catch {
          throw new Error('bad_load');
        }
      }
      const message = (upload ? '已上传至云端存档 ' : '已读取云端存档 ') + n;
      notice(message);
      api.toast(message);
    });
  }

  function connect() {
    run('正在连接云端…', async () => {
      const {user} = await request('me');
      if (active()) await showAccount(user);
    });
  }
  if (location.protocol === 'file:') offline();
  else connect();
}
