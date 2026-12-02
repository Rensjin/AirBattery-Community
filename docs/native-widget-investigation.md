# 原生电池小组件透明机制调查

日期：2026-11-28。本机系统报告 macOS 27.2.1，公开 SDK 为 Xcode 27.2。
本次只读取系统文件及检查公开 SDK，没有修改系统组件、权限或应用签名。

## 直接证据

系统扩展位于：
`/System/Library/CoreServices/Batteries.app/Contents/PlugIns/BatteriesAvocadoWidgetExtension.appex`

1. Info.plist 中的扩展点是 `com.apple.widgetkit-extension`。所以它确实属于
   WidgetKit，并非另一个独立桌面窗口。
2. 构建 SDK 名为 `macosx27.2.internal`。这说明它使用 Apple 内部 SDK 构建；
   单凭此字段不能证明任何特定权限。
3. `xcrun dyld_info -imports <可执行文件> | xcrun swift-demangle` 显示：

```text
SwiftUI.WidgetConfiguration.preferredBackgroundStyle(WidgetKit.WidgetBackgroundStyle)
enum case for WidgetKit.WidgetBackgroundStyle.blur
SwiftUI.WidgetConfiguration.enableContentMarginsForFirstParty(Swift.Bool)
BatteryCenterUI.BatteryAvocadoArchivableView.init(withSize:andFamily:)
```

导入表同时包含 preferredBackgroundStyle 的 opaque return type descriptor，
与 blur 枚举 case，表明该扩展引用内部背景配置机制。这是静态二进制证据，
不是运行时调用跟踪，不能单凭导入表证明某次渲染实际执行了哪个分支。

4. otool -L 显示系统扩展链接 iOSSupport 中的 WidgetKit、SwiftUI、UIKit，
   以及私有 BatteryCenterUI.framework；AirBattery 是原生 macOS SwiftUI 扩展。
5. 对照 AirBattery 导入表，其背景使用公开的 View.containerBackground，
   没有 preferredBackgroundStyle / WidgetBackgroundStyle.blur。
6. 公开 macOS SDK 的 WidgetKit/SwiftUI swiftinterface 中检索不到上述内部
   背景接口。最小编译探针也失败：

```swift
import SwiftUI
import WidgetKit
func probe<C: WidgetConfiguration>(_ configuration: C) -> some WidgetConfiguration {
    configuration.preferredBackgroundStyle(.blur)
}
```

```text
error: value of type 'C' has no member 'preferredBackgroundStyle'
```

## 能得出的结论与边界

原生扩展确实引用了公开 SDK 不提供的背景样式机制，以及 blur 样式；因此不能
将它与第三方使用 Color.clear / Material 的实现视为等价。此前“可能有内部
配置”的猜测，现在有了具体符号依据。

但本次未证明“只有 Apple 才能执行该接口”，也未证明调用它就足以实现完全
相同的透明效果。系统宿主是否还检查签名身份、白名单或其他字段，需要单独
研究与受控实验，不能从方法名或第一方边距接口推断。

codesign 本机报告原生扩展的 entitlements blob 无效并忽略它。本次未据此推断
系统扩展实际拥有或不拥有任何特殊权限。

## 原始记录

已忽略的 build/widget-investigation 目录保存：

- apple-imports.txt：系统扩展符号导入表。
- airbattery-imports.txt：AirBattery 符号导入表。
- apple-info.txt：系统扩展 Info.plist。
- PublicAPIProbe.swift / public-api-probe.log：公开 API 编译验证。
- apple-disassembly.txt：系统扩展反汇编输出，尚未完成参数/控制流分析。

## 官方文档

- https://developer.apple.com/documentation/widgetkit/displaying-the-right-widget-background
- https://developer.apple.com/documentation/swiftui/material

官方资料解释公开背景与材质机制；上面的内部符号结论来自本机系统文件，
不是从网页推测。

## 内部接口实验（1.7.1 / 1711）

执行 `bash scripts/build-blur-experiment.sh` 可构建隔离实验包。脚本在 build
目录复制公开 WidgetKit Swift 接口并追加最小内部声明，再编译本地模块供
实验构建导入。系统 SDK、系统框架、原生电池组件及安全配置均未修改。

确认系统 WidgetKit 动态库及 SDK 链接存根实际导出该接口后，最小探针成功
编译、链接和运行：`WidgetBackgroundStyle.blur.rawValue == 2`。
该结果验证了本机声明与实际系统接口的基本匹配，不代表宿主一定接受背景请求。

实验包启用 AIRBATTERY_PRIVATE_BACKGROUND 条件，在组件配置末尾调用
preferredBackgroundStyle(.blur)。普通构建不启用此条件，仍可使用公开 SDK。
组件名为“设备电量 · 模糊实验”，kind 为 widget.battery.blur-experiment，
避免之前 widget.battery / part2 等旧快照干扰验证。

已通过：实验 Release 构建、递归签名验证、ZIP 完整性检查；实验组件导入表
确实出现 preferredBackgroundStyle 及 WidgetBackgroundStyle.blur。系统已
注册并启用 1.7.1 实验扩展，旧测试扩展的注册记录已移除，旧包保留用于回退。
本机系统设置经 UI 核对仍为“默认”，没有为此实验切换全局透明样式。

产物：build/AirBattery-1.7.1-blur-experiment.zip。
实验限定为本机 Apple Silicon、macOS 27.2 起，尚未验证其他系统。
自动化工具无法操作 Finder 桌面窗口以添加新组件；需要用户在系统添加组件
界面选择“设备电量 · 模糊实验”，检查桌面前台与其他窗口激活时是否都透明。
实际透明效果尚待确认，不应把编译和接口调用成功等同于视觉效果成功。

回退：退出实验 AirBattery，运行原 build/DerivedData 路径中的应用，重新注册
其扩展并添加“设备电量”；或使用保留的 build/AirBattery-1.7.0.zip。
