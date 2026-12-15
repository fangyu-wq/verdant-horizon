-- Transmitted-light botanical plates on the flooded greenhouse skyline.
-- Locations are public; field observations and letters must be earned.
local P=require "Game.Interface.Pen"
local C=require "Game.Interface.Controls"
local cos,sin,pi=math.cos,math.sin,math.pi
local tau=pi*2
local species={"Spring Orchid","Windseeker","Tidal Lantern","Coral Star","Ember Lotus"}
local pigments={{151,48,75},{154,72,17},{28,78,123},{81,62,122},{159,48,23}}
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
local controls={
    {"W A S D","移动，鼠标转向"},{"V","按住慢走"},{"C","蹲下或起身"},{"Shift","按住冲刺，跑动中点按滑铲"},
    {"空格","跳跃，水中按住上浮"},{"Shift","水中按住下潜"},
    {"F","唤起花信，标记机巧"},{"E","交互、上下鞍、采粉"},{"Q","追踪花谱或返回主线"},
    {"右键","按住瞄准并蓄力"},{"左键","蓄满后发射"},{"R","返回最近的同步点"}
}
local function instructions(v)
    P.title(v,112,175,"操作指南",44,P.carbon)
    for i,item in ipairs(controls) do
        local x=116+551*((i-1)//6)
        local y=264+56*((i-1)%6)
        P.box(v,x,y-16,87,32,P.graphite,147,1,3)
        P.text(v,x+44,y,item[1],16,P.carbon,P.mid,255,.4,true)
        P.text(v,x+115,y,item[2],18,P.carbon)
    end
    P.line(v,116,602,1124,602,P.graphite,90)
    P.text(v,116,652,"唤起花信后，让机巧停留在视野中央，就能记入图鉴。",17,P.carbon,P.left,255,.5)
end
local function wheel(v,c)
    P.dot(v,0,0,128,P.paper,174)
    P.arc(v,0,0,128,0,tau,c,173,1)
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
local function signal(v,i,read,t)
    local c=read and P.oxide or P.slate
    wheel(v,c)
    -- A radial transcription of three distinct messages.
    for j=0,141 do
        local a=j*tau/142
        local gain=sin(a*11.+i*2.21)*cos(a*3.-i)*sin(a*7.-i*.9)
        local k=(.24+.76*math.abs(gain))*(.82+.17*sin(a*8.-t*1.7))
        local level=read and k or .18+.4*k
        local x,y=cos(a),sin(a)
        P.line(v,x*66,y*66,x*(68.+43.*level),y*(68.+43.*level),c,read and 236 or 139,1.38)
        P.line(v,x*61,y*61,x*(59.-12.*level),y*(59.-12.*level),c,read and 136 or 82,1.)
    end
    P.arc(v,0,0,63.4,0,tau,c,114,.9)
    P.arc(v,0,0,39,0,tau,c,91,.81)
    P.crest(v,0,0,58,c)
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
        return p[1],entry[1],owned and split(entry[2]) or {p[2],p[3]},owned
    end
    local read=g.dial.received[index]
    local l=g.dial:page(index)
    local h=hints[index]
    if not h then error("Missing record") end
    return read and l[1] or "信号未接入",read and l[2] or h[1],
        read and {l[3],l[4],l[5]} or {h[2],h[3]},read
end

local function thumbnail(v,g,i,selected,hover,bloom)
    local size=43+10*hover+(selected and 12*bloom or 0)
    local ink=selected and pigments[i] or P.graphite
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
        memory[2]=1
        for i=1,5 do if g.flowers.saved[i] then memory[1]=i end end
        for i=1,3 do if g.dial.received[i] then memory[2]=i end end
        local recent=g.journey.visible>0 and g.journey.plate
        if g.flowers.track and g.flowers.index~=0 then memory[1]=g.flowers.index
        elseif recent then memory[1]=recent end
        flip(not recent and not g.flowers.track and g.journey.step>=7 and letters()>0 and 2 or 1)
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
            nvgTranslate(v,855,368)
            nvgScale(v,1.41+.21*k,1.41+.21*k)
            signal(v,i,saved,s.clock)
        end
        nvgRestore(v)
        local x=52
        local ink=tab==1 and pigments[i] or P.slate
        local number="0"..i
        if tab==2 and saved then number,tag=tag:sub(1,2),tag:gsub("^%d+%s*/%s*","") end
        P.title(v,x,159,number,25,ink,P.left,1,255*k)
        P.line(v,x+49,160,x+101,160,ink,202*k,1.3)
        P.text(v,x+122,159,tag,17,P.graphite,P.left,255*k,2.4)
        P.title(v,x-5,239+14*(1-k),title,tab==1 and 84 or 52,P.carbon,P.left,tab==1 and 9 or 2,255*k)
        P.title(v,x,317,tab==1 and species[i] or "Transmission",46,ink,P.left,.4,255*k,"caption")
        for j,word in ipairs(body) do
            local f=P.ease((age-.045*j)/.32)
            P.text(v,x,382+35*(j-1)+9*(1-f),word,20,P.carbon,P.left,255*f,1.1)
        end
        if not canPin() then
            local note
            if tab==1 then
                note=saved and "花粉已收入手记" or
                    g.player.riding and g.flowers:available(i,g.journey.step) and "下鞍后可追踪" or "当前区域无法追踪"
            else note=saved and "已保存至本次旅程" or i==3 and "在主轴下方按 E 接入" or "在金色灯环前按 E 接入" end
            local y=tab==1 and 494 or 510
            if saved then P.floret(v,x+13,y,14*k,ink)
            else P.line(v,x,y,x+22*k,y,P.graphite,164*k,1.3) end
            P.text(v,x+40,y,note,17,saved and ink or P.graphite,P.left,255*k,1.1)
        end
    end)
    for i=1,3 do
        C.key(panel,"index-"..i,318+(i-1)*190,4,184,72,"section",function()
            if i==3 then return "操作指南" end
            return i==1 and ("野外花谱    "..g.flowers.count.." / 5") or ("方舟收讯    "..letters().." / 3")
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
            local name=({"上一页","春分","夏至","协议","下一页"})[i]
            local active=current()==i-1
            if g.dial.received[i-1] then P.floret(v,48,22,11,P.oxide) end
            P.text(v,48,57,name,17,active and P.oxide or hot and P.carbon or P.graphite,P.mid,255,1.3,active)
            P.line(v,11,82,85,82,P.oxide,(active or hot) and 226 or 64,active and 2 or 1)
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
