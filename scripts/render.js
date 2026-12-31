// Renders the JSON from simulate.luau with three.js, close to how Roblox draws Neon parts and Beams.
// Called by vfx.py: render.js <sim folder> <three folder> <out folder> <width> <height> <every nth frame> <names> <view>
// view: play (the effect's own camera), side behind or top (simulate.luau has already moved the camera)
const fs = require('fs'), path = require('path'), http = require('http')
const { chromium } = require('playwright')
const [sim, three, out, W = '960', H = '540', STEP = '1', ONLY, VIEW = 'play'] = process.argv.slice(2)
const w = +W, h = +H, step = +STEP

const page_html = `<!doctype html><style>body{margin:0;background:#000}</style><script type="importmap">{"imports":{"three":"/three/build/three.module.js","three/addons/":"/three/examples/jsm/"}}</script>
<script type="module">
import * as T from 'three'
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js'
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js'
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js'
import { ShaderPass } from 'three/addons/postprocessing/ShaderPass.js'
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js'
const R = new T.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true })
R.setSize(${w}, ${h}); document.body.append(R.domElement)
const wedge = new T.BufferGeometry()
{ const a=[-.5,-.5,-.5],b=[.5,-.5,-.5],c=[.5,-.5,.5],d=[-.5,-.5,.5],e=[-.5,.5,.5],f=[.5,.5,.5]
  const v=[a,b,c,a,c,d, d,c,f,d,f,e, a,e,f,a,f,b, a,d,e, b,f,c]
  wedge.setAttribute('position', new T.Float32BufferAttribute(v.flat(),3)); wedge.computeVertexNormals() }
const cyl = new T.CylinderGeometry(.5,.5,1,24).rotateZ(Math.PI/2)
const G = { Block: new T.BoxGeometry(), Ball: new T.SphereGeometry(.5,48,32), Egg: new T.SphereGeometry(.5,48,32), Cylinder: cyl, Wedge: wedge }
let D, scene, camera, comp, dyn
const tint = new ShaderPass({ uniforms:{ tDiffuse:{value:null}, b:{value:0}, c:{value:new T.Vector3(1,1,1)} },
  vertexShader:'varying vec2 u; void main(){ u=uv; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
  fragmentShader:'uniform sampler2D tDiffuse; uniform float b; uniform vec3 c; varying vec2 u; void main(){ vec4 t=texture2D(tDiffuse,u); gl_FragColor=vec4((t.rgb+b)*c,1.); }' })
const col = c => new T.Color().setRGB(c[0],c[1],c[2],T.SRGBColorSpace)
function mesh(p) {
  const [s,c,z,k,t,n] = p
  const o = { color: col(k), transparent: t>0, opacity: 1-t, depthWrite: t===0, side: T.DoubleSide }
  const m = new T.Mesh(G[s], n ? new T.MeshBasicMaterial(o) : new T.MeshLambertMaterial(o))
  m.matrixAutoUpdate = false
  m.matrix.set(c[3],c[4],c[5],c[0], c[6],c[7],c[8],c[1], c[9],c[10],c[11],c[2], 0,0,0,1).scale(new T.Vector3(...z))
  m.matrixWorldNeedsUpdate = true
  return m
}
function beam(b) {
  const [p0,x0,s0,p1,x1,s1,w0,w1,c0,c1,t0,t1,add,z,seg] = b
  const A=new T.Vector3(...p0), E=new T.Vector3(...p1)
  const B=A.clone().addScaledVector(new T.Vector3(...x0),s0), C=E.clone().addScaledVector(new T.Vector3(...x1),-s1)
  const cur=new T.CubicBezierCurve3(A,B,C,E), pos=[], cc=[], idx=[], k0=col(c0), k1=col(c1), eye=camera.position
  for (let i=0;i<=seg;i++) { const k=i/seg, p=cur.getPoint(k), d=cur.getTangent(k), look=eye.clone().sub(p).normalize()
    const side=d.cross(look).normalize().multiplyScalar((w0+(w1-w0)*k)/2); p.addScaledVector(look,z)
    const q=k0.clone().lerp(k1,k), a=1-(t0+(t1-t0)*k)
    for (const s of [1,-1]) { pos.push(p.x+side.x*s,p.y+side.y*s,p.z+side.z*s); cc.push(q.r*a,q.g*a,q.b*a,a*(1-add)) }
    if (i) idx.push(2*i-2,2*i-1,2*i, 2*i,2*i-1,2*i+1) }
  const g=new T.BufferGeometry(); g.setAttribute('position',new T.Float32BufferAttribute(pos,3)); g.setAttribute('color',new T.Float32BufferAttribute(cc,4)); g.setIndex(idx)
  const m=new T.Mesh(g,new T.ShaderMaterial({transparent:true,depthWrite:false,side:T.DoubleSide,blending:T.CustomBlending,blendSrc:T.OneFactor,blendDst:T.OneMinusSrcAlphaFactor,
    vertexShader:'attribute vec4 color; varying vec4 v; void main(){ v=color; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
    fragmentShader:'varying vec4 v; void main(){ gl_FragColor=v; }'}))
  // sort by distance, like Roblox
  m.renderOrder = -A.add(E).multiplyScalar(.5).distanceTo(eye)+z
  m.userData.g=g
  return m
}
window.setup = async name => {
  D = await (await fetch('/sim/'+name+'.json')).json()
  if ('${VIEW}' !== 'play') D.stage = D.stage.filter(p => p[2][1] < 100) // no back wall from other sides
  scene = new T.Scene()
  camera = new T.PerspectiveCamera(40, ${w}/${h}, .1, 600); camera.position.set(...D.eye); camera.lookAt(...D.look)
  scene.add(new T.AmbientLight(col(D.ambient), 2.2))
  const sun = new T.DirectionalLight(0xffffff, D.sun); sun.position.set(-5,12,8); scene.add(sun)
  for (const p of D.stage) scene.add(mesh(p))
  dyn = new T.Group(); scene.add(dyn)
  comp = new EffectComposer(R, new T.WebGLRenderTarget(${w},${h},{type:T.HalfFloatType,samples:4}))
  comp.addPass(new RenderPass(scene,camera)); comp.addPass(new UnrealBloomPass(new T.Vector2(${w},${h}),.38,.55,.55)); comp.addPass(new OutputPass()); comp.addPass(tint)
  return D.frames.length
}
window.draw = i => {
  for (const m of [...dyn.children]) { dyn.remove(m); m.userData.g?.dispose(); m.material?.dispose() }
  const shot = D.frames[i][3]
  camera.position.set(shot[0],shot[1],shot[2]); camera.lookAt(shot[0]+shot[3],shot[1]+shot[4],shot[2]+shot[5]); camera.fov=shot[6]; camera.updateProjectionMatrix()
  tint.uniforms.b.value=shot[7]||0; tint.uniforms.c.value.set(shot[8]??1,shot[9]??1,shot[10]??1)
  const [parts,beams,lights] = D.frames[i].map(x => Array.isArray(x) ? x : []) // empty Lua tables arrive as {}
  for (const p of parts) { const m=mesh(p); if (p[4]>0) m.renderOrder=-Math.hypot(p[1][0]-D.eye[0],p[1][1]-D.eye[1],p[1][2]-D.eye[2]); dyn.add(m) }
  for (const b of beams) dyn.add(beam(b))
  for (const [p,c,r,b] of lights) { const l=new T.PointLight(col(c),b*28,r,1.6); l.position.set(...p); dyn.add(l) }
  comp.render(); return R.domElement.toDataURL('image/jpeg',.93)
}
window.ready = true
</script>`

const server = http.createServer((q, s) => {
  if (q.url === '/') return s.setHeader('content-type', 'text/html'), s.end(page_html)
  const [, root, ...rest] = q.url.split('/')
  const f = path.join(root === 'sim' ? sim : three, ...rest)
  s.setHeader('content-type', f.endsWith('.js') ? 'text/javascript' : 'application/json')
  fs.createReadStream(f).on('error', () => { s.statusCode = 404; s.end() }).pipe(s)
}).listen(0, async () => {
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] })
  const p = await b.newPage({ viewport: { width: w, height: h } })
  p.on('pageerror', e => console.error(e)); p.on('console', m => m.type() === 'error' && console.error(m.text()))
  await p.goto('http://localhost:' + server.address().port + '/'); await p.waitForFunction('window.ready')
  for (const f of fs.readdirSync(sim).filter(f => f.endsWith('.json') && f !== 'report.json' && (!ONLY || ONLY.split(',').includes(f.slice(0, -5))))) {
    const name = f.slice(0, -5), n = await p.evaluate(x => setup(x), name)
    fs.mkdirSync(path.join(out, name), { recursive: true })
    for (let i = 0, k = 0; i < n; i += step, k++)
      fs.writeFileSync(path.join(out, name, String(k).padStart(4, '0') + '.jpg'), Buffer.from((await p.evaluate(i => draw(i), i)).split(',')[1], 'base64'))
  }
  await b.close(); server.close()
})
