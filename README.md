# 简键 SimpleKey

一个只做输入的 iOS 自定义键盘：**14 键 / 26 键全键盘 / 数字键盘 / 符号 / 剪贴板 / 语音输入**。
没有广告、没有会员、没有热搜和「猜你喜欢」，界面只有按键和候选。

![键盘示意](docs/keyboard-preview.png)

<sub>上图是按当前代码绘制的界面示意，不是真机截图。</sub>

- 系统要求：iOS 15 及以上
- 形态：主 App（引导 + 语音听写）+ 键盘扩展
- 签名：未签名 ipa，用 Sideloadly / AltStore 自签

> 这个仓库里没有现成的 `.ipa`。iOS 只能在 macOS 上编译，所以仓库带了一条
> GitHub Actions 流水线：推到 GitHub 上点一下，云端 macOS 就会产出
> `SimpleKey-unsigned.ipa`，你下载后自己签名即可。全程不需要 Mac。

---

## 功能

| 功能 | 说明 |
| --- | --- |
| 14 键 | 主流 5+5+4 布局（`qw er ty ui op / as df gh jk l / zx cv bn m`），每个键两个字母，靠候选消歧 |
| 26 键 | 标准 QWERTY，中英文都能用 |
| 数字键 | 独立数字页：0–9、`.`、`-`，可连续输入 |
| 符号 | 两页符号：中文标点 + 货币/编程符号 |
| 剪贴板 | 读取系统剪贴板 + 最近 20 条历史，点一下直接上屏（需「允许完全访问」） |
| 语音 | 键盘内点麦克风直接听写；也可以在 App 里听写后复制粘贴 |
| 中文候选 | 内置 2.6 万词词库，支持整句拼音、词组分段、14 键模糊音消歧 |
| 细节 | 深色模式、按键震动、长按连续删除、回车键随场景变成「搜索/发送/前往」 |

---

## 目录结构

```
SimpleKey/
├─ App/                     主 App（SwiftUI）
│  ├─ SimpleKeyApp.swift
│  ├─ HomeView.swift        引导、权限、说明
│  ├─ DictationCard.swift   语音听写
│  ├─ AppModel.swift
│  ├─ Style.swift
│  └─ Assets.xcassets/      图标
├─ Keyboard/                键盘扩展（UIKit）
│  ├─ KeyboardViewController.swift
│  ├─ KeyboardView.swift
│  ├─ CandidateBar.swift
│  ├─ ClipboardPanel.swift
│  ├─ KeyButton.swift
│  ├─ Layouts.swift         14/26/数字/符号布局
│  ├─ Theme.swift
│  └─ Engine/               拼音引擎
│     ├─ Lexicon.swift
│     ├─ PinyinComposer.swift
│     └─ TwoKeyLayout.swift
├─ Shared/
│  └─ SpeechDictation.swift 语音识别（App 与键盘共用）
├─ Keyboard/Resources/lexicon.txt   词库（约 520 KB）
├─ project.yml              XcodeGen 工程描述
├─ .github/workflows/build.yml      云端打包
└─ tools/                   词库构建与检查脚本
```

工程文件由 [XcodeGen](https://github.com/yonaskolb/XcodeGen) 生成，仓库里不提交
`.xcodeproj`，避免手写工程文件出错。CI 会自动 `brew install xcodegen`。

---

## 一、拿到 ipa（不需要 Mac）

> 最省事的方式是用 GitHub Desktop：不用网页上传，也不会漏掉隐藏的 `.github` 文件夹。

### 方式 A：GitHub Desktop（推荐）

1. 下载并安装 [GitHub Desktop](https://desktop.github.com/)。
2. 打开后点 **Sign in**；没有账号就点 **Create your free account**，注册并验证邮箱。
3. 解压 `SimpleKey-GitHub-ready.zip`，得到 `SimpleKey` 文件夹
   （里面有一个隐藏的 `.git` 文件夹，不要删）。
4. GitHub Desktop 菜单：**File → Add Local Repository…** → 选中 `SimpleKey` 文件夹 → **Add**。
5. 顶部点 **Publish repository**，取消勾选 **Keep this code private**（也可以保持私有），
   再点 **Publish repository**。
6. 点 **View on GitHub** 打开网页，进入 **Actions**。构建一般会自动开始；
   没有的话点左侧 **Build IPA** → **Run workflow**。
7. 等 3–5 分钟，点进这次运行，页面底部 **Artifacts** 下载
   `SimpleKey-unsigned-ipa`，解压得到 ipa。

### 方式 B：网页上传（不装 GitHub Desktop）

1. 打开 <https://github.com/new>，新建一个仓库。
2. 把 `SimpleKey` 文件夹里的**全部内容**拖到网页上传（不要只传外层文件夹）。
3. 如果 `.github` 没传上去：仓库页 **Add file → Create new file**，
   文件名填 `.github/workflows/build.yml`，把本仓库
   `.github/workflows/build.yml` 的内容复制进去并提交。
4. 进入 **Actions** → **Build IPA** → **Run workflow**，等 3–5 分钟。
5. 在运行页底部 **Artifacts** 下载 `SimpleKey-unsigned-ipa`。

### 自签（Windows 或 Mac 都可以）

1. 下载 [Sideloadly](https://sideloadly.io/) 并安装。
2. iPhone 用数据线连电脑，解锁并点「信任」。
3. 把 `SimpleKey-unsigned.ipa` 拖进 Sideloadly，Apple ID 填自己的（免费账号即可），
   点 **Start**。
4. 输入 Apple ID 密码（只用于向 Apple 换取签名证书）。
5. 安装完成后，手机上：**设置 → 通用 → VPN 与设备管理 → 开发者 App → 信任**。
6. 打开「简键」，按 App 里的三步引导添加键盘。

> 免费证书 7 天过期，过期后重新拖一次 ipa 签名即可；想自动续签可以用
> AltStore / SideStore。免费账号最多同时签 3 个 App。

如果 Sideloadly 报 “bundle ID 已被占用”，把 `project.yml` 里的
`com.jianjian` 改成别的（例如 `com.你的名字.jianjian`），重新跑一次 Actions 再签。

---

## 二、首次使用设置

1. **添加键盘**：设置 → 通用 → 键盘 → 键盘 → 添加新键盘 → 简键。
2. **允许完全访问**：点开「简键」→ 打开「允许完全访问」。
   - 剪贴板读取需要它；
   - 键盘内的语音识别也需要它。
3. **语音权限**：打开「简键」App，点「授权麦克风与语音识别」，允许即可。

在任意输入框里长按地球键切换到「简键」。

---

## 三、怎么用

- **14 键**：每个键上两个字母，按正常拼音顺序点。比如「你好」点
  `bn → ui → gh → as → op`，候选里选「你好」。
- **26 键**：右上角键盘图标切到全键盘，输入完整拼音，候选条会实时出现。
- **选字**：点候选上屏；按空格直接上屏第一个候选。
- **删除**：点 ⌫ 删一个；长按连续删。拼音还没上屏时，⌫ 删的是拼音。
- **数字 / 符号**：底部 `123`、`符号`；符号页右下角「更多」翻第二页。
- **中/英**：候选条最左边「中 / 英」。
- **布局切换**：候选条右侧的键盘图标，14 ↔ 26。
- **剪贴板**：候选条右侧剪贴板图标，点历史条目直接上屏。
- **语音**：候选条右侧麦克风图标，说话，再点一次停止，文字直接上屏。

---

## 四、语音输入说明

语音用的是 iOS 自带的 Speech 框架（中文普通话，离线/在线由系统决定）。

- 主 App 里的「语音听写」是**一定可用**的：录完点复制，回键盘点剪贴板粘贴。
- 键盘内的麦克风依赖「允许完全访问」和系统对键盘扩展的麦克风授权。
  如果点麦克风提示没有权限，请先在 App 里授权；个别系统版本会限制
  键盘扩展使用麦克风，这时用上面的「App 听写 + 剪贴板」方式即可。

---

## 五、常见问题

**键盘列表里没有「简键」？**
确认 ipa 里包含 `PlugIns/SimpleKeyKeyboard.appex`（Sideloadly 会一起签），
装完重启一次手机，再去 设置 → 通用 → 键盘 → 键盘 里添加。

**「允许完全访问」是灰色的？**
免费证书偶尔会禁止扩展的完全访问。换 AltStore 重签，或换一个 Apple ID 试。

**候选不出来？**
第一次打开键盘时词库在后台加载，等 1 秒；仍然没有就切一下 14/26 键。

**按键没声音/没震动？**
键盘扩展默认使用系统按键反馈；检查 设置 → 声音与触感 → 键盘反馈。

**7 天后打不开了？**
免费证书过期，重新用 Sideloadly 签一次。

**键盘能添加，但一切换就回到系统键盘 / 扩展加载失败？**
免费签名偶尔不会给扩展单独注册 App ID。把 Sideloadly 更新到最新版，
或改用 AltStore / SideStore 重签（它们会处理嵌套扩展）。

**能上架 App Store 吗？**
这是自用工程：键盘扩展申请了完全访问、读取剪贴板，按 App Store 审核规则
需要额外说明，不建议直接提交。

---

## 六、自定义

- **改 14 键键位**：`Keyboard/Engine/TwoKeyLayout.swift` 里的 `rows`。
- **改主题 / 圆角 / 字号**：`Keyboard/Theme.swift`。
- **改布局（加键、换行）**：`Keyboard/Layouts.swift`。
- **重建词库**（需要 Python + `pypinyin`、`wordfreq`：
  `pip install pypinyin wordfreq`）：

  ```bash
  python tools/build_lexicon_wf.py --out Keyboard/Resources/lexicon.txt --limit 26000
  ```

  词库格式为 `拼音<TAB>词<TAB>频次`，第一行是音节表，第二行是音节权重。
  换成自己的词表也可以，只要保持这个格式。

- **改 App 名称 / Bundle ID**：`project.yml` 里的 `CFBundleDisplayName` 和
  `PRODUCT_BUNDLE_IDENTIFIER`。

---

## 七、许可与数据来源

- 词频： [wordfreq](https://github.com/rspeer/wordfreq)（Apache-2.0）
- 拼音： [pypinyin](https://github.com/mozillazg/python-pinyin)（MIT）
- 中文分词参考： [jieba](https://github.com/fxsjy/jieba)（MIT）

代码可自由修改自用。
