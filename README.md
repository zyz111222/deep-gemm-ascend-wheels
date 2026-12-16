# deep-gemm-ascend-wheels

用于存放 Ascend 950DT 650E 的 `deep_gemm` 预编译 wheel。每个 wheel 和同名的 `.whl.sha256` 放在仓库根目录。只有两者都存在时才有可安装的构建。

## 目标环境

| 项目 | 版本 |
| --- | --- |
| 源码 | [zyz111222/DeepGEMM-Ascend @ d8f2ada](https://github.com/zyz111222/DeepGEMM-Ascend/tree/d8f2adab58f3a2f7662db8b425bf239c1cfc851a) |
| 设备 | 650E，28 AIC |
| 系统 | openEuler 24.03，Linux AArch64 |
| Python | CPython 3.12 |
| CANN | 9.3.0，构建号 20261203200000 |
| PyTorch / torch-npu | 2.13.0 / 2.13.0.post1 |
| TileLang | 0.1.15 |

## 安装已有的 wheel

仓库公开，可匿名下载。部署时将 `WHEELS_COMMIT` 固定为包含目标 wheel 的完整提交 SHA，将 `WHEEL_FILE` 设为文件名，将 `WHEEL_SHA256` 固定为对应校验文件中的 64 位摘要。请先确认该提交里已有这两个文件。

```bash
python3 -m pip install --no-deps --no-cache-dir --only-binary=:all: \
  "https://raw.githubusercontent.com/zyz111222/deep-gemm-ascend-wheels/${WHEELS_COMMIT:?}/${WHEEL_FILE:?}#sha256=${WHEEL_SHA256:?}"
```

需要离线安装时，先在可访问 GitHub 的机器上下载同一提交下的 wheel 和校验文件。将两者放在同一目录后执行以下命令。

```bash
set -e
sha256sum -c "${WHEEL_FILE:?}.sha256"
python3 -m pip install --no-deps --no-index "./$WHEEL_FILE"
```

`deep-gemm-ascend` 和本仓库的 wheel 都提供 `deep_gemm` 模块。安装时请使用未安装前者的匹配环境。`deep-gemm-pod` 是独立的包。

## 构建与归档

在目标环境的开发容器中安装 Git、CANN HCC 编译器、elfutils-devel、setuptools、wheel 及上表依赖，在仓库根目录执行以下命令。

```bash
bash build.sh
```

脚本从固定的公开提交拉取代码与子模块，使用 HCC 编译，在临时目录安装并检查 28 核 WvO 能力，再将 wheel 和 SHA256 写入仓库根目录。脚本不会覆盖已有同名文件，也不会自动提交或上传。确认构建环境与版本后将二者一起提交，记录包含它们的提交 SHA。

导入检查只覆盖包加载和 28 核能力声明。模型精度和性能需要单独在目标硬件验证。
