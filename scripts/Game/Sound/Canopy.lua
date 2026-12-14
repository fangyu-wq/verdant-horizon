-- "A Door for the Wind" • 96 bpm • eight-bar ostinato, sixteen-bar answer.
-- Each loop is whole bars. Reverb tails wrap, so switching stems never moves the beat.
local Palette=require "Game.Sound.Palette"
local R=Palette.rate
local beat=.625
local bar=beat*4
local pi=math.pi
local music={}
---@type integer[][]
local harmony={
    {38,45,53,57,64}, {38,48,53,57,60}, {34,41,50,57,60}, {34,41,50,53,62},
    {41,48,53,57,64}, {36,43,52,55,62}, {31,38,53,58,62}, {33,40,50,55,64}
}
-- Unison and octave answer pass from the plucked glass to a breathy high reed.
local tune={
    {0.,69,.82},{.75,72,.43},{1.,74,.72},{1.75,76,.47},{2.5,77,.95},{4.5,72,.51},{6.,69,.54},
    {8.,65,.84},{9.5,69,.62},{11.,72,.84},{12.5,69,.46},{14.,65,.53},
    {16.,69,.76},{17.,72,.51},{18.5,79,.66},{20.,76,.75},{21.,74,.46},{22.5,72,.79},
    {24.,67,.66},{25.,70,.82},{26.5,74,.48},{27.,76,.47},{28.,72,.47},{30.,69,.63},
    {32.,62,.37},{33.5,69,.46},{36.,77,.61},{37.5,76,.47},{39.,74,.58},
    {40.,65,.51},{41.,69,.41},{42.,72,.54},{44.,74,.63},{45.5,81,.17},{47.,79,.25},
    {48.,77,.52},{49.5,76,.43},{51.,72,.61},{52.,67,.64},{53.,72,.48},{55.,74,.62},
    {56.,70,.61},{57.,67,.38},{59.,65,.41},{60.,64,.57},{61.5,69,.21},{63.,64,.48}
}
local function stereo(t) return {AudioBuffer(R,t),AudioBuffer(R,t)} end
---@param pair AudioBuffer[]
---@param voice AudioBuffer
local function place(pair,voice,t,gain,pan,slap)
    pair[1]:Mix(voice,t,math.sqrt(.5-.5*pan)*gain,true)
    pair[2]:Mix(voice,t+.0025*(pan+1),math.sqrt(.5+.5*pan)*gain,true)
    if slap then
        pair[1]:Mix(voice,t+beat*.748,gain*.196*(1.+pan),true)
        pair[2]:Mix(voice,t+beat*1.208,gain*.154*(1.-pan),true)
    end
end
local function voice(T,r,n,hold,growth)
    local f=T.Hz(n)
    local t=hold+.83
    local a=T.PadVoice(R,f,hold,growth,.83,.0042,r)
    a:Biquad(BIQUAD_LOWPASS,f*2.62+215,.721)
    local air=T.Noise(R,t,r):Biquad(BIQUAD_BANDPASS,f*2.01,3.)
    local env=AudioBuffer(R,t):Position():Multiply(pi):Sin():Clamp(0.,1.)
    air:Multiply(env)
    a:Mix(air,0,.124)
    local vib=AudioBuffer(R,t):Time():Multiply(2*pi*4.76):Sin():Multiply(.00231):Add(1.)
    local flute=AudioBuffer(R,t):AddOscillator(WAVE_SINE,vib:Multiply(f),0,.46)
    flute:AddOscillator(WAVE_SINE,f*2.008,.06,.087)
    a:Mix(flute:Multiply(env),0,1.)
    return a
end
function music.opening(T,r)
    local pair=stereo(bar*8)
    for i,chord in ipairs(harmony) do
        local at=(i-1)*bar
        for k,n in ipairs(chord) do
            local pad=voice(T,r,n,2.615,k==1 and .186 or .439+.124*math.sin(i))
            place(pair,pad,at+.013*k,.705/k^.52,k==1 and 0 or (k%2==0 and -.61 or .53))
            pad:Release()
            coroutine.yield()
        end
        local sub=AudioBuffer(R,bar+.42):AddOscillator(WAVE_TRIANGLE,T.Hz(chord[1])*.5,0,.63)
        sub:OnePole(119):Fade(.263,.579)
        place(pair,sub,at,.58,0)
        sub:Release()
    end
    for _,a in ipairs(pair) do a:Biquad(BIQUAD_HIGHPASS,29,.72):SoftClip(1.17) end
    return pair
end
function music.glass(T,r)
    local pair=stereo(bar*16)
    for i,n in ipairs(tune) do
        local at=beat*n[1]+.007*math.sin(i*.64)+.02
        local f=T.Hz(n[2])
        local pluck=T.Bell(R,f,2.732)
        pluck:Biquad(BIQUAD_LOWPASS,2260,.715)
        local tick=T.Burst(R,r,.082,.014,{bandpass=f*3,attack=.003})
        pluck:Mix(tick,.002,.083)
        place(pair,pluck,at,.81*n[3],.34*math.sin(i*1.7),true)
        pluck:Release()
        if i%4==0 then coroutine.yield() end
    end
    for i,n in ipairs({{34,74},{37,72},{40,69},{45,70},{48,69},{52,67},{56,65},{60,64}}) do
        local flute=voice(T,r,n[2],2.39,.418)
        place(pair,flute,n[1]*beat,.263,math.sin(i)*.31,true)
        flute:Release()
        coroutine.yield()
    end
    return pair
end
function music.pursuit(T,r)
    local pair=stereo(bar*8)
    local low=T.Thump(R,.727,171.,41.,.047,.181)
    low:Mix(T.Burst(R,r,.711,.136,{lowpass=417}),.009,.532)
    local skin=T.Modes(R,.72,{{91,.142,.84},{157,.081,.44},{231,.092,.23},{388,.076,.12}},r)
    skin:Mix(T.Burst(R,r,.34,.069,{lowpass=1345}),0,.43)
    local shell=T.Burst(R,r,.319,.054,{highpass=2410,lowpass=7991,attack=.005})
    local shaker=T.Grains(R,r,.132,47,{highpass=3981,gainDecay=.048})
    for i,chord in ipairs(harmony) do
        local start=(i-1)*bar
        local odd=i%2==1
        for k=0,15 do
            local at=start+k*beat/4
            if k==0 or k==6 or k==10 or not odd and k==14 then
                place(pair,low,at,k==0 and 1.12 or .728,0)
                local f=T.Hz(chord[1]+(k==10 and 12 or 0))
                place(pair,T.BassPluck(R,f,.43),at,.78,.07)
            end
            if k==4 or k==12 or (i==8 and k>12) then
                place(pair,skin,at,.54,k==4 and .193 or -.219,true)
                place(pair,shell,at+.009,.331,-.17)
            end
            if k%2==0 or k==15 then
                place(pair,shaker,at+.01+r:Range(.0,.012),k%4==0 and .091 or .16,math.sin(i+k)*.65)
            end
        end
        coroutine.yield()
    end
    return pair
end
function music.swell(T,r)
    local pair=stereo(bar*8)
    for i,chord in ipairs(harmony) do
        local at=(i-1)*bar
        for k=1,3 do
            local f=T.Hz(chord[k]+(k==3 and 12 or 0))
            local rise=T.BrassSwell(R,f,bar*1.18)
            place(pair,rise,at,.812/k^.71,k==2 and -.56 or k==3 and .44 or .04)
            rise:Release()
            coroutine.yield()
        end
        local voicing={chord[2],chord[3],chord[4],chord[2],chord[4],chord[5],chord[4],chord[3]}
        for slot,n in ipairs(voicing) do
            local j=slot-1
            local b=T.PadVoice(R,T.Hz(n),.088,.012,.38,.0068,r)
            b:Biquad(BIQUAD_LOWPASS,1633,.63):Fade(.016,.082)
            place(pair,b,at+beat*.5*j,.33*math.sin(pi*(j+1)/10)+.235,j%2==0 and .42 or -.33)
            b:Release()
        end
    end
    return pair
end
Palette.register("canopy",true,1,.799,music.opening)
Palette.register("seeds",true,1,.68,music.glass)
Palette.register("run",true,1,.906,music.pursuit)
Palette.register("chorale",true,1,.814,music.swell)
return Palette
