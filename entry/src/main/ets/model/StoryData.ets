import { Choice, StoryNode } from './GameTypes';

export class ChapterScript {
  index: number = 1;
  title: string = '';
  scene: number = 1;
  enemy: number = 0;
  av: string = 'naiwa';
  nar: string = '';
  say: string = '';
  ask: string = '';
  outro: string = '';
  opts: Choice[] = [];
  ress: string[] = [];
}

function node(id: string, speaker: string, avatar: string, text: string, next: string): StoryNode {
  return new StoryNode(id, speaker, avatar, text, next);
}

function applyEffect(c: Choice, code: string): Choice {
  let i = 0;
  while (i < code.length) {
    const key: string = code.charAt(i);
    i++;
    let numStr: string = '';
    if (i < code.length && code.charAt(i) === '-') {
      numStr = '-';
      i++;
    }
    while (i < code.length) {
      const cc: string = code.charAt(i);
      if (cc >= '0' && cc <= '9') {
        numStr += cc;
        i++;
      } else {
        break;
      }
    }
    let v: number = 0;
    if (numStr.length > 0 && numStr !== '-') {
      v = Number.parseInt(numStr);
    }
    if (key === 'h') {
      c.hp = v;
    } else if (key === 'g') {
      c.gold = v;
    } else if (key === 'b') {
      c.battery = v;
    } else if (key === 'u') {
      c.guji = v;
    } else if (key === 's') {
      c.boss = v;
    } else if (key === 'o') {
      c.opened = v;
    } else if (key === 'w') {
      c.watch = v;
    }
  }
  return c;
}

function speakerOf(av: string): string {
  if (av === 'guji') {
    return '咕叽';
  }
  if (av === 'boss') {
    return '站长';
  }
  return '奶娃';
}

function mk(index: number, title: string, scene: number, enemy: number, av: string,
  nar: string, say: string, ask: string, opts: string[], res: string[], outro: string): ChapterScript {
  const ch: ChapterScript = new ChapterScript();
  ch.index = index;
  ch.title = title;
  ch.scene = scene;
  ch.enemy = enemy;
  ch.av = av;
  ch.nar = nar;
  ch.say = say;
  ch.ask = ask;
  ch.outro = outro;
  for (let i = 0; i < opts.length; i++) {
    const parts: string[] = opts[i].split('|');
    const hint: string = parts.length > 1 ? parts[1] : '';
    const c: Choice = new Choice(parts[0], '', hint);
    applyEffect(c, parts.length > 2 ? parts[2] : '');
    ch.opts.push(c);
  }
  ch.ress = res;
  return ch;
}

const SCENE_NAMES: string[] = ['异星停机坪', '废弃空间站', '蘑菇雨林', '水晶矿洞', '云海港口', '银河尽头'];
const ENEMY_NAMES: string[] = ['暴走分拣机', '抢单机器人', '孢子怪'];

export function titleOfScene(scene: number): string {
  if (scene >= 1 && scene <= SCENE_NAMES.length) {
    return SCENE_NAMES[scene - 1];
  }
  return SCENE_NAMES[0];
}

export function enemyName(kind: number): string {
  if (kind >= 0 && kind < ENEMY_NAMES.length) {
    return ENEMY_NAMES[kind];
  }
  return ENEMY_NAMES[0];
}

export const CHAPTERS: ChapterScript[] = [
  mk(1, '不想上班的第一天', 1, 0, 'naiwa',
    '传送带上还在滚货，工位上的灯只剩一盏。',
    '今天第 37 单了。我只有三根手指，它们连扫描枪都按不动。',
    '一个浅紫色包裹滚到你脚边，它在发光，还在轻轻跳。',
    ['老实接单，先扫再送|电池 +2，会被系统盯紧|b2w1',
      '先拆开看看里面是什么|金币 -2，提前知道底细|g-2o1',
      '一脚把它踢回传送带|什么都不变，它会自己回来|'],
    ['系统：接单成功。已为您开启全程录像，站长正在看。',
      '里面是一包会发光的空气，和一张纸条：别在蘑菇雨林里打开第二次。',
      '它划出一道弧线，又蹦了回来，贴在你腿上不下来了。'],
    '系统：请前往第七停机坪。本次配送时限：不明。超时罚款：全部。'),

  mk(2, '第七停机坪', 1, 0, 'naiwa',
    '停机坪上停着一排没扫过的旧飞船，风把沙吹成一层薄毯。',
    '我的飞船停在最后一个位置，中间隔着一整条分拣线。',
    '分拣机正在暴走，红灯一闪一闪，像在生气。',
    ['贴着警示线冲过去|金币 +2，电池 +1|g2b1',
      '绕远路走货箱后面|血量 -1，稳但不快|h-1',
      '先扔一团奶球试探|电池 -1，能把它打停|b-1'],
    ['你从机械臂下面钻了过去，背上全是灰。',
      '你绕了一大圈，膝盖磕在货箱角上。',
      '奶球糊在分拣机脸上，它愣了一下，红灯变成了问号。'],
    '飞船引擎咳嗽两声，很有礼貌地自己滑走了。'),

  mk(3, '超时三分十二秒', 2, 1, 'boss',
    '中转到站，传送带却是停的，灯管一下明一下灭。',
    '站长：奶娃。你那一单——超时了三分十二秒。',
    '他把一张快递单弹到你脸上，红色印章还没干透。',
    ['据理力争，把时间线摆出来|金币 -3，但他会记住你|g-3s0',
      '认罚，低头道歉|金币 -1，电池 +1|g-1b1',
      '抱着包裹一步不退|血量 -1，气氛变僵|h-1s0'],
    ['你说了三百字，他听完只回了一句「更严重」。',
      '他满意地在你档案上画了个圈。',
      '他没说话，只是慢慢把皇冠扶正了。'],
    '站长：那我们就比一比，谁先到终点。'),

  mk(4, '录像回放', 2, 1, 'guji',
    '中转舱的屏幕忽然亮了，回放着你在停机坪的每一个动作。',
    '咕叽：他把你的录像剪成三十七段，每段都标着「超时」。',
    '屏幕下方有两个按钮：删除录像 / 继续播放。',
    ['一键删掉录像|金币 +2，站长 -1|g2s0',
      '继续看下去|电池 +1，能提前知道路线|b1',
      '把屏幕整个关掉|血量 -1，但耳根清静|h-1'],
    ['录像消失了，磁盘里多出一段空白，像什么都没发生。',
      '你看到自己刚才怎么从机械臂下钻过去，笑出了声。',
      '屏幕黑掉，走廊里只剩你的呼吸。'],
    '走廊尽头，一排抢单机器人同时亮起了扫描灯。'),

  mk(5, '会发光的包裹', 3, 2, 'naiwa',
    '伞盖下挂着一串串发光的小灯珠，空气里全是青草味。',
    '包裹在怀里越来越烫，紫色的光把草叶照得透明。',
    '前面是一条被孢子铺满的路，走过去会有声音。',
    ['屏住呼吸快步通过|电池 +2，血量 -1|b2h-1',
      '绕去蘑菇背面走|金币 +2|g2',
      '举起包裹照亮前路|电池 -1，看得更清楚|b-1'],
    ['孢子被踩得噗噗作响，你的耳朵在发烫。',
      '蘑菇背面有一整排被啃过的快递单。',
      '光把整条路照成一条河，你忽然不害怕了。'],
    '咕叽：你那个包裹，好像比刚才更亮了。'),

  mk(6, '菌毯上的脚印', 3, 2, 'guji',
    '柔软的菌毯上有一串不属于你的脚印，很小，四个脚趾。',
    '咕叽：有人比我们先走过，而且走得很急。',
    '脚印通向一丛闭合的巨型蘑菇，蘑菇在轻轻呼吸。',
    ['跟着脚印钻进去|血量 -1，找到线索|h-1',
      '先在外面绕一圈|金币 +3|g3',
      '敲敲蘑菇，礼貌问路|电池 +1，蘑菇让开一条缝|b1'],
    ['里面是一间被遗弃的快递柜，格子里塞满了没送出的单。',
      '你绕了一圈，捡到三枚掉在地上的硬币。',
      '蘑菇打了个哈欠，慢慢抬起伞盖。'],
    '远处传来一声机器人的 ping，像在点你的名字。'),

  mk(7, '回声矿石', 4, 2, 'naiwa',
    '紫色晶柱从地面长出来，把脚步声放大十倍。',
    '每走一步，洞壁就回一句：超时——超时——超时。',
    '晶柱后面有两条路，一条亮，一条黑。',
    ['走亮的那条|电池 +2|b2',
      '走暗的那条，抄近路|金币 +3，血量 -1|g3h-1',
      '敲一块矿石当灯|电池 -1，之后一直有光|b-1'],
    ['亮路绕远，但一路都有灯。',
      '暗路很窄，你的包在岩壁上刮出三道白痕。',
      '矿石在你手里发出很轻的嗡嗡声，像在打呼噜。'],
    '洞更深的地方，传来金属摩擦的声音。'),

  mk(8, '矿道抄近路', 4, 1, 'guji',
    '矿道里停着一排废弃的分拣车，蜘蛛网把它们的眼睛全盖住了。',
    '咕叽：这条道本来是给矿车走的，你要走就得算准时间。',
    '传送带每隔几秒会启动一次，把整条道从上到下扫一遍。',
    ['数着节奏冲过去|金币 +2，电池 +1|g2b1',
      '爬到矿车上搭顺风车|血量 -1|h-1',
      '把传送带电源拔了|电池 -1，之后一路畅通|b-1'],
    ['你在第三次启动前钻了过去，鞋底擦出一溜火星。',
      '矿车颠得你牙齿打颤，但确实快。',
      '传送带闷闷地停了，整个矿洞安静得能听见心跳。'],
    '出口的光越来越近，包裹却越来越沉。'),

  mk(9, '云上的中转站', 5, 0, 'naiwa',
    '栈桥悬在云层上，底下是缓慢流动的橘色黄昏。',
    '这里的中转站没有地板，只有一块块浮着的木托盘。',
    '托盘之间隔着一段空缺，风从下面往上吹。',
    ['直接跳过去|电池 +1，血量 -1|b1h-1',
      '等托盘漂近再上|金币 +2|g2',
      '用奶球把托盘推过来|电池 -1，稳稳当当|b-1'],
    ['你落在托盘边缘，晃了三下才站稳。',
      '你等了很久，等到云都被吹散了。',
      '奶球撞在托盘侧面，把它慢慢推到了你脚边。'],
    '云层下面，有人吹了一声长长的口哨。'),

  mk(10, '站长的检票口', 5, 1, 'boss',
    '港口最窄的一段栈桥上，摆着一张桌子和一把椅子。',
    '站长：检票。你这一单的收件人栏，是空的。',
    '他伸出手，手心朝上，指甲修得很整齐。',
    ['把包裹递过去|金币 -3，站长 +1|g-3s1',
      '掏出一块电池塞给他|电池 -1，站长 +1|b-1s1',
      '绕开桌子直接跑|血量 -1，站长 -1|h-1s0'],
    ['他掂了掂包裹，又还给你：空就空吧，反正我也没上班。',
      '他捏着电池看了很久，把椅子挪开了一半。',
      '你从桌子侧面挤过去，他在背后笑了一声。'],
    '云梯在南边升起来，一格一格往上长。'),

  mk(11, '第二次打开', 3, 2, 'naiwa',
    '又回到蘑菇雨林。上一次走这里，包裹还没这么烫。',
    '那张纸条上写着：别在蘑菇雨林里打开第二次。',
    '可现在，包裹的封口自己裂开了一条缝。',
    ['按住封口，坚决不开|电池 +2|b2',
      '打开一条缝看看|金币 +2，知道更多|g2o1',
      '用胶带把它缠死|电池 -1，血量 +1|b-1h1'],
    ['光从指缝里漏出来，又被你按了回去。',
      '缝里是一片银河，和一个很小的、正在跳动的东西。',
      '你缠了七圈胶带，包裹终于安静了。'],
    '前面的孢子路，忽然全部亮了起来。'),

  mk(12, '电池快没了', 4, 1, 'guji',
    '矿洞深处没有光，只剩包裹，和你手里最后一块电池。',
    '咕叽：电量 12%。按我的功率，还能亮四分钟。',
    '四分钟，够走到出口，也够绕回去捡掉的那一块。',
    ['一口气冲向出口|金币 +2|g2',
      '回去找掉的那块电池|电池 +2，血量 -1|b2h-1',
      '让咕叽省着点用|电池 +1，走得慢|b1'],
    ['你在最后一格电熄灭前，看见了出口的光。',
      '你在碎石里摸到了它，手指被划了一道口子。',
      '咕叽把亮度调到最低，像一只萤火虫。'],
    '出口外面，是一片悬在云上的港口。'),

  mk(13, '同行', 5, 0, 'guji',
    '云海港口的栈桥上，有人和你走同一个方向。',
    '咕叽：后面那个，跟了我们三条街了。',
    '那人戴着一顶歪掉的黑色小皇冠。',
    ['停下来等他|金币 +2，站长 +1|g2s1',
      '加快速度甩掉他|电池 -1|b-1',
      '躲进浮动的货箱后面|血量 -1|h-1'],
    ['他走过来，和你并排站着看云，谁都没说话。',
      '你跑得飞快，身后的脚步声却一直没远。',
      '货箱缝隙里，你看见他停下，掏出一个小本子。'],
    '云梯一节一节升，你们一前一后往上走。'),

  mk(14, '旧货舱', 2, 1, 'naiwa',
    '空间站的旧货舱里堆满了十年前没送出去的包裹。',
    '每个包裹上都贴着同一行字：收件人已搬迁。',
    '最里面那个箱子，写着你的名字。',
    ['打开写着自己名字的箱子|金币 +3，知道了往事|g3o1',
      '把它放回原处|电池 +2|b2',
      '整个货舱拍下来发回总部|金币 +1，站长 -1|g1s0'],
    ['里面是一张你小时候的照片，和一枚很旧的工牌。',
      '你把箱子摆正，像给谁盖好了被子。',
      '总部只回了一句：已阅。'],
    '广播响了：下一站，星门。'),

  mk(15, '星门', 6, 2, 'boss',
    '一道巨大的环形星门横在宇宙里，边缘结着冰。',
    '站长：过了这道门，就没有回程票了。',
    '星门中间的光，像水面一样在晃。',
    ['头也不回地走进去|电池 +1|b1',
      '回头看他一眼|站长 +1|s1',
      '等他一起走|金币 +2，站长 +1|g2s1'],
    ['你踏进去，脚下像踩进一层温水。',
      '他站在门外，把皇冠摘下来拿在手里。',
      '他犹豫了两秒，跟了上来。'],
    '门后没有路，只有一条越来越窄的星光。'),

  mk(16, '差点忘了地址', 4, 0, 'naiwa',
    '星光路上，你忽然发现自己从没认真看过收件地址。',
    '单子上写着：银河系尽头，第 0 号柜，收件人——',
    '后面那一行，被水泡花了。',
    ['停下来，用体温把单子捂干|电池 +2|b2',
      '猜一个地址，硬着头皮走|金币 +2，血量 -1|g2h-1',
      '让咕叽扫描残留的字迹|电池 -1，看清了半个字|b-1'],
    ['字迹慢慢显出来：收件人，奶娃。',
      '你随便写了一个柜号，笔尖在抖。',
      '咕叽说：只认出一个字，好像是个「自」。'],
    '前面出现一排柜子，从 0 号开始，一直排到看不见的地方。'),

  mk(17, '最后一班云梯', 5, 2, 'guji',
    '云海港口最后一班云梯正在收起，铁链发出很响的声音。',
    '咕叽：错过这班，就要等下一次日落。',
    '云梯离你还有二十步，中间隔着三段断掉的栈桥。',
    ['全速冲过去|电池 +1，血量 -1|b1h-1',
      '抓住铁链爬上去|金币 +2|g2',
      '叫咕叽先上，自己等下一班|咕叽加入，金币 -1|u1g-1'],
    ['你在最后一格台阶上摔了一跤，但上去了。',
      '铁链很凉，你的手心全是汗。',
      '咕叽回头看了你三次，把绳梯放了下来。'],
    '云梯升到最高处，你看见了那扇星门。'),

  mk(18, '签收人', 6, 1, 'boss',
    '星门后面是一间很小的邮局，柜台后面没有人。',
    '站长：这里十年没开过门了，你确定要签收？',
    '柜台上放着一枚印章，红色的，还是湿的。',
    ['自己盖章签收|金币 +3|g3',
      '把印章递给站长|站长 +1，金币 +1|s1g1',
      '不盖章，把包裹放在柜台上|电池 +2|b2'],
    ['印章落下去，纸面上开出一朵红色的花。',
      '他愣了一下，然后很轻地盖了下去。',
      '包裹自己躺平了，像终于松了一口气。'],
    '屋后的窗子忽然打开，外面是一整片银河。'),

  mk(19, '倒计时', 6, 0, 'naiwa',
    '系统在耳边报数：距离超时，还有六十秒。',
    '你抱着包裹站在走廊尽头，前面是最后一道门。',
    '门上的读秒器在跳：60、59、58……',
    ['撞开门直接冲|血量 -1|h-1',
      '先找钥匙，稳稳开门|金币 +2|g2',
      '把电池插进读秒器让它停|电池 -1，时间暂停|b-1'],
    ['门被你撞开，肩膀疼得发麻。',
      '钥匙就挂在门框上，你笑出了声。',
      '读秒器停在 12，整条走廊安静下来。'],
    '门后面，是一间亮着灯的小屋子。'),

  mk(20, '第一单，送到银河系尽头', 6, 2, 'naiwa',
    '屋子里只有一张桌子、一把椅子，和一台老掉牙的签收机。',
    '你把包裹放在桌上，它自己轻轻转了一圈。',
    '签收机问：你确定，这是最后一次配送吗？',
    ['确定，我要下班|金币 +1|g1',
      '还要再送一单|电池 +1|b1',
      '先别问，让我喘口气|金币 +1，电池 +1|g1b1'],
    ['你按下确认，机器吐出一张热乎乎的收据。',
      '你按下「再来一单」，机器沉默了三秒。',
      '你靠着桌子坐下来，第一次觉得不着急。'],
    '收据上写着一行小字：本单完成。你终于可以下班了。')
];

function buildStory(): StoryNode[] {
  const list: StoryNode[] = [];
  list.push(node('start', '旁白', 'sys',
    '银河历 3077 年，第七码头快递站，十一点五十九分。', 'c1a'));

  for (let i = 0; i < CHAPTERS.length; i++) {
    const ch: ChapterScript = CHAPTERS[i];
    const n: number = ch.index;
    const nextChapter: string = (i + 1 < CHAPTERS.length) ? `c${n + 1}a` : 'endcalc';

    list.push(node(`c${n}a`, '旁白', 'sys',
      `第 ${n} 章 · ${titleOfScene(ch.scene)}。${ch.nar}`, `c${n}b`));
    list.push(node(`c${n}b`, speakerOf(ch.av), ch.av, ch.say, `c${n}c`));

    const ask: StoryNode = node(`c${n}c`, '旁白', 'sys', ch.ask, '');
    for (let j = 0; j < ch.opts.length; j++) {
      ch.opts[j].next = `c${n}r${j}`;
    }
    ask.choices = ch.opts;
    list.push(ask);

    for (let j = 0; j < ch.opts.length; j++) {
      const text: string = j < ch.ress.length ? ch.ress[j] : ch.ress[0];
      list.push(node(`c${n}r${j}`, '旁白', 'sys', text, `c${n}l`));
    }

    const lv: StoryNode = node(`c${n}l`, '旁白', 'sys',
      `第 ${n} 章 · ${titleOfScene(ch.scene)}。${enemyName(ch.enemy)}已经上线，把包裹送过去。`, `c${n}z`);
    lv.level = n;
    list.push(lv);

    list.push(node(`c${n}z`, '旁白', 'sys', ch.outro, nextChapter));
  }

  const eStar = node('e_star', '旁白', 'sys',
    '银河尽头是一间没人上班的小邮局。站长把皇冠摘下来垫在桌脚下，说以后这单他跟你一起送。咕叽在你口袋里睡着了。你们三个，每天送三单，准点下班。', '');
  eStar.ending = 'star';
  list.push(eStar);

  const eWeird = node('e_weird', '旁白', 'sys',
    '银河尽头没有收件人。包裹自己打开，里面滚出一个更小的奶娃，抬头看你：这一单，要送到哪里去？你把它抱起来，忽然明白了自己为什么非要送这一单。', '');
  eWeird.ending = 'weird';
  list.push(eWeird);

  const eRich = node('e_rich', '旁白', 'sys',
    '奖金结算：金币够买下这条航线上最小的那间快递站。你摘下工牌，把它挂在新买的门把手上，第一次以老板的身份，给自己放了一天假。', '');
  eRich.ending = 'rich';
  list.push(eRich);

  const eNormal = node('e_normal', '旁白', 'sys',
    '银河尽头是一块写着「已签收」的牌子。包裹被一只看不见的手取走了。系统提示：本单完成，奖励 0.3 金币。明天还有 36 单在等你。', '');
  eNormal.ending = 'normal';
  list.push(eNormal);

  return list;
}

export const STORY: StoryNode[] = buildStory();

export function findNode(id: string): StoryNode {
  for (let i = 0; i < STORY.length; i++) {
    if (STORY[i].id === id) {
      return STORY[i];
    }
  }
  return STORY[0];
}

export function chapterScript(index: number): ChapterScript {
  for (let i = 0; i < CHAPTERS.length; i++) {
    if (CHAPTERS[i].index === index) {
      return CHAPTERS[i];
    }
  }
  return CHAPTERS[0];
}

export class LevelConfig {
  scene: number = 1;
  enemy: number = 0;
  worldW: number = 2400;
  obstacleCount: number = 5;
  speedScale: number = 1;
  platformCount: number = 0;
  title: string = '';
  enemyLabel: string = '';

  constructor(scene: number, enemy: number, worldW: number, obstacleCount: number,
    speedScale: number, platformCount: number, title: string) {
    this.scene = scene;
    this.enemy = enemy;
    this.worldW = worldW;
    this.obstacleCount = obstacleCount;
    this.speedScale = speedScale;
    this.platformCount = platformCount;
    this.title = title;
    this.enemyLabel = enemyName(enemy);
  }
}

export function levelConfig(index: number): LevelConfig {
  const ch: ChapterScript = chapterScript(index);
  const w: number = 2300 + index * 80;
  const count: number = 3 + Math.floor(index / 3);
  const spd: number = 0.85 + index * 0.032;
  let plat: number = 0;
  if (ch.scene === 2 || ch.scene === 4 || ch.scene === 5) {
    plat = 4 + Math.floor(index / 6);
  }
  return new LevelConfig(ch.scene, ch.enemy, w, count, spd, plat, ch.title);
}

export class EndingInfo {
  key: string = '';
  title: string = '';
  subtitle: string = '';

  constructor(key: string, title: string, subtitle: string) {
    this.key = key;
    this.title = title;
    this.subtitle = subtitle;
  }
}

export function endingInfo(key: string): EndingInfo {
  if (key === 'star') {
    return new EndingInfo('star', '完美结局 · 银河系尽头的小邮局', '你、咕叽和站长，成了这条航线上唯一的快递员');
  }
  if (key === 'weird') {
    return new EndingInfo('weird', '荒诞结局 · 里面是另一个奶娃', '包裹里装的，是一份还没开始的订单');
  }
  if (key === 'rich') {
    return new EndingInfo('rich', '翻身结局 · 你买下了快递站', '金币攒够了，你终于从员工变成了老板');
  }
  return new EndingInfo('normal', '普通结局 · 已签收', '送达成功，但你依然要上明天的班');
}
