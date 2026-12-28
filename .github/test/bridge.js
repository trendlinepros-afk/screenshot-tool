(async()=>{
 const t=await (await fetch('http://127.0.0.1:9222/json')).json();
 console.log(t.map(x=>x.title+' '+x.url));
 const ws=new WebSocket(t.find(x=>x.url.includes('overlay.html')).webSocketDebuggerUrl);
 await new Promise(r=>ws.onopen=r);
 ws.send(JSON.stringify({id:1,method:'Runtime.evaluate',params:{awaitPromise:true,returnByValue:true,expression:"(async()=>({s:await screenshotTool.getSettings(),v:await screenshotTool.getVersion()}))()"}}));
 const m=JSON.parse(await new Promise(r=>ws.onmessage=e=>r(e.data)));
 console.log(JSON.stringify(m.result));
 process.exit(m.result.result?.value?.v==='0.3.0'&&m.result.result.value.s.autoSaveFolder==='C:\\Shots'?0:1);
})().catch(e=>{console.error(e);process.exit(1)});
