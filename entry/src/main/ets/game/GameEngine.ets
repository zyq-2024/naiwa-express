import { levelConfig, LevelConfig } from '../model/StoryData';

const GRAVITY: number = 1600;
const JUMP_V: number = -660;
const MOVE_SPEED: number = 205;
const DASH_SPEED: number = 380;
const BODY_HALF_W: number = 19;
const BODY_H: number = 54;
// 设计分辨率的高度：实际画布按比例整体缩放，保证横屏/不同机型比例一致
const DESIGN_H: number = 440;

/** 触摸 + 键盘输入的瞬时状态 */
export class InputState {
  left: boolean = false;
  right: boolean = false;
  dash: boolean = false;
  jump: boolean = false;
  fire: boolean = false;
  shield: boolean = false;

  reset(): void {
    this.left = false;
    this.right = false;
    this.dash = false;
    this.jump = false;
    this.fire = false;
    this.shield = false;
  }

  clearTriggers(): void {
    this.jump = false;
    this.fire = false;
    this.shield = false;
  }
}

class Platform {
  x: number = 0;
  y: number = 0;
  w: number = 100;
  h: number = 14;

  constructor(x: number, y: number, w: number, h: number) {
    this.x = x;
    this.y = y;
    this.w = w;
    this.h = h;
  }
}

class Obstacle {
  baseX: number = 0;
  x: number = 0;
  y: number = 0;
  w: number = 44;
  h: number = 38;
  range: number = 90;
  speed: number = 1;
  phase: number = 0;
  hp: number = 2;
  alive: boolean = true;
  stun: number = 0;
  kind: number = 0;

  constructor(x: number, y: number, w: number, h: number, range: number, speed: number, phase: number, kind: number) {
    this.baseX = x;
    this.x = x;
    this.y = y;
    this.w = w;
    this.h = h;
    this.range = range;
    this.speed = speed;
    this.phase = phase;
    this.kind = kind;
    this.hp = kind === 2 ? 3 : 2;
  }
}

class Bullet {
  x: number = 0;
  y: number = 0;
  vx: number = 0;
  vy: number = 0;
  life: number = 1.4;
  alive: boolean = true;
}

class Particle {
  x: number = 0;
  y: number = 0;
  vx: number = 0;
  vy: number = 0;
  life: number = 0.6;
  maxLife: number = 0.6;
  size: number = 3;
  color: string = '#FFFFFF';
  gravity: number = 0;

  constructor(x: number, y: number, vx: number, vy: number, life: number, size: number, color: string, gravity: number) {
    this.x = x;
    this.y = y;
    this.vx = vx;
    this.vy = vy;
    this.life = life;
    this.maxLife = life;
    this.size = size;
    this.color = color;
    this.gravity = gravity;
  }
}

/**
 * 横版关卡引擎：奶娃可以移动、跳跃、滑铲冲刺、扔奶球、开快递护盾，
 * 抵达交付区即通关，血量归零则失败。场景、敌人和地形由章节配置驱动。
 */
export class GameEngine {
  hp: number = 5;
  maxHp: number = 5;
  state: string = 'play';
  chapter: number = 1;
  scene: number = 1;
  chapterName: string = '';
  enemyLabel: string = '';
  hasCompanion: boolean = false;
  bossAlly: boolean = false;

  private w: number = 940;
  private h: number = DESIGN_H;
  private scale: number = 1;
  private worldW: number = 2400;
  private groundY: number = 590;
  private goalX: number = 2230;

  private px: number = 90;
  private py: number = 590;
  private vy: number = 0;
  private onGround: boolean = true;
  private faceRight: boolean = true;
  private squash: number = 0;
  private walkPhase: number = 0;
  private blinkTimer: number = 2.2;
  private blinkRemain: number = 0;
  private invuln: number = 0;
  private shieldTime: number = 0;
  private shieldCd: number = 0;
  private fireCd: number = 0;
  private hurtFlash: number = 0;
  private knock: number = 0;
  private time: number = 0;
  private winTimer: number = 0;
  private camX: number = 0;

  private platforms: Platform[] = [];
  private obstacles: Obstacle[] = [];
  private bullets: Bullet[] = [];
  private particles: Particle[] = [];

  setViewport(w: number, h: number): void {
    let k = h / DESIGN_H;
    if (k < 0.4) {
      k = 0.4;
    }
    this.scale = k;
    this.w = w / k;
    this.h = DESIGN_H;
    this.groundY = this.h * 0.82;
  }

  getWinTime(): number {
    return this.winTimer;
  }

  loadChapter(chapter: number, hp: number, guji: boolean, bossAlly: boolean): void {
    this.chapter = chapter;
    this.hasCompanion = guji;
    this.bossAlly = bossAlly;
    this.hp = hp;
    this.state = 'play';
    this.time = 0;
    this.winTimer = 0;
    this.px = 90;
    this.py = this.groundY;
    this.vy = 0;
    this.onGround = true;
    this.faceRight = true;
    this.squash = 0;
    this.invuln = 0;
    this.shieldTime = 0;
    this.shieldCd = 0;
    this.fireCd = 0;
    this.hurtFlash = 0;
    this.knock = 0;
    this.camX = 0;
    this.bullets = [];
    this.particles = [];
    this.platforms = [];
    this.obstacles = [];
    this.buildLevel(chapter);
  }

  private buildLevel(chapter: number): void {
    const cfg: LevelConfig = levelConfig(chapter);
    this.scene = cfg.scene;
    this.chapterName = cfg.title;
    this.enemyLabel = cfg.enemyLabel;
    this.worldW = cfg.worldW;
    this.goalX = cfg.worldW - 170;

    // 平台：部分场景（空间站/矿洞/云海）有悬空平台
    for (let i = 0; i < cfg.platformCount; i++) {
      const px: number = 380 + i * 300;
      const py: number = this.groundY - (i % 2 === 0 ? 96 : 148);
      this.platforms.push(new Platform(px, py, 140 + (i % 3) * 20, 14));
    }

    // 障碍：数量、速度、振幅随章节递增
    const span: number = (this.goalX - 520) / cfg.obstacleCount;
    for (let i = 0; i < cfg.obstacleCount; i++) {
      const x: number = 420 + span * i + (i % 2 === 0 ? 40 : -30);
      const range: number = 60 + (i % 4) * 22;
      const spd: number = (0.75 + (i % 3) * 0.18) * cfg.speedScale;
      const phase: number = i * 1.37;
      if (cfg.enemy === 0) {
        this.obstacles.push(new Obstacle(x, this.groundY, 46, 40, range, spd, phase, 0));
      } else if (cfg.enemy === 1) {
        this.obstacles.push(new Obstacle(x, this.groundY, 42, 42, range + 10, spd, phase, 1));
      } else {
        this.obstacles.push(new Obstacle(x, this.groundY, 48, 50, range, spd, phase, 2));
      }
    }
  }

  getProgress(): number {
    const total = this.goalX - 90;
    let p = (this.px - 90) / total;
    if (p < 0) {
      p = 0;
    }
    if (p > 1) {
      p = 1;
    }
    return p;
  }

  update(dt: number, input: InputState): void {
    this.time += dt;
    this.updateParticles(dt);

    if (this.blinkRemain > 0) {
      this.blinkRemain -= dt;
    } else {
      this.blinkTimer -= dt;
      if (this.blinkTimer <= 0) {
        this.blinkTimer = 2.2 + Math.random() * 1.8;
        this.blinkRemain = 0.12;
      }
    }
    if (this.invuln > 0) {
      this.invuln -= dt;
    }
    if (this.shieldTime > 0) {
      this.shieldTime -= dt;
    }
    if (this.shieldCd > 0) {
      this.shieldCd -= dt;
    }
    if (this.fireCd > 0) {
      this.fireCd -= dt;
    }
    if (this.hurtFlash > 0) {
      this.hurtFlash -= dt;
    }
    if (this.squash > 0) {
      this.squash -= dt * 5;
      if (this.squash < 0) {
        this.squash = 0;
      }
    } else if (this.squash < 0) {
      this.squash += dt * 5;
      if (this.squash > 0) {
        this.squash = 0;
      }
    }

    if (this.state === 'win') {
      this.winTimer += dt;
      this.updateObstacles(dt);
      this.updateBullets(dt);
      return;
    }
    if (this.state === 'die') {
      this.updateObstacles(dt);
      this.updateBullets(dt);
      return;
    }

    // 左右移动
    let speed = MOVE_SPEED;
    if (input.dash && this.onGround) {
      speed = DASH_SPEED;
    }
    if (input.left) {
      this.px -= speed * dt;
      this.faceRight = false;
      this.walkPhase += dt * 12;
    } else if (input.right) {
      this.px += speed * dt;
      this.faceRight = true;
      this.walkPhase += dt * 12;
    } else {
      this.walkPhase = 0;
    }
    if (this.knock > 0) {
      this.knock -= dt;
      this.px -= 230 * dt;
    }
    if (this.px < 30) {
      this.px = 30;
    }
    if (this.px > this.worldW - 30) {
      this.px = this.worldW - 30;
    }

    // 跳跃
    if (input.jump && this.onGround) {
      this.vy = JUMP_V;
      this.onGround = false;
      this.squash = 0.9;
      for (let i = 0; i < 5; i++) {
        this.particles.push(new Particle(this.px + (Math.random() - 0.5) * 20, this.py,
          (Math.random() - 0.5) * 90, -20 - Math.random() * 40, 0.3, 2 + Math.random() * 2,
          'rgba(255,245,215,0.8)', 180));
      }
    }
    input.jump = false;

    // 重力
    const pyBefore = this.py;
    this.vy += GRAVITY * dt;
    this.py += this.vy * dt;

    // 地面与平台
    let landY = this.groundY;
    for (let i = 0; i < this.platforms.length; i++) {
      const p = this.platforms[i];
      const insideX = this.px + BODY_HALF_W > p.x && this.px - BODY_HALF_W < p.x + p.w;
      if (insideX && this.vy >= 0 && pyBefore <= p.y + 2 && this.py >= p.y) {
        if (p.y < landY) {
          landY = p.y;
        }
      }
    }
    if (this.py >= landY) {
      if (!this.onGround && this.vy > 200) {
        this.squash = -0.8;
        for (let i = 0; i < 4; i++) {
          this.particles.push(new Particle(this.px + (Math.random() - 0.5) * 26, this.py,
            (Math.random() - 0.5) * 70, -10 - Math.random() * 20, 0.28, 2, 'rgba(255,246,220,0.65)', 160));
        }
      }
      this.py = landY;
      this.vy = 0;
      this.onGround = true;
    } else {
      this.onGround = false;
    }

    // 扔奶球
    if (input.fire && this.fireCd <= 0) {
      this.fireCd = 0.36;
      const b = new Bullet();
      b.x = this.px + (this.faceRight ? 26 : -26);
      b.y = this.py - 34;
      b.vx = this.faceRight ? 560 : -560;
      this.bullets.push(b);
      for (let i = 0; i < 6; i++) {
        this.particles.push(new Particle(b.x, b.y, (Math.random() - 0.5) * 80, (Math.random() - 0.5) * 80,
          0.35, 3 + Math.random() * 3, 'rgba(255,250,230,0.9)', 0));
      }
    }

    // 开护盾
    if (input.shield && this.shieldCd <= 0) {
      this.shieldTime = 1.6;
      this.shieldCd = 3.2;
    }
    input.fire = false;
    input.shield = false;

    this.updateObstacles(dt);
    this.updateBullets(dt);

    // 抵达交付区
    if (this.px >= this.goalX) {
      this.state = 'win';
      this.winTimer = 0;
      this.spawnConfetti();
    }
  }

  private updateObstacles(dt: number): void {
    for (let i = 0; i < this.obstacles.length; i++) {
      const o = this.obstacles[i];
      if (!o.alive) {
        continue;
      }
      if (o.stun > 0) {
        o.stun -= dt;
      } else {
        o.x = o.baseX + Math.sin(this.time * o.speed + o.phase) * o.range;
      }
      if (this.state !== 'play') {
        continue;
      }
      // 碰撞判定
      const dx = Math.abs(this.px - o.x);
      const bodyTop = this.py - BODY_H;
      const vertHit = this.py > o.y - o.h + 6 && bodyTop < o.y + o.h;
      if (dx < BODY_HALF_W + o.w / 2 - 4 && vertHit) {
        if (this.shieldTime > 0) {
          o.stun = 0.8;
          o.x = o.baseX;
          this.spawnBurst(o.x, o.y - o.h / 2, '#C7A8F5', 8);
        } else if (this.invuln <= 0) {
          this.hp -= 1;
          this.invuln = 1.4;
          this.hurtFlash = 0.32;
          this.knock = 0.24;
          this.squash = -0.6;
          this.spawnBurst(this.px, this.py - 30, '#FFD9D9', 10);
          if (this.hp <= 0) {
            this.hp = 0;
            this.state = 'die';
          }
        }
      }
    }
  }

  private updateBullets(dt: number): void {
    for (let i = this.bullets.length - 1; i >= 0; i--) {
      const b = this.bullets[i];
      b.life -= dt;
      b.x += b.vx * dt;
      b.y += b.vy * dt;
      if (b.life <= 0) {
        b.alive = false;
      }
      if (Math.random() < 0.7) {
        this.particles.push(new Particle(b.x, b.y, (Math.random() - 0.5) * 40, (Math.random() - 0.5) * 40,
          0.3, 2 + Math.random() * 3, 'rgba(255,248,225,0.75)', 0));
      }
      for (let j = 0; j < this.obstacles.length; j++) {
        const o = this.obstacles[j];
        if (!o.alive) {
          continue;
        }
        if (Math.abs(b.x - o.x) < o.w / 2 + 8 && b.y > o.y - o.h - 6 && b.y < o.y + o.h) {
          o.hp -= 1;
          o.stun = 0.9;
          this.spawnBurst(o.x, o.y - o.h / 2, '#FFE6A8', 12);
          b.alive = false;
          if (o.hp <= 0) {
            o.alive = false;
            this.spawnBurst(o.x, o.y - o.h / 2, '#FFD37A', 18);
          }
          break;
        }
      }
      if (!b.alive) {
        this.bullets.splice(i, 1);
      }
    }
  }

  private updateParticles(dt: number): void {
    for (let i = this.particles.length - 1; i >= 0; i--) {
      const p = this.particles[i];
      p.life -= dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += p.gravity * dt;
      if (p.life <= 0) {
        this.particles.splice(i, 1);
      }
    }
  }

  private spawnBurst(x: number, y: number, color: string, count: number): void {
    for (let i = 0; i < count; i++) {
      const a = Math.random() * Math.PI * 2;
      const sp = 60 + Math.random() * 160;
      this.particles.push(new Particle(x, y, Math.cos(a) * sp, Math.sin(a) * sp,
        0.45 + Math.random() * 0.3, 2 + Math.random() * 3, color, 120));
    }
  }

  private spawnConfetti(): void {
    for (let i = 0; i < 60; i++) {
      const x = this.w * (0.15 + Math.random() * 0.7);
      this.particles.push(new Particle(x, this.h * 0.55, (Math.random() - 0.5) * 90,
        -120 - Math.random() * 160, 1.4 + Math.random() * 0.8, 2 + Math.random() * 3,
        i % 2 === 0 ? '#FFD77A' : '#FFF3C4', 260));
    }
  }

  draw(ctx: CanvasRenderingContext2D): void {
    ctx.save();
    ctx.scale(this.scale, this.scale);
    ctx.clearRect(0, 0, this.w, this.h);
    this.camX = this.px - this.w * 0.34;
    if (this.camX < 0) {
      this.camX = 0;
    }
    if (this.camX > this.worldW - this.w) {
      this.camX = this.worldW - this.w;
    }

    this.drawBackdrop(ctx);
    this.drawGround(ctx);
    this.drawGoal(ctx);
    this.drawPlatforms(ctx);
    this.drawAmbient(ctx);

    for (let i = 0; i < this.obstacles.length; i++) {
      this.drawObstacle(ctx, this.obstacles[i]);
    }

    if (this.hasCompanion) {
      this.drawGuji(ctx, this.px - 48 - this.camX, this.py - 4, 0.88);
    }

    this.drawNaiwa(ctx, this.px - this.camX, this.py, 1.12, this.faceRight, this.walkPhase,
      this.squash, this.blinkRemain > 0, this.state === 'die');

    for (let i = 0; i < this.bullets.length; i++) {
      const b = this.bullets[i];
      const sx = b.x - this.camX;
      ctx.save();
      ctx.globalAlpha = 0.35;
      ctx.fillStyle = '#FFF6DA';
      ctx.beginPath();
      ctx.arc(sx, b.y, 13, 0, Math.PI * 2);
      ctx.fill();
      ctx.globalAlpha = 1;
      ctx.fillStyle = '#FFFFFF';
      ctx.beginPath();
      ctx.arc(sx, b.y, 7, 0, Math.PI * 2);
      ctx.fill();
      ctx.restore();
    }

    for (let i = 0; i < this.particles.length; i++) {
      const p = this.particles[i];
      const alpha = p.life / p.maxLife;
      ctx.save();
      ctx.globalAlpha = alpha < 0 ? 0 : alpha;
      ctx.fillStyle = p.color;
      ctx.beginPath();
      ctx.arc(p.x, p.y, p.size, 0, Math.PI * 2);
      ctx.fill();
      ctx.restore();
    }

    // 护盾
    if (this.shieldTime > 0) {
      this.drawShield(ctx, this.px - this.camX, this.py);
    }
    // 受伤红边
    if (this.hurtFlash > 0) {
      this.drawVignette(ctx, this.hurtFlash / 0.32 * 0.32);
    }
    ctx.restore();
  }

  /** 远景：两层剪影山脉，跟着相机慢速移动，制造纵深 */
  private drawBackdrop(ctx: CanvasRenderingContext2D): void {
    const tint: string = this.scene === 1 ? 'rgba(94,52,120,0.20)'
      : this.scene === 2 ? 'rgba(30,78,96,0.22)'
        : this.scene === 3 ? 'rgba(86,40,104,0.22)'
          : this.scene === 4 ? 'rgba(58,44,120,0.24)'
            : this.scene === 5 ? 'rgba(150,88,84,0.18)'
              : 'rgba(40,30,90,0.26)';
    const neck: string = this.scene === 2 ? 'rgba(14,52,66,0.30)' : 'rgba(28,14,44,0.26)';

    const par1 = this.camX * 0.22;
    ctx.save();
    ctx.fillStyle = tint;
    for (let i = -1; i < 9; i++) {
      const bx = i * 240 - (par1 % 240);
      ctx.beginPath();
      ctx.ellipse(bx, this.groundY + 30, 200, 120, 0, Math.PI, Math.PI * 2);
      ctx.fill();
    }
    const par2 = this.camX * 0.42;
    ctx.fillStyle = neck;
    for (let i = -1; i < 7; i++) {
      const bx = i * 300 - (par2 % 300);
      ctx.beginPath();
      ctx.ellipse(bx, this.groundY + 44, 190, 96, 0, Math.PI, Math.PI * 2);
      ctx.fill();
    }
    ctx.restore();
  }

  /** 场景专属的大气粒子：沙尘 / 冰雾 / 孢子 / 晶尘 / 云絮 / 星屑 */
  private drawAmbient(ctx: CanvasRenderingContext2D): void {
    let color: string = 'rgba(255,226,170,0.9)';
    if (this.scene === 2) {
      color = 'rgba(170,240,250,0.9)';
    } else if (this.scene === 3) {
      color = 'rgba(226,178,255,0.9)';
    } else if (this.scene === 4) {
      color = 'rgba(196,214,255,0.9)';
    } else if (this.scene === 5) {
      color = 'rgba(255,206,170,0.9)';
    } else if (this.scene === 6) {
      color = 'rgba(255,255,255,0.9)';
    }
    ctx.save();
    for (let i = 0; i < 44; i++) {
      const seed = i * 37.7;
      const spd = 6 + (i % 7) * 7;
      let x = (seed * 11.3 + this.time * spd - this.camX * 0.55) % (this.w + 80);
      if (x < 0) {
        x = x + this.w + 80;
      }
      const y = (Math.sin(seed) * 0.5 + 0.5) * this.groundY * 0.96
        + Math.sin(this.time * 0.7 + seed) * 7;
      const r = 1.1 + (i % 4) * 0.8;
      ctx.globalAlpha = 0.14 + (i % 5) * 0.07;
      ctx.fillStyle = color;
      ctx.beginPath();
      ctx.arc(x, y, r, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.restore();
  }

  private drawGround(ctx: CanvasRenderingContext2D): void {
    const g = this.groundY;
    ctx.save();
    ctx.fillStyle = 'rgba(24,10,40,0.16)';
    ctx.fillRect(0, g - 2, this.w, this.h - g + 2);
    // 地表光带
    const band = ctx.createLinearGradient(0, g - 6, 0, g + 26);
    band.addColorStop(0, 'rgba(255,244,214,0.30)');
    band.addColorStop(1, 'rgba(255,244,214,0.0)');
    ctx.fillStyle = band;
    ctx.fillRect(0, g - 6, this.w, 32);
    ctx.strokeStyle = 'rgba(255,236,196,0.55)';
    ctx.lineWidth = 2;
    ctx.beginPath();
    ctx.moveTo(0, g);
    ctx.lineTo(this.w, g);
    ctx.stroke();
    // 地面刻度线，强化速度感
    ctx.strokeStyle = 'rgba(255,255,255,0.10)';
    ctx.lineWidth = 1;
    const offset = this.camX % 80;
    for (let x = -offset; x < this.w; x += 80) {
      ctx.beginPath();
      ctx.moveTo(x, g + 8);
      ctx.lineTo(x - 16, g + 30);
      ctx.stroke();
    }
    // 碎石与草丛点缀
    ctx.fillStyle = 'rgba(20,10,34,0.22)';
    for (let i = 0; i < 18; i++) {
      let x = (i * 137 + 40 - this.camX * 0.9) % (this.w + 60);
      if (x < 0) {
        x = x + this.w + 60;
      }
      ctx.beginPath();
      ctx.ellipse(x, g + 16 + (i % 3) * 5, 6 + (i % 4) * 2, 2.2, 0, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.restore();
  }

  private drawPlatforms(ctx: CanvasRenderingContext2D): void {
    for (let i = 0; i < this.platforms.length; i++) {
      const p = this.platforms[i];
      const sx = p.x - this.camX;
      if (sx > this.w || sx + p.w < 0) {
        continue;
      }
      ctx.save();
      ctx.fillStyle = 'rgba(28,14,44,0.35)';
      this.roundRect(ctx, sx + 3, p.y + 5, p.w, p.h, 7);
      ctx.fill();
      ctx.fillStyle = '#F7E3B6';
      this.roundRect(ctx, sx, p.y, p.w, p.h, 7);
      ctx.fill();
      ctx.fillStyle = 'rgba(214,168,86,0.55)';
      this.roundRect(ctx, sx, p.y + p.h - 4, p.w, 4, 2);
      ctx.fill();
      // 悬浮小灯
      ctx.fillStyle = 'rgba(255,230,170,0.75)';
      ctx.beginPath();
      ctx.arc(sx + 14, p.y + 4, 2.2, 0, Math.PI * 2);
      ctx.fill();
      ctx.beginPath();
      ctx.arc(sx + p.w - 14, p.y + 4, 2.2, 0, Math.PI * 2);
      ctx.fill();
      ctx.restore();
    }
  }

  private drawGoal(ctx: CanvasRenderingContext2D): void {
    const sx = this.goalX - this.camX;
    if (sx > this.w + 100) {
      return;
    }
    ctx.save();
    // 光柱
    const grad = ctx.createLinearGradient(sx, this.groundY - 220, sx, this.groundY);
    grad.addColorStop(0, 'rgba(255,236,170,0.0)');
    grad.addColorStop(1, 'rgba(255,236,170,0.42)');
    ctx.fillStyle = grad;
    ctx.fillRect(sx - 38, this.groundY - 220, 76, 220);
    // 交付圆环
    ctx.strokeStyle = 'rgba(255,240,190,0.85)';
    ctx.lineWidth = 3;
    ctx.beginPath();
    ctx.ellipse(sx, this.groundY - 2, 46, 13, 0, 0, Math.PI * 2);
    ctx.stroke();
    // 悬浮的小包裹
    const bob = Math.sin(this.time * 2.4) * 4;
    ctx.save();
    ctx.shadowColor = 'rgba(200,170,255,0.9)';
    ctx.shadowBlur = 18;
    ctx.fillStyle = '#C9A9F2';
    this.roundRect(ctx, sx - 14, this.groundY - 56 + bob, 28, 24, 6);
    ctx.fill();
    ctx.restore();
    ctx.fillStyle = 'rgba(255,255,255,0.8)';
    ctx.beginPath();
    ctx.arc(sx - 4, this.groundY - 48 + bob, 2, 0, Math.PI * 2);
    ctx.fill();
    ctx.fillStyle = '#FFF4C8';
    ctx.font = '13px sans-serif';
    ctx.fillText('交付区', sx - 22, this.groundY - 66 + bob);
    ctx.restore();
  }

  private drawObstacle(ctx: CanvasRenderingContext2D, o: Obstacle): void {
    if (!o.alive) {
      return;
    }
    const sx = o.x - this.camX;
    if (sx > this.w + 60 || sx < -60) {
      return;
    }
    const bob = Math.sin(this.time * 4 + o.phase) * 3;
    ctx.save();
    // 影子
    ctx.fillStyle = 'rgba(20,8,30,0.22)';
    ctx.beginPath();
    ctx.ellipse(sx, o.y + 3, o.w * 0.5, 5, 0, 0, Math.PI * 2);
    ctx.fill();

    if (o.kind === 0) {
      // 暴走分拣机
      ctx.fillStyle = '#3B2A17';
      ctx.beginPath();
      ctx.arc(sx - 12, o.y - 5, 5, 0, Math.PI * 2);
      ctx.fill();
      ctx.beginPath();
      ctx.arc(sx + 12, o.y - 5, 5, 0, Math.PI * 2);
      ctx.fill();
      ctx.fillStyle = '#F3C33F';
      this.roundRect(ctx, sx - o.w / 2, o.y - o.h + bob, o.w, o.h - 6, 12);
      ctx.fill();
      ctx.fillStyle = 'rgba(255,255,255,0.35)';
      this.roundRect(ctx, sx - o.w / 2 + 5, o.y - o.h + bob + 5, o.w - 10, 8, 4);
      ctx.fill();
      ctx.fillStyle = '#E24A3B';
      ctx.beginPath();
      ctx.arc(sx + 6, o.y - o.h + bob + 18, 5, 0, Math.PI * 2);
      ctx.fill();
      ctx.fillStyle = '#2A1B10';
      ctx.beginPath();
      ctx.arc(sx + 7, o.y - o.h + bob + 18, 2.2, 0, Math.PI * 2);
      ctx.fill();
      ctx.strokeStyle = '#8A5E1E';
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.moveTo(sx - 6, o.y - o.h + bob + 28);
      ctx.lineTo(sx + 10, o.y - o.h + bob + 28);
      ctx.stroke();
    } else if (o.kind === 1) {
      // 抢单机器人
      ctx.globalAlpha = 0.28;
      ctx.fillStyle = '#9BE8F0';
      ctx.beginPath();
      ctx.moveTo(sx, o.y - o.h * 0.7 + bob);
      ctx.lineTo(sx - 60, o.y + 6);
      ctx.lineTo(sx + 60, o.y + 6);
      ctx.closePath();
      ctx.fill();
      ctx.globalAlpha = 1;
      ctx.fillStyle = '#A9BDD0';
      this.roundRect(ctx, sx - o.w / 2, o.y - o.h + bob, o.w, o.h - 4, 10);
      ctx.fill();
      ctx.fillStyle = '#20313F';
      this.roundRect(ctx, sx - o.w / 2 + 6, o.y - o.h + bob + 8, o.w - 12, 12, 6);
      ctx.fill();
      ctx.fillStyle = '#7FF3EE';
      ctx.beginPath();
      ctx.arc(sx - 8, o.y - o.h + bob + 14, 2.6, 0, Math.PI * 2);
      ctx.fill();
      ctx.beginPath();
      ctx.arc(sx + 8, o.y - o.h + bob + 14, 2.6, 0, Math.PI * 2);
      ctx.fill();
      ctx.strokeStyle = '#8FA6BA';
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.moveTo(sx + 4, o.y - o.h + bob);
      ctx.lineTo(sx + 10, o.y - o.h + bob - 10);
      ctx.stroke();
    } else {
      // 孢子怪
      ctx.fillStyle = '#F0DFCB';
      this.roundRect(ctx, sx - 11, o.y - o.h * 0.55 + bob, 22, o.h * 0.5, 9);
      ctx.fill();
      ctx.fillStyle = '#C98BE6';
      ctx.beginPath();
      ctx.ellipse(sx, o.y - o.h * 0.6 + bob, o.w * 0.62, o.h * 0.4, 0, Math.PI, Math.PI * 2);
      ctx.fill();
      ctx.fillStyle = 'rgba(255,255,255,0.75)';
      ctx.beginPath();
      ctx.arc(sx - 9, o.y - o.h * 0.72 + bob, 3, 0, Math.PI * 2);
      ctx.fill();
      ctx.beginPath();
      ctx.arc(sx + 8, o.y - o.h * 0.66 + bob, 2.4, 0, Math.PI * 2);
      ctx.fill();
      ctx.fillStyle = '#3A2246';
      ctx.beginPath();
      ctx.arc(sx - 5, o.y - o.h * 0.4 + bob, 2.4, 0, Math.PI * 2);
      ctx.fill();
      ctx.beginPath();
      ctx.arc(sx + 5, o.y - o.h * 0.4 + bob, 2.4, 0, Math.PI * 2);
      ctx.fill();
    }
    // 昏迷标记
    if (o.stun > 0) {
      ctx.strokeStyle = 'rgba(255,232,150,0.9)';
      ctx.lineWidth = 2;
      for (let k = 0; k < 3; k++) {
        const a = this.time * 6 + k * 2.1;
        ctx.beginPath();
        ctx.moveTo(sx + Math.cos(a) * 12, o.y - o.h - 10 + Math.sin(a) * 4);
        ctx.lineTo(sx + Math.cos(a) * 18, o.y - o.h - 16 + Math.sin(a) * 6);
        ctx.stroke();
      }
    }
    ctx.restore();
  }

  private drawGuji(ctx: CanvasRenderingContext2D, sx: number, sy: number, s: number): void {
    const bob = Math.sin(this.time * 5) * 2;
    ctx.save();
    ctx.translate(sx, sy + bob);
    ctx.scale(s, s);
    ctx.fillStyle = 'rgba(20,8,30,0.2)';
    ctx.beginPath();
    ctx.ellipse(0, 3, 16, 4, 0, 0, Math.PI * 2);
    ctx.fill();
    ctx.fillStyle = '#AFC6D8';
    this.roundRect(ctx, -15, -26, 30, 24, 9);
    ctx.fill();
    ctx.fillStyle = '#1F3346';
    this.roundRect(ctx, -11, -22, 22, 10, 5);
    ctx.fill();
    ctx.fillStyle = '#8CF2F0';
    ctx.beginPath();
    ctx.arc(-5, -17, 2.2, 0, Math.PI * 2);
    ctx.fill();
    ctx.beginPath();
    ctx.arc(5, -17, 2.2, 0, Math.PI * 2);
    ctx.fill();
    ctx.strokeStyle = '#8FA6BA';
    ctx.lineWidth = 1.6;
    ctx.beginPath();
    ctx.moveTo(2, -26);
    ctx.quadraticCurveTo(8, -34, 4, -38);
    ctx.stroke();
    ctx.fillStyle = '#FFD34E';
    ctx.beginPath();
    ctx.arc(4, -39, 2.6, 0, Math.PI * 2);
    ctx.fill();
    ctx.strokeStyle = '#7E93A6';
    ctx.lineWidth = 2;
    ctx.beginPath();
    ctx.moveTo(-8, -2);
    ctx.lineTo(-9, 2);
    ctx.moveTo(8, -2);
    ctx.lineTo(9, 2);
    ctx.stroke();
    ctx.restore();
  }

  private drawNaiwa(ctx: CanvasRenderingContext2D, sx: number, sy: number, s: number, faceRight: boolean,
    walk: number, squash: number, blink: boolean, hurt: boolean): void {
    const breathe = Math.sin(this.time * 2.6) * 0.018;
    const scaleY = 1 + squash * 0.14 + breathe;
    const scaleX = 1 - squash * 0.10 - breathe * 0.5;
    const hop = walk > 0 ? Math.abs(Math.sin(walk * 0.5)) * 3 : 0;

    ctx.save();
    // 影子
    ctx.fillStyle = 'rgba(20,8,30,0.22)';
    ctx.beginPath();
    ctx.ellipse(sx, sy + 2, 26 * s, 6 * s, 0, 0, Math.PI * 2);
    ctx.fill();

    ctx.translate(sx, sy - hop);
    ctx.scale(faceRight ? s : -s, s);
    ctx.scale(scaleX, scaleY);

    // 背包
    ctx.fillStyle = '#D94A32';
    this.roundRect(ctx, -36, -58, 22, 30, 8);
    ctx.fill();
    ctx.fillStyle = '#B53A26';
    this.roundRect(ctx, -33, -50, 16, 6, 3);
    ctx.fill();
    ctx.strokeStyle = '#B53A26';
    ctx.lineWidth = 2;
    ctx.beginPath();
    ctx.moveTo(-26, -58);
    ctx.lineTo(-22, -70);
    ctx.stroke();
    ctx.fillStyle = '#FFD34E';
    ctx.beginPath();
    ctx.arc(-22, -71, 2.6, 0, Math.PI * 2);
    ctx.fill();

    // 腿（原版奶娃是浅咖色的小脚）
    const legPhase = walk > 0 ? Math.sin(walk) * 3 : 0;
    ctx.fillStyle = '#D8A768';
    ctx.beginPath();
    ctx.ellipse(-10 + legPhase, -4, 9.5, 5.4, 0, 0, Math.PI * 2);
    ctx.fill();
    ctx.beginPath();
    ctx.ellipse(9 - legPhase, -4, 9.5, 5.4, 0, 0, Math.PI * 2);
    ctx.fill();

    // 身体：亮黄团子
    const bodyGrad = ctx.createLinearGradient(-24, -62, 22, -2);
    bodyGrad.addColorStop(0, '#FFEB8C');
    bodyGrad.addColorStop(0.55, '#FFD93F');
    bodyGrad.addColorStop(1, '#F3C22E');
    ctx.fillStyle = bodyGrad;
    ctx.beginPath();
    ctx.ellipse(0, -32, 27, 30, 0, 0, Math.PI * 2);
    ctx.fill();
    ctx.strokeStyle = 'rgba(196,146,30,0.55)';
    ctx.lineWidth = 1.4;
    ctx.stroke();

    // 肚皮：奶白色椭圆
    ctx.fillStyle = '#FFF6DC';
    ctx.beginPath();
    ctx.ellipse(0, -26, 18, 20, 0, 0, Math.PI * 2);
    ctx.fill();

    // 手臂（浅咖色小手）
    ctx.fillStyle = '#D8A768';
    ctx.beginPath();
    ctx.ellipse(-25, -34, 8, 7, -0.3, 0, Math.PI * 2);
    ctx.fill();
    ctx.beginPath();
    ctx.ellipse(21, -36, 8.5, 7, 0.3, 0, Math.PI * 2);
    ctx.fill();

    // 怀里的包裹
    ctx.save();
    ctx.shadowColor = 'rgba(214,180,255,0.95)';
    ctx.shadowBlur = 16;
    ctx.fillStyle = '#C9A9F2';
    this.roundRect(ctx, 15, -40, 20, 20, 6);
    ctx.fill();
    ctx.restore();
    ctx.strokeStyle = 'rgba(120,84,170,0.55)';
    ctx.lineWidth = 1.2;
    ctx.beginPath();
    ctx.moveTo(25, -40);
    ctx.lineTo(25, -20);
    ctx.stroke();
    ctx.fillStyle = 'rgba(255,255,255,0.85)';
    ctx.beginPath();
    ctx.arc(20, -34, 1.8, 0, Math.PI * 2);
    ctx.fill();
    ctx.beginPath();
    ctx.arc(30, -26, 1.4, 0, Math.PI * 2);
    ctx.fill();

    // 眼睛：浅黄眼白 + 大黑瞳 + 高光
    if (hurt || blink) {
      ctx.strokeStyle = '#3B2A1A';
      ctx.lineWidth = 2.2;
      if (hurt) {
        ctx.beginPath();
        ctx.moveTo(-14, -50);
        ctx.lineTo(-8, -46);
        ctx.lineTo(-14, -42);
        ctx.moveTo(12, -50);
        ctx.lineTo(6, -46);
        ctx.lineTo(12, -42);
        ctx.stroke();
      } else {
        ctx.beginPath();
        ctx.moveTo(-14, -46);
        ctx.lineTo(-5, -46);
        ctx.moveTo(6, -46);
        ctx.lineTo(14, -46);
        ctx.stroke();
      }
    } else {
      ctx.fillStyle = '#F2F6DA';
      ctx.beginPath();
      ctx.ellipse(-9, -47, 7.4, 8.4, 0, 0, Math.PI * 2);
      ctx.fill();
      ctx.beginPath();
      ctx.ellipse(9, -47, 7.4, 8.4, 0, 0, Math.PI * 2);
      ctx.fill();
      ctx.fillStyle = '#9AD9A8';
      ctx.beginPath();
      ctx.arc(-8, -46, 4.6, 0, Math.PI * 2);
      ctx.fill();
      ctx.beginPath();
      ctx.arc(10, -46, 4.6, 0, Math.PI * 2);
      ctx.fill();
      ctx.fillStyle = '#22301F';
      ctx.beginPath();
      ctx.arc(-8, -46, 2.6, 0, Math.PI * 2);
      ctx.fill();
      ctx.beginPath();
      ctx.arc(10, -46, 2.6, 0, Math.PI * 2);
      ctx.fill();
      ctx.fillStyle = 'rgba(255,255,255,0.95)';
      ctx.beginPath();
      ctx.arc(-9.4, -48.2, 1.7, 0, Math.PI * 2);
      ctx.fill();
      ctx.beginPath();
      ctx.arc(8.6, -48.2, 1.7, 0, Math.PI * 2);
      ctx.fill();
    }

    // 眉毛
    ctx.strokeStyle = 'rgba(120,86,30,0.6)';
    ctx.lineWidth = 1.5;
    ctx.beginPath();
    ctx.moveTo(-14, -58);
    ctx.quadraticCurveTo(-9, -61, -4, -58);
    ctx.moveTo(4, -58);
    ctx.quadraticCurveTo(9, -61, 14, -58);
    ctx.stroke();

    // 腮红
    ctx.fillStyle = 'rgba(255,146,110,0.32)';
    ctx.beginPath();
    ctx.ellipse(-16, -38, 5, 3, 0, 0, Math.PI * 2);
    ctx.fill();
    ctx.beginPath();
    ctx.ellipse(16, -38, 5, 3, 0, 0, Math.PI * 2);
    ctx.fill();

    // 嘴：原版是一条细弧线
    ctx.strokeStyle = '#5A3A1E';
    ctx.lineWidth = 1.6;
    ctx.beginPath();
    if (hurt) {
      ctx.arc(0, -33, 3.4, Math.PI, Math.PI * 2);
    } else {
      ctx.moveTo(-4, -36);
      ctx.quadraticCurveTo(0, -33.4, 4, -36);
    }
    ctx.stroke();

    // 工牌
    ctx.fillStyle = 'rgba(220,228,238,0.95)';
    this.roundRect(ctx, -6, -14, 12, 14, 3);
    ctx.fill();
    ctx.strokeStyle = 'rgba(120,132,148,0.8)';
    ctx.lineWidth = 1;
    ctx.beginPath();
    ctx.moveTo(-3, -10);
    ctx.lineTo(3, -10);
    ctx.moveTo(-3, -6);
    ctx.lineTo(1, -6);
    ctx.stroke();

    ctx.restore();
  }

  private drawShield(ctx: CanvasRenderingContext2D, sx: number, sy: number): void {
    ctx.save();
    ctx.translate(sx, sy - 32);
    const r = 48;
    ctx.strokeStyle = 'rgba(199,168,245,0.85)';
    ctx.lineWidth = 2;
    ctx.fillStyle = 'rgba(199,168,245,0.16)';
    for (let i = 0; i < 6; i++) {
      const a1 = (Math.PI / 3) * i - Math.PI / 6 + this.time * 0.6;
      const a2 = a1 + Math.PI / 3;
      ctx.beginPath();
      ctx.moveTo(0, 0);
      ctx.lineTo(Math.cos(a1) * r, Math.sin(a1) * r * 1.1);
      ctx.lineTo(Math.cos(a2) * r, Math.sin(a2) * r * 1.1);
      ctx.closePath();
      ctx.fill();
      ctx.stroke();
    }
    ctx.restore();
  }

  private drawVignette(ctx: CanvasRenderingContext2D, alpha: number): void {
    ctx.save();
    ctx.globalAlpha = alpha * 0.5;
    ctx.fillStyle = '#FF5468';
    ctx.fillRect(0, 0, this.w, 14);
    ctx.fillRect(0, this.h - 14, this.w, 14);
    ctx.fillRect(0, 0, 12, this.h);
    ctx.fillRect(this.w - 12, 0, 12, this.h);
    ctx.restore();
  }

  private roundRect(ctx: CanvasRenderingContext2D, x: number, y: number, w: number, h: number, r: number): void {
    let rr = r;
    if (rr > w / 2) {
      rr = w / 2;
    }
    if (rr > h / 2) {
      rr = h / 2;
    }
    ctx.beginPath();
    ctx.moveTo(x + rr, y);
    ctx.lineTo(x + w - rr, y);
    ctx.quadraticCurveTo(x + w, y, x + w, y + rr);
    ctx.lineTo(x + w, y + h - rr);
    ctx.quadraticCurveTo(x + w, y + h, x + w - rr, y + h);
    ctx.lineTo(x + rr, y + h);
    ctx.quadraticCurveTo(x, y + h, x, y + h - rr);
    ctx.lineTo(x, y + rr);
    ctx.quadraticCurveTo(x, y, x + rr, y);
    ctx.closePath();
  }

  chapterTitle(): string {
    return this.chapterName;
  }
}
