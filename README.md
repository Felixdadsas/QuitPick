# QuitPick（选退）

QuitPick 是一个 macOS 菜单栏小工具。勾选正在运行的软件，一次把它们正常退出，把内存还给系统。

QuitPick is a small macOS menu-bar app. Check the apps you want to close, then quit that selection in one click so the memory goes back to the system.

菜单栏里的显示名会跟着系统语言：英文是 **QuitPick**，简体中文是 **选退**，繁体中文是 **選退**。

The menu-bar name follows the system language: **QuitPick** in English, **选退** in Simplified Chinese, and **選退** in Traditional Chinese.

下面是界面示意图，不是在 Mac 上截的图。用 Xcode 打开 `QuitPick/PanelView.swift` 的预览，可以看到真实界面。示意图页脚写成 Command-Q，是因为绘图字体没有 ⌘；App 里显示的是 ⌘Q。

The pictures below are illustrations, not screenshots from a Mac. Open the previews in `QuitPick/PanelView.swift` to see the real interface. The drawings say Command-Q because the font used to draw them has no ⌘ glyph; the app itself shows ⌘Q.

![QuitPick icon](docs/icon.png)

![English interface illustration](docs/preview-en.png)

![简体中文界面示意图](docs/preview-zh.png)

![保留列表示意图](docs/preview-keep-zh.png)

## 中文

### 它做什么

点菜单栏上的图标，会看到当前正在运行、而且会出现在程序坞里的软件。每行有一个勾选框和占用内存。勾上的软件会在你点 **退出所选** 时退出。

第一次打开时，除了你放进保留列表的，其余都会勾上。这样你改完要留下的软件之后，剩下的可以一次退出，不用一个一个按 ⌘Q。

每一项收到的都是普通退出，和这个软件自己的「退出」菜单、以及 ⌘Q 相同。如果有未保存的文档，软件仍然会问你。QuitPick 不会在它拒绝之后强行结束进程。

内存压力和每行的内存数字只是读数，方便你看哪些软件占得多。读不到时会显示「—」。这不是清理评分，也不会去冲缓存。

### 怎么用

1. 运行之后，菜单栏会出现一个内存芯片图标。程序坞里没有图标。
2. 取消勾选这次不想退出的软件。
3. 点右侧的图钉，把它放进保留列表。保留的软件以后默认不勾选，除非你这次手动勾上。
4. 再点一次图钉，或者打开 **保留列表** 后点 **移除**，就可以改掉这个列表。没在运行的软件也会留在列表里。
5. 点 **退出所选**。按钮上的数字就是这次会退出的数量。
6. **全选** 会勾上除保留列表以外的所有软件。**全不选** 会全部取消。
7. 要退出 QuitPick 自己，打开保留列表，点底部的 **退出选退**。

### 不会出现在列表里

这些不会被列出，也没有按钮可以退出它们：

- 访达、程序坞、系统设置
- `loginwindow`、WindowServer
- QuitPick 自己
- 只住在菜单栏里的代理，以及激活策略不是普通窗口的进程
- 放在系统内部位置的进程，包括 `/System/Library`、`/usr`、`/bin`、`/sbin`

你自己打开的 Apple 软件可以退出，例如 Safari、邮件、终端。它们在 `/System/Applications` 里，退出它们和按 ⌘Q 是同一件事。

点 **退出所选** 时，QuitPick 会再看一遍每个进程。不在这份允许范围内的，不会收到退出请求。

### 在 Xcode 里构建和运行

需要：

- macOS 14 或更高
- Xcode 15 或更高（Xcode 16 也可以）
- Apple 芯片或 Intel

步骤：

1. 双击打开 `QuitPick.xcodeproj`。不要把这个文件夹当成 Swift Package 打开。根目录的 `Package.swift` 只用来跑逻辑测试。
2. Scheme 选 **QuitPick**，目标选 **My Mac**。
3. 签名用 **Sign to Run Locally**（只在本机签名）。工程已经设成这样，不需要付费的 Apple Developer 账号，就能在你自己的 Mac 上运行。
4. 按 ⌘R。
5. 看菜单栏。如果系统拦住了从别处拷过来的副本，打开 **系统设置 → 隐私与安全性**，选择仍要打开。

也可以在终端里构建：

```bash
xcodebuild -project QuitPick.xcodeproj -scheme QuitPick -configuration Debug -destination 'platform=macOS'
```

请不要打开 App Sandbox。QuitPick 要看见你的其他软件，并向它们发送普通退出。沙盒会挡住这件事。它仍然只退出你勾选的软件。

Release 配置使用 Xcode 的标准架构，在 Apple 芯片和 Intel 上都能编出对应的二进制。Debug 只编你正在用的那一种架构，这是 Xcode 的默认行为。

### 安全说明

在 macOS 上，看起来空着的内存常常在当缓存用。软件需要内存时，系统会自己丢掉这些缓存。用 `purge` 去冲缓存，或者故意占住一大块内存来假装「释放内存」，不会让 Mac 变快，还可能更慢。

QuitPick 不做这些事。它不执行 `purge`，不申请管理员密码，也不写 sudoers 规则。

诚实地把内存腾出来的办法，就是退出你不用的软件。这个 App 只做这件事。

这也不是 iOS 里上滑清掉后台 App。iOS 上那些 App 通常已经挂起。macOS 上一个正在运行的软件，在它退出之前都还在运行。这里的退出是真正的退出：文档可以提示你保存。

### 公证和 Gatekeeper

在你自己的 Mac 上从 Xcode 运行，不需要 Apple Developer 账号。

要发给别人、并且让 Gatekeeper 不警告，需要加入 Apple Developer Program（付费），用 Developer ID Application 证书签名，再用 `notarytool` 公证，然后把票据钉上。没有公证时，本地构建拷到另一台 Mac 上，Gatekeeper 可能会拦截或警告。

公证时可以打开 Hardened Runtime。请继续不要打开 App Sandbox。

### 项目结构

```
QuitPick.xcodeproj          用 Xcode 打开这个
QuitPick/                   菜单栏 App
Sources/QuitPickCore/       谁可以被退出、保留列表、勾选规则
Tests/QuitPickCoreTests/    上面这些规则的测试
Package.swift               只给 swift test 用
docs/                       界面示意图
```

Xcode 目标会直接编译 `Sources/QuitPickCore` 里的文件。改一处，App 和测试都会用到。

### 逻辑测试

不需要 Xcode，装了 Swift 就可以：

```bash
swift test
```

测试检查：访达、程序坞、系统设置、`loginwindow`、WindowServer 以及系统目录里的进程不能进入退出名单；保留列表默认不会被退出；源码里不能出现强制退出、信号或缓存清理。

## English

### What it does

The menu-bar icon opens a list of apps that are running as normal windows (the kind that show in the Dock). Each row has a checkbox and a memory size. Checked apps quit when you click **Quit Selected**.

The first time you open it, every listed app is checked except the ones on your keep list. Uncheck or pin the apps you want to leave running, then quit the rest in one click instead of pressing ⌘Q in each of them.

Each app gets a normal quit: the same request as its own Quit menu and as ⌘Q. If it has unsaved documents, it can still ask you what to do. QuitPick does not force the process to end when an app declines.

The memory-pressure label and the per-app sizes are readouts, so you can see which apps are using RAM. A row shows "—" when the number cannot be read. They are not a cleaner score, and nothing is flushed.

### How to use it

1. After you launch QuitPick, a memory-chip icon appears in the menu bar. There is no Dock icon.
2. Uncheck anything you want to leave running this time.
3. Click the pin to put an app on the keep list. Kept apps stay unchecked next time, unless you check that row yourself.
4. Pin the app again, or open **Keep List** and click **Remove**, to change the list. An app stays on the list when it is not running.
5. Click **Quit Selected**. The number on the button is how many apps will be asked to quit.
6. **Select All** checks every app except the keep list. **Select None** clears every check.
7. To quit QuitPick itself, open the keep list and click **Quit QuitPick** at the bottom.

### What never appears

These are not listed, and there is no control that quits them:

- Finder, Dock, and System Settings
- `loginwindow` and WindowServer
- QuitPick itself
- Menu-bar-only agents, and anything that is not a normal windowed app
- Processes that live in system-internal locations, including `/System/Library`, `/usr`, `/bin`, and `/sbin`

Apple apps you opened yourself can be quit. Safari, Mail, and Terminal live in `/System/Applications`, and quitting them is the same thing as pressing ⌘Q.

When you click **Quit Selected**, QuitPick looks at each live process again. Anything outside this allow-list is not sent a quit request. The call is `NSRunningApplication.terminate()`. The app never calls `forceTerminate()` and never sends a signal.

### Build and run in Xcode

You need:

- macOS 14 or later
- Xcode 15 or later (Xcode 16 is fine)
- An Apple silicon or Intel Mac

Steps:

1. Double-click `QuitPick.xcodeproj`. Do not open the folder as a Swift package. The root `Package.swift` exists only so `swift test` can run.
2. Select the **QuitPick** scheme and the **My Mac** destination.
3. Leave signing on **Sign to Run Locally**. The project is already set up that way, so you do not need a paid Apple Developer account to run it on your own Mac.
4. Press ⌘R.
5. Look at the menu bar. If macOS blocks a copy you moved from somewhere else, open **System Settings → Privacy & Security** and choose Open Anyway.

From Terminal:

```bash
xcodebuild -project QuitPick.xcodeproj -scheme QuitPick -configuration Debug -destination 'platform=macOS'
```

Leave App Sandbox off. QuitPick has to see your other apps and send them a normal quit. The sandbox would block that. It still quits only the apps you checked.

A Release build uses Xcode's standard architectures, so it can produce a binary for both Apple silicon and Intel. A Debug build compiles the architecture of the Mac you are using, which is Xcode's usual default.

### Safety

On macOS, memory that looks free is often in use as cache. The system drops that cache when an app needs RAM. Flushing the cache with `purge`, or allocating a huge block of memory to pretend you "freed RAM", does not make the Mac faster and can make it slower.

QuitPick does none of that. It does not run `purge`, it does not ask for an administrator password, and it does not install a sudoers rule.

The honest way to free RAM is to quit apps you are not using. That is the only thing this app does.

This is also not the iOS gesture of swiping away apps in the app switcher. On iOS those apps are usually already suspended. On macOS a running app stays running until it quits, and this quit is a real one: documents can still prompt you to save.

### Notarization and Gatekeeper

Running the app from Xcode on your own Mac does not require an Apple Developer account.

Sending a build to someone else without a Gatekeeper warning requires the paid Apple Developer Program, a Developer ID Application certificate, notarization with `notarytool`, and a stapled ticket. Without that, Gatekeeper may block or warn about a local build copied to another Mac.

You can turn on Hardened Runtime when you notarize. Leave App Sandbox off.

### Project layout

```
QuitPick.xcodeproj          Open this in Xcode
QuitPick/                   The menu-bar app
Sources/QuitPickCore/       What may be quit, the keep list, and selection
Tests/QuitPickCoreTests/    Tests for those rules
Package.swift               Used only by swift test
docs/                       Interface illustrations
```

The Xcode target compiles the files in `Sources/QuitPickCore` directly. One edit is what both the app and the tests build.

### Logic tests

These do not need Xcode. Any machine with Swift can run them:

```bash
swift test
```

The tests check that Finder, Dock, System Settings, `loginwindow`, WindowServer, and processes under system locations cannot enter the quit list; that a kept app is not quit by default; and that the sources do not grow a force-quit, a signal, or a cache flush.

## License

MIT. See [LICENSE](LICENSE). Copyright (c) 2026 Felix Xiang (项瑜).
