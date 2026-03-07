#!/bin/bash
# Family Fling — Deployment & Smoke Test
# Tests the live service at https://family-fling-coldaine.zocomputer.io

BASE_URL="https://family-fling-coldaine.zocomputer.io"
PASS=0
FAIL=0
TOTAL=0

test_result() {
  TOTAL=$((TOTAL + 1))
  local name="$1" expected="$2" actual="$3"
  if [ "$expected" = "$actual" ]; then
    echo "  ✓ $name"
    PASS=$((PASS + 1))
  else
    echo "  ✗ $name (expected: $expected, got: $actual)"
    FAIL=$((FAIL + 1))
  fi
}

echo "=== Family Fling Smoke Tests ==="
echo "Target: $BASE_URL"
echo ""

# 1. Index page
echo "[1] Index page"
STATUS=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/")
test_result "GET / returns 200" "200" "$STATUS"

BODY=$(curl -s "$BASE_URL/")
echo "$BODY" | grep -q "play-home" && R="yes" || R="no"
test_result "Index has play button" "yes" "$R"

echo "$BODY" | grep -q "matter" && R="yes" || R="no"
test_result "Index loads Matter.js" "yes" "$R"

echo "$BODY" | grep -q "p5.js" && R="yes" || R="no"
test_result "Index loads p5.js" "yes" "$R"

echo "$BODY" | grep -q "stage1" && R="yes" || R="no"
test_result "Index has stage buttons" "yes" "$R"

# 2. No remote GitHub URLs remain (assets are local)
echo ""
echo "[2] Local asset verification"
echo "$BODY" | grep -q "raw.githubusercontent.com" && R="yes" || R="no"
test_result "HTML has NO remote GitHub URLs" "no" "$R"

# 3. Bundled assets (Vite puts HTML-referenced images in dist/assets/)
echo ""
echo "[3] Bundled assets"
CSS_FILE=$(echo "$BODY" | grep -oP 'href="[^"]*\.css"' | head -1 | grep -oP '"[^"]*"' | tr -d '"')
if [ -n "$CSS_FILE" ]; then
  CSS_STATUS=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL$CSS_FILE")
  test_result "CSS bundle ($CSS_FILE)" "200" "$CSS_STATUS"
else
  test_result "CSS bundle found" "yes" "no"
fi

JS_FILE=$(echo "$BODY" | grep -oP 'src="[^"]*\.js"' | grep assets | head -1 | grep -oP '"[^"]*"' | tr -d '"')
if [ -n "$JS_FILE" ]; then
  JS_STATUS=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL$JS_FILE")
  test_result "JS bundle ($JS_FILE)" "200" "$JS_STATUS"
else
  test_result "JS bundle found" "yes" "no"
fi

# 4. Local sprite assets (served from project root /data/)
echo ""
echo "[4] Local sprite assets"
SPRITES=(
  "/data/birds/red.png"
  "/data/birds/chuck.png"
  "/data/birds/bomb.png"
  "/data/birds/hal.png"
  "/data/pigs/minion-pig.png"
  "/data/pigs/corporal-pig.png"
  "/data/pigs/king-pig.png"
  "/data/obstacles/wood-square.png"
  "/data/obstacles/ice-square.png"
  "/data/obstacles/steel-square.png"
  "/data/img/slingshot.png"
  "/data/img/pause-img.png"
  "/data/img/background-casa-de-clark.jpg"
  "/data/font/angrybirds-regular.ttf"
)
for sprite in "${SPRITES[@]}"; do
  SP_STATUS=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL$sprite")
  test_result "$sprite" "200" "$SP_STATUS"
done

# 5. CDN dependencies
echo ""
echo "[5] CDN dependencies"
P5_STATUS=$(curl -s -o /dev/null -w "%{http_code}" "https://cdnjs.cloudflare.com/ajax/libs/p5.js/1.4.1/p5.js")
test_result "p5.js CDN" "200" "$P5_STATUS"

MATTER_STATUS=$(curl -s -o /dev/null -w "%{http_code}" "https://cdnjs.cloudflare.com/ajax/libs/matter-js/0.18.0/matter.min.js")
test_result "Matter.js CDN" "200" "$MATTER_STATUS"

# 6. SPA fallback
echo ""
echo "[6] SPA fallback"
FALLBACK_STATUS=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/nonexistent-path")
test_result "Unknown route falls back to index" "200" "$FALLBACK_STATUS"

# Summary
echo ""
echo "=== Results ==="
echo "Passed: $PASS / $TOTAL"
echo "Failed: $FAIL / $TOTAL"
if [ "$FAIL" -eq 0 ]; then
  echo "All tests passed."
  exit 0
else
  echo "Some tests failed."
  exit 1
fi
