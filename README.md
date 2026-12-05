# ThumbArc · 折叠屏弧形拇指键盘 Demo

为折叠屏内屏（近方形大屏）设计的输入体验验证 demo：**弧形拇指键盘 × 悬浮不遮挡**。

## 核心想法

- 折叠屏内屏上全宽键盘撑掉半个屏幕，且对角线角落的键拇指够不着
- ThumbArc 保留 QWERTY 字母顺序（零学习成本），但把按键排成**拇指自然弧线**：中间键略高、两侧下垂、扇形微旋转
- 功能键（123 / 逗号 / 空格 / 句号 / 发送 / 退格）全部安置在**弧线两端最低点**——拇指最放松的位置
- 键盘整体**悬浮可拖拽**，不挤压应用内容；半屏宽（默认）/ 全宽可切换

## Demo 内容

背景是模拟聊天页，验证"键盘悬浮不遮内容"：

| 控件 | 作用 |
|---|---|
| 弧形：开/关 | 直排 QWERTY vs 弧形布局 A/B 对比 |
| 宽度：半屏/全宽 | 悬浮迷你键盘 vs 传统全宽对比 |
| ◀ 左停靠 / 居中 / 右停靠 | 快速停靠 |
| 弧度滑条 | 实时调整弧深（0~26vp），找手感最佳值 |
| 拖动条 | 整个键盘可拖到屏幕任意位置 |

## 运行

DevEco Studio 打开本目录 → 自动签名（File > Project Structure > Signing Configs）→ 选折叠屏模拟器或真机 Run。

命令行构建（本机）：

```powershell
$env:DEVECO_STUDIO_HOME = 'D:\Software\Huawei\DevEco Studio'
$env:PATH = "D:\Software\Huawei\DevEco Studio\jbr\bin;$env:PATH"
.\hvigorw.cmd assembleHap --mode module -p product=default -p buildMode=debug --no-sign
```

注意：hvigor daemon 会缓存旧 PATH，改环境变量后若报 `spawn java ENOENT`，先 `.\hvigorw.cmd --stop-daemon-all`。

## 路线图

- [ ] 手感验证：弧度滑条找最佳值（不同手型）
- [ ] 符号面板 / 数字行
- [ ] 真输入法化：InputMethodExtensionAbility 接入
- [ ] 按握持检测自动停靠（左/右手）
- [ ] 按 App 记忆键盘位置（PersistentStorage）
- [ ] 中文拼音候选（真词库）

## 调研背景

- 分体键盘先例：Gboard split（2023.6）、三星键盘 Split、小艺"9键双键盘"（Mate X3）
- 学术：KALQ（CHI 2013，拇指优化布局，+34%）——败于学习成本，ThumbArc 保留 QWERTY 规避
- 痛点数据：折叠屏全宽键盘占屏最高近 4/5，角落键误触/难够是公认问题
