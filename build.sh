#!/usr/bin/env bash
# Run in the Ascend 950 AArch64 development image.
set -eo pipefail

rev=d8f2adab58f3a2f7662db8b425bf239c1cfc851a
out=$(cd "$(dirname "$0")" && pwd)
if [[ $(uname -s) != Linux || $(uname -m) != aarch64 ]]; then
    echo "Requires Linux on AArch64." >&2
    exit 1
fi
if [[ -f /usr/local/Ascend/cann/set_env.sh ]]; then
    source /usr/local/Ascend/cann/set_env.sh
else
    source /usr/local/Ascend/ascend-toolkit/set_env.sh
fi
export TORCH_DEVICE_BACKEND_AUTOLOAD=0 DG_SKIP_BUILD=0 DG_USE_LOCAL_VERSION=1
unset DG_JIT_CACHE_DIR DG_JIT_DEBUG DG_JIT_DUMP_ASM DG_JIT_KERNEL_DEBUG_INFO \
      DG_JIT_LAUNCH_TIMEOUT DG_JIT_PRINT_COMPILER_COMMAND DG_JIT_PRINT_LOAD_TIME
python3 - <<'PY'
import sys
from importlib.metadata import version

if sys.version_info[:2] != (3, 12):
    raise SystemExit("Requires CPython 3.12")
for pkg, expected in [("torch", "2.13.0"), ("torch-npu", "2.13.0.post1"), ("tilelang", "0.1.15")]:
    actual = version(pkg).split("+")[0]
    if actual != expected:
        raise SystemExit(f"{pkg} requires {expected}, found {actual}")
PY

export PATH="$PATH:/usr/local/Ascend/cann/tools/hcc/bin:/usr/local/Ascend/ascend-toolkit/latest/tools/hcc/bin"
CC=$(command -v aarch64-target-linux-gnu-gcc)
CXX=$(command -v aarch64-target-linux-gnu-g++)
export CC CXX CFLAGS="-idirafter /usr/include" CXXFLAGS="-idirafter /usr/include"
export MAX_JOBS="${MAX_JOBS:-4}"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
git init -q "$tmp/src"
git -C "$tmp/src" fetch --depth 1 https://github.com/zyz111222/DeepGEMM-Ascend.git "$rev"
git -C "$tmp/src" checkout --detach "$rev"
git -C "$tmp/src" submodule update --init --depth 1 third-party/deep-jit third-party/magic_enum
cd "$tmp"
python3 -m pip wheel --no-cache-dir --no-deps --no-build-isolation --wheel-dir dist ./src
wheels=(dist/deep_gemm-*-cp312-cp312-linux_aarch64.whl)
[[ ${#wheels[@]} -eq 1 && -f "${wheels[0]}" ]]
wheel=$(basename "${wheels[0]}")
python3 -m pip install --no-deps --no-index --target "$tmp/check" "dist/$wheel"
PYTHONPATH="$tmp/check" python3 - <<'PY'
from pathlib import Path
import torch_npu
import deep_gemm

if not Path(deep_gemm.__file__).resolve().is_relative_to(Path("check").resolve()):
    raise SystemExit("Loaded a different deep_gemm installation")
if 28 not in deep_gemm.experimental._wv_o_supported_ai_cores:
    raise SystemExit("Missing 28-AIC WvO support")
PY
if [[ -e "$out/$wheel" || -e "$out/$wheel.sha256" ]]; then
    echo "Archive already contains $wheel or its checksum." >&2
    exit 1
fi
cd dist
sha256sum "$wheel" > "$wheel.sha256"
cp "$wheel" "$wheel.sha256" "$out/"
cat "$wheel.sha256"
