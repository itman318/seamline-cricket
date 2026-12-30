# Draws the app's cricket ball with Blender (pip install bpy). Usage: python ball.py red|white|pink|grey|thread out.png SIZE SAMPLES hero|icon
import bpy, math, sys, numpy as np
from mathutils import Vector, Matrix
# usage: ball.py kind out size samples view
kind,out,size,samples,view=sys.argv[1],sys.argv[2],int(sys.argv[3]),int(sys.argv[4]),sys.argv[5]
bpy.ops.wm.read_factory_settings(use_empty=True)
S=bpy.context.scene
S.render.engine='CYCLES'; S.cycles.device='CPU'; S.cycles.samples=samples; S.render.threads_mode='FIXED'; S.render.threads=4; S.cycles.use_denoising=True
S.render.film_transparent=True; S.render.resolution_x=S.render.resolution_y=size
S.view_settings.view_transform='AgX' if False else 'Standard'
C={'red':((.20,.006,.010),(.80,.76,.68)),'white':((.86,.83,.77),(.07,.17,.10)),'pink':((.62,.02,.13),(.03,.03,.03)),'grey':((.62,.62,.62),(.62,.62,.62)),'thread':((.5,.5,.5),(.86,.84,.80))}[kind]
def rad(lat):
    a=abs(math.degrees(lat)); r=1.0
    r+=.020*math.exp(-(a/5.2)**4)            # raised main seam
    r-=.020*math.exp(-(a/.55)**2)            # the join
    for q in (3.0,7.6,11.6): r-=.0045*math.exp(-((a-q)/.75)**2)  # thread pulls the leather in
    return r
nu,nv=720,700
vs=[];fs=[]
lats=[]
# denser rows near the seam
for i in range(nv+1):
    t=-1+2*i/nv; lats.append((.35*t+.65*t**3)*math.pi/2)
for la in lats:
    r=rad(la); c,s=math.cos(la)*r,math.sin(la)*r
    for j in range(nu):
        a=2*math.pi*j/nu; vs.append((c*math.cos(a),c*math.sin(a),s))
for i in range(nv):
    for j in range(nu):
        a=i*nu+j;b=i*nu+(j+1)%nu; fs.append((a,b,b+nu,a+nu))
me=bpy.data.meshes.new('b'); me.from_pydata(vs,[],fs); me.shade_smooth()
ball=bpy.data.objects.new('b',me); S.collection.objects.link(ball)
def mat(col,rough,coat=0,leather=False):
    m=bpy.data.materials.new('m'); m.use_nodes=True; n=m.node_tree.nodes; l=m.node_tree.links; b=n.get('Principled BSDF') or n.new('ShaderNodeBsdfPrincipled')
    o=n.get('Material Output') or n.new('ShaderNodeOutputMaterial'); l.new(b.outputs[0],o.inputs[0])
    b.inputs['Base Color'].default_value=(*col,1); b.inputs['Roughness'].default_value=rough
    b.inputs['Coat Weight'].default_value=coat; b.inputs['Coat Roughness'].default_value=.16
    if leather:
        tc=n.new('ShaderNodeTexCoord')
        v=n.new('ShaderNodeTexVoronoi'); v.inputs['Scale'].default_value=62; v.feature='SMOOTH_F1'
        z=n.new('ShaderNodeTexNoise'); z.inputs['Scale'].default_value=5; z.inputs['Detail'].default_value=8
        f=n.new('ShaderNodeTexNoise'); f.inputs['Scale'].default_value=140; f.inputs['Detail'].default_value=4
        for q in (v,z,f): l.new(tc.outputs['Object'],q.inputs['Vector'])
        b1=n.new('ShaderNodeBump'); b1.inputs['Strength'].default_value=.10; b1.inputs['Distance'].default_value=.006; l.new(v.outputs['Distance'],b1.inputs['Height'])
        b2=n.new('ShaderNodeBump'); b2.inputs['Strength'].default_value=.10; b2.inputs['Distance'].default_value=.004; l.new(f.outputs[0],b2.inputs['Height']); l.new(b1.outputs[0],b2.inputs['Normal'])
        l.new(b2.outputs[0],b.inputs['Normal']); l.new(b1.outputs[0],b.inputs['Coat Normal'])
        r=n.new('ShaderNodeMapRange'); r.inputs['From Min'].default_value=.35; r.inputs['From Max'].default_value=.68; r.inputs['To Min'].default_value=rough-.08; r.inputs['To Max'].default_value=rough+.14
        l.new(z.outputs[0],r.inputs['Value']); l.new(r.outputs[0],b.inputs['Roughness'])
        mx=n.new('ShaderNodeMixRGB'); mx.inputs[1].default_value=(*[c*.78 for c in col],1); mx.inputs[2].default_value=(*[min(1,c*1.12) for c in col],1); l.new(z.outputs[0],mx.inputs[0]); l.new(mx.outputs[0],b.inputs['Base Color'])
    return m
ball.data.materials.append(mat(C[0],.42,.35 if kind!='white' else .22,True))
# one stitch, instanced
bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=12,radius=1); st=bpy.context.object; st.data.shade_smooth(); st.data.materials.append(mat(C[1],.62))
sm=st.data; S.collection.objects.unlink(st) if st.name in S.collection.objects else None
N=84
for lat,ln,th,tilt,lift in ((3.0,.030,.0085,34,.003),(7.6,.026,.0072,8,.0025),(11.6,.026,.0072,8,.0025)):
    for sg in (1,-1):
        la=math.radians(lat*sg)
        for k in range(N):
            a=2*math.pi*(k+(.5 if sg<0 else 0))/N
            up=Vector((math.cos(la)*math.cos(a),math.cos(la)*math.sin(a),math.sin(la))); al=Vector((-math.sin(a),math.cos(a),0)); no=up.cross(al)
            d=(al*math.cos(math.radians(tilt))+no*math.sin(math.radians(tilt))*sg).normalized(); w=up.cross(d)
            o=bpy.data.objects.new('s',sm); R=Matrix((d,w,up)).transposed().to_4x4()
            o.matrix_world=Matrix.Translation(up*(rad(la)+lift))@R@Matrix.Diagonal((ln,th,th*.8,1)); S.collection.objects.link(o)
if kind=='thread':
    h=bpy.data.materials.new('h'); h.use_nodes=True; nt=h.node_tree; nt.nodes.clear(); a_=nt.nodes.new('ShaderNodeHoldout'); b_=nt.nodes.new('ShaderNodeOutputMaterial'); nt.links.new(a_.outputs[0],b_.inputs[0]); ball.data.materials.clear(); ball.data.materials.append(h)
def area(loc,size,power,col=(1,1,1),sy=None):
    d=bpy.data.lights.new('a','AREA'); d.energy=power; d.size=size; d.color=col
    if sy: d.shape='RECTANGLE'; d.size_y=sy
    o=bpy.data.objects.new('a',d); o.location=loc; o.rotation_euler=(-Vector(loc)).to_track_quat('-Z','Y').to_euler(); S.collection.objects.link(o)
W=bpy.data.worlds.new('w'); S.world=W; W.use_nodes=True
bg=W.node_tree.nodes.get('Background') or W.node_tree.nodes.new('ShaderNodeBackground'); bg.inputs[0].default_value=(.5,.55,.6,1)
root=bpy.data.objects.new('r',None); S.collection.objects.link(root)
for o in list(S.collection.objects):
    if o.name.startswith(('b','s')) and o.type=='MESH': o.parent=root
cam=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',cam); S.collection.objects.link(co); S.camera=co
def aim(v,t):
    v,t=math.radians(v),math.radians(t); root.rotation_mode='QUATERNION'; root.rotation_quaternion=Vector((math.cos(t)*math.sin(v),-math.cos(v),math.sin(t)*math.sin(v))).to_track_quat('Z','Y')
k={'red':1.0,'white':.92,'pink':.8,'grey':.8,'thread':.8}[kind]
if view=='hero':      # seam sweeping down, seen close, lit from upper left with a cool edge
    aim(72,22); bg.inputs[1].default_value=.02
    co.location=(0,-6.4,0); co.rotation_euler=(math.radians(90),0,0); cam.lens=108; cam.sensor_width=36
    area((1.2,-2.4,4.6),3.4,330*k,(1,.965,.92),2.2); area((-3.6,1.9,1.2),1.0,120*k,(.86,.93,1),4.5); area((3.4,-1.2,-1.2),2.4,34*k,(1,.93,.88))
else:                 # small emblem: evenly lit, seam to the right
    aim(58,205); bg.inputs[1].default_value=.35
    co.location=(0,-6.4,0); co.rotation_euler=(math.radians(90),0,0); cam.lens=108
    area((-2.6,-3.6,3.6),2.6,300*k); area((3.6,.6,.6),1.4,160*k,(.9,.95,1),3)
S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGBA'; S.render.filepath=out
bpy.ops.render.render(write_still=True)
