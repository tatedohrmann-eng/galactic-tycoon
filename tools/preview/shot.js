const { chromium } = require('playwright');
const http = require('http'), fs = require('fs'), path = require('path');
const srv = http.createServer((q,r)=>{const f=path.join(__dirname, decodeURIComponent(q.url.split('?')[0]).replace(/^\//,'')||'index.html'); fs.readFile(f,(e,d)=>{if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'Content-Type':f.endsWith('.js')?'text/javascript':f.endsWith('.json')?'application/json':'text/html'}); r.end(d);});}).listen(8765);
(async()=>{
  const b = await chromium.launch({args:['--use-angle=swiftshader','--enable-unsafe-swiftshader']});
  const p = await b.newPage({viewport:{width:1400,height:800},deviceScaleFactor:2});
  p.on('console',m=>console.log('console',m.text())); p.on('pageerror',e=>console.log('err',e.message));
  for (const v of process.argv.slice(2)) {
    await p.goto(`http://localhost:8765/index.html?view=${v}`); await p.waitForFunction('window.done===true',{timeout:60000});
    await p.screenshot({path:`/tmp/render/out_${v}.png`}); console.log('ok',v);
  }
  await b.close(); srv.close();
})();
