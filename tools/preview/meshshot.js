const { chromium } = require('playwright');
const http = require('http'), fs = require('fs'), path = require('path');
const types={'.js':'text/javascript','.json':'application/json','.glb':'model/gltf-binary','.html':'text/html'};
const srv = http.createServer((q,r)=>{const f=path.join(__dirname, decodeURIComponent(q.url.split('?')[0]).replace(/^\//,'')); fs.readFile(f,(e,d)=>{if(e){r.writeHead(404);r.end();return;} r.writeHead(200,{'Content-Type':types[path.extname(f)]||'text/plain'}); r.end(d);});}).listen(8766);
(async()=>{
  const b = await chromium.launch({args:['--use-angle=swiftshader','--enable-unsafe-swiftshader']});
  const p = await b.newPage({viewport:{width:1400,height:900},deviceScaleFactor:2});
  p.on('pageerror',e=>console.log('err',e.message)); p.on('console',m=>{if(m.type()==='error')console.log('console',m.text())});
  for (const a of process.argv.slice(2)) { const [name,only]=a.split('=');
    await p.goto(`http://localhost:8766/mesh.html${only?'?only='+only:''}`); await p.waitForFunction('window.DONE===true',{timeout:120000});
    await p.screenshot({path:`/tmp/render/mesh_${name}.png`}); console.log('ok',name);
  }
  await b.close(); srv.close();
})();
