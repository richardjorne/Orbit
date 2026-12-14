'use strict';
const $ = id => document.getElementById(id);
const svg = (tag, attrs, parent) => {
  const el = document.createElementNS('http://www.w3.org/2000/svg',tag);
  for (const [key,value] of Object.entries(attrs)) el.setAttribute(key,value);
  parent.append(el);
  return el;
};
// A fictional disk. Sizes are in GB and no local files are accessed.
const disk = {
  Users: {
    Pictures: { 'Photos Library': { '2026': {'Summer':12,'Winter':7,'Studio':4}, '2025':12, 'Shared':5 }, RAW: 9, Exports:3 },
    Movies: { 'Project A': {'Footage':12,'Renders':5,'Audio':1}, 'Project B':7, Clips:3 },
    Downloads: { 'Archives':10, 'Installers':5, 'Books':2 },
    Documents: { Work:5, Personal:3, Design:2 },
    Music: { Albums:4, Singles:1 }
  },
  Applications: { 'Xcode.app': {Contents: {Developer: {Platforms:9,Toolchains:5,Other:2},Frameworks:3,Resources:1}}, 'Final Cut Pro.app':11, 'GarageBand.app':8,'Pages.app':5,'Other':4 },
  Library: { 'Application Support': {Audio:7,Video:4,Other:2}, Caches:{Media:5,Updates:3}, Fonts:3, Logs:2 },
  System: {Library:{Frameworks:7,Assets:5,Extensions:3}, Applications:5, Other:4},
  Other: {Developer:{'Device Support':6,Simulators:4},Shared:5,Backups:4,Temp:2}
};
function tree(label, data) {
  const children = typeof data === 'number' ? [] : Object.entries(data).map(([name,sub])=>tree(name,sub));
  const size = children.length ? children.reduce((n,c)=>n+c.size,0) : data;
  return {label,children,size};
}
const stack = [tree('Macintosh HD',disk)];
let en = navigator.language?.startsWith('en') ?? false;
const reduced = matchMedia('(prefers-reduced-motion: reduce)');
const point = (r,a) => [r*Math.cos(a),r*Math.sin(a)];
function arc(inner,outer,a,b) {
  const wide = b-a > Math.PI ? 1 : 0;
  return 'M'+point(outer,a)+'A'+[outer,outer,0,wide,1,...point(outer,b)]+'L'+point(inner,b)+'A'+[inner,inner,0,wide,0,...point(inner,a)]+'Z';
}
for(let i=0;i<120;i++){
  const angle = i*Math.PI/60, [x1,y1]=point(i%10?312:306,angle), [x2,y2]=point(315,angle);
  svg('line',{x1,y1,x2,y2},$('ticks'));
}
function showItem(item,group) {
  $('amount').textContent = item.size;
  $('unit').textContent = group == null ? 'GB' : 'GB · '+item.label;
  $('hub').title = item.label+' · '+item.size+' GB';
  for(const part of $('sectors').children){
    part.classList.toggle('pale',group!=null && part.group!==group);
    part.classList.toggle('hot',item===part.item);
  }
  for(const row of $('rows').children) row.classList.toggle('active',row.group===group);
}
function reset(){showItem(stack.at(-1), null)}
function openItem(item,group) {
  if (!item.children.length){showItem(item,group);return}
  stack.push(item);
  draw();
}
function back() {
  if(stack.length>1){stack.pop();draw()} else reset();
}
function draw(animate = true) {
  const root=stack.at(-1), graph=$('sectors'), rows=$('rows');
  graph.replaceChildren();rows.replaceChildren();
  $('location').textContent=root.label;
  $('back').hidden=stack.length===1;
  const palette=[21,169,210,255,343];
  const depth=node=>node.children.length ? 1+Math.max(...node.children.map(depth)) : 0;
  const levels=depth(root);
  const radius=i=>78+219*Math.pow(i/levels,0.8);
  function paint(parent,start,end,level,base,branch){
    let a=start;
    parent.children.forEach((item,i)=>{
      const b=a+(end-start)*item.size/parent.size;
      const group=base??i;
      const tone=(branch+i)%4;
      const hue=palette[group]+(level?[0,6,-7,11][tone]+level*2:0);
      const color='hsl('+hue+' '+(66-level*3)+'% '+(60+level*4-(level?tone*3:0))+'%)';
      const part=svg('path',{fill:color,d:arc(radius(level),radius(level+1)-0.9,a,b-0.002)},graph);
      part.item=item;part.group=group;
      const focus=()=>showItem(item,group);
      const select=()=>openItem(item,group);
      part.onpointerenter=focus;part.onclick=select;
      if(level===0){
        const button=document.createElement('button');
        button.className='row'+(item.children.length?'':' leaf');
        button.innerHTML='<i></i><span></span><b></b>';
        button.querySelector('span').textContent=item.label;
        button.querySelector('b').textContent=item.size+' GB';
        button.style.setProperty('--tone',color);
        button.group=group;
        button.onpointerenter=button.onfocus=focus;
        button.onblur=reset;button.onclick=select;rows.append(button);
      }
      if(item.children.length) paint(item,a,b,level+1,group,tone);
      a=b;
    });
  }
  paint(root,-1.32,Math.PI*2-1.32,0,null,0);
  reset();
  if(animate && !reduced.matches && graph.animate) graph.animate([{opacity:.25,transform:'scale(.93) rotate(-4deg)'},{opacity:1,transform:'none'}],{duration:350,easing:'cubic-bezier(.18,.78,.26,1)'});
}
function labels(){
  document.documentElement.lang=en?'en':'zh-CN';
  document.title=en?'Orbit · Disk usage for Mac':'Orbit · 磁盘空间分析';
  const words = {
    headline: 'Where did', question: 'it all go?', language: '中文', get: 'Download for Mac', demo: 'Demo',
    find:'Big files,', findEnd:'in plain sight.',
    findText:'Scan a drive or folder, then filter by type. The largest files come first.',
    all:'All', video:'Video', archive:'Archives', image:'Images', filesTitle:'All files', sample:'Demo',
    selected:'Selected', space:'Selected space', reset:'Reset demo',
    clean:'Check first.', cleanEnd:'Clear later.',
    cleanText:'Check each path and remove anything you want to keep. You decide what goes to the Trash.'
  };
  for(const [id,english] of Object.entries(words)){
    const el = $(id);
    el.dataset.zh ??= el.textContent;
    el.textContent = en ? english : el.dataset.zh;
  }
  $('language').lang=en?'zh-CN':'en';
  $('visual').setAttribute('aria-label',en?'Interactive disk map':'互动磁盘图');
  for(const id of ['hub','back']) $(id).setAttribute('aria-label',en?'Back':'返回上级');
}
$('language').onclick=()=>{en=!en;labels();refreshDemo()};
$('visual').onpointerleave=$('rows').onpointerleave=reset;
$('back').onclick=$('hub').onclick=back;
document.addEventListener('keydown',e=>{if(e.key==='Escape' && !e.target.closest('.features'))back()});
labels();
draw(false);

// Both sections use the same in-memory selection. No files are opened or moved.
const samples = [
  ['Coastline.mov', 'Movies/Footage', 'video', 18.6, '#ffb682'],
  ['Archive.zip', 'Downloads', 'archive', 12.4, '#80d6be'],
  ['Timelapse.mp4', 'Movies/Clips', 'video', 8.2, '#98afff'],
  ['Portfolio.psd', 'Pictures/Studio', 'image', 5.5, '#cc9af2'],
  ['Textures.zip', 'Downloads', 'archive', 3.3, '#e7bd70']
];
const icons = {
  video:'M3 5h12v14H3z M15 10l6-3v10l-6-3z',
  archive:'M3 3h18v5H3z M5 8v13h14V8 M10 12h4',
  image:'M3 3h18v18H3z M3 18l6-7 4 5 3-3 5 6 M15 8h1'
};
const chosen = new Set();
const totalSize = samples.reduce((sum,file)=>sum+file[3],0);
let filter='all';
function choice(index,keepFocus=false){
  if(chosen.has(index)) chosen.delete(index); else chosen.add(index);
  updateQueue();
  if(keepFocus) ($('queue').querySelector('button') || $('reset')).focus({preventScroll:true});
}
for(let i=0;i<100;i++){
  const a=i*Math.PI/50,[x1,y1]=point(i%5?173:170,a),[x2,y2]=point(180,a);
  svg('line',{x1,y1,x2,y2},$('marks'));
}
svg('circle',{r:139,stroke:'#ffffff0c'},$('bands'));
const rings=samples.map(file=>svg('circle',{r:139,stroke:file[4],transform:'rotate(-90)',pathLength:100},$('bands')));
function updateQueue(){
  let sum=0, offset=0;
  $('queue').replaceChildren();
  samples.forEach(([name,path,type,size,color],i)=>{
    const included=chosen.has(i), button=$('pick'+i);
    if(button){
      button.setAttribute('aria-pressed',String(included));
      button.textContent=included?'✓':'+';
      button.setAttribute('aria-label',(en?'Select ':'选择 ')+name);
    }
    const length=included?size/totalSize*100:0;
    rings[i].style.strokeDasharray=Math.max(0,length-0.6)+' 100';
    rings[i].style.strokeDashoffset=-offset;
    if(!included)return;
    offset+=length;sum+=size;
    const row=document.createElement('div');
    row.className='queued';
    row.style.setProperty('--color',color);
    row.innerHTML='<i></i><div><b></b><small></small></div><span></span><button>−</button>';
    row.querySelector('b').textContent=name;
    row.querySelector('small').textContent='~/'+path+'/'+name;
    row.querySelector('span').textContent=size+' GB';
    const remove=row.querySelector('button');
    remove.setAttribute('aria-label',(en?'Remove from list: ':'移出清单 ')+name);
    remove.onclick=e=>choice(i,e.detail===0);
    $('queue').append(row);
  });
  if(!chosen.size) $('queue').textContent=en?'No files selected.':'尚未选择文件。';
  $('total').textContent=sum.toFixed(1)+' GB';
  $('saving').textContent=sum.toFixed(1);
}
function refreshDemo(){
  for(const tab of $('filters').children) tab.setAttribute('aria-pressed',String(tab.id===filter));
  $('files').replaceChildren();
  samples.forEach(([name,path,type,size,color],i)=>{
    if(filter!=='all'&&filter!==type)return;
    const file=document.createElement('div');
    file.className='file';
    file.style.setProperty('--color',color);
    file.style.setProperty('--width',size/samples[0][3]*100+'%');
    file.innerHTML='<svg viewBox="0 0 24 24" aria-hidden="true"><path/></svg><div><b></b><i></i></div><span></span><button></button>';
    file.querySelector('path').setAttribute('d',icons[type]);
    file.querySelector('b').textContent=name;
    file.querySelector('span').textContent=size+' GB';
    const pick=file.querySelector('button');
    pick.id='pick'+i;
    pick.onclick=()=>choice(i);
    $('files').append(file);
  });
  updateQueue();
}
for(const tab of $('filters').children) tab.onclick=()=>{filter=tab.id;refreshDemo()};
function resetDemo(){
  chosen.clear();chosen.add(0).add(1).add(2);
  filter='all';refreshDemo();
}
$('reset').onclick=resetDemo;
resetDemo();

const features=document.querySelector('.features');
features.addEventListener('click',()=>features.classList.add('engaged'),{once:true,capture:true});
