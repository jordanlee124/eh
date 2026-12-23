// Plays the same universes here and in a browser, and fails if any differ. Run web/build.sh first.
const {chromium}=require('playwright'),http=require('http'),fs=require('fs'),path=require('path'),{execFileSync}=require('child_process');
const root=path.join(__dirname,'..','out'),types={'.html':'text/html','.js':'text/javascript','.wasm':'application/wasm'};
const digests=text=>text.split('\n').filter(l=>l.startsWith('digest'));
(async()=>{
  const native=digests(execFileSync('godot',['--headless','--path',path.join(__dirname,'..'),'--','--digest'],{encoding:'utf8'}));
  const server=http.createServer((q,r)=>{const f=path.join(root,path.normalize(q.url==='/'?'/index.html':q.url));fs.readFile(f,(e,d)=>{r.writeHead(e?404:200,{'content-type':types[path.extname(f)]||'application/octet-stream'});r.end(d)})}).listen(0);
  const browser=await chromium.launch({args:['--use-angle=swiftshader','--enable-unsafe-swiftshader']});
  const page=await browser.newPage();const lines=[];
  page.on('console',m=>{lines.push(...m.text().split('\n'));if(/took/.test(m.text()))console.log('browser',m.text())});
  await page.goto(`http://localhost:${server.address().port}/#digest`);
  for(let i=0;i<240&&digests(lines.join('\n')).length<native.length;i++)await page.waitForTimeout(500);
  const web=digests(lines.join('\n'));
  await browser.close();server.close();
  const same=native.length>0&&native.every((l,i)=>l===web[i]);
  console.log(same?`${native.length} fingerprints agree`:'DIFFERENT\n'+native.join('\n')+'\n---\n'+web.join('\n'));
  process.exit(same?0:1);
})();
