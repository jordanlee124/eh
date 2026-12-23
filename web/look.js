// Takes pictures of the browser version. node web/look.js <folder> <wide|phone> <seed,step> [<seed,step> ...]
const {chromium}=require('playwright'),http=require('http'),fs=require('fs'),path=require('path');
const [folder,shape,...tries]=process.argv.slice(2);
const root=path.join(__dirname,'..','out'),types={'.html':'text/html','.js':'text/javascript','.wasm':'application/wasm'};
(async()=>{
  fs.mkdirSync(folder,{recursive:true});
  const server=http.createServer((q,r)=>{const f=path.join(root,path.normalize(q.url==='/'?'/index.html':q.url));fs.readFile(f,(e,d)=>{r.writeHead(e?404:200,{'content-type':types[path.extname(f)]||'application/octet-stream'});r.end(d)})}).listen(0);
  const browser=await chromium.launch({args:['--use-angle=swiftshader','--enable-unsafe-swiftshader']});
  for(const one of tries){
    const context=await browser.newContext(shape==='phone'?{viewport:{width:390,height:760},hasTouch:true,isMobile:true}:{viewport:{width:1280,height:720}});
    const page=await context.newPage();
    page.on('console',m=>{if(/error|warn/i.test(m.type()+m.text()))console.log(one,m.text().slice(0,300))});
    page.on('pageerror',e=>console.log(one,'PAGE',e.message));
    await page.goto(`http://localhost:${server.address().port}/#try=${one}`);
    await page.waitForFunction(()=>document.getElementById('load').hidden,{timeout:60000});
    await page.waitForTimeout(6000);
    await page.screenshot({path:path.join(folder,`${shape}-${one.replace(',','-')}.png`)});
    await context.close();
  }
  await browser.close();server.close();
})();
