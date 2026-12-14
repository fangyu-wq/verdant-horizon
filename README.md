# 潮下春信 · Seedwake

![潮下春信 · 飞越暮色岬与沉海穹顶，实机预告片第 474 帧](docs/captures/M6/SeedwakeIntro.png)

春分那天，守种人写道：「阿蕊，你带回来的那朵花开了。」夏至，海水没过了树冠。

两百年后，你将扮演探险者涅里斯，在暮色岬的银芒丛中唤来渡穗，骑着它穿过破损的穹顶，潜入海底寻回这两封信。沉海方舟里，39,018 份种子还在等一场春雨。

## 启程

实机画面：[游戏开场](docs/captures/M6/SeedwakeArrival.png) · [暮色岬玩家视角](docs/captures/M6/M6Official.png) · [远征手记](docs/captures/M6/SeedwakeBook.png)

**从 GitHub 下载后**，请先准备 Windows、支持 Vulkan 的显卡、Python 3.12 和 UrhoX。仓库包含 Lua 源码、场景和烘焙资源，不含引擎程序。使用发行版时，在[启动器配置](tools/horizon.py)中把 `BIN` 指向本机套件目录 `0.9.0-beta.79_20261210.125401.2bc62e583d77`，然后双击 [Play-beta79.cmd](Play-beta79.cmd)。游玩无需重新烘焙。

**已有本地引擎源码构建时**，将 `SOURCE` 指向对应的 UrhoXEditor 根目录，双击 [启动源码版.cmd](启动源码版.cmd)。两个入口都用 Vulkan 加载同一份 [Main.xml](assets/Scenes/Main.xml)。首次启动会编译着色器，请保留命令窗口，等「风过银芒」出现。源码版缺少文件时会提示，不会自动换成原版。

M6 的[海岸植被与披风](docs/captures/M6/M6Bound_Levee.png)和[逆光发丝](docs/captures/M6/M6Bound_Sunward.png)已并入根目录工程。两个入口只切换运行时，不切换美术版本。日常修改使用 `scripts/`、`assets/` 和 `tools/`；[迭代记录](docs/captures/M6/GroveAB.json)、历史视频和已构建的 Web 包不参与本地场景加载。

本机需要 Python 3。`Play.cmd` 调用同目录的 `Play.ps1`，运行策略仅对这次启动生效。Windows 游玩与截图默认使用 `E:\Maker\UrhoXEditor\build_agent\bin\UrhoXRuntime.exe`（Release），加 `--beta79` 可切回发行版。修改运行时纹理配方后重启游戏即可；地表和断桥的离线贴图按[程序化制作入口](#程序化制作入口)分别重烘。修改引擎 C++ 后才需重新编译运行版。场景烘焙、反射探针、PV、资源校验和 Web 构建沿用原工具链。

**在 Windows 上用浏览器试玩**：如果拿到的是 Web 候选 ZIP，请完整解压到空目录，双击其中的 `PlayWeb.cmd`。需要 Python 3、网络和支持 WebGPU 的桌面 Chrome 或 Edge，不需要编辑器。保持命令窗口打开，等场景预热约一分钟。看到暮色岬后点击画面，按 W 前进，按 C 潜行。退出时关闭命令窗口。

工程目录的 [PlayWeb.cmd](PlayWeb.cmd) 会用 beta.79 工具链在临时目录构建当前源码。新克隆的工程请先在根目录新建空目录 `packages`，并安装 Python 的 `requests` 包。两种入口均只在本机打开，仍需联网加载官方播放器和依赖。

**在自己的 Tailscale 网络里试玩**：主机连上已启用 HTTPS 的 Tailscale 后，在工程根目录运行 `python -B -u -X utf8 tools\web_preview.py --tailnet`。等终端显示 `Available within your tailnet`，复制 `Private playtest` 后的完整网址，在有权访问主机 8443 端口的设备上打开。只提供客户端和网页运行时，不上传到发行平台。主机和命令需保持运行，按 Ctrl+C 停止。修改资产后重启命令会重新构建；保留本机 `.amp/in/vh-playtest.key` 即可沿用同一网址。请勿公开此文件或链接。

**准备 Web 构建目录**：运行 `python -B -X utf8 tools\web_release.py --directory`。脚本检查资源完整性，输出包含 `.project/project.json` 和 `dist/` 的独立目录，供官方上传器读取。保留其中的 `web-runtime/`，编辑器重新构建会清空版本目录并换回未修复的引擎入口。省略 `--directory` 则生成本机试玩 ZIP。两种方式均不上传。

| 动作 | 键鼠 |
|---|---|
| 移动、环顾 | WASD、鼠标 |
| 步行 | 按住 V + WASD，松开 V 恢复跑步 |
| 潜行、离开潜行 | C |
| 跳跃、上浮 | 空格 |
| 冲刺、骑乘加速、下潜 | 按住 Shift |
| 滑铲 | 跑动时点按 Shift，或高速奔跑中按 C |
| 唤起花信 | F。让回应花信的机巧在画面中央停留片刻，可以补全野外图鉴 |
| 追踪花谱、切回主线 | Q |
| 拉弓、发射光箭 | 按住鼠标右键，准星充满后点左键 |
| 上下鞍、读取、确认 | E |
| 返回最近同步点，终章看向信标 | R |
| 暂停、打开远征手记、恢复鼠标 | Esc |
| 渲染与美术检视台、自由相机 | Tab、F9 |

## 沿金色标记前进

![暮色岬花径上的涅里斯](docs/captures/M5_Hero/Haven_Tripo.png)

[看暮色岬正面](docs/captures/M5_Hero/Front_Tripo.png) · [炼铸厂特写](docs/captures/M5_Hero/Visage_Tripo.png) · [水下潜泳](docs/captures/M5_Hero/Grotto_Tripo.png) · [检视台](docs/captures/M5_Hero/Console_Tripo.png)

**暮色岬**　走进白穗高草，按 C 蹲下，确认左下角显示「藏身银芒」。靠近渡穗，按 F 唤起花信。等它走来、低头收帆，靠近鞍座按 E 上鞍。错过时机可再次呼唤。上桥后注意红眼追猎者，到闸门前下鞍，瞄准封印的金色圆心。

**沉海方舟**　从断桥尽头跃下，按 Shift 潜到水面下 8 米左右。靠近海带林中发出金光的观测站，先后顺序不限。避开滤光鳐腹灯扫过的区域，到达金色环附近按 E。

![种源信号](docs/captures/M3/seedeast1.png)

W 或 S 切换圆环，A 或 D 转动当前环，使实心菱形落在空槽内。F 可显示当前环的方向和格数。所有环都变为青色后按 E 写入。Esc 断开当前连接。读完两封信，到展厅巨屏前取走密钥，从巨屏侧廊绕过，沿蓝灯穿越海蚀洞。接近出水坡道时按住空格并向前游。

**黑曜炼铸厂**　留意抱种花母展开的双层花冠。按 F 照出三处封片，先解除金色装甲，再击中青色能量罐。红圈锁定脚下时离开范围。三组装甲失效后，去旋转光环下的控制台写入新的种源指令，再到圆台中央按 E。灯塔尽数点亮后可自由环顾，按 E 再次启程。

## 走一条开满花的路

金色菱形指向主线。按 Q 追踪附近的花，跟随青色花朵标记。接近 20 米内按 F，花瓣会舒展。停步观察时镜头会从肩侧带出花冠。靠近花心，看到 E 时采粉。每种花粉能恢复 16 点生命，在最终升降台上长出一朵同种的花。

按 Esc 打开**远征手记**。W / S 在花谱和收讯间切换，A / D 翻页，也可以直接点页签。选中本区未采集的花按 Q，会合上手记并指向这株花。再次按 Q 返回主线。手记可重读两封信和种源协议，回到同步点会保留本次旅程的收集进度。

![远征手记中的位置提示](docs/captures/M6/SeedwakeBook.png)

| 花谱 | 寻找位置 |
|---|---|
| 眠春兰、向风葵 | 启程时转身，沿身后的花坡与山脊寻找。骑上渡穗之前返回银芒丛 |
| 潮汐灯 | 沉没展厅以西，穿过西侧观测站后方两根穹顶基座之间的缺口，潜到约 10 米深 |
| 紫星珊 | 拿到覆盖密钥后，从巨屏右边出去，贴着外墙绕到东边的海带林 |
| 烬心莲 | 守卫休眠后，去圆形炼铸厅西侧的炉口找一朵红花 |

## 检视与重玩

Tab 打开检视台后，可以拖动时间、预览天气、对照渲染通道，或在右侧的「方舟机巧图鉴」中转动模型并切换至内部结构。「重置破坏」会复原闸门与装甲，保留花谱、图鉴与已读记录。若在门洞内操作，会回到桥上的安全位置。在升降台启动前重置守卫，需再次通过战斗。F9 切入自由相机后，用空格或鼠标右键升降、Shift 加速、滚轮调焦。再次按 F9 回到角色。Esc 菜单可回同步点、重新启程或退出。同步点只在本次旅程内有效。重新启程会清空本轮进度。

展厅屏幕会把原生解码的 180 帧影像缓存在显存中，按原有 30 fps 循环播放。帧数据占约 633 MiB。需要降低显存占用时用 `.\Play.cmd -vh-loopcache=0` 直接解码循环。首次解码和连续上传的开销会因机器而异。

## 实机短片

仓库提供录制工具，不附带历史成片。录制后在 `docs/pv/` 查看 `PV_4K_60fps_Master.mp4`、`PV_1080p_60fps_Share.mp4`（各 75 秒）和 `PV_Vertical_15s_Highlight.mp4`（9∶16，15 秒）。

三版均为 60 fps。观看成片不需要安装引擎。旧版截图和历史成片保留当时的草色与机械造型。重录时会读取当前的银芒、渡穗、滤光鳐与抱种花母。最后 7 秒以同一机位展示造型、材质、雨湿反射、体积光与最终画面。

- **重新录制**　双击启动后按 Tab，点「录制实机 PV」，或在根目录运行 `.\Play.cmd --record-pv`。录制会结束当前游玩，按固定的八段运镜重演。请保留启动器窗口，让录制、转码和检查一并完成。所有版本检查通过后才开始替换文件。缺少部分版本、缺少记录或旧成片的 SHA-256 已变时会暂停。
- **所需空间**　C 盘预留 121 GB 可用空间。4,500 帧原生 3840×2160 无损帧占约 112 GB。录制成功会清理该次缓存。固定步长为 1/60 秒，实际耗时随机器而变。
- **制作环境**　使用 beta.79、Python 3.12、NumPy、SciPy、psutil 和 PATH 中的 FFmpeg 9.0、ffprobe。程序从 SoundSynth 导出分轨，每帧对应 800 个 48 kHz 采样点。竖屏版重新选取焦点，保留原始纵向视野，另编 15 秒配乐。
- **核对**　录制成功后，运行 `.\Play.cmd --check` 或 `.\Play.ps1 --check` 可在本机只读核对场景依赖、地形和三版视频。它会比对拍摄时的项目指纹，提示录制后是否改过场景或制作源。`docs/pv/Projection.json` 记录片源、事件帧、声轨、编码参数、逐帧检查和成片哈希。要比对原始声音和画面，可在录制命令追加 `--keep-rushes` 并运行 `python -B tools/cutcheck.py --full --vmaf`。`--full` 另取逐帧完整像素指纹，并比对整轨和每半秒起算的一秒音频窗。`--vmaf` 会追加分享版与全部 4,500 张原始画面的对照。保留模式会留下当次临时帧供检查，默认模式更适合日常使用。

## 程序化制作入口

日常游玩和录制直接使用已烘焙的 [Neris.mdl](assets/Models/Neris.mdl) 与六套角色材质。下列操作会重建对应的项目文件，仅在修改制作源时执行。所有命令均从根目录运行，脚本位于 [scripts/_proc](scripts/_proc)。角色重绑需要 Pillow、Numba、Blender 5.2 和未随仓库分发的 `.cache/tripo/Neris_Tripo_H35.glb` 原件。首次 `--bake` 如果没有 `Neris.skin` 缓存，也会触发重绑并检查原件的 SHA-256。

| 制作内容 | 入口与次序 |
|---|---|
| 真实地形、海床与开洞 | `python -B scripts/_proc/Coast.py` 内部调用 WorldTerrainCLI。再运行 `python -B scripts/_proc/Habitat.py` 重建种植点与林下遮蔽、银芒远景覆盖图。只再生覆盖图可加 `--cover-only` |
| 土路、草地、岩壁和潮滩 | 修改 [Strata.lua](scripts/_proc/Strata.lua) 或 [Headland.xml](assets/Materials/Headland.xml) 的 `WTDetail` 首值后，运行 `python -B tools/tideforge.py --strata`。源码版按地面实际尺寸生成纹理，Pillow 打包成 [八张贴图](assets/Textures/Strata)。重启游戏即可，不用重建地形或场景。`Coast.py` 不再覆盖这些贴图 |
| 断桥与机巧的金属、釉面 | 修改 [Tideforge.lua](scripts/_proc/Tideforge.lua) 后运行 `python -B tools/tideforge.py`，用源码版 TextureBaker Graph 和 Pillow 写入 [九张贴图](assets/Textures/Tideforge)，并用 beta.79 补齐元数据。机巧按自身 UV 读取釉面和铜材，磨损会随关节运动。无需重烘场景，两个入口都直接读取成图 |
| 榕树、棕榈和林下蕉叶 | `python -B tools/tideforge.py --bark` 用源码版生成树皮与地衣。`python -B scripts/_proc/Foliage.py` 用 NumPy、SciPy 和 Pillow 生成叶色、法线、透光和粗糙度贴图。两步可独立执行，重启游戏即可。只有修改 [树形](scripts/_proc/Woodland.lua) 时才需要按下方场景流程重建模型和林地边界 |
| 星空、体积云、粒子、展厅影像 | 分别运行 `scripts/_proc/` 中的 `SkyNoise.py`、`Westerly.py`、`Squall.py`、`Transmission.py` |
| 人物与动作 | `.\Play.cmd --tailor --bake` 由 H3.5 原网格和内嵌贴图生成分区 PBR，Blender 绑定 119 根骨骼，再生成 18 段动作、MDL、编辑器预制体和场景 |
| 场景与通用模型 | `.\Play.cmd --bake` 运行 `Bake.lua`，写入 `assets/Scenes/Main.xml`、模型和关联元数据 |
| 景物反射 | 场景稳定后用 `.\Play.cmd --survey-probes` 采集三处 HDR 六面图并预滤波。结果写入 `assets/Reflections` |
| UUID 校验与补齐 | `.\Play.cmd --meta` 只调用指定版本的 `project_builder.py --meta-only` |

### 涅里斯的蒙皮与步态

[原版与优化版左右对比](docs/captures/M5/NerisCompare.mp4) · [四套步态对比图](docs/captures/M5/NerisCompare.jpg)

左侧为重绑前的角色，右侧为优化版。两边用相同机位和速度跑同一段山路，保留各自的步频。前 10 秒依次是走路、小跑、冲刺和潜行，最后 4 秒以 0.25 倍速回放冲刺，可观察屈肘摆臂与脚掌着地。

[四套步态实拍](docs/captures/M5/NerisTrail.mp4) · [18 段动作图](docs/captures/M5/NerisPoses.jpg) · [蒙皮和接触检测](docs/captures/M5/NerisMotion.json)

Blender 在原网格上绑定 119 根骨骼，使用多姿势约束调整肩、肘、髋和衣物接缝的权重，再通过 `Neris.skin` 写入原生 MDL。走路、小跑、冲刺分别重定向自 [CMU Graphics Lab Motion Capture Database](https://mocap.cs.cmu.edu/)（NSF #0196217）的 `16_15`、`16_35`、`09_01`。潜行沿用 `16_15` 的节奏，另外求解低重心、屈膝和摆臂。未使用 UE 资源。[CMU 使用说明](https://mocap.cs.cmu.edu/faqs.php)允许复制、修改和再分发数据。

重绑默认读取 `tools/neris_strides.npz`，游玩只读已烘焙的 `.ani`。要从头拟合动捕，将 [16.asf](https://mocap.cs.cmu.edu/subjects/16/16.asf)、[16_15.amc](https://mocap.cs.cmu.edu/subjects/16/16_15.amc)、[16_35.amc](https://mocap.cs.cmu.edu/subjects/16/16_35.amc)、[09.asf](https://mocap.cs.cmu.edu/subjects/09/09.asf)、[09_01.amc](https://mocap.cs.cmu.edu/subjects/09/09_01.amc) 放进 `.cache/mocap/`，先运行 `python -B tools/neris_mocap.py .cache/mocap`，再按上表重建人物。

用 `python -B tools/neris.py light --tag Gallery --width 3840` 逐机位拍摄。下列命令分别检查原地动作、转身、实际上下坐骑和山路匀速移动。每次复测选用新标签，在最后一条中按相同顺序引用。

```powershell
python -B tools/neris.py cycle --tag Steps
python -B tools/neris.py turn --tag Turns
python -B tools/neris.py ride --tag Outrider
python -B tools/neris.py trail --tag Footfalls
python -B tools/neris_check.py Steps Turns Outrider Footfalls
```

检查器读取渲染后的骨骼矩阵、工程内两个 MDL、三张角色贴图及原始 GLB，报告位于 `.cache/verdant/Steps-motion.json`。`mid_stance` 用原地动作估算支撑中段的前后速度误差；`trail` 在场景内按目标速度直线移动根节点，测量同一阶段脚踝在世界水平面上的速度，并检查发辫、披风、衣摆和前臂的穿插。两项均不代表整步滑动距离或玩家急转表现。[角色动作图](docs/captures/M5_Hero/Rig_18.jpg)和[检测记录](docs/captures/M5_Hero/Motion_Tripo.json)已随角色更新，重绑前的表现见上方左右对比。

本地制作档案另存于 `docs/FINAL_REPORT.md`、`docs/STATUS.json`、`docs/BLOCKERS.md` 和 `TASK_BRIEF.md`，不随公开仓库分发。
