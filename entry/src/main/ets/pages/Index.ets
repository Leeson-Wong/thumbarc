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
const NINE_KEY_H: number = 46;

// 九键：3×3 网格（左上为 1/逗号 键），sub 为按键对应数字
interface NineSpec {
  label: string;
  sub: string;
}

const NINE_ROWS: NineSpec[][] = [
  [{ label: '1', sub: '，' }, { label: 'ABC', sub: '2' }, { label: 'DEF', sub: '3' }],
  [{ label: 'GHI', sub: '4' }, { label: 'JKL', sub: '5' }, { label: 'MNO', sub: '6' }],
  [{ label: 'PQRS', sub: '7' }, { label: 'TUV', sub: '8' }, { label: 'WXYZ', sub: '9' }]
];

// 九键演示词库：d = 拼音对应的数字串（数组顺序即候选优先级）
interface NineEntry {
  d: string;
  w: string;
}

const NINE_DICT: NineEntry[] = [
  { d: '64426', w: '你好' },
  { d: '96', w: '我' },
  { d: '33', w: '的' },
  { d: '744', w: '是' },
  { d: '426', w: '好' },
  { d: '62', w: '吗' },
  { d: '924', w: '在' },
  { d: '36', w: '嗯' },
  { d: '3636', w: '嗯嗯' },
  { d: '42633', w: '好的' },
  { d: '384', w: '对' },
  { d: '53', w: '了' },
  { d: '63', w: '呢' },
  { d: '22', w: '吧' },
  { d: '9464', w: '行' },
  { d: '5394', w: '可以' },
  { d: '944326', w: '知道' },
  { d: '943943', w: '谢谢' },
  { d: '94394364', w: '谢谢你' },
  { d: '9245426', w: '再见' },
  { d: '63493684', w: '没问题' },
  { d: '634744', w: '没事' },
  { d: '28', w: '不' },
  { d: '289664', w: '不用' },
  { d: '92626', w: '晚安' },
  { d: '92626', w: '早安' },
  { d: '74263364', w: '稍等' },
  { d: '6274264', w: '马上' },
  { d: '7468326', w: '收到' },
  { d: '94694', w: '信息' },
  { d: '3426482', w: '电话' },
  { d: '64648426', w: '明天' },
  { d: '5468426', w: '今天' },
  { d: '64', w: '你' },
  { d: '9693744', w: '我也是' },
  { d: '968', w: '有' },
  { d: '634968', w: '没有' },
  { d: '43', w: '个' },
  { d: '94433', w: '这个' },
  { d: '62433', w: '那个' },
  { d: '94', w: '一' },
  { d: '94942', w: '一下' },
  { d: '33643364', w: '等等' },
  { d: '4242', w: '哈哈' },
  { d: '42692', w: '好呀' },
  { d: '92462', w: '在吗' },
  { d: '38433', w: '对的' },
  { d: '746832652', w: '收到啦' },
  { d: '539433', w: '可以的' },
  { d: '6463', w: '你呢' },
  { d: '4262', w: '好啊' },
  { d: '424242', w: '哈哈哈' },
  { d: '7426468', w: '稍后' },
  { d: '94484', w: '一会' }
];

interface KeyDef {
  label: string;
  sub: string;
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
  @State isNine: boolean = false;
  @State nineBuf: string = '';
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

  keyH(): number {
    return this.isNine ? NINE_KEY_H : KEY_H;
  }

  rowsAreaH(): number {
    const base = 4 * this.keyH() + 3 * GAP + 6;
    const extra = this.isArc ? this.arcPct * 0.32 : 0;
    return base + extra;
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
      sub: '',
      x: this.keyX(col, stagger),
      y: row * (this.keyH() + GAP),
      w: w,
      rot: 0,
      kind: kind
    };
  }

  // 九键：3 列等宽网格
  colW9(): number {
    return (this.kbWidth() - 2 * PAD - 2 * GAP) / 3;
  }

  makeKey9(spec: NineSpec, col: number, row: number, kind: string): KeyDef {
    return {
      label: spec.label,
      sub: spec.sub,
      x: PAD + col * (this.colW9() + GAP),
      y: row * (this.keyH() + GAP),
      w: this.colW9(),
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
      label: k.label, sub: k.sub, x: k.x, y: k.y + depth * nx * nx, w: k.w,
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
      const cy0 = flat[i].y + this.keyH() / 2;
      const dx = cx0 - px;
      const dy = py - cy0;
      sumR += Math.sqrt(dx * dx + dy * dy);
    }
    const rAvg = sumR / flat.length;
    for (let i = 0; i < flat.length; i++) {
      const k = flat[i];
      const cx0 = k.x + k.w / 2;
      const cy0 = k.y + this.keyH() / 2;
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
        kind: k.kind,
        sub: k.sub
      });
    }
    return out;
  }

  keyDefs(): KeyDef[] {
    return this.isNine ? this.keyDefs9() : this.keyDefs26();
  }

  keyDefs9(): KeyDef[] {
    const defs: KeyDef[] = [];
    for (let r = 0; r < NINE_ROWS.length; r++) {
      const flat: KeyDef[] = [];
      for (let c = 0; c < NINE_ROWS[r].length; c++) {
        const spec = NINE_ROWS[r][c];
        flat.push(this.makeKey9(spec, c, r, spec.label === '1' ? 'func' : 'letter'));
      }
      const warped = this.warpRow(flat);
      for (let i = 0; i < warped.length; i++) {
        defs.push(this.warpTwoHand(warped[i]));
      }
    }
    const bottom: KeyDef[] = [];
    bottom.push(this.makeKey9({ label: '符', sub: '' }, 0, 3, 'func'));
    bottom.push(this.makeKey9({ label: '空格', sub: '0' }, 1, 3, 'func'));
    bottom.push(this.makeKey9({ label: '⌫', sub: '' }, 2, 3, 'func'));
    const warpedBottom = this.warpRow(bottom);
    for (let i = 0; i < warpedBottom.length; i++) {
      defs.push(this.warpTwoHand(warpedBottom[i]));
    }
    return defs;
  }

  keyDefs26(): KeyDef[] {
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
    if (this.isNine) {
      this.onTapNine(k);
      return;
    }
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

  toggleNine(): void {
    this.isNine = !this.isNine;
    this.nineBuf = '';
    this.kbY = this.clamp(this.kbY, 140, this.screenH - this.kbHeight() - 8);
  }

  // 九键模式候选栏更挤，快捷词只留 2 个
  suggestList(): string[] {
    return this.isNine ? SUGGESTIONS.slice(0, 2) : SUGGESTIONS;
  }

  // 九键候选：精确匹配优先，其次前缀联想
  nineCandidates(): string[] {
    const out: string[] = [];
    const t = this.nineBuf;
    for (let i = 0; i < NINE_DICT.length; i++) {
      if (NINE_DICT[i].d === t) {
        out.push(NINE_DICT[i].w);
      }
    }
    for (let i = 0; i < NINE_DICT.length; i++) {
      if (NINE_DICT[i].d.length > t.length && NINE_DICT[i].d.startsWith(t)) {
        out.push(NINE_DICT[i].w);
      }
    }
    return out.slice(0, this.isMini ? 3 : 5);
  }

  commitNine(w: string): void {
    this.typed += w;
    this.nineBuf = '';
  }

  onTapNine(k: KeyDef): void {
    if (k.kind === 'letter') {
      this.nineBuf += k.sub;
    } else if (k.label === '1') {
      if (this.nineBuf !== '') {
        promptAction.showToast({ message: '分词符：demo 略过' });
      } else {
        this.typed += '，';
      }
    } else if (k.label === '⌫') {
      if (this.nineBuf !== '') {
        this.nineBuf = this.nineBuf.substring(0, this.nineBuf.length - 1);
      } else {
        this.typed = this.typed.length > 0 ? this.typed.substring(0, this.typed.length - 1) : '';
      }
    } else if (k.label === '空格') {
      const cands = this.nineCandidates();
      if (this.nineBuf !== '' && cands.length > 0) {
        this.commitNine(cands[0]);
      } else {
        this.typed += ' ';
      }
    } else if (k.label === '符') {
      promptAction.showToast({ message: '符号面板：demo 略过' });
    }
  }

  onNineEnter(): void {
    if (this.nineBuf !== '') {
      this.typed += this.nineBuf;
      this.nineBuf = '';
      return;
    }
    this.sendMsg();
  }

  // ---------- UI ----------
  @Builder
  KeyBtn(k: KeyDef) {
    Stack({ alignContent: Alignment.Center }) {
      Text(k.label)
        .fontSize(k.kind === 'letter' ? (this.isNine ? 16 : 17) : 14)
        .fontColor(this.pressedKey === k.label ? '#0F1115' : (k.kind === 'letter' ? '#F5F6F8' : '#C6CBD2'))
        .fontWeight(FontWeight.Medium)
        .textAlign(TextAlign.Center)
      if (k.sub !== '') {
        Text(k.sub)
          .fontSize(10)
          .fontColor(this.pressedKey === k.label ? '#0F1115' : '#9AA0A6')
          .position({ x: 6, y: 3 })
      }
    }
    .width(k.w)
    .height(this.keyH())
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
          this.Pill(this.isNine ? '键盘：9键' : '键盘：26键', this.isNine, () => this.toggleNine())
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
          if (this.isNine && this.nineBuf !== '') {
            Text(this.nineBuf)
              .fontSize(12)
              .fontColor('#7C9EFF')
              .padding({ left: 2, right: 6 })
            ForEach(this.nineCandidates(), (c: string) => {
              Text(c)
                .fontSize(14)
                .fontColor('#FFFFFF')
                .padding({ left: 6, right: 6 })
                .flexShrink(1)
                .onClick(() => this.commitNine(c))
            }, (c: string) => c)
            Blank()
          } else {
            Text(this.typed === '' ? (this.isNine ? '九键：按数字键出候选' : '拼音预览…') : this.typed)
              .fontSize(14)
              .fontColor(this.typed === '' ? '#6A7078' : '#FFFFFF')
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
            ForEach(this.suggestList(), (s: string) => {
              Text(s)
                .fontSize(13)
                .fontColor('#7C9EFF')
                .padding({ left: 8, right: 8 })
                .onClick(() => {
                  this.typed = s;
                })
            }, (s: string) => s)
          }
          if (this.isNine) {
            Text('↵')
              .fontSize(16)
              .fontColor('#0F1115')
              .textAlign(TextAlign.Center)
              .width(CAND_H - 6)
              .height(CAND_H - 6)
              .borderRadius(8)
              .backgroundColor('#7C9EFF')
              .onClick(() => this.onNineEnter())
          }
        }
        .width('100%')
        .height(CAND_H)
        .padding({ left: 10, right: 4 })

        Stack({ alignContent: Alignment.TopStart }) {
          ForEach(this.keyDefs(), (k: KeyDef) => {
            this.KeyBtn(k)
          }, (k: KeyDef) => `${k.label}_${k.x.toFixed(1)}_${k.y.toFixed(1)}_${k.rot.toFixed(1)}`)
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
