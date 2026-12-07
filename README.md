# DGRenameExterminator

把《Dumpster Gang》里出现的「灭杀员」替换成你想要的任何词。

纯运行期文本替换（UE4SS Lua），**不修改游戏文件、不写 pak**，删掉文件夹就恢复原样。

---

## 效果

游戏里所有 UMG 文本中包含「灭杀员」的句子，都会被就地替换成你的词，**句子的其他部分保留**。例如：

| 原文 | 替换成「管理员」后 |
|---|---|
| 提示：请待在一起！如果你独处时间过长，**灭杀员**可能会偷袭你！ | 提示：请待在一起！如果你独处时间过长，**管理员**可能会偷袭你！ |
| **灭杀员**来了。 | **管理员**来了。 |
| 挥舞扫帚的**灭杀员**约翰 | 挥舞扫帚的**管理员**约翰 |
| **灭杀员**获胜…… | **管理员**获胜…… |

> 上面四条是在真机主菜单加载时实际抓到的，日志里留有 `RENAMED` 记录。

---

## 安装

### 前置：UE4SS

本仓库**只含 mod**，运行时要另外装 [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS/releases)。
解压到同一个 `Win64` 目录，装好后应该有：

```
Win64\dwmapi.dll
Win64\ue4ss\UE4SS.dll
Win64\ue4ss\Mods\
```

### 装 mod

**方式一：双击安装器（推荐）**

从 [Releases](../../releases) 下载 zip，解压后双击 `install.bat`。

**方式二：手动**

把 `mod\` 文件夹整个复制到：

```
...\Dumpster Gang\RaccoonGame\Binaries\Win64\ue4ss\Mods\DGRenameExterminator\
```

并在 `ue4ss\Mods\mods.txt` 末尾追加一行：

```
DGRenameExterminator : 1
```

目录结构应该是：

```
ue4ss\Mods\DGRenameExterminator\
├── enabled.txt
├── README.md
└── Scripts\
    ├── config.lua
    └── main.lua
```

> ⚠️ 不要右键 `install.ps1` → "使用 PowerShell 运行"。
> Windows 默认执行策略是 `Restricted`，右键运行必定被拦，窗口一闪即关。
> 用 `install.bat`（内部带 `-ExecutionPolicy Bypass`）就好。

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

### 换成别的词

```lua
search_text  = "约翰",
replace_text = "老王",
```

### 整句重写

```lua
search_text  = "灭杀员来了。",
replace_text = "你被盯上了，跑！",
replace_mode = "full",
```

### 先看有哪些文本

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

如果你还装了 [DumpsterGang-ExterminatorWarning](https://github.com/IshAilanses/DumpsterGang-ExterminatorWarning)，会看到一个小瑕疵：

> 灭杀员抬手时，屏幕中央的警告横幅先闪出「**灭杀员要打你了！**」，大约半秒后**突然变成**你设置的替换词（比如「王警卫要打你了！」）。

### 为什么会这样

预警 mod 的文案是写死在它自己 `config.lua` 里的，横幅弹出瞬间用的是原词；本 mod 的定时扫描（默认每 1.5 秒扫一遍屏幕上的 TextBlock）随后扫到这段文字，把它当成普通文本替换掉 —— 于是出现"闪变"。

两个 mod 各干各的，都没错，纯粹是叠在一起才会这样。

### 怎么消掉

把预警 mod 的文案**直接改成替换后的词**，让它一弹出就是对的，本 mod 再扫到也不会动它。

1. 打开这个文件：

   ```
   ...\Dumpster Gang\RaccoonGame\Binaries\Win64\ue4ss\Mods\DGExterminatorWarning\Scripts\config.lua
   ```

2. 找到 `message_text`，把里面的「灭杀员」换成你的替换词：

   ```lua
   -- 改之前
   message_text = "灭杀员要打你了！"

   -- 改之后（配合本 mod 的 replace_text = "王警卫"）
   message_text = "王警卫要打你了！"
   ```

3. 保存，重启游戏。

改完之后横幅**不会再闪变**（已实测）。注意 `config.lua` 属于预警 mod，重装或覆盖升级那个 mod 时会被覆盖回原值，需要再改一次。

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

双击 `uninstall.bat`，或直接删掉 `ue4ss\Mods\DGRenameExterminator` 文件夹。

本 mod 不写任何游戏文件，删了就彻底干净。

---

## 兼容性

- 游戏：Dumpster Gang（Steam 正式版 / Demo）
- 运行时：UE4SS 4.0.0 测试通过（UE 5.8）
- 与其他 UE4SS Lua mod 并行无冲突（本 mod 不注册任何 hook）

---

## License

MIT
