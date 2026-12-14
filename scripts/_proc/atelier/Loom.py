"""Parametric tailoring for the Caldera expedition. Coordinates are metres, +Y up and +Z forward."""
from math import pi,sin,cos,atan2,radians,sqrt
from mathutils import Vector,Quaternion,Euler
import bpy,bmesh

WHITE=(1.,1.,1.)
GILT=(.93,.50,.087)
PEARL=(.95,.92,.77)
CYAN=(.046,.758,.724)
DARK=(.015,.028,.044)
TURQ=(.039,.29,.292)
ASH=(.30,.35,.32)
RED=(.81,.064,.018)
CORAL=(1.,.244,.043)
DENIM=(.039,.077,.104)
INK=(.008,.015,.021)
LEATHER=(.159,.059,.033)
Y=(0,1,0)
X=(1,0,0)
Z=(0,0,1)

def v(a): return Vector(a)
def add(a,b): return v(a)+v(b)
def mix(a,b,t): return v(a).lerp(v(b),t)
def sat(x): return max(0.,min(1.,x))
def ease(t):
    t=sat(t)
    return t*t*(3-2*t)
def power(t,k): return (-1 if t<0 else 1)*abs(t)**k
def mmul(c,k): return tuple(sat(p*k) for p in c)
def spin(x=0,y=0,z=0): return Euler((radians(x),radians(y),radians(z)),"ZXY").to_quaternion()
def weights(a,b,t):
    w=sat(t)
    if w<.001: return {a:1.}
    if w>.999: return {b:1.}
    return {a:1-w,b:w}
def wt(q): return {q:1.} if isinstance(q,str) else q
def both(x,y,k):
    w={}
    for a,coef in ((wt(x),1-k),(wt(y),k)):
        for name,q in a.items(): w[name]=w.get(name,0.)+coef*q
    return {name:q for name,q in w.items() if q>.000001}

def zup(p):
    return (p[0],-p[2],p[1])

class Garment:
    def __init__(self):
        self.bones={}
        self.positions=[]
        self.normals=[]
        self.colors=[]
        self.influence=[]
        self.indices=[]
        self.tex=[]
        self.slots=[]
        self.mats={}
        self.default='Pelvis'
    def joint(self,key,parent,point):
        assert not key in self.bones and (not parent or parent in self.bones)
        self.bones[key]=(parent,v(point))
        return v(point)
    def loc(self,name): return self.bones[name][1].copy()
    def bind(self,name): self.default=name

    def vert(self,p,color=WHITE,bone=None):
        idx=len(self.positions)
        self.positions.append(zup(p))
        self.colors.append((*color,1))
        w=wt(bone or self.default)
        assert 0<len(w)<=4 and all(name in self.bones for name in w),w
        total=sum(w.values())
        self.influence.append([(n,v/total) for n,v in w.items() if v>0])
        return idx

    def face(self,material,face,uv,reverse=False):
        if material not in self.mats: self.mats[material]=len(self.mats)
        self.indices.append(face[::-1] if reverse else face)
        self.slots.append(self.mats[material])
        self.tex.extend(uv[::-1] if reverse else uv)

    def surface(self,mat,rows,loop=True,caps=False,flip=False,repeat=(1.,1.)):
        """Seams split UV and tangents. Tops and hems share their geometric rings."""
        width=len(rows[0])
        m=width if loop else width-1
        for i,prev in enumerate(rows[:-1]):
            nxt=rows[i+1]
            y=i*repeat[1]/(len(rows)-1)
            yy=(i+1)*repeat[1]/(len(rows)-1)
            for j in range(m):
                x=j*repeat[0]/m
                xx=(j+1)*repeat[0]/m
                k=(j+1)%width
                self.face(mat,[prev[j],prev[k],nxt[k],nxt[j]],[(x,y),(xx,y),(xx,yy),(x,yy)],flip)
        if caps and loop:
            uv=[(.5+.49*sin(j*pi*2/m),.5+.49*cos(j*pi*2/m)) for j in range(m)]
            # Increasing azimuth at the front goes right. This cap points up the ring axis.
            self.face(mat,rows[0],uv,not flip)
            self.face(mat,rows[-1],uv,flip)

    def form(self,mat,sections,color=WHITE,bone=None,n=28,form=1.,bend=None,mods=None,cap=True,repeat=(1.,1.)):
        """Y, transverse radius, sagittal radius, Z, X. Optional modifiers sculpt a local cross section."""
        rows=[]
        for i,item in enumerate(sections):
            y,w,d=item[:3]
            z=item[3] if len(item)>3 else 0.
            x=item[4] if len(item)>4 else 0.
            row=[]
            for j in range(n):
                a=j*2*pi/n
                p=v((x+w*power(sin(a),form),y,z+d*power(cos(a),form)))
                if bend: p=bend(p,i,a)
                co,gr=mods(p,i,a) if mods else (color,bone)
                row.append(self.vert(p,co,gr))
            rows.append(row)
        self.surface(mat,rows,caps=cap,repeat=repeat)

    def oval(self,mat,p,rx,ry,rz,col=WHITE,rot=None,bone=None,n=16,powerXY=1.,rings=None,warp=None):
        rows=[]
        count=rings or max(6,n//2)
        for i in range(count+1):
            b=(i/count-.5)*(pi-.002)
            h=power(sin(b),powerXY)
            radius=power(cos(b),powerXY)
            row=[]
            for j in range(n):
                a=j*pi*2/n
                xyz=v((rx*radius*power(sin(a),powerXY),ry*h,rz*radius*power(cos(a),powerXY)))
                if warp: xyz=v(warp(xyz))
                if rot is not None: xyz=rot@xyz
                point=xyz+v(p)
                row.append(self.vert(point,col,bone(point) if callable(bone) else bone))
            rows.append(row)
        self.surface(mat,rows,caps=True)

    def cord(self,mat,path,r,col=WHITE,bone=None,n=9,ratio=1.,axis=X,sections=None,closed=False,k=.99):
        """Parallel transport a circular or elliptical die along a polyline. No Frenet flips at inflections."""
        pts=[v(p) for p in path]
        count=len(pts)
        rows=[]
        x=v(axis)
        perimeter=0.
        for i,p in enumerate(pts):
            a=pts[i-1] if i or closed else p
            b=pts[(i+1)%count] if i+1<count or closed else p
            up=(b-a).normalized()
            if i: perimeter+=(pts[i]-pts[i-1]).length
            x=x-up*x.dot(up)
            if x.length<.00001: x=up.orthogonal()
            x.normalize()
            z=x.cross(up).normalized()
            width=r[i] if isinstance(r,(tuple,list)) else r
            row=[]
            for j in range(n):
                ang=j*2*pi/n
                d=power(sin(ang),k)*x+power(cos(ang),k)*z*ratio
                pt=p+d*width
                if sections:
                    pt,color,wt=sections(pt,i,ang)
                else:
                    wt=bone[i] if isinstance(bone,(list,tuple)) else bone
                    color=col
                row.append(self.vert(pt,color,wt))
            rows.append(row)
        if closed: rows.append(rows[0])
        self.surface(mat,rows,caps=not closed,repeat=(1.,max(1.,perimeter/.126)))

    def seam(self,mat,p,q,r,col=WHITE,bone=None,n=10,r2=None):
        self.cord(mat,[p,mix(p,q,.067),mix(p,q,.933),q],
            [r*.89,r,(r2 or r),(r2 or r)*.89],col,bone,n=n)

    def loop(self,mat,p,normal,r,gauge,col=WHITE,bone=None,n=28,start=0,span=360,ratio=1.,sides=7):
        axis=v(normal).normalized()
        rx=v(X)
        if abs(axis.dot(rx))>.82: rx=v(Y)
        rx=(rx-rx.dot(axis)*axis).normalized()
        rz=rx.cross(axis)
        full=span==360
        arc=[v(p)+r*(sin(a)*rx+cos(a)*rz*ratio)
            for a in (radians(start+span*i/n) for i in range(n if full else n+1))]
        self.cord(mat,arc,gauge,col,bone,n=sides,axis=axis,closed=full)

    def lozenge(self,mat,p,rx,ry,rz,col=WHITE,rot=None,bone=None):
        self.oval(mat,p,rx,ry,rz,col,rot,bone,n=12,rings=8,powerXY=.31)

    def rig(self):
        """Native Blender armature and verified vertex groups. All bones share the same orientation at rest."""
        mesh=bpy.data.meshes.new("Tidemark")
        mesh.from_pydata(self.positions,[],self.indices)
        mesh.update()
        assert len(mesh.polygons)==len(self.indices)
        obj=bpy.data.objects.new("Neris",mesh)
        bpy.context.collection.objects.link(obj)
        for key in self.mats:
            material=bpy.data.materials.new(key)
            material.use_nodes=True
            graph=material.node_tree
            output=next(n for n in graph.nodes if n.type=='BSDF_PRINCIPLED')
            swatch=graph.nodes.new('ShaderNodeVertexColor')
            swatch.layer_name="Tint"
            graph.links.new(swatch.outputs['Color'],output.inputs['Base Color'])
            mesh.materials.append(material)
        uv=mesh.uv_layers.new(name="Weft")
        flat=[]
        for val in self.tex: flat.extend(val)
        uv.data.foreach_set("uv",flat)
        mesh.polygons.foreach_set("material_index",self.slots)
        mesh.polygons.foreach_set("use_smooth",[True]*len(mesh.polygons))
        colors=mesh.color_attributes.new(name="Tint",type='FLOAT_COLOR',domain='POINT')
        colors.data.foreach_set("color",[x for c in self.colors for x in c])
        mesh.color_attributes.active_color=colors
        edit=bmesh.new()
        edit.from_mesh(mesh)
        bmesh.ops.triangulate(edit,faces=list(edit.faces),quad_method='BEAUTY',ngon_method='BEAUTY')
        edit.to_mesh(mesh)
        edit.free()
        mesh.update()
        assert len(mesh.vertices)==len(self.positions)
        arm=bpy.data.armatures.new("NerisRig")
        root=bpy.data.objects.new("Expedition",arm)
        bpy.context.collection.objects.link(root)
        root.select_set(True)
        bpy.context.view_layer.objects.active=root
        bpy.ops.object.mode_set(mode='EDIT')
        for key,(parent,point) in self.bones.items():
            knot=arm.edit_bones.new(key)
            knot.head=zup(point)
            knot.tail=add(knot.head,(0,.055,0))
            if parent: knot.parent=arm.edit_bones[parent]
        bpy.ops.object.mode_set(mode='OBJECT')
        obj.parent=root
        deform=obj.modifiers.new("Tide Lines",'ARMATURE')
        deform.object=root
        groups={k:obj.vertex_groups.new(name=k) for k in self.bones}
        for i,w in enumerate(self.influence):
            for k,val in w: groups[k].add([i],val,'REPLACE')
        obj.select_set(True)
        return obj,root
