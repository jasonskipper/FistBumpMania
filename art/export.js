// Draws every image into the asset catalog. Run: node art/export.js   (needs Playwright)
const {chromium}=require('playwright'),fs=require('fs'),path=require('path');
const OUT=path.join(__dirname,'../FistBumpMania/Assets.xcassets');
const contents=(images)=>JSON.stringify({images,info:{author:'xcode',version:1}},null,2)+'\n';
(async()=>{
  const b=await chromium.launch(),p=await b.newPage();
  await p.setContent('<body></body>');
  await p.addScriptTag({content:fs.readFileSync(__dirname+'/cast.js','utf8')+fs.readFileSync(__dirname+'/items.js','utf8')+`
    const FIST='-40 -64 240 222', flip=s=>'<g transform="translate(160 0) scale(-1 1)">'+s+'</g>';
    const jobs=[];
    for(const s of ['classic','ice','golden','robot','flaming'])for(const m of ['calm','punch','win','hurt'])jobs.push(['fist_'+s+'_'+m,C[s](m),FIST,480,444]);
    jobs.push(['fist_frozen',C.frozen(),FIST,480,444]);
    for(const s of ['roy','tina','sam','bruno','niko','max','fay','champ'])for(const m of ['calm','mad','hurt'])jobs.push(['foe_'+s+'_'+m,flip(C[s](m)),FIST,480,444]);
    for(const s of ['spike','icy'])jobs.push(['foe_'+s,flip(C[s]()),FIST,480,444]);
    for(const k in I)jobs.push([k,I[k],k==='boom'?'0 0 100 100':'-4 -4 108 108',k==='boom'?640:200,k==='boom'?640:200]);
    jobs.push(['launch',launch(),'0 0 400 400',800,800]);
    async function draw([n,g,v,w,h]){const im=new Image();im.src='data:image/svg+xml;utf8,'+encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" width="'+w+'" height="'+h+'" viewBox="'+v+'">'+g+'</svg>');await im.decode();
      const c=document.createElement('canvas');c.width=w;c.height=h;c.getContext('2d').drawImage(im,0,0);return [n,c.toDataURL('image/png').split(',')[1]]}
    window.all=()=>Promise.all(jobs.map(draw));`});
  const images=await p.evaluate(()=>window.all());
  // A screenshot has no transparency, which the App Store requires for the icon.
  await p.setViewportSize({width:1024,height:1024});
  await p.evaluate(()=>{document.body.style.margin=0;document.body.innerHTML='<svg width="1024" height="1024" style="display:block">'+icon()+'</svg>'});
  images.push(['AppIcon',(await p.screenshot()).toString('base64')]);
  for(const [n,data] of images){
    const dir=path.join(OUT,n+(n==='AppIcon'?'.appiconset':'.imageset'));
    fs.mkdirSync(dir,{recursive:true});
    fs.writeFileSync(path.join(dir,n+'.png'),Buffer.from(data,'base64'));
    fs.writeFileSync(path.join(dir,'Contents.json'),contents([n==='AppIcon'?{filename:n+'.png',idiom:'universal',platform:'ios',size:'1024x1024'}:{filename:n+'.png',idiom:'universal',...(n==='launch'&&{scale:'3x'})}]));
  }
  await b.close();
})();
