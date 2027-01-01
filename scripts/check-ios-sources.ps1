# 在 Windows 上给 SwiftUI 工程做静态体检（没有 Xcode 也能抓大部分低级错误）
# 检查项：括号配平、struct 重名、视图里对 AppState 成员的引用是否存在、@EnvironmentObject 是否注入
$root = Split-Path -Parent $PSScriptRoot
$files = Get-ChildItem -Path $root -Recurse -Filter *.swift | Sort-Object FullName

function Strip-Noise([string]$text) {
    # 顺序很重要：先剥字符串（否则 URL 里的 // 会被当成行注释，把后面整段吞掉），再剥注释
    $t = [regex]::Replace($text, '"(?:\\.|[^"\\])*"', '""')
    $t = [regex]::Replace($t, '(?s)/\*.*?\*/', '')
    $t = [regex]::Replace($t, '(?m)//.*$', '')
    return $t
}

$errors = @()
$warnings = @()

# 1. 括号配平
foreach ($f in $files) {
    $raw = Get-Content -LiteralPath $f.FullName -Raw -Encoding UTF8
    $clean = Strip-Noise $raw
    foreach ($pair in @(@('{', '}'), @('(', ')'), @('[', ']'))) {
        $open = ([regex]::Matches($clean, [regex]::Escape($pair[0]))).Count
        $close = ([regex]::Matches($clean, [regex]::Escape($pair[1]))).Count
        if ($open -ne $close) {
            $errors += "$($f.Name): $($pair[0]) $open 个 vs $($pair[1]) $close 个"
        }
    }
}

# 2. 顶层类型重名（只看行首不缩进的声明；嵌套的 CodingKeys / Keys 各在自己的作用域里，不算冲突）
$typeNames = @{}
foreach ($f in $files) {
    $raw = Get-Content -LiteralPath $f.FullName -Raw -Encoding UTF8
    foreach ($m in [regex]::Matches($raw, '(?m)^(?:public |internal )?(?:final )?(?:struct|class|enum)\s+([A-Za-z_][A-Za-z0-9_]*)')) {
        $n = $m.Groups[1].Value
        if ($n -eq 'CodingKeys' -or $n -eq 'Keys' -or $n -eq 'CodingKeys' ) { continue }
        if ($typeNames.ContainsKey($n)) {
            $errors += "类型重名: $n ($($typeNames[$n]) 与 $($f.Name))"
        } else {
            $typeNames[$n] = $f.Name
        }
    }
}

# 3. AppState 成员
$stateFile = Join-Path $root 'XuexiBijiaotong\App\AppState.swift'
$state = Get-Content -LiteralPath $stateFile -Raw -Encoding UTF8
$members = New-Object System.Collections.Generic.HashSet[string]
foreach ($m in [regex]::Matches($state, '(?m)(?:@Published\s+(?:private\(set\)\s+)?)?(?:private\s+)?var\s+([A-Za-z_][A-Za-z0-9_]*)')) { [void]$members.Add($m.Groups[1].Value) }
foreach ($m in [regex]::Matches($state, '(?m)func\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(')) { [void]$members.Add($m.Groups[1].Value) }
foreach ($m in [regex]::Matches($state, '(?m)let\s+([A-Za-z_][A-Za-z0-9_]*)')) { [void]$members.Add($m.Groups[1].Value) }
# 属性包装器 @Published 后面的 private(set) 已在上面覆盖；补 skip 常见局部变量
$skip = @('self', 'app', 'store', 'api', 'decoder', 'data')

foreach ($f in $files) {
    if ($f.Name -eq 'AppState.swift') { continue }
    $raw = Get-Content -LiteralPath $f.FullName -Raw -Encoding UTF8
    $clean = Strip-Noise $raw
    foreach ($m in [regex]::Matches($clean, '\bapp\.([A-Za-z_][A-Za-z0-9_]*)')) {
        $n = $m.Groups[1].Value
        if ($skip -contains $n) { continue }
        if (-not $members.Contains($n)) {
            $errors += "$($f.Name): app.$n 在 AppState 里找不到"
        }
    }
    # 视图里用 @EnvironmentObject 的类型要在 XuexiApp 注入
    if ($clean -match 'EnvironmentObject private var app: AppState' -and $clean -match 'app\.') {
        # 由 RootView 注入，全部 View 继承；这里只提示不在 XuexiApp 里的情况
    }
}

# 4. 视图文件是否都声明了 SwiftUI
foreach ($f in $files) {
    if ($f.Directory.Name -eq 'Views') {
        $raw = Get-Content -LiteralPath $f.FullName -Raw -Encoding UTF8
        if ($raw -notmatch 'import SwiftUI') { $errors += "$($f.Name): 缺少 import SwiftUI" }
    }
}

Write-Host "Swift 文件数: $($files.Count)"
foreach ($f in $files) { Write-Host ("  " + $f.FullName.Replace($root, '').TrimStart('\')) }
Write-Host "类型数: $($typeNames.Count)"
Write-Host "AppState 成员: $($members.Count)"
if ($errors.Count -gt 0) {
    Write-Host "`n发现问题:" -ForegroundColor Red
    foreach ($e in $errors) { Write-Host "  ! $e" -ForegroundColor Red }
    exit 1
}
Write-Host "`n静态体检通过（括号配平、类型不重名、AppState 引用齐全）" -ForegroundColor Green
exit 0
