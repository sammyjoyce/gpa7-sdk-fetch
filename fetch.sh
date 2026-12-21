set -x
mkdir -p out
UA="Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36"
echo "runner egress:"; curl -s --max-time 10 https://api.ipify.org; echo
echo "=== DIAG: www generalplus (verbose, 20s) ==="
curl -sv --max-time 20 -A "$UA" -o out/diag_www.html "https://www.generalplus.com/1LVlangLNi0SVw6SNservice_n_support_d" 2>&1 | grep -E "Trying|Connected|refused|timed|SSL|HTTP/|error" | head -10
echo "=== DIAG: w3file IP 124.219.109.23:443 ==="
timeout 12 bash -c 'echo > /dev/tcp/124.219.109.23/443' 2>&1 && echo W3_OPEN || echo W3_TIMEOUT
echo "=== DIAG: www IP 124.219.109.22:443 ==="
timeout 12 bash -c 'echo > /dev/tcp/124.219.109.22/443' 2>&1 && echo WWW_OPEN || echo WWW_TIMEOUT
echo "=== DIAG: control apple.com/tw ==="
curl -s -o /dev/null -w "apple_tw: %{http_code} connect=%{time_connect}s\n" --max-time 15 -A "$UA" "https://www.apple.com/tw/"
echo "=== FETCH 1: version lists page (raw bytes) ==="
curl -sSL -A "$UA" -o out/versions_all.bin -D out/versions_all.headers -w "v_all: %{http_code} %{content_type} %{size_download}B\n" --max-time 60 "https://www.generalplus.com/vLVfLNaSVtSNnormal_download" || echo V_ALL_FAILED
echo "=== FETCH 2: month updates page ==="
curl -sSL -A "$UA" -o out/versions_month.bin -D out/versions_month.headers -w "v_month: %{http_code} %{content_type} %{size_download}B\n" --max-time 60 "https://www.generalplus.com/vLVfLNuSVtSNnormal_download" || echo V_MONTH_FAILED
echo "=== FETCH 3: main.js ==="
curl -sSL -A "$UA" -o out/main.js -w "main_js: %{http_code} %{content_type} %{size_download}B\n" --max-time 60 "https://www.generalplus.com/js/main.js" || echo MAINJS_FAILED
echo "=== summary ==="
{ echo "# fetch diag"; ls -la out/ 2>/dev/null; file out/*.bin out/*.js 2>/dev/null; head -c 400 out/versions_all.bin 2>/dev/null | strings | head -10; } >> "$GITHUB_STEP_SUMMARY" || true
