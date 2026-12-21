import { common } from '@kit.AbilityKit';
import { KeyCode } from '@kit.InputKit';
import { deviceInfo } from '@kit.BasicServicesKit';
import { GameEngine, InputState } from '../game/GameEngine';
import { Choice, SaveData, StoryNode } from '../model/GameTypes';
import { SaveManager } from '../model/SaveManager';
import { chapterScript, endingInfo, enemyName, findNode, titleOfScene } from '../model/StoryData';

@Entry
@Component
struct Index {
  @State screen: string = 'cover';
  @State nodeId: string = 'start';
  @State speaker: string = '旁白';
  @State dialog: string = '';
  @State avatar: string = 'sys';
  @State choices: Choice[] = [];
  @State levelIntro: boolean = false;
  @State chapter: number = 1;

  @State hp: number = 5;
  @State gold: number = 0;
  @State battery: number = 3;
  @State guji: boolean = false;
  @State bossAlly: boolean = false;
  @State opened: boolean = false;
  @State watch: boolean = false;
  @State hasSave: boolean = false;

  @State hudHp: number = 5;
  @State progress: number = 0;
  @State levelState: string = 'play';
  @State endingKey: string = '';
  @State toast: string = '';
  @State chapterName: string = '异星停机坪';

  // 2in1 / PC 上隐藏虚拟按键，只用键盘
  @State showPad: boolean = true;

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private engine: GameEngine = new GameEngine();
  private input: InputState = new InputState();
  private timer: number = -1;
  private lastTs: number = 0;
  private pct: number = 0;

  aboutToAppear(): void {
    this.showPad = deviceInfo.deviceType !== '2in1' && deviceInfo.deviceType !== 'pc';
    this.restore();
  }

  aboutToDisappear(): void {
    this.stopLoop();
  }

  // ---------------- 数据与存档 ----------------

  private context(): common.UIAbilityContext {
    return getContext(this) as common.UIAbilityContext;
  }

  private buildSave(): SaveData {
    const data: SaveData = new SaveData();
    data.active = this.screen !== 'cover';
    data.nodeId = this.nodeId;
    data.chapter = this.chapter;
    data.hp = this.hp;
    data.gold = this.gold;
    data.battery = this.battery;
    data.guji = this.guji;
    data.boss = this.bossAlly;
    data.opened = this.opened;
    data.watch = this.watch;
    return data;
  }

  private persist(): void {
    SaveManager.write(this.buildSave(), this.context()).catch(() => {
    });
  }

  private restore(): void {
    SaveManager.read(this.context()).then((data: SaveData) => {
      this.hasSave = data.active;
      if (data.active) {
        // 旧版本存档里的节点 id 可能已经不存在，直接从头开始，避免卡死
        const safeNode: StoryNode = findNode(data.nodeId);
        this.nodeId = safeNode.id;
        this.chapter = this.clamp(data.chapter, 1, 20);
        this.hp = data.hp;
        this.gold = data.gold;
        this.battery = data.battery;
        this.guji = data.guji;
        this.bossAlly = data.boss;
        this.opened = data.opened;
        this.watch = data.watch;
      }
    }).catch(() => {
    });
  }

  private newGame(): void {
    this.hp = 5;
    this.gold = 0;
    this.battery = 3;
    this.guji = false;
    this.bossAlly = false;
    this.opened = false;
    this.watch = false;
    this.chapter = 1;
    this.hasSave = true;
    this.applyNode('start');
  }

  private continueGame(): void {
    this.applyNode(this.nodeId);
  }

  private applyNode(id: string): void {
    if (id === 'endcalc') {
      this.resolveEnding();
      return;
    }
    const n: StoryNode = findNode(id);
    this.nodeId = n.id;
    this.speaker = n.speaker;
    this.dialog = n.text;
    this.avatar = n.avatar;
    this.choices = n.choices;
    this.levelIntro = n.level > 0;
    if (n.level > 0) {
      this.chapter = n.level;
    }
    this.chapterName = titleOfScene(chapterScript(this.chapter).scene);
    if (n.ending.length > 0) {
      this.endingKey = n.ending;
      this.screen = 'ending';
    } else {
      this.screen = 'story';
    }
    this.hasSave = true;
    this.persist();
  }

  private resolveEnding(): void {
    if (this.guji && this.bossAlly) {
      this.applyNode('e_star');
    } else if (this.opened) {
      this.applyNode('e_weird');
    } else if (this.gold >= 16) {
      this.applyNode('e_rich');
    } else {
      this.applyNode('e_normal');
    }
  }

  private advance(): void {
    if (this.choices.length > 0) {
      return;
    }
    if (this.levelIntro) {
      this.enterLevel();
      return;
    }
    const n: StoryNode = findNode(this.nodeId);
    if (n.next.length > 0) {
      this.applyNode(n.next);
    }
  }

  private choose(c: Choice): void {
    this.hp = this.clamp(this.hp + c.hp, 1, 5);
    this.gold = this.clamp(this.gold + c.gold, 0, 999);
    this.battery = this.clamp(this.battery + c.battery, 0, 9);
    if (c.guji === 1) {
      this.guji = true;
    } else if (c.guji === 0) {
      this.guji = false;
    }
    if (c.boss === 1) {
      this.bossAlly = true;
    } else if (c.boss === 0) {
      this.bossAlly = false;
    }
    if (c.opened === 1) {
      this.opened = true;
    }
    if (c.watch === 1) {
      this.watch = true;
    }
    this.showToast(c.hint);
    this.applyNode(c.next);
  }

  private clamp(v: number, min: number, max: number): number {
    if (v < min) {
      return min;
    }
    if (v > max) {
      return max;
    }
    return v;
  }

  private showToast(text: string): void {
    if (text.length === 0) {
      return;
    }
    this.toast = text;
    setTimeout(() => {
      this.toast = '';
    }, 2600);
  }

  // ---------------- 键盘 ----------------

  private handleKey(down: boolean, code: number): void {
    if (this.screen === 'level') {
      if (down && (code === KeyCode.KEYCODE_SPACE || code === KeyCode.KEYCODE_ENTER)) {
        if (this.levelState === 'win') {
          this.finishLevel();
          return;
        }
        if (this.levelState === 'die') {
          this.retryLevel();
          return;
        }
      }
      if (code === KeyCode.KEYCODE_A || code === KeyCode.KEYCODE_DPAD_LEFT) {
        this.input.left = down;
      } else if (code === KeyCode.KEYCODE_D || code === KeyCode.KEYCODE_DPAD_RIGHT) {
        this.input.right = down;
      } else if (code === KeyCode.KEYCODE_S || code === KeyCode.KEYCODE_DPAD_DOWN) {
        this.input.dash = down;
      } else if (code === KeyCode.KEYCODE_W || code === KeyCode.KEYCODE_SPACE
        || code === KeyCode.KEYCODE_DPAD_UP) {
        if (down) {
          this.input.jump = true;
        }
      } else if (code === KeyCode.KEYCODE_J) {
        if (down) {
          this.input.fire = true;
        }
      } else if (code === KeyCode.KEYCODE_K) {
        if (down) {
          this.input.shield = true;
        }
      }
      return;
    }

    if (!down) {
      return;
    }

    if (this.screen === 'cover') {
      if (code === KeyCode.KEYCODE_SPACE || code === KeyCode.KEYCODE_ENTER) {
        this.newGame();
      }
      return;
    }

    if (this.screen === 'story') {
      if (this.choices.length > 0) {
        let idx: number = -1;
        if (code === KeyCode.KEYCODE_1) {
          idx = 0;
        } else if (code === KeyCode.KEYCODE_2) {
          idx = 1;
        } else if (code === KeyCode.KEYCODE_3) {
          idx = 2;
        }
        if (idx >= 0 && idx < this.choices.length) {
          this.choose(this.choices[idx]);
        }
        return;
      }
      if (code === KeyCode.KEYCODE_SPACE || code === KeyCode.KEYCODE_ENTER
        || code === KeyCode.KEYCODE_DPAD_RIGHT) {
        this.advance();
      }
      return;
    }

    if (this.screen === 'level') {
      return;
    }
  }

  // ---------------- 关卡 ----------------

  private enterLevel(): void {
    this.levelState = 'play';
    this.screen = 'level';
    this.persist();
  }

  private setupLevel(): void {
    this.engine.setViewport(this.ctx.width, this.ctx.height);
    this.engine.loadChapter(this.chapter, this.hp, this.guji, this.bossAlly);
    this.hudHp = this.engine.hp;
    this.levelState = 'play';
    this.pct = 0;
    this.progress = 0;
    this.startLoop();
  }

  private retryLevel(): void {
    this.stopLoop();
    this.hp = this.clamp(this.hp + 2, 3, 5);
    this.setupLevel();
  }

  private finishLevel(): void {
    this.stopLoop();
    this.hp = this.clamp(this.engine.hp, 1, 5);
    const n: StoryNode = findNode(this.nodeId);
    this.applyNode(n.next);
  }

  private startLoop(): void {
    if (this.timer >= 0) {
      return;
    }
    this.lastTs = Date.now();
    this.timer = setInterval(() => {
      this.tick();
    }, 16);
  }

  private stopLoop(): void {
    if (this.timer >= 0) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  private tick(): void {
    if (this.screen !== 'level') {
      return;
    }
    const now: number = Date.now();
    let dt: number = (now - this.lastTs) / 1000;
    this.lastTs = now;
    if (dt > 0.05) {
      dt = 0.05;
    }
    this.engine.update(dt, this.input);
    this.engine.draw(this.ctx);

    if (this.engine.hp !== this.hudHp) {
      this.hudHp = this.engine.hp;
    }
    const p: number = Math.floor(this.engine.getProgress() * 100);
    if (p !== this.pct) {
      this.pct = p;
      this.progress = p;
    }
    if (this.levelState === 'play' && this.engine.state === 'win') {
      this.levelState = 'win';
    }
    if (this.levelState === 'play' && this.engine.state === 'die') {
      this.levelState = 'die';
    }
  }

  private setInput(key: string, down: boolean): void {
    if (key === 'left') {
      this.input.left = down;
    } else if (key === 'right') {
      this.input.right = down;
    } else if (key === 'dash') {
      this.input.dash = down;
    } else if (key === 'jump') {
      if (down) {
        this.input.jump = true;
      }
    } else if (key === 'fire') {
      if (down) {
        this.input.fire = true;
      }
    } else if (key === 'shield') {
      if (down) {
        this.input.shield = true;
      }
    }
  }

  private heartsOf(value: number): string {
    let s: string = '';
    for (let i = 0; i < 5; i++) {
      s += i < value ? '\u2665' : '\u2661';
    }
    return s;
  }

  private bgRes(): Resource {
    const scene: number = chapterScript(this.chapter).scene;
    if (scene === 2) {
      return $r('app.media.scene_station');
    }
    if (scene === 3) {
      return $r('app.media.scene_forest');
    }
    if (scene === 4) {
      return $r('app.media.scene_mine');
    }
    if (scene === 5) {
      return $r('app.media.scene_cloud');
    }
    if (scene === 6) {
      return $r('app.media.scene_gate');
    }
    return $r('app.media.scene_starport');
  }

  // ---------------- 界面 ----------------

  @Builder
  avatarView(key: string) {
    if (key === 'sys') {
      Text('系统')
        .fontSize(12)
        .fontColor('#D6C6FF')
        .width(46)
        .height(46)
        .textAlign(TextAlign.Center)
        .borderRadius(14)
        .backgroundColor('rgba(96,64,160,0.75)')
        .border({ width: 1, color: 'rgba(199,168,245,0.7)' })
    } else if (key === 'guji') {
      Image($r('app.media.guji'))
        .width(46)
        .height(46)
        .borderRadius(14)
        .objectFit(ImageFit.Contain)
        .backgroundColor('rgba(199,220,245,0.22)')
        .border({ width: 1, color: 'rgba(199,168,245,0.7)' })
    } else if (key === 'boss') {
      Image($r('app.media.boss'))
        .width(46)
        .height(46)
        .borderRadius(14)
        .objectFit(ImageFit.Contain)
        .backgroundColor('rgba(120,80,180,0.25)')
        .border({ width: 1, color: 'rgba(199,168,245,0.7)' })
    } else {
      Image($r('app.media.naiwa'))
        .width(46)
        .height(46)
        .borderRadius(14)
        .objectFit(ImageFit.Contain)
        .backgroundColor('rgba(255,240,190,0.22)')
        .border({ width: 1, color: 'rgba(242,198,107,0.75)' })
    }
  }

  @Builder
  statChip(text: string) {
    Text(text)
      .fontSize(12)
      .fontColor('#FFF1CE')
      .padding({ left: 9, right: 9, top: 3, bottom: 3 })
      .borderRadius(11)
      .backgroundColor('rgba(30,18,52,0.62)')
      .border({ width: 1, color: 'rgba(242,198,107,0.45)' })
  }

  @Builder
  padBtn(label: string, key: string, size: number) {
    Text(label)
      .fontSize(size >= 58 ? 19 : 15)
      .fontColor('#FFF6DC')
      .width(size)
      .height(size)
      .textAlign(TextAlign.Center)
      .borderRadius(size / 2)
      .backgroundColor('rgba(38,22,64,0.55)')
      .border({ width: 1.5, color: 'rgba(242,198,107,0.7)' })
      .onTouch((e: TouchEvent) => {
        if (e.type === TouchType.Down) {
          this.setInput(key, true);
        } else if (e.type === TouchType.Up || e.type === TouchType.Cancel) {
          this.setInput(key, false);
        }
      })
  }

  @Builder
  CoverPage() {
    Stack() {
      Image($r('app.media.cover'))
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Cover)
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(20,10,36,0.16)')
      Row() {
        Column({ space: 18 }) {
          Column({ space: 6 }) {
            Text('奶娃星际快递')
              .fontSize(38)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFF4CE')
              .shadow({ radius: 16, color: 'rgba(122,59,255,0.85)', offsetX: 0, offsetY: 3 })
            Text('20 章 · 第一单，送到银河系尽头')
              .fontSize(13)
              .fontColor('rgba(255,255,255,0.9)')
          }
          .alignItems(HorizontalAlign.Start)

          Column({ space: 9 }) {
            Button('开始配送')
              .width(168)
              .height(44)
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor('#2B1B45')
              .backgroundColor('#FFD77A')
              .borderRadius(22)
              .shadow({ radius: 14, color: 'rgba(255,196,90,0.55)', offsetX: 0, offsetY: 5 })
              .onClick(() => {
                this.newGame();
              })
            if (this.hasSave) {
              Button('继续订单')
                .width(168)
                .height(44)
                .fontSize(15)
                .fontColor('#FFEFC8')
                .backgroundColor('rgba(43,27,69,0.62)')
                .borderRadius(22)
                .border({ width: 1.5, color: 'rgba(242,198,107,0.8)' })
                .onClick(() => {
                  this.continueGame();
                })
            }
          }
          .alignItems(HorizontalAlign.Start)

          Text('键盘：A / D 移动 · 空格 或 W 跳跃 · S 冲刺 · J 奶球 · K 护盾')
            .fontSize(10)
            .fontColor('rgba(255,255,255,0.78)')
        }
        .layoutWeight(1)
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Start)
        .padding({ left: 44, right: 16 })
      }
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  StoryPage() {
    Stack({ alignContent: Alignment.Bottom }) {
      Image(this.bgRes())
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Cover)
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(18,10,34,0.45)')

      Column({ space: 8 }) {
        Row({ space: 8 }) {
          this.statChip(this.heartsOf(this.hp))
          this.statChip(`金币 ${this.gold}`)
          this.statChip(`电池 ${this.battery}`)
          Blank()
          this.statChip(`第 ${this.chapter} / 20 章`)
          this.statChip(this.chapterName)
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 12 })

        Blank()

        if (this.toast.length > 0) {
          Text(this.toast)
            .fontSize(12)
            .fontColor('#3A2456')
            .padding({ left: 13, right: 13, top: 7, bottom: 7 })
            .borderRadius(13)
            .backgroundColor('rgba(255,226,166,0.95)')
            .margin({ bottom: 6, left: 16 })
        }

        Row({ space: 14 }) {
          this.avatarView(this.avatar)

          Column({ space: 6 }) {
            Row({ space: 8 }) {
              Text(this.speaker)
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor('#FFD77A')
              Text(this.levelIntro ? '关卡即将开始' : '剧情节点')
                .fontSize(10)
                .fontColor('rgba(255,255,255,0.45)')
              if (this.levelIntro) {
                Text(enemyName(chapterScript(this.chapter).enemy))
                  .fontSize(10)
                  .fontColor('#FFB4A8')
                  .padding({ left: 7, right: 7, top: 2, bottom: 2 })
                  .borderRadius(7)
                  .backgroundColor('rgba(120,40,60,0.5)')
              }
            }
            .width('100%')

            Text(this.dialog)
              .fontSize(15)
              .lineHeight(23)
              .fontColor('#FFF7E9')
              .width('100%')
              .onClick(() => {
                this.advance();
              })

            if (this.choices.length === 0) {
              Row({ space: 6 }) {
                Blank()
                Text(this.levelIntro ? '轻触 / 空格 开始配送 ›' : '轻触 / 空格 继续 ›')
                  .fontSize(12)
                  .fontColor('rgba(255,214,140,0.9)')
                  .onClick(() => {
                    this.advance();
                  })
              }
              .width('100%')
            }
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)

          if (this.choices.length > 0) {
            Column({ space: 8 }) {
              ForEach(this.choices, (item: Choice, index: number) => {
                Row({ space: 8 }) {
                  Text(String.fromCharCode(65 + index))
                    .fontSize(10)
                    .fontColor('#2B1B45')
                    .width(18)
                    .height(18)
                    .textAlign(TextAlign.Center)
                    .borderRadius(9)
                    .backgroundColor('#FFD77A')
                  Column({ space: 2 }) {
                    Text(item.text)
                      .fontSize(13)
                      .fontColor('#FFF6E6')
                      .width('100%')
                    Text(item.hint)
                      .fontSize(10)
                      .fontColor('rgba(255,214,140,0.72)')
                      .width('100%')
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Start)
                }
                .width('100%')
                .padding({ left: 10, right: 10, top: 7, bottom: 7 })
                .borderRadius(12)
                .backgroundColor('rgba(58,36,92,0.75)')
                .border({ width: 1, color: 'rgba(242,198,107,0.4)' })
                .onClick(() => {
                  this.choose(item);
                })
              }, (item: Choice) => item.text)
            }
            .width('42%')
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        .padding(14)
        .backgroundColor('rgba(31,18,54,0.92)')
        .border({ width: 1, color: 'rgba(242,198,107,0.45)' })
      }
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  LevelPage() {
    Stack({ alignContent: Alignment.Bottom }) {
      Image(this.bgRes())
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Cover)
      Canvas(this.ctx)
        .width('100%')
        .height('100%')
        .onReady(() => {
          this.setupLevel();
        })

      // 顶部状态栏
      Column({ space: 6 }) {
        Row({ space: 8 }) {
          this.statChip(this.heartsOf(this.hudHp))
          this.statChip(`金币 ${this.gold}`)
          this.statChip(`电池 ${this.battery}`)

          Stack({ alignContent: Alignment.Start }) {
            Row()
              .width('100%')
              .height(5)
              .borderRadius(3)
              .backgroundColor('rgba(20,12,36,0.55)')
            Row()
              .width(`${this.progress}%`)
              .height(5)
              .borderRadius(3)
              .backgroundColor('#FFD77A')
          }
          .layoutWeight(1)
          .margin({ left: 6, right: 4 })

          Text(`${this.progress}%`)
            .fontSize(10)
            .fontColor('rgba(255,214,140,0.9)')

          Text('退出')
            .fontSize(11)
            .fontColor('rgba(255,255,255,0.75)')
            .padding({ left: 9, right: 9, top: 4, bottom: 4 })
            .borderRadius(11)
            .backgroundColor('rgba(30,18,52,0.6)')
            .onClick(() => {
              this.stopLoop();
              this.persist();
              this.screen = 'cover';
              this.hasSave = true;
            })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Row() {
          Text(`第 ${this.chapter} 章 · ${chapterScript(this.chapter).title} · ${enemyName(chapterScript(this.chapter).enemy)}`)
            .fontSize(10)
            .fontColor('rgba(255,255,255,0.78)')
        }
        .width('100%')
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Start)
      .padding({ left: 16, right: 16, top: 12 })

      // 触屏虚拟按键：仅在手机 / 平板上显示，PC 端用键盘，不显示按键
      if (this.showPad) {
        Row() {
          Row({ space: 10 }) {
            this.padBtn('◀', 'left', 58)
            this.padBtn('▶', 'right', 58)
            this.padBtn('冲', 'dash', 44)
          }
          Blank()
          Row({ space: 10 }) {
            this.padBtn('护', 'shield', 44)
            this.padBtn('奶', 'fire', 44)
            this.padBtn('跳', 'jump', 60)
          }
        }
        .width('100%')
        .padding({ left: 20, right: 20, bottom: 16 })
        .alignItems(VerticalAlign.Bottom)
      }

      if (this.levelState === 'win') {
        Column({ space: 12 }) {
          Text('送达成功')
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFF1CE')
            .shadow({ radius: 16, color: 'rgba(255,196,90,0.8)', offsetX: 0, offsetY: 2 })
          Text(`第 ${this.chapter} 章完成 · 包裹完好，签收人已确认`)
            .fontSize(12)
            .fontColor('rgba(255,255,255,0.8)')
          Button('继续剧情')
            .width(160)
            .height(42)
            .fontSize(15)
            .fontColor('#2B1B45')
            .backgroundColor('#FFD77A')
            .borderRadius(21)
            .onClick(() => {
              this.finishLevel();
            })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor('rgba(16,8,30,0.62)')
      }

      if (this.levelState === 'die') {
        Column({ space: 12 }) {
          Text('配送失败')
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFD9D9')
          Text('包裹被你抱得很紧，但它更希望被送到终点')
            .fontSize(12)
            .fontColor('rgba(255,255,255,0.78)')
            .width(240)
            .textAlign(TextAlign.Center)
          Row({ space: 14 }) {
            Button('重试')
              .width(118)
              .height(42)
              .fontSize(14)
              .fontColor('#2B1B45')
              .backgroundColor('#FFD77A')
              .borderRadius(21)
              .onClick(() => {
                this.retryLevel();
              })
            Button('回主菜单')
              .width(118)
              .height(42)
              .fontSize(14)
              .fontColor('#FFEFC8')
              .backgroundColor('rgba(43,27,69,0.72)')
              .borderRadius(21)
              .border({ width: 1.5, color: 'rgba(242,198,107,0.8)' })
              .onClick(() => {
                this.stopLoop();
                this.screen = 'cover';
                this.hasSave = true;
                this.persist();
              })
          }
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor('rgba(16,8,30,0.7)')
      }
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  EndingPage() {
    Stack({ alignContent: Alignment.Bottom }) {
      Image($r('app.media.scene_forest'))
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Cover)
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(18,10,34,0.5)')

      Row({ space: 18 }) {
        Column({ space: 9 }) {
          Text(endingInfo(this.endingKey).title)
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFEFC8')
            .width('100%')
          Text(endingInfo(this.endingKey).subtitle)
            .fontSize(11)
            .fontColor('rgba(255,255,255,0.72)')
            .width('100%')
          Text(this.dialog)
            .fontSize(13)
            .lineHeight(21)
            .fontColor('#FFF7E9')
            .width('100%')
            .padding(12)
            .borderRadius(14)
            .backgroundColor('rgba(31,18,54,0.82)')
            .border({ width: 1, color: 'rgba(242,198,107,0.45)' })
          Button('再来一单')
            .width(168)
            .height(42)
            .fontSize(15)
            .fontColor('#2B1B45')
            .backgroundColor('#FFD77A')
            .borderRadius(21)
            .margin({ top: 2 })
            .onClick(() => {
              this.newGame();
            })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .justifyContent(FlexAlign.Center)

        Column({ space: 8 }) {
          Row({ space: 8 }) {
            Image($r('app.media.naiwa')).width(58).height(58).objectFit(ImageFit.Contain)
            if (this.guji) {
              Image($r('app.media.guji')).width(50).height(50).objectFit(ImageFit.Contain)
            }
            if (this.bossAlly) {
              Image($r('app.media.boss')).width(50).height(50).objectFit(ImageFit.Contain)
            }
          }
          Column({ space: 3 }) {
            Text('本单结算')
              .fontSize(10)
              .fontColor('rgba(255,255,255,0.6)')
            Text(`金币 ${this.gold} · 电池 ${this.battery}`)
              .fontSize(12)
              .fontColor('#FFD77A')
          }
          .alignItems(HorizontalAlign.End)
        }
        .width('32%')
        .alignItems(HorizontalAlign.End)
        .justifyContent(FlexAlign.Center)
      }
      .width('100%')
      .height('100%')
      .padding({ left: 24, right: 24, top: 20, bottom: 20 })
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .height('100%')
  }

  build() {
    Stack() {
      if (this.screen === 'cover') {
        this.CoverPage()
      } else if (this.screen === 'story') {
        this.StoryPage()
      } else if (this.screen === 'level') {
        this.LevelPage()
      } else {
        this.EndingPage()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#150C28')
    .focusable(true)
    .defaultFocus(true)
    .focusOnTouch(true)
    .onKeyEvent((event: KeyEvent) => {
      this.handleKey(event.type === KeyType.Down, event.keyCode);
    })
  }
}
