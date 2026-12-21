set -x
mkdir -p out
UA="Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36"
# 1. anonymous download page (token-bearing URL verified working via jina)
curl -sSL -A "$UA" -c cookies.txt -o out/download_page.html -D out/download_page.headers -w "dl_page: %{http_code} %{url_effective}\n" --max-time 90 "https://www.generalplus.com/1LVlangLNi0SVw6SNservice_n_support_d" || echo "dl_page FAILED"
# 2. extract file links + version links
grep -oE "https://w3file\.generalplus\.com/[^\"'&; ]+" out/download_page.html | sort -u > out/w3file_links.txt || true
grep -oE "href=\"[^\"]*normal_download[^\"]*\"" out/download_page.html | sort -u > out/normal_download_links.txt || true
wc -l out/w3file_links.txt out/normal_download_links.txt || true
# 3. version list pages (raw bytes regardless of content-type)
i=0
for u in "https://www.generalplus.com/vLVfLNaSVtSNnormal_download" "https://www.generalplus.com/vLVfLNuSVtSNnormal_download"; do
  i=$((i+1))
  curl -sSL -A "$UA" -b cookies.txt -o "out/versions_$i.bin" -D "out/versions_$i.headers" -w "versions$i $u: %{http_code} %{content_type} %{size_download}B\n" --max-time 90 "$u" || echo "FAILED $u"
done
# 4. probe w3file file links (access rules: public? captcha? redirect?)
head -4 out/w3file_links.txt > out/w3_probe_list.txt || true
while read u; do
  [ -z "$u" ] && continue
  n=$(echo -n "$u" | md5sum | cut -c1-8)
  curl -sSL -A "$UA" -b cookies.txt -o "out/w3_$n.bin" -D "out/w3_$n.headers" -w "w3 $u: %{http_code} %{content_type} %{size_download}B final=%{url_effective}\n" --max-time 120 "$u" || echo "FAILED $u"
  file "out/w3_$n.bin" >> out/w3_types.txt 2>/dev/null
done < out/w3_probe_list.txt
# 5. summary
{
  echo "# GPA7 fetch summary"; echo
  echo "## sizes"; wc -c out/*.html out/*.bin 2>/dev/null; echo
  echo "## w3file links"; head -30 out/w3file_links.txt; echo
  echo "## version page headers"; for f in out/versions_*.headers; do echo "== $f"; head -15 "$f"; done 2>/dev/null; echo
  echo "## w3 probe headers"; for f in out/w3_*.headers; do echo "== $f"; head -15 "$f"; done 2>/dev/null; echo
  echo "## w3 file types"; cat out/w3_types.txt 2>/dev/null
} >> "$GITHUB_STEP_SUMMARY"
