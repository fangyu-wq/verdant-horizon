-- Transmitted-light botanical plates on the flooded greenhouse skyline.
-- Locations are public; field observations and letters must be earned.
local P=require "Game.Interface.Pen"
local watermark=require "Game.Interface.Receiver"
local C=require "Game.Interface.Controls"
local cos,sin,pi=math.cos,math.sin,math.pi
local tau=pi*2
local species={"Spring Orchid","Windseeker","Tidal Lantern","Coral Star","Ember Lotus"}
local pigments={{151,48,75},{154,72,17},{28,78,123},{81,62,122},{159,48,23}}
local places={
    {"暮色岬  /  南坡","转身朝南，沿花径回到坡顶。","小径旁有一朵合拢的粉色花苞。"},
    {"暮色岬  /  西脊","沿着花径西南侧的山脊走。","夕阳下，灌木间透出温暖的金光。"},
    {"沉海方舟  /  潮下","穿过西侧观测站后的两根桥桩，","沿海带林向西，留意水下的青光。"},
    {"沉海方舟  /  展厅外","带上灯芯，绕过巨屏向东游。","在展厅外墙的暗影里寻找紫光。"},
    {"黑曜炼铸厂  /  西炉","等三道阀泄压，向西侧炉口走。","最后一朵红花生长在余烬中。"}
}
---@type string[][]
local hints={
    {"潮下观测站","游到西边金色铜壳旁的蜜栗豚身边。","松开方向键，等它们吐出气泡。"},
    {"深水观测站","横游穿过东边铜壳前的银鱼群。","游到哪，鳐灯就照到哪。"},
    {"泵站值班簿","开主阀后退到圈外。西舷停一拍，","东舷踩三盏灯。最后去主轴嵌灯。"}
}
local controls={
    {"W A S D","移动，鼠标转向"},{"V","按住慢走"},{"C","蹲下或起身"},{"Shift","按住冲刺，跑动中点按滑铲"},
    {"空格","跳跃，水中按住上浮"},{"Shift","水中按住下潜"},
    {"E","上鞍、扬帆、取芯、开主阀、嵌灯"},{"F","可选：用潮音唤醒陆地野花"},{"Q","追踪花谱或返回主线"},
    {"右键","按住观察机巧，完成写生"},{"松手","西站借泡，侧廊借力，出口上浮"},{"R","返回最近的同步点"}
}
local function instructions(v)
    P.stamp(v,1,102,165,65,-.14)
    P.title(v,163,159,"操作指南",42,P.carbon)
    P.title(v,384,165,"Field guide",36,P.lagoon,P.left,1,245,"caption")
    for i,item in ipairs(controls) do
        local x=76+577*((i-1)//6)
        local y=267+56*((i-1)%6)
        local ink=i<=6 and P.lagoon or P.oxide
        P.line(v,x+109,y+26,x+491,y+26,ink,55)
        P.band(v,x,y-15,88,34,ink,250,5)
        P.box(v,x+3,y-12,82,28,P.sand,115,1,3)
        P.text(v,x+44,y,item[1],16,P.foam,P.mid,255,.4,true)
        P.text(v,x+115,y,item[2],18,P.carbon)
    end
    P.stamp(v,2,109,658,54,-.12)
    P.stamp(v,3,165,654,54,.1)
    P.text(v,218,654,"信会自动收好。开主阀后退到圈外，先去哪边收信就先去哪边。西舷站稳，东舷走过三盏灯。",18,P.carbon,P.left,255,.5)
end
-- Pivot where each individual stem touches water, not at the centre of its sheet.
local stem={.218,.051,.72,.562,.117}
local function portrait(v,i,t,k,dir)
    local full=526
    local size=full-32*(1-k)
    local root=(stem[i]-.5)*full
    nvgSave(v)
    nvgTranslate(v,root,0)
    nvgRotate(v,.011*sin(t*.7+i)+dir*.115*(1-k))
    P.print(v,"Plate"..i..".png",-size*stem[i],-size,size,size*1.15625,k)
    nvgRestore(v)
    nvgSave(v)
    nvgTranslate(v,root,0)
    nvgScale(v,1,.095)
    for j=1,3 do
        local u=(t*.18+j/3)%1
        local r=16+112*u
        P.arc(v,0,0,r,.24,pi-.36,P.slate,148*k*sin(u*pi),1.6)
        P.arc(v,0,0,r,pi+.3,tau-.63,P.slate,96*k*sin(u*pi),1.4)
    end
    nvgRestore(v)
end

local drift={{-308,-237,52,.8},{-359,-175,27,2.1},{271,-419,38,-.6},{319,-387,18,2.2},{-296,-87,22,-1.3}}
local function specimen(v,i,previous,t,age,dir)
    if previous and age<.31 then portrait(v,previous,t,(1-age/.31)^2,-dir) end
    portrait(v,i,t,P.ease(age/.64),dir)
    for j,s in ipairs(drift) do
        local k=P.ease((age-.046*j)/.85)
        local phase=t*(.47+.059*j)+j*2
        local d=s[3]
        nvgSave(v)
        nvgTranslate(v,s[1]+19*sin(phase)+dir*62*(1-k),s[2]+14*cos(phase*.76)-51*(1-k)-29*sin(k*pi))
        nvgRotate(v,s[4]+.58*sin(phase*.83)+dir*(1-k))
        nvgScale(v,1,.72+.24*cos(phase))
        nvgIntersectScissor(v,-d*.5,-d*.5,d,d)
        P.print(v,"Petals.png",(.5-i)*d,-((j-1)%3+.5)*d,5*d,3*d,.82*k)
        nvgRestore(v)
    end
end
local function letter(v,i,read,t,mark)
    local c=read and pigments[i+2] or P.graphite
    nvgRotate(v,.09+.012*sin(.73*t))
    nvgBeginPath(v)
    nvgRect(v,-204,-142,418,308)
    nvgFillPaint(v,nvgBoxGradient(v,-165,-98,344,228,6,35,nvgRGBA(1,21,34,118),nvgRGBA(1,21,34,0)))
    nvgFill(v)
    P.band(v,-173,-109,346,223,P.earth,135,3)
    P.band(v,-173,-111,346,223,P.paper,255,3)
    P.print(v,"Dusk.jpg",-172,-110,344,221,.68)
    for side=-1,1,2 do
        for j=0,23 do
            local x=-165+j*14
            P.line(v,x,side*103,x+5,side*103-6,j%2==0 and P.lagoon or P.wax,208,5)
        end
    end
    P.box(v,-164,-92,328,184,c,102,.7)
    if not read then
        for side=-1,1,2 do
            P.line(v,side*163,-91,0,8,P.graphite,147,1.4)
            P.line(v,side*163,91,side*36,-13,P.graphite,94,1)
        end
        P.stamp(v,i+1,120,-63,58,-.17)
        P.seal(v,0,7,26)
        P.text(v,0,59,"SEEDWAKE    /    0"..i,9,c,P.mid,255,1.56,true)
        return
    end
    P.line(v,62,-81,62,79,c,136,.65)
    P.text(v,112,-67,"SEEDWAKE",9,c,P.mid,255,1.32,true)
    P.text(v,112,-53,({"WEST CHANNEL","EAST CHANNEL","LIGHTKEEPER"})[i],7,c,P.mid,241,.7,true)
    P.stamp(v,i+1,-53,-3,214,-.203)
    for k=0,3 do
        nvgBeginPath(v)
        local y=21+k*6
        nvgMoveTo(v,4,y)
        nvgBezierTo(v,32,y-18,49,y+15,99,y-4)
        nvgStrokeColorRGBA(v,c[1],c[2],c[3],201)
        nvgStrokeWidth(v,1.2)
        nvgStroke(v)
    end
    nvgTranslate(v,99,25)
    nvgRotate(v,-.27)
    P.dot(v,0,0,54,P.paper,229)
    P.arc(v,0,0,54,0,tau,c,235,1.6)
    P.arc(v,0,0,50,0,tau,c,190,.7)
    P.text(v,0,-36,"N° 0"..i,9,c,P.mid,255,1.36,true)
    if mark and mark~="" then
        watermark(v,mark,0,-4,68,c)
        P.text(v,0,25,mark,12,c,P.mid,240,2.2,true)
    else
        P.crest(v,0,-3,42,c)
        P.text(v,0,29,"已收录",10,c,P.mid,240,1.8,true)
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
        return p[1],entry[1],owned and split(entry[2]) or {p[2],p[3]},owned
    end
    local read=g.dial.received[index]
    local l=g.dial:page(index)
    local h=hints[index]
    if not h then error("Missing record") end
    return read and l[1] or "尚未收到",read and l[2] or h[1],
        read and {l[3],l[4],l[5]} or {h[2],h[3]},read
end

local function thumbnail(v,g,i,selected,hover,bloom)
    local size=43+10*hover+(selected and 12*bloom or 0)
    local ink=selected and pigments[i] or P.graphite
    if selected or hover>0 then
        P.band(v,5,1,86,110,P.paper,212,4)
        P.box(v,5,1,86,110,ink,selected and 151 or 102*hover,1.2,4)
    end
    P.posy(v,i,48,40-5*hover,size,selected and 1 or .62+.38*hover)
    if g.flowers.saved[i] then P.floret(v,83,18,8,P.oxide) end
    P.text(v,48,87,g.flowers:observation(i)[1],16,ink,P.mid,255,1.1,selected)
    if selected then P.line(v,21,108,21+54*bloom,108,ink,230,2) end
end

local M={}
---@param s ExpeditionConsole
function M.open(s,panel)
    local g=s.g
    ---@type integer[]
    local memory={1,1,1}
    local tab,turned=1,0.
    ---@type integer|nil
    local previous
    local direction=1
    ---@type Widget[]
    local pages={}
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
    local function selectPage(idx,entering)
        local wrap=(idx-1)%(tab==1 and 5 or 3)+1
        if wrap==current() and not entering then return end
        turned=s.clock
        previous=tab==1 and current()~=wrap and current() or nil
        direction=idx<current() and -1 or 1
        if previous and g.sound then g.sound:emit("ripple",nil,.092,1.1+.06*wrap) end
        memory[tab]=wrap
        bookmark:SetVisible(canPin())
        for _,page in ipairs(pages) do page:SetVisible(tab~=3) end
    end
    local function flip(index)
        tab=index
        selectPage(current(),true)
    end
    local function reset()
        memory[1]=math.max(1,g.flowers.index)
        for i=1,5 do if g.flowers.saved[i] then memory[1]=i end end
        local count=letters()
        if count==2 then memory[2]=3-g.dial.first
        elseif count==1 then memory[2]=g.dial.first
        else memory[2]=count==3 and 3 or 1 end
        local recent=g.journey.visible>0 and g.journey.plate
        if g.flowers.track and g.flowers.index~=0 then memory[1]=g.flowers.index
        elseif recent then memory[1]=recent end
        flip(not recent and not g.flowers.track and g.journey.step>=7 and count>0 and 2 or 1)
    end
    C.art(panel,0,0,1240,724,function(v)
        if tab==3 then
            instructions(v)
            return
        end
        local i=current()
        local tag,title,body,saved=contents(g,tab,i)
        local age=s.clock-turned
        local k=P.ease(age/.42)
        nvgSave(v)
        if tab==1 then
            nvgTranslate(v,855,625)
            specimen(v,i,previous,s.clock,age,direction)
        else
            nvgTranslate(v,871,380)
            nvgScale(v,1.47+.23*k,1.47+.23*k)
            letter(v,i,saved,s.clock,saved and i==3-g.dial.first and g.dial.passage)
        end
        nvgRestore(v)
        local x=52
        local ink=tab==1 and pigments[i] or pigments[i+2]
        local number="0"..i
        if tab==2 and saved then number,tag=tag:sub(1,2),tag:gsub("^%d+%s*/%s*","") end
        P.band(v,x,139,58,35,ink,245*k,2)
        P.title(v,x+29,156,number,22,P.foam,P.mid,1,255*k)
        P.text(v,x+76,156,tag,17,ink,P.left,255*k,2.1,true)
        P.title(v,x-5,239+14*(1-k),title,tab==1 and 84 or 52,P.carbon,P.left,tab==1 and 9 or 2,255*k)
        P.title(v,x,317,tab==1 and species[i] or "Letters from the tide",46,ink,P.left,.4,255*k,"caption")
        for j,word in ipairs(body) do
            local f=P.ease((age-.045*j)/.32)
            P.text(v,x,382+35*(j-1)+9*(1-f),word,20,P.carbon,P.left,255*f,1.1)
        end
        if not canPin() then
            local note
            if tab==1 then
                note=saved and "花粉已收入手记" or
                    g.player.riding and g.flowers:available(i,g.journey.step) and "下鞍后可追踪" or "当前区域无法追踪"
            else note=saved and "已收入远征手记" or i==3 and "在主轴下方按 E 装入灯芯" or "无需按键，信会自动收好" end
            local y=tab==1 and 494 or 510
            if saved then P.crest(v,x+13,y,27*k,ink)
            else P.line(v,x,y,x+22*k,y,P.graphite,164*k,1.3) end
            P.text(v,x+40,y,note,17,saved and ink or P.graphite,P.left,255*k,1.1)
        end
    end)
    for i=1,3 do
        C.key(panel,"index-"..i,318+(i-1)*190,4,184,72,"section",function()
            if i==3 then return "操作指南" end
            return i==1 and ("野外花谱    "..g.flowers.count.." / 5") or ("潮下来信    "..letters().." / 3")
        end,function() if tab~=i then flip(i) end end,function() return tab==i end)
    end
    for i=1,5 do
        local hot,changed=false,-1.
        pages[i]=C.art(panel,30+(i-1)*96,567,96,119,function(v)
            if tab==1 then
                local t=P.ease((s.clock-changed)*6)
                thumbnail(v,g,i,current()==i,hot and t or 1-t,P.ease((s.clock-turned)/.36))
                return
            end
            local name=({"上一页","春分","大潮","交接","下一页"})[i]
            local active=current()==i-1
            if i==1 or i==5 then
                local side=i==1 and -1 or 1
                local x=48+side*(hot and 22 or 17)
                for j=-1,1,2 do P.line(v,x-10*side,39+j*8,x,39,P.lagoon,231,1.8) end
                P.line(v,48-15*side,39,x,39,P.lagoon,231,1.8)
            else
                P.stamp(v,i,48,35,active and 57 or 43,active and -.12 or .045,g.dial.received[i-1] and 1 or .31)
                if not g.dial.received[i-1] then P.envelope(v,48,35,25,P.foam,true) end
            end
            P.text(v,48,90,name,17,active and P.oxide or hot and P.carbon or P.graphite,P.mid,255,1.3,active)
            if active or hot then P.line(v,18,109,78,109,P.oxide,225,2) end
        end,{id="journal-"..i,cursor="pointer",
            onPointerEnter=function() hot,changed=true,s.clock end,
            onPointerLeave=function() hot,changed=false,s.clock end,
            onClick=function()
                if tab==1 then selectPage(i)
                elseif i==1 or i==5 then selectPage(current()+(i==1 and -1 or 1))
                else selectPage(i-1) end
            end})
    end
    bookmark=C.key(panel,"guide",52,466,242,56,"track",function()
        return g.flowers.track and g.flowers.index==memory[1] and "返回主线" or "追踪这朵花"
    end,track)
    return {enter=reset,update=function(c)
        if c.botany then track() return end
        local dir=c.z~=0 and c.z*2. or c.x
        if dir~=0 and dir~=s.pageKey then
            if math.abs(dir)>1 then flip((tab-1+(dir>0 and -1 or 1))%3+1)
            elseif tab~=3 then selectPage(current()+(dir<0 and -1 or 1)) end
        end
        s.pageKey=dir
    end}
end
return M
