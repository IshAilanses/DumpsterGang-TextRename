# DGRenameExterminator

把《Dumpster Gang》里出现的「灭杀员」替换成你想要的任何词。

纯运行期文本替换（UE4SS Lua），**不修改游戏文件、不写 pak**，卸载即恢复原样。

---

## 效果

游戏里所有 UMG 文本中包含「灭杀员」的句子，都会被就地替换成你的词，句子的其他部分保留。例如：

| 原文 | 替换成「管理员」后 |
|---|---|
| 提示：请待在一起！如果你独处时间过长，**灭杀员**可能会偷袭你！ | 提示：请待在一起！如果你独处时间过长，**管理员**可能会偷袭你！ |
| **灭杀员**来了。 | **管理员**来了。 |
| 挥舞扫帚的**灭杀员**约翰 | 挥舞扫帚的**管理员**约翰 |
| **灭杀员**获胜…… | **管理员**获胜…… |

> 上面四条是在真机主菜单加载时实际抓到的，日志里有 `RENAMED` 记录。

---

## 安装

需要先装好 [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS)（本 mod 不含运行时）。

1. 把 `DGRenameExterminator` 整个文件夹放进：

```
...\Dumpster Gang\RaccoonGame\Binaries\Win64\ue4ss\Mods\
```

2. 确认 `ue4ss\Mods\DGRenameExterminator\enabled.txt` 存在（空文件即可）
3. 启动游戏

目录结构应该是：

```
ue4ss\Mods\DGRenameExterminator\
├── enabled.txt
├── README.md
└── Scripts\
    ├── config.lua
    └── main.lua
```

---

## 配置

改 `Scripts\config.lua`，保存后**重开游戏**生效。

```lua
return {
    enabled          = true,
    search_text      = "灭杀员",      -- 要找的词
    replace_text     = "管理员",      -- 换成什么
    replace_mode     = "word",        -- word = 只换词；full = 整句替换
    case_sensitive   = false,
    dry_run          = false,         -- true = 只记日志不改游戏
    scan_interval_ms = 1500,          -- 扫描间隔
    max_text_length  = 200,           -- 超过这么长的文本跳过
    debug            = true,          -- 关掉可以减少日志
}
```

### 想替换别的词

把 `search_text` / `replace_text` 改成你要的即可，比如：

```lua
search_text  = "约翰",
replace_text = "老王",
```

### 想整句换掉

```lua
search_text  = "灭杀员来了。",
replace_text = "你被盯上了，跑！",
replace_mode = "full",
```

### 先看有哪些文本再动手

```lua
dry_run = true,
```

进游戏逛一圈，然后在 `ue4ss\UE4SS.log` 里搜 `MATCH:`，就能看到所有被命中的原句。

---

## 验证

日志里应该出现：

```
[DGRenameExterminator] loaded. '灭杀员' -> '管理员' mode=word dry_run=false interval=1500ms
[DGRenameExterminator] MATCH: 灭杀员来了。
[DGRenameExterminator] RENAMED [69]: 灭杀员来了。  =>  管理员来了。
[DGRenameExterminator] scan: blocks=1097 readable=1076 total_replaced=4
```

- `blocks` = 场景里的 TextBlock 总数
- `readable` = 成功读出文字的个数
- `total_replaced` = 累计替换次数（只在变化时打印一行，不会刷屏）

---

## 原理

UE4SS 只能运行期操作，所以做法是：

1. 每 `scan_interval_ms` 毫秒调一次 `FindAllOf("TextBlock")`
2. 用 `KismetTextLibrary:Conv_TextToString` 把每个 `FText` 转成 Lua 字符串
3. 字符串里含 `search_text` 就构造新的 `FText`，用 `TextBlock:SetText` 写回去

**为什么不用 hook `SetText`**：UMG 每帧都在刷文本，hook 会显著掉帧；定时扫描只处理命中的那几条，实测 1097 个 TextBlock 扫一遍无感。

**为什么替换不会无限循环**：替换后的文本不再含 `search_text`，下一轮自然不再命中，天然幂等。除非你把 `replace_text` 也写成了含 `search_text` 的词（代码会检测并警告）。

---

## 和「灭杀员预警」一起用

如果你同时装了 [DumpsterGang-ExterminatorWarning](https://github.com/IshAilanses/DumpsterGang-ExterminatorWarning)，警告横幅会先闪出「灭杀员要打你了！」，半秒后再变成你设置的替换词。

原因：本 mod 每 1.5 秒扫一遍屏幕上的 TextBlock，预警 mod 弹出的原文被它当成普通文本替换了。

**消掉的办法** —— 把预警 mod 的文案直接改成替换后的词：

1. 打开 `...\ue4ss\Mods\DGExterminatorWarning\Scripts\config.lua`
2. 把 `message_text` 里的「灭杀员」换成你的替换词：

```lua
-- 改之前
message_text = "灭杀员要打你了！"
-- 改之后（配合本 mod 的 replace_text = "王警卫"）
message_text = "王警卫要打你了！"
```

3. 保存，重启游戏。横幅就不会再闪变了（已实测）。

> 那个 `config.lua` 属于预警 mod，重装/升级它时会被覆盖回原值，需要再改一次。

---

## 已知边界

| 情况 | 说明 |
|---|---|
| 只覆盖 UMG `TextBlock` | 游戏内 3D 世界里的文字（TextRender）不在范围内 |
| 超长文本 | 超过 `max_text_length`（默认 200 字）的会跳过，避免误伤剧情大段文本 |
| 文本刷新 | 如果某段 UI 每帧重设文本，扫描间隔内可能短暂看到原文，下一轮会改回来 |
| 中文编码 | `config.lua` 必须存成 **UTF-8**，存成 ANSI 会导致中文乱码 |

---

## 卸载

删掉 `ue4ss\Mods\DGRenameExterminator` 文件夹即可，游戏完全恢复原样（本 mod 不写任何游戏文件）。

---

## License

MIT
