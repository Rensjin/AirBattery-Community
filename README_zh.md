<p align="center">
  <img src="./AirBattery/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="72" height="72" alt="AirBattery">
</p>
<h1 align="center">AirBattery Community</h1>
<p align="center">在菜单栏和桌面，集中查看 Mac、手机、手表与外设电量。</p>
<p align="center"><a href="https://github.com/Rensjin/AirBattery-Community/releases/download/v1.7.11-community/AirBattery-1.7.11.dmg"><b>下载 1.7.11 DMG</b></a> · <a href="https://rensjin.github.io/AirBattery-Community/">项目主页</a> · <a href="./README.md">English</a></p>
<p align="center">Apple Silicon · macOS 27.2+ · AGPL-3.0</p>

> **1.7.11 更新**　修复 iPhone 同时通过配对连接和蓝牙被发现时的重复显示，并让同一块 Apple Watch 只出现一次。

## 看看修改版

<table>
<tr><th>菜单栏设备面板 / Device menu</th><th>桌面小组件 / Desktop widget</th></tr>
<tr><td valign="top"><img src="./img/screenshots/menu.png" width="350" alt="修改版菜单实机截图，个人名字已模糊"></td><td valign="top"><img src="./img/screenshots/widget.png" width="350" alt="修改版小组件实机截图，个人名字已模糊"></td></tr>
</table>

截图摄于本机 1.7.9 修改版，包含透出的真实桌面背景，个人名字已模糊。菜单与小组件采用系统玻璃效果，外观会随桌面和系统状态变化。

<details>
<summary>查看 macOS「添加小组件」界面</summary>

<p align="center">
  <img src="./img/screenshots/widget-gallery.png" width="840" alt="macOS 小组件图库中的 AirBattery 小号、中号和大号预览">
</p>

在 macOS 小组件图库中搜索 AirBattery，选择需要的尺寸。

</details>

## 我们改了什么

| 改进 | 使用时的变化 |
| --- | --- |
| 透明玻璃菜单 | 设备名称、充电状态和电量稳定对齐；操作收进每行菜单 |
| 桌面小组件 | 通过系统“添加小组件”使用；支持列表、圆环与指定设备，大号列表自动容纳 6–8 行 |
| 同一份设备快照 | 主程序与小组件通过本机回环通信同步，避开跨沙盒文件写入失败 |
| 更多外设电量 | 补充系统键鼠电源数据，并保留标准 BLE 与原有适配路径 |
| Apple Watch 稳定性 | 独立轮询、限时重试、USB 优先与去重；断连时保留有时间标记的上次读数 |
| Duo 图标 | 按官方闭合正面轮廓绘制，左直右圆、右上圆孔 |

## 下载与开始使用

**[下载 DMG](https://github.com/Rensjin/AirBattery-Community/releases/download/v1.7.11-community/AirBattery-1.7.11.dmg)** · [ZIP](https://github.com/Rensjin/AirBattery-Community/releases/download/v1.7.11-community/AirBattery-1.7.11.zip) · [tar.gz](https://github.com/Rensjin/AirBattery-Community/releases/download/v1.7.11-community/AirBattery-1.7.11.tar.gz) · [标准背景版 DMG](https://github.com/Rensjin/AirBattery-Community/releases/download/v1.7.11-community/AirBattery-1.7.11-standard.dmg) · [发布说明与源码](https://github.com/Rensjin/AirBattery-Community/releases/tag/v1.7.11-community)

三种格式均为完整应用，选一种即可。将 AirBattery 放入“应用程序”，打开后按需允许蓝牙访问；桌面右键选择“编辑小组件”添加电量组件。设备更多时，可使用大号列表，或再添加一个指定设备组件。

当前安装包仅在 **Apple Silicon、macOS 27.2+** 验证，采用临时签名、未经 Apple 公证。Widget 透明背景依赖内部系统接口，系统升级可能需要重新适配。项目主页由 GitHub Pages 托管，无需登录 ChatGPT。

## Apple Watch 为什么偶尔不更新？

手表电量来自配对 iPhone 的代理服务。需要 iPhone 已信任此 Mac、至少通过数据线完成配对，并能通过 USB 或无线连接访问。仅通过蓝牙发现手机时，无法直接读取其配对手表。

1. 先用数据线连接并解锁 iPhone，让手表保持开机且靠近手机。
2. 打开菜单栏设备面板，点右上角刷新。
3. 断连后显示的是**上次读数**，不会伪造实时电量。超过 2 分钟会标记更新时间，缓存最长按 6 小时保留（更长的离线保留设置仍受尊重）。

1.7.9 将手表读取与手机电量刷新分开，并给工具调用加上超时和重试。iPhone 不可访问时仍无法获得新电量；本机恢复连接后已实测重新读到手表。

## 兼容性与构建

| 设备 | 条件 |
| --- | --- |
| Mac 内置电池 | 直接读取系统电源信息 |
| AirPods | 取决于蓝牙广播与原有设备适配 |
| 第三方键盘、鼠标 | 设备需向 macOS 或标准电池服务提供电量，不能保证所有厂商 |
| iPhone / iPad | 已信任此 Mac，且 USB／网络可访问 |
| Apple Watch | 经可访问的配对 iPhone 读取，不能独立扫描任意附近手表 |

[设备兼容说明](./docs/device-compatibility.md) · [Watch 修复说明](./docs/watch-reliability-1.7.9.md) · [修改记录](./docs)

```bash
# 需要完整 Xcode；该脚本构建当前透明小组件测试版。
bash scripts/build-blur-experiment.sh

# 小组件类型检查与设备数据回归
bash scripts/check-widget.sh --data
```

## 支持社区维护

自愿支持社区修改版维护，补一补 token 钱。
Voluntarily support maintenance of this community edition and help cover token costs.

收款人为社区修改版维护者，非原作者；支持完全自愿，不影响免费下载和使用。
Payments go to the community maintainer, not the original author. Support is optional; downloads and use remain free.

<table>
<tr><th>微信支付 / WeChat Pay</th><th>支付宝 / Alipay</th></tr>
<tr><td><img src="./img/support/wechat-support.png" width="200" alt="微信收款码 / WeChat Pay"></td><td><img src="./img/support/alipay-support.png" width="200" alt="支付宝收款码 / Alipay"></td></tr>
</table>

## 来源与开发说明

原作：[lihaoyun6/AirBattery](https://github.com/lihaoyun6/AirBattery)。本仓库是独立社区修改版，与原作者无官方关联；保留上游版权、提交历史和 [AGPL-3.0 许可证](./LICENSE)。修改日期：2026-11-28 至 2026-12-02。

此修改版项目由 Codex 完成，使用模型为 GPT6.1 Sol。
This modified project was completed with Codex using GPT6.1 Sol.

以上开发备注由维护者提供，原作及依赖库贡献归各自作者所有。

感谢 [libimobiledevice](https://github.com/libimobiledevice/libimobiledevice)、[comptest / Nikias Bassen](https://gist.github.com/nikias/ebc6e975dc908f3741af0f789c5b1088)、[MultipeerKit](https://github.com/insidegui/MultipeerKit) 及原项目贡献者。项目内保留了相关许可与来源。
