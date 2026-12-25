import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import { resolve, extname, sep } from 'node:path';
import { spawn } from 'node:child_process';

const root = fileURLToPath(new URL('./build/web/', import.meta.url));
const port = 4179;
const home = 'http://127.0.0.1:' + port;
const types = {
  '.html': 'text/html; charset=utf-8', '.js': 'text/javascript',
  '.wasm': 'application/wasm', '.json': 'application/json', '.svg': 'image/svg+xml',
  '.png': 'image/png', '.ttf': 'font/ttf', '.otf': 'font/otf', '.css': 'text/css',
  '.woff2': 'font/woff2',
};
function openBrowser(){
  if (process.argv.includes('--abrir') && process.platform === 'win32') {
    spawn('explorer.exe', [home + '/'], {windowsHide:true, detached:true, stdio:'ignore'}).unref();
  }
}
const server = createServer(async (req,res) => {
  try {
    if (req.headers.host !== '127.0.0.1:' + port || !['GET','HEAD'].includes(req.method)) throw Error();
    const path = decodeURIComponent(new URL(req.url, home).pathname);
    const target = resolve(root, '.' + (path === '/' ? '/index.html' : path));
    if (!target.startsWith(root) || target.slice(root.length).split(sep).some(p=>p.startsWith('.'))) throw Error();
    const body = await readFile(target);
    res.writeHead(200, {
      'Content-Type': types[extname(target)] || 'application/octet-stream',
      'Cache-Control': 'no-cache', 'X-Content-Type-Options': 'nosniff',
      'X-Frame-Options': 'DENY', 'X-App':'EletroDimensiona',
    });
    res.end(body);
  } catch {
    res.writeHead(404).end();
  }
});
server.on('error', async error=>{
  if (error.code==='EADDRINUSE' && (await fetch(home,{method:'HEAD'})).headers.get('X-App')==='EletroDimensiona') return openBrowser();
  throw error;
});
server.listen(port,'127.0.0.1',()=>{console.log('EletroDimensiona ' + home + '/');openBrowser()});
