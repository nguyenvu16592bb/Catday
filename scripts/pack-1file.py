import base64,glob,json,os
H=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..');B=H+'/build/webgl/';js=open(glob.glob(B+'game.*.js')[0]).read().replace('</script','<\\/script')
F={}
for r,_,fs in os.walk(B+'assets'):
    for f in fs:
        p=os.path.join(r,f);F[os.path.relpath(p,B)]=base64.b64encode(open(p,'rb').read()).decode()
html='''<!DOCTYPE html>
<html lang="vi"><head><meta charset="utf-8">
<title>Cắt Dây Cứu Người</title>
<meta name="claude:search" content="Game giải đố cắt dây cứu người bằng tiếng Việt, viết bằng Velo Engine: kéo một đường chém cắt dây, canh lúc đu, thả người bị trói xuống chỗ an toàn, tránh hồ nước và bụi gai, 100 màn qua 5 vùng cảnh, nhặt hoa vàng. Rope-cutting rescue puzzle game.">
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no">
<style>
html,body{margin:0;height:100%;background:#b5e8f3;overflow:hidden;overscroll-behavior:none}
#velo-canvas{display:none;position:fixed;inset:0;width:100%;height:100%;outline:none;touch-action:none;user-select:none;-webkit-user-select:none;-webkit-tap-highlight-color:transparent}
#velo-loading{position:fixed;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:16px;color:#3d5a66;font:800 34px/1.1 system-ui,sans-serif}
#velo-bar{width:min(260px,70vw);height:12px;border-radius:6px;background:#3d5a6633;overflow:hidden}#velo-progress{width:0;height:100%;background:#3d5a66}
</style></head><body>
<canvas id="velo-canvas" aria-label="Khung chơi game Cắt Dây Cứu Người"></canvas>
<div id="velo-loading"><div>Cắt Dây Cứu Người</div><div id="velo-bar"><div id="velo-progress"></div></div></div>
<script>
// Tài nguyên của game nằm ngay trong trang: fetch('assets/...') đọc từ đây.
{const F='''+json.dumps(F)+''',f0=window.fetch;
window.fetch=(u,o)=>{const p=decodeURIComponent(String(u).split('?')[0]).replace(/^\\.?\\//,''),k=Object.keys(F).find(n=>p===n||p.endsWith('/'+n));
if(!k)return f0(u,o);const s=atob(F[k]),b=new Uint8Array(s.length);for(let i=0;i<s.length;i++)b[i]=s.charCodeAt(i);
return Promise.resolve(new Response(b,{headers:{'Content-Type':k.endsWith('.json')?'application/json':k.endsWith('.png')?'image/png':k.endsWith('.wav')?'audio/wav':'text/plain'}}))};
const FF=window.FontFace;window.FontFace=class extends FF{constructor(n,u,d){const k=typeof u=='string'&&Object.keys(F).find(n=>u.includes(n));super(n,k?'url(data:font/ttf;base64,'+F[k]+')':u,d)}}}
</script>
<script type="module">'''+js+'''</script>
</body></html>'''
open(H+'/cat-day-1file.html','w').write(html);print(len(html))
