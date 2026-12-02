#
<p align="center">
<img src="./AirBattery/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="200" height="200" />
<h1 align="center">AirBattery Community</h1>
<h3 align="center">在 Mac 上获取你所有设备的电量信息并显示在Dock栏、状态栏上或小组件上!<br><a href="./README.md">[English Version]</a><br><a href="https://lihaoyun6.github.io/airbattery/">[原作者主页]</a></h3>
</p>

## 社区修改版说明

基于 [lihaoyun6/AirBattery](https://github.com/lihaoyun6/AirBattery) 开发的独立社区修改版，遵循 [AGPL-3.0](./LICENSE)，保留上游版权和提交历史，与原作者无官方关联。

社区修改日期：**2026-11-28 至 2026-12-02**。

当前版本 **1.7.8**：透明桌面小组件、透明玻璃菜单、统一设备同步、系统键鼠电量补充及 Duo 专用图标。Apple Watch 电量需经已配对且可访问的 iPhone 读取。

此分发包仅在 **Apple Silicon、macOS 27.2+** 验证，使用本机临时签名，未经 Apple 公证；桌面小组件透明效果依赖内部 WidgetKit 接口，系统更新后可能需要适配。构建方法见 [构建脚本](./scripts/build-blur-experiment.sh) 和 [修改记录](./docs)。

## 上游功能截图
<p align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./img/preview_dark.png">
  <source media="(prefers-color-scheme: light)" srcset="./img/preview.png">
  <img alt="AirBattery Screenshots" src="./img/preview.png" width="840"/>
</picture>
</p>

## 安装与使用
### 系统版本要求:
- 此社区测试包：Apple Silicon，macOS 27.2 或更高版本

### 安装:
从本仓库的 [Releases](../../releases/latest) 下载 DMG、ZIP 或 tar.gz，三种均为完整应用，选择一种即可。源代码可通过 GitHub 的 Source code 下载项获取。

### 使用:
- AirBattery 启动后默认同时显示在 Dock 栏和状态栏上, 也可以只显示其中之一.

- 无需任何手动配置, AirBattery 启动后会自动搜索所有支持隔空电量获取的设备.
- 您可以单击 Dock 图标 / 状态栏图标、或添加小组件查随时看周边设备的电量信息.
- 利用 `Nearcast` 功能还可以随时查看局域网中属于你的其他 Mac 及其外设的电量.
- 您还可以在偏好设置中将状态栏图标更改为实时电量显示, 就像系统自带图标的那样.
- 如有需要, 可以在 Dock 栏菜单或状态栏菜单中隐藏某些设备, 亦可随时解除隐藏.

## 常见问题
**1. 为什么我的 iPhone / iPad / Apple Watch 没有显示出来?**
> 请确保 iPhone / iPad 已信任此 Mac ***(且至少在 AirBattery 运行状态下使用数据线连接 Mac 一次以进行配对)***. 之后只需确保其与 Mac 处于同一局域网中即可.

**2. 我的 Apple Watch 也需要进行预连接吗?**
> 不需要, 一旦 AirBattery 通过 WiFi 或 USB 发现任何已配对的 iPhone, 将会自动读取与其配对的 Apple Watch 的电量信息 **(通过蓝牙发现的 iPhone 不支持读取手表电量!)**

**3. 为什么某些设备名称前有一个⚠️符号?**
> 出现这个符号, 说明此设备已经超过十分钟以上没有更新过电量信息, 可能已离线或关闭.

**4. 我的 iPhone 没有连接到 WiFi, 可以读取电池信息吗?**
> 请安装 AirBattery v1.1.2 或更高版本, 在设置面板中启用 `通过蓝牙发现 iPhone / iPad` 选项, 并保持设备蓝牙开启即可 ***(此功能仅支持 iPhone 或插卡版 iPad设备!)***

**5. 为什么 AirBattery 需要使用蓝牙权限?**
> AirBattery 需要使用蓝牙来获取周边设备的数据包以解析其电量信息.

## 支持社区修改版 / Support this community edition

<p>自愿支持社区修改版维护，补一补 token 钱。<br>
Voluntarily support maintenance of this community edition and help cover token costs.</p>
<p>收款人为社区修改版维护者，非原作者；支持完全自愿，不影响免费下载和使用。<br>
Payments go to the community-edition maintainer, not the original author. Support is optional; downloading and using the software remain free.</p>
<table>
  <tr><th>微信支付 / WeChat Pay</th><th>支付宝 / Alipay</th></tr>
  <tr>
    <td><img src="./img/support/wechat.png" alt="微信收款码 / WeChat Pay support QR code" width="240"></td>
    <td><img src="./img/support/alipay.png" alt="支付宝收款码 / Alipay support QR code" width="240"></td>
  </tr>
</table>

## 开发备注 / Development credit

此修改版项目由 Codex 完成，使用模型为 GPT6.1 Sol。<br>
This modified project was completed with Codex using GPT6.1 Sol.

以上开发备注由社区修改版维护者提供；原作版权及贡献归原作者和各贡献者所有。<br>
This development credit is provided by the community-edition maintainer. Copyright and credit for the original project remain with its author and contributors.

原作者项目 / Original upstream project: [lihaoyun6/AirBattery](https://github.com/lihaoyun6/AirBattery).<br>
本仓库为独立社区修改版，与原作者无官方关联。<br>
This repository is an independent community edition and is not officially affiliated with the original author.



## 致谢
[libimobiledevice](https://github.com/libimobiledevice/libimobiledevice) @libimobiledevice
> AirBattery 使用基于`73b6fd1`版本编译的 libimobiledevice 可执行文件及运行库. 如有疑虑可自行编译替换

[comptest](https://gist.github.com/nikias/ebc6e975dc908f3741af0f789c5b1088) @nikias
> AirBattery 使用基于此源代码编译的 comptest 可执行文件. 如有疑虑可自行编译替换

[MultipeerKit](https://github.com/insidegui/MultipeerKit) @insidegui
> AirBattery 使用 MultipeerKit 框架来进行局域网内的对称多端通信

[ChatGPT](https://chat.openai.com) @OpenAI
> 注: 本项目部分代码使用 ChatGPT 生成或重构整理
