#requires -Version 5.1
<#
.SYNOPSIS
  bazi-engine -> ClawHub 发布脚本（封装 2026-08-20 实战流程，坑 #49 经验沉淀）

.DESCRIPTION
  三步发布：
    1) 准备发布目录：复用 tools/build_release_zip.py 的采集与契约校验逻辑，根目录含
       SKILL.md + README.md + LICENSE + LICENSE-DATA + THIRD-PARTY.md，自动排除
       THIRD-PARTY.md §4 的全部内容（6 个 .docx 提取件、kb/02-rules/bazi-mbti.md、
       kb/04-rules-db/drafts、kb/05-reference、tools/archive、tools/_dbg、
       tools/__pycache__、tools/compliance_soften.py、tools/publish_clawhub.ps1、
       engine/engine.compliance.js 等）
    2) clawhub skill publish（总是先 dry-run 预览）
    3) inspect 验证 latest 版本
  依赖：clawhub CLI（npm i -g clawhub）+ 已登录（clawhub login，登录态存 %APPDATA%\clawhub）
  发布提交成功后自动更新 HANDOFF.md 的「当前版本」与「更新时间」（只改版本标记行，
  历史版本引用不受影响；改完请记得 git commit HANDOFF.md）

  坑 #49 要点：
    - 非 TTY 下 CLI 退出码 1 可能是进度动画假象，以 --json 输出的 ok:true 为准
    - License 平台强制 MIT-0，任何方式都改不了；靠 SKILL.md description 双许可声明兜底
    - 审计 Review 状态（tools 测试脚本动态执行）不阻塞安装，可接受

.PARAMETER Version
  必填。semver 版本号，如 1.4.0

.PARAMETER Build
  可选。发布前先跑 python tools/build_ui.py 重建 ui/index.html + engine/engine.dist.js
  （默认不跑，避免意外改变构建产物；dist 重建是确定性的，MD5 不变）

.PARAMETER DryRun
  可选。只准备目录 + dry-run 预览，不真正发布

.PARAMETER StageOnly
  可选。仅本地准备发布目录并执行契约硬校验，不检查 clawhub CLI 也不调用 publish（用于无 CLI 环境本地演练）

.PARAMETER OutDir
  可选。发布目录路径（默认 %TEMP%\bazi-clawhub-publish，每次重建）

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tools/publish_clawhub.ps1 -Version 1.4.0 -StageOnly
  powershell -ExecutionPolicy Bypass -File tools/publish_clawhub.ps1 -Version 1.4.0 -DryRun
  powershell -ExecutionPolicy Bypass -File tools/publish_clawhub.ps1 -Version 1.4.0
#>
param(
    [Parameter(Mandatory = $true)][string]$Version,
    [switch]$Build,
    [switch]$DryRun,
    [switch]$StageOnly,
    [string]$OutDir = "$env:TEMP\bazi-clawhub-publish"
)

$ErrorActionPreference = 'Stop'
$ROOT = Split-Path -Parent $PSScriptRoot   # 仓库根

# ---- 0. 版本号校验（semver）----
if ($Version -notmatch '^\d+\.\d+\.\d+$') {
    Write-Host "[错误] 版本号必须是 semver 格式（如 1.4.0），收到: $Version" -ForegroundColor Red
    exit 1
}

# ---- 1. 检查 clawhub CLI 与登录态 ----
if (-not $StageOnly) {
    Write-Host "==> 检查 clawhub CLI..." -ForegroundColor Cyan
    $cli = Get-Command clawhub -ErrorAction SilentlyContinue
    if (-not $cli) {
        Write-Host "[错误] 未找到 clawhub CLI。请先执行: npm i -g clawhub ; clawhub login" -ForegroundColor Red
        exit 1
    }
    $who = & clawhub whoami 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[错误] clawhub 未登录或不可用。请先执行: npm i -g clawhub ; clawhub login" -ForegroundColor Red
        Write-Host $who
        exit 1
    }
    Write-Host "    已登录: $who"
}

# ---- 2. 可选：重建 UI ----
if ($Build) {
    Write-Host "==> 重建 UI（python tools/build_ui.py）..." -ForegroundColor Cyan
    Push-Location $ROOT
    python tools/build_ui.py
    $buildCode = $LASTEXITCODE
    Pop-Location
    if ($buildCode -ne 0) { Write-Host "[错误] build_ui.py 失败" -ForegroundColor Red; exit 1 }
}

# ---- 3. 准备发布目录（复用 build_release_zip.py 单一真源 + 契约硬校验）----
Write-Host "==> 准备发布目录: $OutDir" -ForegroundColor Cyan
$stagePy = @'
import importlib.util
import json
import shutil
import sys
from pathlib import Path

root = Path(sys.argv[1]).resolve()
out = Path(sys.argv[2]).resolve()
zip_script = root / "tools" / "build_release_zip.py"

orig_argv = sys.argv[:]
try:
    sys.argv = [str(zip_script), "--check"]
    spec = importlib.util.spec_from_file_location("build_release_zip", zip_script)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
finally:
    sys.argv = orig_argv

items = mod.collect()
_, problems = mod.check_contract(items)
if problems:
    for p in problems:
        print(f"[错误] 契约校验失败: {p}")
    sys.exit(1)

# 适配 ClawHub 根目录：移除 DATA-LICENSE.txt，补入根 LICENSE 与 LICENSE-DATA
filtered = [(arc, p) for arc, p in items if arc != "DATA-LICENSE.txt"]
for root_lic in ("LICENSE", "LICENSE-DATA"):
    lic_path = root / root_lic
    if not lic_path.exists():
        print(f"[错误] 缺少根许可文件: {root_lic}")
        sys.exit(1)
    filtered.append((root_lic, lic_path))

if out.exists():
    shutil.rmtree(out)
out.mkdir(parents=True, exist_ok=True)

for arc, src in filtered:
    dst = out / arc
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(src, dst)

# 落盘二次硬校验
actual = sorted(p.relative_to(out).as_posix() for p in out.rglob("*") if p.is_file())
actual_set = set(actual)

required = (
    "SKILL.md",
    "README.md",
    "LICENSE",
    "LICENSE-DATA",
    "THIRD-PARTY.md",
    "kb/04-rules-db/rules.json",
    "kb/README.md",
)
for req in required:
    if req not in actual_set:
        print(f"[错误] 发布目录缺少必需文件: {req}")
        sys.exit(1)

forbidden_exact = (
    "DATA-LICENSE.txt",
    "kb/02-rules/bazi-mbti.md",
    "tools/compliance_soften.py",
    "tools/publish_clawhub.ps1",
    "engine/engine.compliance.js",
)
for fb in forbidden_exact:
    if fb in actual_set:
        print(f"[错误] 发布目录包含禁止文件: {fb}")
        sys.exit(1)

forbidden_prefixes = (
    "kb/05-reference/",
    "kb/04-rules-db/drafts/",
    "tools/archive/",
    "tools/_dbg/",
    "tools/__pycache__/",
)
for arc in actual:
    if any(arc.startswith(pre) for pre in forbidden_prefixes):
        print(f"[错误] 发布目录包含禁止路径: {arc}")
        sys.exit(1)

docx_left = []
for arc in actual:
    if not arc.lower().endswith((".md", ".txt")):
        continue
    head = (out / arc).read_text(encoding="utf-8", errors="ignore")[:1500]
    if mod.DOCX_PROVENANCE_RE.search(head):
        docx_left.append(arc)
if docx_left:
    print("[错误] 发布目录残留 .docx 提取件: " + ", ".join(docx_left))
    sys.exit(1)

rj_data = json.loads((out / "kb" / "04-rules-db" / "rules.json").read_text(encoding="utf-8"))
if "license" not in rj_data:
    print("[错误] rules.json 顶层缺少 license 字段")
    sys.exit(1)

root_files = ", ".join(sorted(a for a in actual if "/" not in a))
docx_excl = ", ".join(sorted(mod.DOCX_EXCLUDED)) if mod.DOCX_EXCLUDED else "无"
print(f"    发布目录就绪：{len(actual)} 个文件")
print(f"    根文件：{root_files}")
print(f"    自动排除(.docx 提取件)：{docx_excl}")
print("    契约硬校验：OK")
'@

$prevOutputEncoding = $OutputEncoding
$OutputEncoding = New-Object System.Text.UTF8Encoding($false)
try {
    $stagePy | & python -X utf8 - "$ROOT" "$OutDir"
    $stageCode = $LASTEXITCODE
} finally {
    $OutputEncoding = $prevOutputEncoding
}
if ($stageCode -ne 0) {
    Write-Host "[错误] 准备发布目录失败" -ForegroundColor Red
    exit 1
}

if ($StageOnly) {
    Write-Host ""
    Write-Host "[StageOnly 模式] 已完成目录准备与契约硬校验，未执行 clawhub 检查或发布。" -ForegroundColor Yellow
    Write-Host "发布目录: $OutDir" -ForegroundColor Cyan
    exit 0
}

# ---- 4. 发布（先 dry-run 预览，再正式发布）----
$commonArgs = @(
    $OutDir,
    '--slug', 'baizi-engine',
    '--name', 'bazi-engine（四柱八字命理引擎）',
    '--version', $Version,
    '--categories', 'productivity',
    '--topics', 'bazi,lunar-calendar,solar-terms,chinese-metaphysics',
    '--json'
)

Write-Host "==> dry-run 预览..." -ForegroundColor Cyan
$dry = & clawhub skill publish @commonArgs --dry-run 2>&1
$dry | Out-String | Write-Host
if ($LASTEXITCODE -ne 0) {
    Write-Host "[错误] dry-run 失败，请检查上面的输出" -ForegroundColor Red
    exit 1
}

if ($DryRun) {
    Write-Host ""
    Write-Host "[DryRun 模式] 未真正发布。确认无误后去掉 -DryRun 执行正式发布。" -ForegroundColor Yellow
    exit 0
}

Write-Host "==> 正式发布 v$Version ..." -ForegroundColor Cyan
$pub = & clawhub skill publish @commonArgs 2>&1
$pubJson = ($pub | Out-String) | ConvertFrom-Json -ErrorAction SilentlyContinue
if ($pubJson -and $pubJson.ok -eq $true) {
    Write-Host "    发布已提交：$($pubJson.slug) v$($pubJson.version) status=$($pubJson.status) publicationStatus=$($pubJson.publicationStatus)" -ForegroundColor Green
} else {
    # 坑 #49：非 TTY 下 CLI 退出码 1 可能是进度动画假象；--json 未解析出 ok:true 才需要人工确认
    Write-Host "[警告] 未能从输出解析 ok:true，原始输出如下（坑 #49：非 TTY 下退出码 1 可能是进度动画假象，请人工确认或稍后重跑验证）：" -ForegroundColor Yellow
    $pub | Out-String | Write-Host
}

# ---- 4.5 发布提交成功后自动更新 HANDOFF.md 版本号 ----
if ($pubJson -and $pubJson.ok -eq $true) {
    Write-Host "==> 自动更新 HANDOFF.md 版本号..." -ForegroundColor Cyan
    $handoff = Join-Path $ROOT 'HANDOFF.md'
    if (Test-Path $handoff) {
        $bytes = [IO.File]::ReadAllBytes($handoff)
        $hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
        $content = [IO.File]::ReadAllText($handoff, [Text.Encoding]::UTF8)
        $today = Get-Date -Format 'yyyy-MM-dd'
        $newContent = $content -replace '当前版本 \*\*v\d+\.\d+\.\d+\*\*', "当前版本 **v$Version**"
        $newContent = $newContent -replace '更新时间：\d{4}-\d{2}-\d{2}', "更新时间：$today"
        if ($newContent -ne $content) {
            $enc = New-Object System.Text.UTF8Encoding($hasBom)
            [IO.File]::WriteAllText($handoff, $newContent, $enc)
            Write-Host "    [OK] HANDOFF.md 已更新：当前版本 v$Version（更新时间 $today）" -ForegroundColor Green
            Write-Host "    注意：请记得 git commit 本次 HANDOFF.md 版本号更新" -ForegroundColor Yellow
        } else {
            Write-Host "    [提示] HANDOFF.md 未匹配到版本号/更新时间模式，未改动（请人工检查）" -ForegroundColor Yellow
        }
    } else {
        Write-Host "    [提示] 未找到 HANDOFF.md，跳过文档更新" -ForegroundColor Yellow
    }
}

# ---- 5. 验证最新版本（安全检查约 2-3 分钟后转公开）----
Write-Host "==> 验证 latest 版本（安全检查约 2-3 分钟，可能需稍后重跑本步）..." -ForegroundColor Cyan
Start-Sleep -Seconds 5
$j = clawhub inspect @ruanxiaoer888/baizi-engine --versions --json 2>$null | ConvertFrom-Json
Write-Host "    current latest: v$($j.skill.tags.latest)"
if ($j.skill.tags.latest -eq $Version) {
    Write-Host "    [OK] 发布成功，latest = v$Version" -ForegroundColor Green
} else {
    Write-Host "    [提示] 版本尚未转公开（安全检查中）。版本列表：" -ForegroundColor Yellow
    $j.versions | ForEach-Object { Write-Host "      - v$($_.version)" }
}

Write-Host ""
Write-Host "完成。发布目录保留在: $OutDir（下次发布自动重建）。" -ForegroundColor Cyan
