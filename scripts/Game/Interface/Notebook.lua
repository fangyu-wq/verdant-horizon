-- Pause spread. The botanical plates repeat the petal counts, whorls and
-- fluorescence of the five living specimens. Locked entries give location
-- clues without disclosing the letter or the collector's observation.
local UI=require "urhox-libs/UI"
local P=require "Game.Interface.Pen"
local C=require "Game.Interface.Controls"
local cos,sin,pi=math.cos,math.sin,math.pi
local tau=pi*2
local places={
    {"暮色岬  /  南坡","转身朝南，沿花径回到坡顶。","小径旁有一朵合拢的粉色花苞。"},
    {"暮色岬  /  西脊","沿着花径西南侧的山脊走。","夕阳下，灌木间透出温暖的金光。"},
    {"沉海方舟  /  潮下","穿过西侧观测站后的两根桥桩，","沿海带林向西，留意水下的青光。"},
    {"沉海方舟  /  展厅外","取得密钥后，绕过巨屏向东游。","在展厅外墙的暗影里寻找紫光。"},
    {"黑曜炼铸厂  /  西炉","等守卫休眠，向西侧炉口走。","最后一朵红花生长在余烬中。"}
}
---@type string[][]
local hints={
    {"潮下观测站","离开断桥，往西侧金色灯环下潜。","接入种源信号，转动两道圆环。"},
    {"深水观测站","展厅的东边还有一座金色灯环。","接入种源信号，转动三道圆环。"},
    {"种源保存协议","带着密钥到达黑曜炼铸厂，","待守卫休眠后读取主轴下的指令。"}
}
local plates={
    {5,2,.43,{255,150,175}},{9,3,.24,{255,187,84}},{8,3,.31,{61,249,225}},
    {17,2,.166,{216,149,255}},{6,4,.342,{255,103,71}}
}
local function petal(v,length,r,c,a,i)
    local w=length*r
    nvgBeginPath(v)
    nvgMoveTo(v,6,0)
    nvgBezierTo(v,length*.41,-w*.33,length*.78,-w*1.21,length,0)
    nvgBezierTo(v,length*.77,w*.9,length*.36,w*.53,6,0)
    nvgClosePath(v)
    nvgFillPaint(v,nvgLinearGradient(v,8,0,length,0,nvgRGBA(7,29,34,252),
        nvgRGBA(c[1],c[2],c[3],a*.59)))
    nvgFill(v)
    nvgStrokeColorRGBA(v,c[1],c[2],c[3],a)
    nvgStrokeWidth(v,1.08)
    nvgStroke(v)
    for j=-1,1 do
        nvgBeginPath(v)
        nvgMoveTo(v,9,0)
        nvgBezierTo(v,length*.58,w*.07,length*.69,j*w*.39,length*(.91+.042*sin(i*1.7)),j*w*.206)
        nvgStrokeColorRGBA(v,c[1],c[2],c[3],a*.62)
        nvgStrokeWidth(v,.71)
        nvgStroke(v)
    end
end
local function wheel(v,c)
    P.dot(v,0,0,128,P.ink,157)
    P.arc(v,0,0,128,0,tau,P.note,71,.72)
    for i=0,3 do
        local p=i*pi*.5
        P.arc(v,0,0,115,p+.08,p+.5*pi-.08,c,71,.74)
        P.kite(v,cos(p)*115,sin(p)*115,2,2,c,222)
    end
    for i=1,84 do
        local angle=i*tau/84
        local r=i%7==0 and 118 or 122
        P.line(v,cos(angle)*r,sin(angle)*r,cos(angle)*126,sin(angle)*126,c,i%7==0 and 211 or 107,1)
    end
end
local function specimen(v,i,saved,t)
    local f=assert(plates[i],"Missing plate")
    local pigment=saved and f[4] or P.note
    wheel(v,pigment)
    for n=1,f[2] do
        local k=f[1]
        local l=101*(1.-(n-1)*.183)
        for j=1,k do
            local a=tau*(j+.48*n)/k-1.57+t*.012
            nvgSave(v)
            nvgRotate(v,a)
            petal(v,l*(1.+.04*sin(17*j+3*n)),f[3],pigment,saved and 203 or 79,j)
            nvgRestore(v)
        end
    end
    for j=1,2*f[1] do
        local angle=j*pi/f[1]+t*.04
        local r=17.+2.3*sin(j*3.67)
        local x,y=r*cos(angle),r*sin(angle)
        P.line(v,0,0,x,y,P.sand,saved and 170 or 48,1.)
        P.dot(v,x,y,1.66,saved and P.amber or P.note,213)
    end
    P.dot(v,0,0,10,P.cove,219)
    P.capsule(v,0,0,19,saved and P.amber or P.note)
end
local function signal(v,i,read,t)
    local c=read and P.amber or P.note
    wheel(v,c)
    -- A radial transcription of three distinct messages.
    for j=0,141 do
        local a=j*tau/142
        local gain=sin(a*11.+i*2.21)*cos(a*3.-i)*sin(a*7.-i*.9)
        local k=(.24+.76*math.abs(gain))*(.82+.17*sin(a*8.-t*1.7))
        local level=read and k or .13
        local x,y=cos(a),sin(a)
        P.line(v,x*66,y*66,x*(68.+43.*level),y*(68.+43.*level),c,read and 236 or 68,1.38)
        P.line(v,x*61,y*61,x*(59.-12.*level),y*(59.-12.*level),c,read and 136 or 82,1.)
    end
    P.arc(v,0,0,63.4,0,tau,c,114,.9)
    P.arc(v,0,0,39,0,tau,c,91,.81)
    P.capsule(v,0,0,58,c)
    for j=1,3 do
        local a=t*.23+j*tau/3.
        P.kite(v,cos(a)*39,sin(a)*39,3.7,3.7,c)
    end
end

local function split(s)
    -- Keep clause boundaries and punctuation together at all UI scales.
    if utf8.len(s)<=13 then return {s} end
    local a,b=s:find("。")
    if not a or utf8.len(s:sub(1,b))>17 or b==#s then a,b=s:find("，",utf8.offset(s,6)) end
    if b and b<#s then return {s:sub(1,b),s:sub(b+1)} end
    return {s}
end

---@param g ArkSession
local function contents(g,tab,index)
    if tab==1 then
        local p=assert(places[index],"Missing location")
        local entry=g.flowers:observation(index)
        local owned=g.flowers.saved[index]
        return p[1],entry[1],owned and split(entry[2]) or {p[2],p[3]},owned and "已采集花粉" or "野外待采集",owned
    end
    local read=g.dial.received[index]
    local l=g.dial:page(index)
    local h=hints[index]
    if not h then error("Missing record") end
    return read and l[1] or ("0"..index.."    /    信号未接入"),read and l[2] or h[1],
        read and {l[3],l[4],l[5]} or {h[2],h[3]},read and "记录已接入" or "等待连接",read
end

local M={}
---@param s ExpeditionConsole
function M.open(s,parent)
    local g=s.g
    local panel=UI.Panel{width=667,height=548,marginLeft=22}
    parent:AddChild(panel)
    ---@type integer[]
    local memory={1,1}
    local tab=1
    ---@type Widget
    local bookmark
    local function letters()
        local total=0
        for i=1,3 do if g.dial.received[i] then total=total+1 end end
        return total
    end
    local function canPin()
        return tab==1 and not g.player.riding and g.flowers:available(memory[1],g.journey.step)
    end
    local function track()
        if not canPin() then return end
        local f=g.flowers
        local stop=f.track and f.index==memory[1]
        f.pin,f.track=stop and 0 or memory[1],not stop
        if g.sound then g.sound:emit("ripple",nil,.227,1.46) end
        g.report("VH/LOGBOOK pin="..f.pin)
        s:panels(false,false)
    end
    local function current()
        return memory[tab] or 1
    end
    ---@param idx integer
    local function selectPage(idx)
        local wrap=(idx-1)%(tab==1 and 5 or 3)+1
        memory[tab]=wrap
        bookmark:SetVisible(canPin())
    end
    local function flip(index)
        tab=index
        selectPage(current())
    end
    local function reset()
        memory[1]=math.max(1,g.flowers.index)
        memory[2]=1
        for i=1,5 do if g.flowers.saved[i] then memory[1]=i end end
        for i=1,3 do if g.dial.received[i] then memory[2]=i end end
        if g.flowers.track and g.flowers.index~=0 then memory[1]=g.flowers.index end
        flip(not g.flowers.track and g.journey.step>=7 and letters()>0 and 2 or 1)
    end
    C.art(panel,0,0,667,548,function(v,w,h)
        C.back(v,w,h,P.amber)
        C.heading(v,"FIELD   JOURNAL","远征手记",P.amber)
        local i=current()
        local tag,title,body,status,saved=contents(g,tab,i)
        local c=tab==1 and P.aqua or P.amber
        nvgSave(v)
        nvgTranslate(v,163,251)
        if tab==1 then specimen(v,i,saved,s.clock) else signal(v,i,saved,s.clock) end
        nvgRestore(v)
        local x=325
        P.text(v,x,151,tag,14,c,P.left,248,1.31,true)
        P.text(v,x,199,title,26,P.foam,P.left,255,1.83,true)
        P.fade(v,x,229,197,1,c,211,0)
        for j,word in ipairs(body) do
            P.text(v,x,260+29*(j-1),word,16,P.ice,P.left,253,.48)
        end
        P.kite(v,x+6,360,5,6,saved and c or P.note,222,1.36)
        if saved then P.gleam(v,x+6,360,2,c,1.43) end
        P.text(v,x+24,360,status,14,saved and c or P.note,P.left,242,.83,true)
        P.line(v,24,471,w-24,471,P.muted,128,1.)
        P.text(v,27,500,"W / S  切换分类      A / D  翻页",14,P.note,P.left,254,.6)
        if not canPin() then
            local note
            if tab==1 then
                note=saved and "花粉已收入手记" or
                    g.player.riding and g.flowers:available(i,g.journey.step) and "下鞍后可追踪" or "当前区域无法追踪"
            else note=saved and "已保存至本次旅程" or "在金色灯环前按 E 接入" end
            P.text(v,w-25,500,note,14,c,P.right,230,.41)
        end
    end)
    for i=1,2 do
        C.key(panel,"index-"..i,319+(i-1)*166,26,158,42,"tab",
            function() return i==1 and ("花谱   "..g.flowers.count.." / 5") or ("收讯   "..letters().." / 3") end,
            function() flip(i) end,function() return tab==i end,i==1 and P.aqua or P.amber)
    end
    for i=1,5 do
        C.key(panel,"journal-"..i,25+(i-1)*124,406,118,40,"tab",function()
            if tab==1 then return (g.flowers.saved[i] and "◆   " or "")..g.flowers:observation(i)[1] end
            if i==1 then return "上一页" elseif i==5 then return "下一页" end
            return (g.dial.received[i-1] and "◆   " or "")..({"春分","夏至","协议"})[i-1]
        end,function()
            if tab==1 then selectPage(i)
            elseif i==1 or i==5 then selectPage(current()+(i==1 and -1 or 1))
            else selectPage(i-1) end
        end,function() return current()+tab-1==i end,P.amber)
    end
    bookmark=C.key(panel,"guide",441,483,199,40,"soft",function()
        return g.flowers.track and g.flowers.index==memory[1] and "Q   返回主线" or "Q   追踪这朵花"
    end,track,nil,P.aqua)
    return {enter=reset,update=function(c)
        if c.botany then track() return end
        local dir=c.z~=0 and c.z*2. or c.x
        if dir~=0 and dir~=s.pageKey then
            if math.abs(dir)>1 then flip(3-tab) else selectPage(current()+(dir<0 and -1 or 1)) end
        end
        s.pageKey=dir
    end}
end
return M
