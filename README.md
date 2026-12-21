# 奶娃星际快递

HarmonyOS 横版交互式剧情小游戏：剧情做选择 → 影响血量 / 金币 / 电池 / 队友 / 敌人态度 → 进入横版关卡 → 推进下一章 → 多结局。

- 开发环境：DevEco Studio 5.0.5（Stage 模型，ArkTS）
- 目标 SDK：HarmonyOS 5.0.0(12)
- 屏幕方向：**横屏锁定**（`module.json5` 中 `orientation: landscape`）
- 玩法规模：**20 章剧情**，6 个主题场景，3 类敌人，4 个结局

## 一、操作方式

**电脑 / 2in1（推荐，屏幕上不显示任何虚拟按键）**

| 按键 | 作用 |
| --- | --- |
| `A` / `←` | 向左移动 |
| `D` / `→` | 向右移动 |
| `空格` / `W` / `↑` | 跳跃 |
| `S` / `↓` | 冲刺（按住加速） |
| `J` | 扔奶球（打晕 / 打掉障碍） |
| `K` | 开快递护盾（1.6 秒无敌，冷却 3.2 秒） |

剧情界面里：`空格` 或 `回车` 继续，`1` / `2` / `3` 直接选选项。关卡胜负界面里 `空格` 继续或重试。

**手机 / 平板**：屏幕下方保留左右两组虚拟按键，键盘事件同样生效。

判断逻辑在 `Index.ets` 的 `aboutToAppear`：`deviceInfo.deviceType` 为 `2in1` / `pc` 时隐藏虚拟按键，其余设备保留。

## 二、目录结构

```
naiwa-express/
├─ AppScope/
│  ├─ app.json5                      应用级配置（bundleName: com.naiwa.express）
│  └─ resources/base/media/app_icon.png
├─ entry/src/main/
│  ├─ module.json5                   模块配置（横屏、全屏、启动图）
│  ├─ ets/
│  │  ├─ entryability/EntryAbility.ets   全屏沉浸
│  │  ├─ pages/Index.ets                 封面 / 剧情 / 关卡 / 结局 + 键盘映射
│  │  ├─ game/GameEngine.ets             关卡引擎：物理、碰撞、场景绘制、粒子
│  │  └─ model/
│  │     ├─ GameTypes.ets                剧情节点、选项、存档结构
│  │     ├─ StoryData.ets                20 章剧情脚本 + 关卡配置 + 结局
│  │     └─ SaveManager.ets              Preferences 存档
│  └─ resources/base/media/              6 张场景图 + 3 张角色立绘 + 封面 + 图标
└─ hvigor/hvigor-config.json5        modelVersion 5.0.5
```

## 三、20 章剧情

剧情数据全部集中在 `model/StoryData.ets` 的 `CHAPTERS` 数组里，每章一段 `mk(...)`，字段含义：

```ts
mk(章节号, 章节名, 场景 1~6, 敌人 0~2, 说话人, 旁白, 台词, 提问,
   ['选项A|提示|效果', ...], ['结果A', '结果B', '结果C'], '收尾')
```

- 场景：1 异星停机坪 / 2 废弃空间站 / 3 蘑菇雨林 / 4 水晶矿洞 / 5 云海港口 / 6 银河尽头
- 敌人：0 暴走分拣机 / 1 抢单机器人 / 2 孢子怪
- 效果串写法：`g2b1` = 金币 +2、电池 +1；`h-1` = 血量 -1；`u1` = 咕叽加入；`s1` = 站长好感；`o1` = 打开过包裹；`w1` = 被系统录像

想加第 21 章：在数组末尾追加一个 `mk(21, ...)` 即可，节点、关卡、章节号会自动接上（`buildStory` 按顺序串链条，最后一章收尾自动指向 `endcalc`）。

## 四、关卡：按章节程序化生成

`StoryData.levelConfig(index)` 按章节号给出关卡参数：

| 参数 | 规则 |
| --- | --- |
| 世界长度 | `2300 + 章节号 × 80` |
| 障碍数量 | `3 + 章节号 / 3`（向下取整） |
| 移动速度 | `0.85 + 章节号 × 0.032` |
| 悬空平台 | 空间站 / 矿洞 / 云海三个场景才有，`4 + 章节号 / 6` |

`GameEngine.buildLevel` 据此铺障碍与平台，所以 20 章的地形各不相同，难度线性上升，但不用手写 20 套关卡坐标。

引擎细节（改动时注意别回退）：
- 设计分辨率高 `DESIGN_H = 440`，`setViewport` 里按实际画布高度算缩放，物理仍跑设计坐标，横屏任意比例都不变形。
- Canvas 的 `arc` / `ellipse` 是「继续当前路径」语义，两个圆要分开 `beginPath()`，否则会连出一条填充带。
- 跳跃是边沿触发：`update` 里用过一次就把 `input.jump` 置回 false，避免长按连跳。
- 障碍物的 `y` 表示「地面线」，本体画在 `o.y - o.h` 到 `o.y` 之间，碰撞也按这个区间算。

## 五、美术资源

`resources/base/media/` 下：

- `scene_starport.jpg` / `scene_station.jpg` / `scene_forest.jpg` / `scene_mine.jpg` / `scene_cloud.jpg` / `scene_gate.jpg`——6 个场景，1280×720
- `naiwa.png` / `guji.png` / `boss.png`——角色立绘，640×640 透明底
- `cover.jpg`——主界面 1280×720，`app_icon.png` / `startIcon.png`——512×512

奶娃按抖音原版形象重做：亮黄蛋形身体、没有脖子、奶白色椭圆肚皮、浅咖色手脚（三指 / 四趾）、浅黄绿眼白配大黑瞳、一条细弧线嘴，再叠加星际快递员设定（红色小背包、发光紫包裹、银色工牌）。

关卡里的奶娃仍是 Canvas 矢量绘制（会呼吸、眨眼、走路颠、受伤表情），与立绘配色统一。

## 六、跑起来

1. DevEco Studio 打开 `naiwa-express` 目录，等待 Sync（工程已带 `hvigor/hvigor-config.json5`，modelVersion 5.0.5）。
2. 选 Phone 或 2in1 模拟器，Run。
3. 想在模拟器里用键盘：DevEco 模拟器需要把宿主键盘事件透传给应用；若模拟器不转发按键，用真机 + 蓝牙键盘，或直接用 2in1 模拟器验证（屏幕上的虚拟按键会自动隐藏）。

如果启动时报 `ohpm 的开发态配置版本 / hvigor 的开发态配置版本不一致`，把根目录 `oh-package.json5` 和 `hvigor/hvigor-config.json5` 里的 `modelVersion` 改成与 IDE 提示一致的值即可。

## 七、运行截图

封面界面：

![封面界面](docs/screenshots/cover.png)

剧情选择界面：

![剧情选择界面](docs/screenshots/story.png)

关卡进行界面：

![关卡进行界面](docs/screenshots/level.png)

过关结算界面：

![过关结算界面](docs/screenshots/ending.png)

## 八、运行录屏

实际运行录屏（1～2 分钟）：[naiwa-express-运行录屏.mp4](https://pan.baidu.com/s/1XM9erX_Hg_KQLZhw0Oztqg?pwd=s9fk)（提取码：s9fk）。
