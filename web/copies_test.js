// Keeps and opens a copy as a player would, inside a frame that blocks downloads. Run web/build.sh first.
const {chromium}=require('playwright'),http=require('http'),fs=require('fs'),path=require('path');
const root=path.join(__dirname,'..','out'),types={'.html':'text/html','.js':'text/javascript','.wasm':'application/wasm'};
const outer='<body style="margin:0"><iframe sandbox="allow-scripts allow-same-origin" src="/index.html#try=5,400" style="border:0;width:100vw;height:100vh"></iframe>';
const must=(truth,complaint)=>{if(!truth)throw Error(complaint)};
(async()=>{
  const server=http.createServer((q,r)=>{if(q.url==='/frame'){r.writeHead(200,{'content-type':'text/html'});return r.end(outer)}
    const f=path.join(root,path.normalize(q.url));fs.readFile(f,(e,d)=>{r.writeHead(e?404:200,{'content-type':types[path.extname(f)]||'application/octet-stream'});r.end(d)})}).listen(0);
  const browser=await chromium.launch({args:['--use-angle=swiftshader','--enable-unsafe-swiftshader']});
  const page=await browser.newPage({viewport:{width:760,height:540}});const errors=[];
  page.on('console',m=>{if(m.type()==='error')errors.push(m.text())});page.on('pageerror',e=>errors.push(e.message));
  try{
    await page.goto(`http://localhost:${server.address().port}/frame`);
    const game=page.frameLocator('iframe');
    await game.locator('#load').waitFor({state:'hidden',timeout:60000});await page.waitForTimeout(1500);
    // The log's own buttons are drawn on the canvas: open the log, then press one.
    const openLog=async()=>{await page.mouse.click(716,36);await page.waitForTimeout(1000);};
    const press=async(x,title)=>{await page.mouse.click(x,174);
      await game.getByRole('dialog',{name:title}).waitFor({timeout:8000})};
    await openLog();if(process.argv[2])await page.screenshot({path:process.argv[2]+'/log.png'});
    await press(380,'Keep a copy');
    if(process.argv[2])await page.screenshot({path:process.argv[2]+'/keep.png'});
    const text=await game.locator('textarea').inputValue();must(text.startsWith('EH1.')&&text.length>5000,'the copy is not there');
    await game.getByRole('button',{name:'Copy the text'}).click();await page.waitForTimeout(300);
    must(/^Copied/.test(await game.getByRole('status').last().textContent()),'copying did not work');
    must(await game.getByRole('button',{name:'Save as a file'}).count()===0,'offers a download that would be blocked');
    await game.getByRole('button',{name:'Close'}).click();
    await press(510,'Open a copy');
    await game.locator('textarea').fill('nonsense');await game.getByRole('button',{name:'Open it'}).click();
    must(/isn't a whole universe/.test(await game.getByRole('status').last().textContent()),'nonsense was not refused');
    await game.locator('textarea').fill('');await game.locator('textarea').focus();await page.keyboard.press('Control+V');
    must(await game.locator('textarea').inputValue()===text,'what was copied is not what is pasted');
    await game.getByRole('button',{name:'Open it'}).click();await page.waitForTimeout(1500);
    must(await game.getByRole('dialog').count()===0,'a good copy was not opened');
    if(process.argv[2])await page.screenshot({path:process.argv[2]+'/opened.png'});
    must(errors.length===0,errors.join('\n'));console.log('All good');
  }catch(e){console.log('FAILED '+e.message,errors.slice(0,5));if(process.argv[2])await page.screenshot({path:process.argv[2]+'/failed.png'});process.exitCode=1}
  await browser.close();server.close();
})();
