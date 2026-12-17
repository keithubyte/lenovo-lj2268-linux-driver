# Lenovo LJ2268 Linux 驱动（CUPS + LHPL）

让 **Lenovo LJ2268** USB 激光打印机在 Linux 下直接打印。

## 项目背景

LJ2268 的设备 ID 为 `CMD:GDI`，使用联想私有的 **LHPL** 主机型页面语言，而不是
PCL 或 PostScript。常见的通用驱动（如 brlaser）会发送
`@PJL ENTER LANGUAGE=PCL`，这台打印机会静默忽略：CUPS 显示任务完成，但不出纸。

联想没有为这个型号提供 Linux 官方驱动。社区项目
[ricoh-universal-ddst-driver](https://github.com/ankitsingh99/ricoh-universal-ddst-driver)
逆向了 LHPL 协议并实现了 CUPS 过滤器 `rastertoricohlhpl`。本仓库补充了
Lenovo LJ2268 的打包：

- 可直接使用的 Lenovo LJ2268 PPD；
- 自动构建上游过滤器并创建 CUPS 队列的安装脚本；
- 在 Ubuntu/Linux 上验证过的安装与排错说明；
- 一个用于验证安装的测试页。

## 已验证环境

- Ubuntu 26.04.1 LTS，CUPS 2.4.16，Ghostscript 10.06.0
- Lenovo LJ2268 USB，USB ID `17ef:5439`
- A4 和 A5（148×210 mm），600 dpi，单面（此机型不支持自动双面）
- A5 测试页以及对 A4 排版的实际练字页在 A5 纸上均打印成功
- A5 补丁前后 A4 输出逐字节一致
- 测试页和 “Hello World” 均成功出纸
- 上游 `rastertoricohlhpl` 在本机实际编译并测试通过

上游 README 也记录了 [@glamic](https://github.com/glamic) 在 macOS Apple
Silicon 上对 LJ2268 的 LHPL 验证。

## 安装

### Debian / Ubuntu

```bash
sudo apt update
sudo apt install -y build-essential git ghostscript cups cups-client cups-filters \
    libcups2-dev libcupsimage2-dev

git clone https://github.com/keithubyte/lenovo-lj2268-linux-driver.git
cd lenovo-lj2268-linux-driver
sudo ./install.sh
```

安装脚本会：

1. 克隆上游项目并检出固定提交
   `9cb929eabb2f5085c83b2b88e5eee6a479b70b1d`；
2. 只编译 LHPL 过滤器 `rastertoricohlhpl`；
3. 安装到 `/usr/lib/cups/filter/`；
4. 创建名为 `LJ2268` 的队列并自动探测 `usb://Lenovo/LJ2268` 设备；
5. 将 `LJ2268` 设为默认打印机。

如果自动探测失败，请先接好并打开打印机，再显式指定 URI：

```bash
lpinfo -v | grep -i lj2268
sudo ./install.sh --device 'usb://Lenovo/LJ2268?serial=VP00275213VP20052101'
```

参数说明：

```
--queue NAME        队列名（默认 LJ2268）
--device URI        USB 设备 URI
--variant NAME      standard | foomatic（默认 standard）
--upstream-dir DIR  使用已有的上游源码目录，不重新克隆
--keep-build        保留临时构建目录
```

### 两个 PPD 变体

- **standard**（默认）：上游风格的直接 CUPS 光栅过滤链
  `application/vnd.cups-raster → rastertoricohlhpl`。
- **foomatic**：通过 CUPS 的 `foomatic-rip` + Ghostscript 调用过滤器；这是
  在 Ubuntu 26.04 上实际验证过的链路（当时为了绕过无 root 时的过滤器权限限制）。
  支持 A4、A5，600 dpi。

如果默认变体在你的系统上没有出纸，可以尝试：

```bash
sudo ./install.sh --variant foomatic
```

## A5 支持

已支持 A5（148×210 mm）并完成实机验证。安装脚本会对上游 `rastertoricohlhpl.c`
应用 `patches/upstream-lhpl-a5.patch`：

- `@sp` 页面头中的物理纸张尺寸不再写死 A4，而是从 CUPS raster 读取
  （A5 为 1480×2100，单位 0.1mm）；
- 机器把较窄纸张居中放在 A4 走纸宽度上，因此过滤器会把光栅内容水平右移
  一半的宽度差（A5 为 31mm），避免左侧被裁掉。

请保持 `*FoomaticRIPCommandLine` 中没有 `-sPAPERSIZE=a4`，否则 Ghostscript
不管选什么纸张都会按 A4 渲染。

## 使用

```bash
lpr 文档.pdf
lp -d LJ2268 -o media=A4 文档.pdf
./examples/print-test.sh
```

图形界面打印时选择 **LJ2268**。

## 工作原理

```
应用 / PDF
    │
    ▼
CUPS (pdftopdf / pdftops / gstoraster)
    │
    ▼
rastertoricohlhpl  (JBIG T.85 + LHPL 帧)
    │
    ▼
CUPS USB backend  ──►  Lenovo LJ2268 (USB 17ef:5439)
```

过滤器输出：

- 带 `@PJL ENTER LANGUAGE=LHPL` 的 PJL 作业头；
- 64 字节的 `@sj` / `@sp` / `@ep` 命令帧，带 XOR 校验；
- 128 行条带的 ITU-T T.85 JBIG 压缩光栅（L0=128）；
- 128 行空白顶部填充。

协议帧布局见 [docs/protocol-notes.md](docs/protocol-notes.md)。

## 排错

见 [docs/troubleshooting.md](docs/troubleshooting.md)。"CUPS 显示完成但不出纸"
的常见原因：

1. 驱动不对（用了 PCL/PostScript/brlaser 队列而不是 LHPL 过滤器）；
2. USB 经过不稳定的 Hub，建议直连主机；
3. 过滤器放在 CUPS 不信任的位置，CUPS 会报 "不安全的权限许可"；
4. 打印机断电/休眠，或 CUPS 队列里的设备 URI 已过期。

没有 root 权限时请看 [docs/no-root-install.md](docs/no-root-install.md)。

## 卸载

```bash
sudo ./uninstall.sh
```

## 许可证与致谢

本仓库的安装脚本、文档和 Lenovo PPD 采用 MIT 许可证（见 [LICENSE](LICENSE)）。

LHPL 过滤器来自
[ricoh-universal-ddst-driver](https://github.com/ankitsingh99/ricoh-universal-ddst-driver)，
版权归 Aryan Kushwaha、Ankit Kumar Singh 及贡献者所有，项目自身代码为 MIT。
该项目内置的 JBIG-KIT 2.1（`jbig/jbig85.c`、`jbig/jbig_ar.c`）版权归 Markus Kuhn
所有，采用 GPL-2.0-or-later 许可证。本仓库不重新分发这些文件，而是由安装脚本
在安装时拉取。编译出的过滤器包含 GPL 许可的 JBIG-KIT 代码，若要再分发二进制，
需要遵守 GPL-2.0-or-later。详见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

## 相关链接

- 上游过滤器与协议说明：
  <https://github.com/ankitsingh99/ricoh-universal-ddst-driver>
- 打印机问题反馈：请在本仓库提交 issue，并附上 CUPS 版本、`lpstat -v` 和
  `/var/log/cups/error_log` 中的相关日志。
