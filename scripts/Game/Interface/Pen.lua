-- Graphic vocabulary of the expedition: parallax sights, a seed in cross-section
-- and the same jade / saffron lamps as the archive below the sea. UI widgets own the context.
local UI=require "urhox-libs/UI"
local min,max=math.min,math.max
local P={
    ice={218,233,225},foam={255,252,237},aqua={140,234,209},amber={248,209,137},
    note={166,195,190},muted={104,142,139},coral={255,133,104},slate={25,64,67},cove={9,36,40},
    ocean={4,17,23},ink={1,10,15},earth={96,74,49},sand={255,241,193},void={0,0,0},
    carbon={25,45,53},graphite={71,87,91},oxide={147,54,39},paper={249,245,236},
    lagoon={11,82,91},wax={207,62,42},sun={255,192,75},mint={91,246,220},
    mid=NVG_ALIGN_CENTER,left=NVG_ALIGN_LEFT,right=NVG_ALIGN_RIGHT
}
local function fill(v,c,a)
    nvgFillColorRGBA(v,c[1],c[2],c[3],a or 255)
    nvgFill(v)
end
local function stroke(v,c,a,s)
    nvgStrokeWidth(v,s or 1)
    nvgStrokeColorRGBA(v,c[1],c[2],c[3],a or 255)
    nvgStroke(v)
end
function P.line(v,x,y,u,w,c,a,s)
    nvgBeginPath(v)
    nvgMoveTo(v,x,y)
    nvgLineTo(v,u,w)
    stroke(v,c,a,s)
end
function P.band(v,x,y,w,h,c,a,r)
    nvgBeginPath(v)
    if r then nvgRoundedRect(v,x,y,w,h,r) else nvgRect(v,x,y,w,h) end
    fill(v,c,a)
end
function P.box(v,x,y,w,h,c,a,s,r)
    nvgBeginPath(v)
    nvgRoundedRect(v,x,y,w,h,r or 2)
    stroke(v,c,a,s)
end
function P.fade(v,x,y,w,h,c,a,b,vertical)
    nvgBeginPath(v)
    nvgRect(v,x,y,w,h)
    nvgFillPaint(v,nvgLinearGradient(v,x,y,vertical and x or x+w,vertical and y+h or y,
        nvgRGBA(c[1],c[2],c[3],a),nvgRGBA(c[1],c[2],c[3],b)))
    nvgFill(v)
end
function P.dot(v,x,y,r,c,a)
    nvgBeginPath(v)
    nvgCircle(v,x,y,r)
    fill(v,c,a)
end
function P.arc(v,x,y,r,f,t,c,a,s)
    if t-f<.0001 then return end
    nvgBeginPath(v)
    nvgArc(v,x,y,r,f,t,NVG_CW)
    stroke(v,c,a,s)
end
function P.gleam(v,x,y,r,c,intensity)
    -- Linear-light bloom is applied only to the hot core. Separate the unclamped
    -- emissive radiance used for the halo from the display-referred centre.
    local f=intensity/255
    local b,g,d=c[1]*f,c[2]*f,c[3]*f
    if intensity>1 then
        local radius=r*7.2
        nvgBeginPath(v)
        nvgCircle(v,x,y,radius)
        nvgFillPaint(v,nvgRadialGradient(v,x,y,r*.37,radius,nvgRGBAf(b,g,d,.319),nvgRGBAf(b,g,d,0)))
        nvgFill(v)
    end
    nvgBeginPath(v)
    nvgCircle(v,x,y,r)
    nvgFillColor(v,nvgRGBAf(min(1,b),min(1,g),min(1,d),1))
    nvgFill(v)
end
function P.kite(v,x,y,w,h,c,a,thickness)
    nvgBeginPath(v)
    nvgMoveTo(v,x,y-h)
    nvgLineTo(v,x+w,y)
    nvgLineTo(v,x,y+h)
    nvgLineTo(v,x-w,y)
    nvgClosePath(v)
    if thickness then stroke(v,c,a,thickness) else fill(v,c,a) end
end
-- Engraved direction finder, shared by the instrument and the paper log.
function P.bearing(v,x,y,r,c,a)
    nvgSave(v)
    nvgTranslate(v,x,y)
    nvgScale(v,r/100,r/100)
    P.arc(v,0,0,99,0,6.284,c,212,1.5)
    P.arc(v,0,0,79,0,6.284,c,117,1)
    for i=0,71 do
        local b=i*math.pi/36
        local k=i%9==0 and 75 or i%3==0 and 84 or 90
        P.line(v,k*math.cos(b),k*math.sin(b),95*math.cos(b),95*math.sin(b),c,208,i%3==0 and 2.7 or .9)
    end
    for i=0,3 do
        local b=i*math.pi*.5
        P.kite(v,65*math.cos(b),65*math.sin(b),3,4,c)
    end
    nvgRotate(v,a)
    P.kite(v,0,0,13,78,c,244,2)
    P.kite(v,0,-35,8,34,c)
    P.dot(v,0,0,6,c)
    nvgRestore(v)
end

function P.capsule(v,x,y,d,c)
    nvgSave(v)
    nvgTranslate(v,x,y)
    nvgScale(v,d/32,d/32)
    P.arc(v,0,0,14,-1.21,1.21,c,211,1.25)
    P.arc(v,0,0,14,1.93,4.35,c,211,1.25)
    for i=-1,1,2 do
        nvgBeginPath(v)
        nvgMoveTo(v,0,13)
        nvgBezierTo(v,2*i,5,17*i,-1,0,-14)
        nvgBezierTo(v,0,-6,8*i,-3,0,13)
        fill(v,c,245)
    end
    P.line(v,0,-18,0,18,c,181,1)
    P.gleam(v,0,1,2.6,c,1.87)
    P.kite(v,0,18,2.5,3.7,c)
    nvgRestore(v)
end
local function font(v,sz,align,tracking,bold)
    nvgFontFace(v,UI.Theme.FontFace("sans",bold and "bold" or "normal"))
    nvgFontSize(v,sz)
    nvgTextLetterSpacing(v,tracking or 0)
    nvgTextAlign(v,(align or NVG_ALIGN_LEFT)|NVG_ALIGN_MIDDLE)
end
function P.text(v,x,y,s,sz,c,align,a,tracking,bold)
    if s=="" then return end
    font(v,sz,align,tracking,bold)
    nvgFillColorRGBA(v,c[1],c[2],c[3],a or 255)
    nvgText(v,x,y,s)
end
function P.label(v,x,y,s,sz,c,align,a,tracking,bold)
    if s=="" then return end
    font(v,sz,align,tracking,bold)
    local opacity=max(0,min(a or 255,255))
    nvgFillColorRGBA(v,0,6,12,opacity*.91)
    nvgFontBlur(v,2.67)
    nvgText(v,x,y+1.27,s)
    nvgFontBlur(v,0)
    nvgFillColorRGBA(v,c[1],c[2],c[3],opacity)
    nvgText(v,x,y,s)
end
local bounds={0.,0.,0.,0.}
function P.width(v,s,sz,tracking,bold)
    font(v,sz,nil,tracking,bold)
    local width=nvgTextBounds(v,0,0,s,bounds)
    return width
end
function P.title(v,x,y,s,sz,c,align,tracking,a,face)
    nvgFontFace(v,face or "folio")
    nvgFontSize(v,sz)
    nvgTextLetterSpacing(v,tracking or 2)
    nvgTextAlign(v,(align or P.left)|NVG_ALIGN_MIDDLE)
    nvgFillColorRGBA(v,c[1],c[2],c[3],a or 255)
    nvgText(v,x,y,s)
end

function P.ease(t)
    return 1-(1-min(1,max(0,t)))^3
end

-- One UI context per console. Keep plate handles until shutdown, including across retries.
local plates={}
local context
local function plate(v,name)
    local id=plates[name]
    if not id then
        id=nvgCreateImage(v,"Textures/Herbarium/"..name)
        assert(id>0,"Missing print: "..name)
        context,plates[name]=v,id
    end
    return id
end
function P.print(v,name,x,y,w,h,a)
    nvgBeginPath(v)
    nvgRect(v,x,y,w,h)
    nvgFillPaint(v,nvgImagePattern(v,x,y,w,h,0,plate(v,name),a or 1))
    nvgFill(v)
end

-- Sail, western shoal, eastern shoal and beacon. Crop the atlas in local
-- coordinates so the perforations rotate with the paper, not the scissor.
function P.stamp(v,i,x,y,w,angle,alpha)
    local h=w*1.2
    local sheet=plate(v,w<110 and "PassageSmall.png" or "Passage.png")
    nvgSave(v)
    nvgTranslate(v,x,y)
    nvgRotate(v,angle)
    local dx,dy=-w*.5,-h*.5
    nvgBeginPath(v)
    nvgRect(v,dx-14,dy-14,w+28,h+34)
    nvgFillPaint(v,nvgBoxGradient(v,dx+1,dy+3,w,h,3,14,nvgRGBA(0,9,22,140*(alpha or 1)),nvgRGBA(0,9,22,0)))
    nvgFill(v)
    nvgBeginPath(v)
    nvgRect(v,dx,dy,w,h)
    nvgFillPaint(v,nvgImagePattern(v,dx-w*((i-1)%2),dy-h*((i-1)//2),w*2,h*2,0,sheet,alpha or 1))
    nvgFill(v)
    nvgRestore(v)
end
function P.posy(v,i,x,y,d,a)
    nvgSave(v)
    nvgIntersectScissor(v,x-d*.5,y-d*.5,d,d)
    P.print(v,"Posy.png",x-(i-.5)*d,y-d*.5,d*5,d,a)
    nvgRestore(v)
end

-- One tapered seed for each species. The same five-petal seal marks a find in the field.
function P.floret(v,x,y,r,c,saved)
    nvgSave(v)
    nvgTranslate(v,x,y)
    for i=1,5 do
        nvgBeginPath(v)
        nvgMoveTo(v,0,-r*.19)
        nvgBezierTo(v,-r*.31,-r*.42,-r*.31,-r*.74,0,-r)
        nvgBezierTo(v,r*.31,-r*.74,r*.31,-r*.42,0,-r*.19)
        if not saved or saved[i] then fill(v,c,255) else stroke(v,c,177,1.2) end
        nvgRotate(v,math.pi*.4)
    end
    P.dot(v,0,0,r*.11,c)
    nvgRestore(v)
end
function P.close()
    for _,id in pairs(plates) do nvgDeleteImage(context,id) end
    plates,context={},nil
end

-- A rising seed between two unfurling fronds, borrowed from the travel cloak.
function P.crest(v,x,y,size,c,unfold)
    nvgSave(v)
    nvgTranslate(v,x,y)
    nvgScale(v,size/48,size/48)
    P.arc(v,0,-6,13,-2.96,-.18,c,205,1.3)
    P.kite(v,0,-21,2.3,4,c)
    P.dot(v,0,-7,4,c)
    for i=-1,1,2 do
        nvgSave(v)
        nvgScale(v,i,1)
        nvgRotate(v,-.45*(1-(unfold or 1)))
        for j=0,2 do
            local b=6*j
            nvgBeginPath(v)
            nvgMoveTo(v,0,6+b)
            nvgBezierTo(v,6,1+b,15-3*j,1+b,23-4*j,-11+b*1.52)
            nvgBezierTo(v,18-4*j,3+b,8,2+b,0,11+b)
            fill(v,c,251-j*25)
        end
        nvgRestore(v)
    end
    P.kite(v,0,12,1.65,13,c)
    nvgRestore(v)
end

function P.seal(v,x,y,r)
    P.dot(v,x+1,y+3,r+1,P.ink,88)
    P.dot(v,x,y+1,r+1,P.oxide)
    P.dot(v,x,y-1,r,P.wax)
    P.arc(v,x,y-1,r*.85,0,6.284,P.amber,234,1.2)
    P.arc(v,x,y-1,r*.93,3.57,5.6,P.foam,177,1.7)
    P.crest(v,x,y-1,r*1.34,P.sand)
end

function P.envelope(v,x,y,w,c,full)
    local left,right,top=x-w*.5,x+w*.5,y-w*.34
    if full then P.band(v,left,top,w,w*.68,c,255,2) end
    P.box(v,left,top,w,w*.68,c,249,1.6,2)
    local fold=full and P.lagoon or c
    P.line(v,left+1,top+1,x,y+w*.05,fold,240,1.65)
    P.line(v,right-1,top+1,x,y+w*.05,fold,240,1.65)
end

function P.key(v,x,y,key,c)
    local w=max(33,P.width(v,key,16,.7,true)+19)
    P.band(v,x-2,y-15,w+4,34,P.ink,194,8)
    P.band(v,x,y-12,w,29,P.earth,255,6)
    P.band(v,x,y-14,w,28,c,255,6)
    P.box(v,x+1,y-13,w-2,26,P.foam,185,1.5,5)
    P.text(v,x+w*.5,y-1,key,16,P.ink,P.mid,255,.7,true)
    return w
end
return P
