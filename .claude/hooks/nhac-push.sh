#!/usr/bin/env bash
# Nhắc commit/push mỗi khi Claude Code kết thúc một lượt làm việc.
# Im lặng khi không có gì thay đổi. Chạy bởi Stop hook trong .claude/settings.json

REPO="/d/learning/FDE/code"

# Không phải repo git thì bỏ qua, không báo lỗi
git -C "$REPO" rev-parse --git-dir >/dev/null 2>&1 || exit 0

# Số file đang thay đổi (gồm cả file mới chưa track)
dirty=$(git -C "$REPO" status --porcelain 2>/dev/null | grep -c .)

# Số commit đã tạo nhưng chưa đẩy lên remote
ahead=0
if git -C "$REPO" rev-parse --abbrev-ref --symbolic-full-name '@{u}' >/dev/null 2>&1; then
  ahead=$(git -C "$REPO" rev-list --count '@{u}'..HEAD 2>/dev/null || echo 0)
fi

# Sạch sẽ thì không nói gì
[ "$dirty" -eq 0 ] && [ "$ahead" -eq 0 ] && exit 0

msg=""
[ "$dirty" -gt 0 ] && msg="$dirty file chua commit"
if [ "$ahead" -gt 0 ]; then
  [ -n "$msg" ] && msg="$msg, "
  msg="$msg$ahead commit chua push"
fi

printf '{"systemMessage":"Chua luu: %s  ->  git add .  |  git commit -m ...  |  git push"}\n' "$msg"
