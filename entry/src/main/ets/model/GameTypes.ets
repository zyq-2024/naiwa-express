/**
 * 奶娃星际快递 —— 基础数据类型
 */

/** 剧情选项 */
export class Choice {
  text: string = '';
  hint: string = '';
  next: string = '';
  hp: number = 0;
  gold: number = 0;
  battery: number = 0;
  // -1 表示不改变；0 表示置为 false；1 表示置为 true
  guji: number = -1;
  boss: number = -1;
  opened: number = -1;
  watch: number = -1;

  constructor(text: string, next: string, hint: string) {
    this.text = text;
    this.next = next;
    this.hint = hint;
  }
}

/** 剧情节点 */
export class StoryNode {
  id: string = '';
  speaker: string = '';
  avatar: string = '';
  text: string = '';
  choices: Choice[] = [];
  next: string = '';
  level: number = 0;
  ending: string = '';

  constructor(id: string, speaker: string, avatar: string, text: string, next: string) {
    this.id = id;
    this.speaker = speaker;
    this.avatar = avatar;
    this.text = text;
    this.next = next;
  }
}

/** 章节静态信息 */
export class ChapterInfo {
  index: number = 1;
  title: string = '';
  subtitle: string = '';
  enemy: string = '';
  tip: string = '';

  constructor(index: number, title: string, subtitle: string, enemy: string, tip: string) {
    this.index = index;
    this.title = title;
    this.subtitle = subtitle;
    this.enemy = enemy;
    this.tip = tip;
  }
}

/** 存档数据 */
export class SaveData {
  active: boolean = false;
  nodeId: string = 'start';
  chapter: number = 1;
  hp: number = 5;
  gold: number = 0;
  battery: number = 3;
  guji: boolean = false;
  boss: boolean = false;
  opened: boolean = false;
  watch: boolean = false;
}
