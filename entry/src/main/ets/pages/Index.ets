import { display, promptAction } from '@kit.ArkUI';

// ---------- 常量 ----------
const PAD: number = 8;
const GAP: number = 5;
const KEY_H: number = 40;
const CAND_H: number = 34;
const HANDLE_H: number = 16;
const ROWS_AREA_BASE_H: number = 4 * KEY_H + 3 * GAP + 6;

const ROW1: string[] = ['Q', 'W', 'E', 'R', 'T', 'Y', 'U', 'I', 'O', 'P'];
const ROW2: string[] = ['A', 'S', 'D', 'F', 'G', 'H', 'J', 'K', 'L'];
const ROW3: string[] = ['Z', 'X', 'C', 'V', 'B', 'N', 'M'];

const SUGGESTIONS: string[] = ['你好', '好的', '嗯嗯', '在的'];

interface KeyDef {
  label: string;
  x: number;
  y: number;
  w: number;
  rot: number;
  kind: string; // 'letter' | 'func'
}

interface ChatMsg {
  text: string;
  mine: boolean;
}

@Entry
@Component
struct Index {
  @State screenW: number = 360;
  @State screenH: number = 780;
  @State kbX: number = 20;
  @State kbY: number = 500;

  @State isArc: boolean = true;
  @State isMini: boolean = true;
  @State handMode: number = 1; // 0=双手对称 1=左手(圆心左下角) 2=右手(圆心右下角)
  @State arcPct: number = 55;  // 弧度 0~100
  @State typed: string = '';
  @State pressedKey: string = '';

  @State chatMsgs: ChatMsg[] = [
    { text: '试试下面的悬浮弧形键盘 👇', mine: false },
    { text: '单手模式：弧线圆心在左下/右下角（拇指根）', mine: false }
  ];

  scroller: Scroller = new Scroller();
  private lastPanX: number = 0;
  private lastPanY: number = 0;

  aboutToAppear(): void {
    try {
      const d = display.getDefaultDisplaySync();
      this.screenW = px2vp(d.width);
      this.screenH = px2vp(d.height);
    } catch (e) {
      this.screenW = 360;
      this.screenH = 780;
    }
    if (this.screenW <= 0 || this.screenH <= 0) {
      this.screenW = 360;
      this.screenH = 780;
    }
    this.kbX = 6;
    this.kbY = this.screenH - this.kbHeight() - 24;
  }

  // ---------- 几何 ----------
  kbWidth(): number {
    return this.isMini ? this.screenW * 0.56 : this.screenW - 12;
  }

  rowsAreaH(): number {
    const extra = this.isArc ? this.arcPct * 0.32 : 0;
    return ROWS_AREA_BASE_H + extra;
  }

  kbHeight(): number {
    return HANDLE_H + CAND_H + this.rowsAreaH() + PAD;
  }

  clamp(v: number, lo: number, hi: number): number {
    return Math.min(Math.max(v, lo), Math.max(lo, hi));
  }

  unitW(): number {
    return (this.kbWidth() - 2 * PAD - 9 * GAP) / 10;
  }

  keyX(col: number, stagger: number): number {
    return PAD + (col + stagger) * (this.unitW() + GAP);
  }

  // 拇指根（弧心）位置：单手在键盘外左下/右下角
  pivotX(): number {
    return this.handMode === 1 ? -12 : this.kbWidth() + 12;
  }

  pivotY(): number {
    return HANDLE_H + CAND_H + this.rowsAreaH() + 24;
  }

  makeKey(label: string, col: number, stagger: number, row: number, units: number, kind: string): KeyDef {
    const u = this.unitW();
    const w = units * u + (units - 1) * GAP;
    return {
      label: label,
      x: this.keyX(col, stagger),
      y: row * (KEY_H + GAP),
      w: w,
      rot: 0,
      kind: kind
    };
  }

  // 双手模式：圆心在正下方，抛物线对称下沉 + 扇形微旋
  warpTwoHand(k: KeyDef): KeyDef {
    if (!this.isArc || this.handMode !== 0) {
      return k;
    }
    const cx = k.x + k.w / 2;
    let nx = (cx - this.kbWidth() / 2) / (this.kbWidth() / 2);
    nx = this.clamp(nx, -1, 1);
    const depth = this.arcPct * 0.26;
    return {
      label: k.label, x: k.x, y: k.y + depth * nx * nx, w: k.w,
      rot: nx * 9, kind: k.kind
    };
  }

  // 单手模式：以角上的拇指根为圆心，行 -> 同心弧，列 -> 射线，按键沿切向倾斜
  warpRow(flat: KeyDef[]): KeyDef[] {
    if (!this.isArc || this.handMode === 0) {
      return flat;
    }
    const t = this.arcPct / 100;
    const px = this.pivotX();
    const py = this.pivotY();
    const out: KeyDef[] = [];
    let sumR = 0;
    for (let i = 0; i < flat.length; i++) {
      const cx0 = flat[i].x + flat[i].w / 2;
      const cy0 = flat[i].y + KEY_H / 2;
      const dx = cx0 - px;
      const dy = py - cy0;
      sumR += Math.sqrt(dx * dx + dy * dy);
    }
    const rAvg = sumR / flat.length;
    for (let i = 0; i < flat.length; i++) {
      const k = flat[i];
      const cx0 = k.x + k.w / 2;
      const cy0 = k.y + KEY_H / 2;
      const dx = cx0 - px;
      const dy = py - cy0;
      const r0 = Math.sqrt(dx * dx + dy * dy);
      const r1 = r0 + (rAvg - r0) * t; // 半径向本行平均半径收拢 → 行弯成弧
      const scale = r1 / r0;
      const newCx = px + dx * scale;
      const newCy = py - dy * scale;
      const tilt = Math.atan2(Math.abs(dx), Math.max(dy, 12)) * 180 / Math.PI * t * 0.55;
      const rot = dx >= 0 ? Math.min(tilt, 18) : -Math.min(tilt, 18);
      out.push({
        label: k.label,
        x: k.x + (newCx - cx0),
        y: k.y + (newCy - cy0),
        w: k.w,
        rot: rot,
        kind: k.kind
      });
    }
    return out;
  }

  keyDefs(): KeyDef[] {
    const defs: KeyDef[] = [];
    const staggers: number[] = [0, 0.5, 1.5];
    const rows: string[][] = [ROW1, ROW2, ROW3];
    for (let r = 0; r < rows.length; r++) {
      const flat: KeyDef[] = [];
      for (let c = 0; c < rows[r].length; c++) {
        flat.push(this.makeKey(rows[r][c], c, staggers[r], r, 1, 'letter'));
      }
      if (r === 2) {
        flat.push(this.makeKey('⌫', 7.5, 0, r, 1, 'func'));
      }
      const warped = this.warpRow(flat);
      for (let i = 0; i < warped.length; i++) {
        defs.push(this.warpTwoHand(warped[i]));
      }
    }
    // 底部功能行：123 / 逗号 / 空格 / 句号 / 发送 —— 靠弧心一侧最顺手
    const bottom: KeyDef[] = [];
    bottom.push(this.makeKey('123', 0, 0, 3, 1, 'func'));
    bottom.push(this.makeKey('，', 1, 0, 3, 1, 'func'));
    bottom.push(this.makeKey('空格', 2, 0, 3, 4, 'func'));
    bottom.push(this.makeKey('。', 6, 0, 3, 1, 'func'));
    bottom.push(this.makeKey('↵', 7, 0, 3, 1, 'func'));
    const warpedBottom = this.warpRow(bottom);
    for (let i = 0; i < warpedBottom.length; i++) {
      defs.push(this.warpTwoHand(warpedBottom[i]));
    }
    return defs;
  }

  // ---------- 交互 ----------
  onTapKey(k: KeyDef): void {
    if (k.kind === 'letter') {
      this.typed += k.label.toLowerCase();
    } else if (k.label === '⌫') {
      this.typed = this.typed.length > 0 ? this.typed.substring(0, this.typed.length - 1) : '';
    } else if (k.label === '↵') {
      this.sendMsg();
    } else if (k.label === '空格') {
      this.typed += ' ';
    } else if (k.label === '，' || k.label === '。') {
      this.typed += k.label;
    } else if (k.label === '123') {
      promptAction.showToast({ message: '符号面板：demo 略过' });
    }
  }

  sendMsg(): void {
    const t = this.typed.trim();
    if (t.length === 0) {
      return;
    }
    this.chatMsgs.push({ text: t, mine: true });
    this.typed = '';
    this.scroller.scrollEdge(Edge.Bottom);
    setTimeout(() => {
      this.chatMsgs.push({ text: '收到～（demo 自动回复）', mine: false });
      this.scroller.scrollEdge(Edge.Bottom);
    }, 700);
  }

  dockLeft(): void {
    this.kbX = 6;
  }

  dockRight(): void {
    this.kbX = this.clamp(this.screenW - this.kbWidth() - 6, 6, this.screenW - this.kbWidth());
  }

  dockCenter(): void {
    this.kbX = (this.screenW - this.kbWidth()) / 2;
  }

  toggleWidth(): void {
    this.isMini = !this.isMini;
    this.dockCenter();
    this.kbY = this.clamp(this.kbY, 120, this.screenH - this.kbHeight() - 8);
  }

  setHand(mode: number): void {
    this.handMode = mode;
    if (mode === 1) {
      this.dockLeft();
    } else if (mode === 2) {
      this.dockRight();
    } else {
      this.dockCenter();
    }
  }

  // ---------- UI ----------
  @Builder
  KeyBtn(k: KeyDef) {
    Text(k.label)
      .fontSize(k.kind === 'letter' ? 17 : 14)
      .fontColor(this.pressedKey === k.label ? '#0F1115' : (k.kind === 'letter' ? '#F5F6F8' : '#C6CBD2'))
      .fontWeight(FontWeight.Medium)
      .textAlign(TextAlign.Center)
      .width(k.w)
      .height(KEY_H)
      .borderRadius(8)
      .backgroundColor(this.pressedKey === k.label ? '#7C9EFF' : (k.kind === 'letter' ? '#3A3A42' : '#2E2E35'))
      .rotate({ angle: k.rot, centerX: '50%', centerY: '50%' })
      .position({ x: k.x, y: k.y })
      .onTouch((event: TouchEvent) => {
        if (event.type === TouchType.Down) {
          this.pressedKey = k.label;
        } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
          this.pressedKey = '';
        }
      })
      .onClick(() => this.onTapKey(k))
  }

  @Builder
  Pill(label: string, active: boolean, onTap: () => void) {
    Text(label)
      .fontSize(12)
      .fontColor(active ? '#FFFFFF' : '#33404F')
      .padding({ left: 10, right: 10, top: 6, bottom: 6 })
      .backgroundColor(active ? '#7C9EFF' : '#E9EDF2')
      .borderRadius(14)
      .margin({ right: 6, bottom: 6 })
      .onClick(() => onTap())
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      // 背景：模拟聊天页（键盘悬浮，不挤压内容）
      Column() {
        List({ scroller: this.scroller, space: 10 }) {
          ListItem() {
            Text('ThumbArc · 折叠屏弧形拇指键盘 demo')
              .fontSize(13)
              .fontColor('#8A93A0')
              .width('100%')
              .textAlign(TextAlign.Center)
              .padding(12)
          }
          ForEach(this.chatMsgs, (m: ChatMsg, idx: number) => {
            ListItem() {
              Row() {
                if (m.mine) {
                  Blank()
                }
                Text(m.text)
                  .fontSize(15)
                  .fontColor(m.mine ? '#FFFFFF' : '#2B3138')
                  .padding({ left: 12, right: 12, top: 9, bottom: 9 })
                  .backgroundColor(m.mine ? '#7C9EFF' : '#FFFFFF')
                  .borderRadius(14)
                  .constraintSize({ maxWidth: '70%' })
                if (!m.mine) {
                  Blank()
                }
              }
              .width('100%')
            }
          }, (m: ChatMsg, idx: number) => `${idx}_${m.text}`)
        }
        .width('100%')
        .height('100%')
        .padding({ left: 14, right: 14, top: 150, bottom: 12 })
        .scrollBar(BarState.Off)
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#F4F5F7')

      // 顶部：demo 控制条
      Column() {
        Flex({ wrap: FlexWrap.Wrap }) {
          this.Pill(this.isArc ? '弧形：开' : '弧形：关', false, () => {
            this.isArc = !this.isArc;
          })
          this.Pill('左手', this.handMode === 1, () => this.setHand(1))
          this.Pill('右手', this.handMode === 2, () => this.setHand(2))
          this.Pill('双手', this.handMode === 0, () => this.setHand(0))
          this.Pill(this.isMini ? '宽度：半屏' : '宽度：全宽', false, () => this.toggleWidth())
          this.Pill('◀', false, () => this.dockLeft())
          this.Pill('居中', false, () => this.dockCenter())
          this.Pill('▶', false, () => this.dockRight())
          Row() {
            Text('弧度').fontSize(12).fontColor('#33404F').margin({ right: 4 })
            Slider({ value: this.arcPct, min: 0, max: 100, step: 1, style: SliderStyle.OutSet })
              .width(110)
              .onChange((value: number) => {
                this.arcPct = value;
              })
          }
          .margin({ right: 6, bottom: 6 })
        }
      }
      .width(this.screenW - 16)
      .padding(8)
      .backgroundColor('#FFFFFFF2')
      .borderRadius(14)
      .shadow({ radius: 12, color: '#22000000', offsetY: 3 })
      .position({ x: 8, y: 8 })

      // 悬浮键盘本体
      Column() {
        Text('≡ 拖动')
          .fontSize(10)
          .fontColor('#7A8088')
          .textAlign(TextAlign.Center)
          .width('100%')
          .height(HANDLE_H)

        Row() {
          Text(this.typed === '' ? '拼音预览…' : this.typed)
            .fontSize(14)
            .fontColor(this.typed === '' ? '#6A7078' : '#FFFFFF')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
          ForEach(SUGGESTIONS, (s: string) => {
            Text(s)
              .fontSize(13)
              .fontColor('#7C9EFF')
              .padding({ left: 8, right: 8 })
              .onClick(() => {
                this.typed = s;
              })
          }, (s: string) => s)
        }
        .width('100%')
        .height(CAND_H)
        .padding({ left: 10, right: 4 })

        Stack({ alignContent: Alignment.TopStart }) {
          ForEach(this.keyDefs(), (k: KeyDef) => {
            this.KeyBtn(k)
          }, (k: KeyDef) => `${k.label}_${k.x.toFixed(1)}_${k.rot.toFixed(1)}`)
        }
        .width('100%')
        .height(this.rowsAreaH())
      }
      .width(this.kbWidth())
      .height(this.kbHeight())
      .padding({ left: 0, right: 0, top: 0, bottom: PAD })
      .backgroundColor('#232329F2')
      .borderRadius(16)
      .shadow({ radius: 18, color: '#33000000', offsetY: 4 })
      .position({ x: this.kbX, y: this.kbY })
      .gesture(
        PanGesture({ fingers: 1, distance: 6 })
          .onActionStart(() => {
            this.lastPanX = 0;
            this.lastPanY = 0;
          })
          .onActionUpdate((event: GestureEvent) => {
            this.kbX = this.clamp(this.kbX + event.offsetX - this.lastPanX, 4, this.screenW - this.kbWidth() - 4);
            this.kbY = this.clamp(this.kbY + event.offsetY - this.lastPanY, 140, this.screenH - this.kbHeight() - 8);
            this.lastPanX = event.offsetX;
            this.lastPanY = event.offsetY;
          })
      )

      // 左下角：屏幕信息
      Text(`屏 ${this.screenW.toFixed(0)}×${this.screenH.toFixed(0)}vp · 键盘宽 ${this.kbWidth().toFixed(0)}vp`)
        .fontSize(10)
        .fontColor('#9AA0A6')
        .position({ x: 8, y: this.screenH - 24 })
    }
    .width('100%')
    .height('100%')
  }
}
