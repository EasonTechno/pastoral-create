// Optional distribution step. The multi-file game and server have no npm dependencies.
// Run with esbuild 0.28.2 installed locally. The release file includes its license.
import { createRequire } from 'node:module'
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs'
import { fileURLToPath } from 'node:url'
import { resolve } from 'node:path'

const { buildSync } = createRequire(import.meta.url)('esbuild')
const root = fileURLToPath(new URL('../', import.meta.url))
const read = name => readFileSync(resolve(root, name), 'utf8')
const js = buildSync({
  absWorkingDir: root,
  entryPoints: ['src/main.js'],
  bundle: true,
  platform: 'browser',
  format: 'iife',
  target: ['chrome102', 'safari16', 'firefox111'],
  minify: true,
  charset: 'utf8',
  legalComments: 'inline',
  write: false,
}).outputFiles[0].text
const html = read('index.html')
  .replace('<link rel="apple-touch-icon" href="./icon-180.png">', '')
  .replace('<link rel="manifest" href="./manifest.webmanifest">', '')
  .replace('./icon.svg', 'data:image/svg+xml;base64,' + Buffer.from(read('icon.svg')).toString('base64'))
  .replace('<link rel="stylesheet" href="./style.css">', () => '<style>' + read('style.css') + '</style>')
  .replace('<script type="module" src="./src/main.js"></script>', () =>
    '<script>' + js.replace(/<\/script/ig, '<\\/script') + '</script>\n<!--' + read('vendor/THREE-LICENSE.txt') + '-->')
if (/<script[^>]* src=|<link[^>]* href="\.\//i.test(html)) throw new Error('Missing standalone asset')
mkdirSync(resolve(root, 'play'), {recursive: true})
writeFileSync(resolve(root, 'play/Pastoral-Create-v2.html'), html)
